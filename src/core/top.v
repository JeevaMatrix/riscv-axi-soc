module top (
    input  wire        clk,
    input  wire        rst,

    // =============================
    // Instruction fetch interface
    // =============================
    output wire        if_req,
    output wire [31:0] if_pc,
    input  wire [31:0] if_instr,
    input  wire        if_ready,

    // =============================
    // Data memory interface
    // =============================
    output wire        mem_req,
    output wire        mem_write,
    output wire [31:0] mem_addr,
    output wire [31:0] mem_wdata,
    input  wire [31:0] mem_rdata,
    input  wire        mem_ready,

    // =============================
    // Stall from wrapper
    // =============================
    input  wire        stall
);

    // =============================
    // Internal registers / wires
    // =============================
    reg  [31:0] instr_reg;

    wire [31:0] PC_top, PC_plused_top, PC_addr_mux_out_top;
    wire [31:0] PC_next_mux_out, JAL_mux_out_top;
    wire [31:0] RD1_top, RD2_top;
    wire [31:0] ImmExt_top, ALU_mux_out_top;
    wire [31:0] ALU_out_top, adder2_out_top;
    wire [31:0] pc_sel_mux_out;
    wire [31:0] data_mem_mux_out_top;
    wire [31:0] mux_out_write_data;

    wire JALr_en_top, JAL_en_top, AUIPC_en_top;
    wire RegWrite_top, ALUSrc_top, Branch_top;
    wire MemtoReg_top, MemWrite_top;
    wire zero_top, and_out_top, LUI_en_top;

    wire [1:0] ALUOp_top;
    wire [3:0] ALU_ctrl_top;

    // =============================
    // Instruction Register
    // =============================
    always @(posedge clk or posedge rst) begin
        if (rst)
            instr_reg <= 32'b0;
        else if (if_ready)
            instr_reg <= if_instr;
    end

    // =============================
    // Instruction fetch request
    // =============================
    assign if_req = !stall;
    assign if_pc  = PC_top;

    // =============================
    // Program Counter
    // =============================
    program_counter PC (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .PC_in(PC_next_mux_out),
        .PC_out(PC_top)
    );

    // =============================
    // PC + 4
    // =============================
    PC_inc PC_adder (
        .fromPC(PC_top),
        .toPC(PC_plused_top)
    );

    // =============================
    // Control Unit
    // =============================
    control_unit ctrl_unit (
        .opcode(instr_reg[6:0]),
        .JALr_en(JALr_en_top),
        .AUIPC_en(AUIPC_en_top),
        .JAL_en(JAL_en_top),
        .LUI_en(LUI_en_top),
        .Branch(Branch_top),
        .MemRead(),               // unused
        .MemtoReg(MemtoReg_top),
        .ALUOp(ALUOp_top),
        .MemWrite(MemWrite_top),
        .ALUSrc(ALUSrc_top),
        .RegWrite(RegWrite_top)
    );

    // =============================
    // Register File
    // =============================
    reg_file regFile (
        .clk(clk),
        .rst(rst),
        .reg_write(RegWrite_top),
        .stall(stall),
        .rs1(instr_reg[19:15]),
        .rs2(instr_reg[24:20]),
        .rd(instr_reg[11:7]),
        .write_data(mux_out_write_data),
        .read_data_1(RD1_top),
        .read_data_2(RD2_top)
    );

    // =============================
    // Immediate Generator
    // =============================
    ImmGen Imm (
        .opcode(instr_reg[6:0]),
        .instruction(instr_reg),
        .ImmExt(ImmExt_top)
    );

    // =============================
    // AUIPC select
    // =============================
    mux pc_sel_mux_U (
        .sel(AUIPC_en_top),
        .A(RD1_top),
        .B(PC_top),
        .mux_out(pc_sel_mux_out)
    );

    // =============================
    // ALU Control
    // =============================
    ALU_control ALUctrl (
        .ALUOp(ALUOp_top),
        .fun7(instr_reg[30]),
        .fun3(instr_reg[14:12]),
        .control_out(ALU_ctrl_top)
    );

    // =============================
    // ALU source mux
    // =============================
    mux ALU_mux (
        .sel(ALUSrc_top),
        .A(RD2_top),
        .B(ImmExt_top),
        .mux_out(ALU_mux_out_top)
    );

    // =============================
    // ALU
    // =============================
    ALU_unit ALU (
        .A(pc_sel_mux_out),
        .B(ALU_mux_out_top),
        .control_in(ALU_ctrl_top),
        .zero(zero_top),
        .ALU_out(ALU_out_top)
    );

    // =============================
    // Branch adder
    // =============================
    Branch_adder BranchAdd (
        .plus4_addr(PC_top),
        .ImmAddr(ImmExt_top),
        .mux_in_addr(adder2_out_top)
    );

    // =============================
    // Branch decision
    // =============================
    gatelogic gate (
        .Branch(Branch_top),
        .zero(zero_top),
        .and_out(and_out_top)
    );

    mux gate_mux (
        .sel(and_out_top),
        .A(PC_plused_top),
        .B(adder2_out_top),
        .mux_out(PC_addr_mux_out_top)
    );

    // =============================
    // JAL / JALR PC selection
    // =============================
    mux pc_sel_mux_J (
        .sel(JAL_en_top),
        .A(PC_addr_mux_out_top),
        .B(ALU_out_top),
        .mux_out(JAL_mux_out_top)
    );

    mux pc_sel_mux_Jr (
        .sel(JALr_en_top),
        .A(JAL_mux_out_top),
        .B(ALU_out_top),
        .mux_out(PC_next_mux_out)
    );

    // =============================
    // Data memory request interface
    // =============================
    assign mem_req   = MemtoReg_top | MemWrite_top;
    assign mem_write = MemWrite_top;
    assign mem_addr  = ALU_out_top;
    assign mem_wdata = RD2_top;

    // =============================
    // Writeback
    // =============================
    mux data_mem_mux (
        .sel(MemtoReg_top),
        .A(ALU_out_top),
        .B(mem_rdata),
        .mux_out(data_mem_mux_out_top)
    );

    mux write_reg_mux (
        .sel(LUI_en_top),
        .A(data_mem_mux_out_top),
        .B(ImmExt_top),
        .mux_out(mux_out_write_data)
    );

endmodule
