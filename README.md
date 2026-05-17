# RISC-V AXI SoC
## A Bare-Metal RISC-V System-on-Chip with AXI-Lite Interconnect and APB Peripherals

### Overview

This repository implements a minimal but functional RISC-V System-on-Chip (SoC) featuring:

- **RISC-V CPU Core** with integrated memory management
- **AXI4-Lite Master Interface** for high-performance memory access patterns
- **Multi-Master AXI Interconnect** supporting 1M address regions
- **Dual Memory Subsystem** (ROM + SRAM) accessible via AXI read/write channels
- **AXI-to-APB Bridge** enabling low-speed peripheral access without protocol bloat
- **APB Slave Peripherals** including GPIO and custom ID counter
- **Cycle-Accurate Stalling** for realistic control flow modeling

The design prioritizes architectural clarity and educational value while maintaining cycle-accurate simulation capability through precise FSM-based handshake protocols.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     RISC-V CPU CORE                         │
│  (Instruction Fetch, Execute, Memory Access Interface)      │
└────────────────────┬────────────────────────────────────────┘
                     │
     ┌───────────────┼───────────────┐
     │               │               │
     │  Instruction  │  Data Access  │ Stall Signal
     │    Request    │   Request     │
     │               │               │
     └───────┬───────┴───────┬───────┘
             │               │
    ┌────────▼──────────────▼────────┐
    │   CPU AXI Wrapper / Adapter    │
    │  (CPU Protocol → AXI-Lite)    │
    │  - IF/MEM FSM State Machine    │
    │  - Handshake Coordination      │
    └────────┬──────────────┬────────┘
             │              │
    ┌────────▼──────────────▼────────┐
    │    AXI4-Lite Interconnect      │
    │  (Address-based Routing)       │
    │  - ROM Region: 0x0000_0000     │
    │  - SRAM Region: 0x1000_0000    │
    │  - APB Region: 0x4000_0000     │
    └──┬────────────────┬──────────┬─┘
       │                │          │
    ┌──▼──┐        ┌────▼────┐  ┌─▼──────────────┐
    │ ROM │        │  SRAM   │  │ AXI-to-APB Br │
    │ 4KB │        │  16KB   │  └──┬──────────┬──┘
    │     │        │         │     │          │
    └──┬──┘        └────┬────┘  ┌──▼──┐  ┌───▼───┐
       │ RO         RW  │       │GPIO │  │ID Ctr │
       │ Access  Access │      │(APB)│  │(APB) │
       └────┬──────────┬┘       └─────┘  └──────┘
            │          │           └───┬──────┬─┘
            └──────┬───┘               │      │
                   │            ┌──────▼──┐   │
                   └─────────────┤ APB IC  │   │
                                │ & Slaves│
                                └─────────┘
```

---

## Module Hierarchy

### Top-Level Module: `top_soc`
**File**: `src/top_soc.v`

The System-on-Chip top module instantiates and interconnects all sub-components:

1. **RISC-V CPU Core** (`top`)
   - Single-cycle execution with stalling support
   - Instruction fetch and memory access interfaces
   - Stall signal for wait-state handling

2. **CPU-AXI Wrapper** (`cpu_axi_wrapper`)
   - Bridges CPU protocol (separate IF/MEM requests) to AXI4-Lite
   - Implements FSM-based handshake with cycle-accurate stalling

3. **AXI Interconnect** (`axi_interconnect`)
   - Central multiplexer routing AXI transactions to three memory regions
   - Address-based decoding using upper address bits

4. **AXI Slaves**
   - `axi_rom_slave`: Read-only ROM (4KB default)
   - `axi_sram_slave`: Read-write SRAM (16KB default)

5. **AXI-to-APB Bridge** (`axi_to_apb_bridge`)
   - Protocol converter: AXI4-Lite transactions → APB commands
   - Manages state machine-based APB sequence (SETUP → ACCESS → RESP)

6. **APB Interconnect** (`apb_interconnect`)
   - Decodes PADDR to select APB slaves

7. **APB Peripherals**
   - `apb_gpio`: 8-bit GPIO with direction control
   - `apb_id_counter`: Custom ID counter peripheral

---

## Protocol Details

### AXI4-Lite Master Interface (CPU ↔ SoC)

The CPU generates two independent request channels:

#### Instruction Fetch Channel
```verilog
if_req      // Request valid
if_pc       // Program counter (fetch address)
→ if_instr  // Fetched instruction (32-bit)
→ if_ready  // Data ready
```

#### Data Access Channel
```verilog
mem_req     // Request valid
mem_write   // Direction: 1=write, 0=read
mem_addr    // Access address
mem_wdata   // Write data (32-bit)
→ mem_rdata // Read data (32-bit)
→ mem_ready // Data ready
```

**Stalling**: The wrapper asserts `stall` whenever an instruction is in-flight through the AXI fabric, allowing the CPU to pause execution until memory responses arrive.

### CPU-AXI Wrapper FSM

**States** (4-bit encoding):
- `IDLE`: No instruction active; observing if_req
- `IF_AR`: Instruction fetch address phase (AXI ARVALID)
- `IF_R`: Instruction fetch data phase (waiting for RVALID)
- `DECODE`: Instruction decode; observing mem_req
- `MEM_AR`: Data read address phase
- `MEM_R`: Data read data phase
- `MEM_AW_W`: Data write address + data phases (combined)
- `MEM_B`: Write response phase
- `MEM_WAIT`: One-cycle hold after decode (for ALU/non-memory instructions)

**Key Design Decision**: The wrapper serializes instruction fetch and data memory access. An instruction is "active" (flagged by `instr_active`) from the moment if_req is asserted until the memory request completes. This ensures cycle-accurate pipeline simulation.

### AXI Interconnect Routing

Routing is determined by address bits `[31:20]` (12-bit region select):

| Region | Address Range | Target | Slave |
|--------|---------------|--------|-------|
| ROM    | 0x0000_0000 - 0x0FFF_FFFF | AXI ROM | Read-only |
| SRAM   | 0x1000_0000 - 0x1FFF_FFFF | AXI SRAM | Read-write |
| APB    | 0x4000_0000 - 0x4FFF_FFFF | AXI-APB Bridge | Peripherals |

Each region is 256 MB; within-region addressing is slave-dependent.

### AXI-to-APB Bridge FSM

Converts AXI4-Lite protocol to APB v2.4 protocol via state machine:

**States**:
- `ST_IDLE`: Awaiting AXI requests (s_arvalid or s_awvalid+s_wvalid)
- `ST_SETUP`: APB setup phase (PSEL=1, PENABLE=0)
- `ST_ACCESS`: APB access phase (PSEL=1, PENABLE=1); wait for PREADY
- `ST_RESP`: Response phase; drive AXI response signals

**Timing**:
- 2-cycle minimum latency for APB slave acknowledgment (SETUP + ACCESS + RESP)
- Longer for slow slaves (PREADY=0 stalls in ST_ACCESS)

### APB Slave Addressing

**GPIO (Slave 0)**:
- Base: 0x4000_0000 (configurable via APB interconnect)
- Registers:
  - [0x0]: GPIO_DATA - 8-bit I/O value (RW)
  - [0x4]: GPIO_DIR - 8-bit direction (RW, 1=output)
  - [0x8]: GPIO_PIN - GPIO pin state (RO)

**ID Counter (Slave 1)**:
- Base: 0x4001_0000 (or higher, depending on decode)
- Increments on each access; provides transaction ID tracking

---

## Memory Subsystem

### ROM Slave (4 KB Default)

- **Read-Only Memory** initialized from `src/rom.hex`
- **AXI4-Lite Slave Interface** (read-only; writes ignored)
- **Addressing**: Word-aligned, bits [11:2] select 1024 words
- **Latency**: 2 cycles minimum (IDLE → RESP → IDLE)
- **FSM States**:
  - `IDLE`: Assert s_arready; latch address on handshake
  - `RESP`: Drive s_rvalid + s_rdata; return to IDLE when s_rready

### SRAM Slave (16 KB Default)

- **Read-Write Memory** (16-bit addressing for 16KB)
- **AXI4-Lite Slave Interface** (full read/write support)
- **Addressing**: Word-aligned, bits [13:2] select 4096 words
- **Latency**: 2 cycles for both read and write
- **Atomic Read-Modify-Write**: N/A (no byte-enable support in this version)
- **FSM States**:
  - `IDLE`: Service AR (read) or AW+W (write) handshakes
  - `READ_RESP`: Drive s_rvalid + ROM data
  - `WRITE_RESP`: Drive s_bvalid; return to IDLE

---

## Simulation & Build

### Tools
- **Simulator**: iverilog (GNU Verilog)
- **Waveform Viewer**: gtkwave
- **Testbench Framework**: SystemVerilog (generic structure)

### Build & Run

```powershell
# Compile all modules
iverilog -g2012 -o sim.out `
  src/core/*.v `
  src/*.v `
  tb/interfaces/*.sv `
  tb/monitors/*.sv `
  tb/scoreboards/*.sv `
  tb/tests/*.sv `
  tb/top_soc_tb.sv

# Execute simulation
vvp sim.out

# View waveforms
gtkwave top_soc.vcd
```

### Testbench Organization

- **tb/interfaces/**: SystemVerilog interface definitions
- **tb/monitors/**: Functional monitors (AXI/APB protocol trackers)
- **tb/scoreboards/**: Transaction verification
- **tb/tests/**: Test sequences and scenarios
- **tb/top_soc_tb.sv**: Top-level testbench wrapper

---

## Design Highlights

### 1. Cycle-Accurate Stalling
The `stall` signal from the CPU wrapper provides fine-grained pipeline control. Unlike simple ready/valid protocols, stalling allows the CPU to pause mid-instruction if AXI transactions are delayed, enabling accurate power/performance modeling.

### 2. Separated Instruction & Data Access
Most embedded CPUs use a single external memory interface. This design maintains separate IF and MEM request signals, mirroring Harvard architecture benefits:
- Dual-ported ROM/SRAM accessibility
- Reduced combinatorial load per cycle
- More realistic instruction cache behavior simulation

### 3. AXI-Lite for Simplicity
AXI4-Lite is chosen (not full AXI4) to reduce gate count while retaining:
- Synchronous handshake protocol (VALID/READY)
- Separate address/data channels
- Write response channel (for ordering guarantees)

### 4. APB Bridge for Peripherals
Instead of burdensome per-peripheral protocol adapters, a single unified AXI-to-APB bridge:
- Reduces design time
- Enables modular peripheral IP reuse
- Cleanly separates fast-path (AXI memory) from slow-path (APB I/O)

### 5. Address-Based Routing
AXI interconnect uses simple upper-address decoding rather than AXI ID-based routing:
- Supports non-coherent transactions
- Deterministic latency (no arbitration delay)
- Suitable for single-master designs

---

## Configuration & Customization

### Parameterizable Sizes

| Module | Parameter | Default | Purpose |
|--------|-----------|---------|---------|
| `axi_rom_slave` | `ROM_WORDS` | 1024 | ROM capacity |
| `axi_sram_slave` | `SRAM_WORDS` | 4096 | SRAM capacity |

**Example**: Increase SRAM to 8KB
```verilog
axi_sram_slave #(.SRAM_WORDS(2048)) sram (...);
```

### ROM Initialization

Firmware is loaded via `$readmemh("src/rom.hex", rom)` in `axi_rom_slave`. Update `rom.hex` with new machine code:

```hex
// 32-bit hex values, one per line
00000000
00000000
...
```

### Address Regions

Modify `axi_interconnect.v` to adjust region assignments:

```verilog
localparam ROM_REGION  = 12'h000; // 0x0000_0000
localparam SRAM_REGION = 12'h100; // 0x1000_0000  ← Change here
localparam APB_REGION  = 12'h400; // 0x4000_0000
```

---

## Known Limitations & Future Work

### Current Limitations

1. **No Byte-Enable**: SRAM/ROM assume full 32-bit transfers; no byte-lane masking
2. **Single AXI Master**: No multi-master arbitration logic
3. **No Caching**: All accesses go directly to memory
4. **Limited APB Slaves**: Only 2 peripherals instantiated (GPIO, ID counter)
5. **No Error Handling**: PSLVERR signals exist but are not fully utilized
6. **Fixed Latency**: Memories always respond in fixed cycles (no variable wait-state support)

### Potential Enhancements

- [ ] Byte-enable support for AXI write channels
- [ ] APB slave error injection for robustness testing
- [ ] Multi-master AXI arbiter
- [ ] Instruction/data TLB simulation
- [ ] AXI protocol checker (SystemVerilog assertions)
- [ ] Performance counters (cycle count, stall ratio)
- [ ] Debug interface (RISC-V Debug Module)

---

## File Structure

```
riscv-axi-soc/
├── README.md                       # This file
├── build.ps1                       # Compilation & simulation script
│
├── src/
│   ├── top_soc.v                   # SoC top module
│   ├── cpu_axi_wrapper.v           # CPU-to-AXI adapter (FSM)
│   ├── axi_interconnect.v          # AXI address router
│   ├── axi_rom_slave.v             # ROM (read-only)
│   ├── axi_sram_slave.v            # SRAM (read-write)
│   ├── axi_to_apb_bridge.v         # AXI4-Lite ↔ APB converter
│   ├── apb_interconnect.v          # APB slave decoder
│   ├── apb_gpio.v                  # GPIO peripheral (APB slave)
│   ├── apb_id_counter.v            # ID counter peripheral (APB slave)
│   ├── apb_master.v                # APB master helper (if needed)
│   ├── rom.hex                     # Firmware (machine code)
│   └── core/                       # RISC-V CPU core (external dependency)
│       ├── *.v                     # CPU RTL modules
│
├── tb/
│   ├── top_soc_tb.sv               # Testbench top module
│   ├── interfaces/                 # SystemVerilog interface definitions
│   │   ├── axi_if.sv               # AXI4-Lite interface
│   │   ├── apb_if.sv               # APB interface
│   │   └── cpu_if.sv               # CPU interface
│   ├── monitors/                   # Transaction monitors
│   │   ├── axi_monitor.sv          # AXI protocol checker
│   │   └── apb_monitor.sv          # APB protocol checker
│   ├── scoreboards/                # Verification scoreboard
│   │   └── soc_scoreboard.sv       # Memory access tracker
│   └── tests/                      # Test sequences
│       ├── rom_read_test.sv        # ROM fetch test
│       ├── sram_rw_test.sv         # SRAM read-write test
│       ├── apb_gpio_test.sv        # GPIO access test
│       └── full_soc_test.sv        # Integrated system test
│
├── sim.out                         # Compiled simulation (generated)
└── top_soc.vcd                     # Waveform dump (generated)
```

---

## Performance Characteristics

### Best-Case Latency

| Operation | Cycles | Bottleneck |
|-----------|--------|-----------|
| ROM Fetch | 2 | AXI read latency |
| SRAM Read | 2 | AXI read latency |
| SRAM Write | 2 | AXI write latency |
| GPIO Write | 3-4 | APB bridge (SETUP + ACCESS) |

### Throughput

- **Peak Bandwidth**: 32 bits/cycle (single master)
- **Sustained**: Depends on stall-free instruction sequence
- **Realistic**: ~0.8–1.0 cycles/instruction (IF + Data MEM sequential)

### Power Considerations

- Separate IF/MEM channels avoid multiplexer overhead
- APB peripherals clock-gated when unused
- Address routing is purely combinatorial (no pipelining losses)

---

## References & Standards

- **RISC-V ISA Specification**: https://riscv.org/specifications/
- **AMBA AXI4-Lite Protocol**: ARM AMBA 4 AXI4-Lite Specification (v1.0)
- **AMBA APB Protocol**: ARM AMBA 3 APB Protocol (v1.0)
- **IEEE 1800-2012**: SystemVerilog Standard (for testbench)

---

## License

This project is provided as-is for educational and research purposes. See LICENSE file (if present) for terms.

---

## Contributing

Contributions welcome! Areas of interest:
- Additional APB slave designs (UART, SPI, Timer)
- Performance optimization (pipelined interconnect, caching)
- Enhanced testbenches with UVM
- FPGA synthesis results & timing analysis
- Documentation improvements

---

## Contact & Support

For questions or issues:
- Open a GitHub Issue
- Check existing discussions

---

**Last Updated**: 2026-05-17  
**Repository**: https://github.com/JeevaMatrix/riscv-axi-soc  
**Status**: Functional, In Active Development
