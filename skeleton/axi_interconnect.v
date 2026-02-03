module axi_interconnect (
    input  wire        clk,
    input  wire        rst_n,

    // =================================================
    // AXI SLAVE SIDE (from CPU / master)
    // =================================================

    // Read address
    input  wire [31:0] s_araddr,
    input  wire        s_arvalid,
    output reg         s_arready,

    // Read data
    output reg  [31:0] s_rdata,
    output reg         s_rvalid,
    input  wire        s_rready,

    // Write address
    input  wire [31:0] s_awaddr,
    input  wire        s_awvalid,
    output reg         s_awready,

    // Write data
    input  wire [31:0] s_wdata,
    input  wire        s_wvalid,
    output reg         s_wready,

    // Write response
    output reg         s_bvalid,
    input  wire        s_bready,

    // =================================================
    // AXI MASTER SIDE → ROM
    // =================================================
    output reg  [31:0] m_rom_araddr,
    output reg         m_rom_arvalid,
    input  wire        m_rom_arready,

    input  wire [31:0] m_rom_rdata,
    input  wire        m_rom_rvalid,
    output reg         m_rom_rready,

    // =================================================
    // AXI MASTER SIDE → SRAM
    // =================================================
    output reg  [31:0] m_sram_araddr,
    output reg         m_sram_arvalid,
    input  wire        m_sram_arready,

    input  wire [31:0] m_sram_rdata,
    input  wire        m_sram_rvalid,
    output reg         m_sram_rready,

    output reg  [31:0] m_sram_awaddr,
    output reg         m_sram_awvalid,
    input  wire        m_sram_awready,

    output reg  [31:0] m_sram_wdata,
    output reg         m_sram_wvalid,
    input  wire        m_sram_wready,

    input  wire        m_sram_bvalid,
    output reg         m_sram_bready,

    // =================================================
    // AXI MASTER SIDE → AXI–APB BRIDGE
    // =================================================
    output reg  [31:0] m_apb_araddr,
    output reg         m_apb_arvalid,
    input  wire        m_apb_arready,

    input  wire [31:0] m_apb_rdata,
    input  wire        m_apb_rvalid,
    output reg         m_apb_rready,

    output reg  [31:0] m_apb_awaddr,
    output reg         m_apb_awvalid,
    input  wire        m_apb_awready,

    output reg  [31:0] m_apb_wdata,
    output reg         m_apb_wvalid,
    input  wire        m_apb_wready,

    input  wire        m_apb_bvalid,
    output reg         m_apb_bready
);

    // =================================================
    // REGION DECODE (1 MB regions)
    // =================================================
    localparam ROM_REGION  = 12'd0;     // 0x000
    localparam SRAM_REGION = 12'd256;   // 0x100
    localparam APB_REGION  = 12'd1024;  // 0x400

    wire [11:0] region;
    assign region = s_arvalid ? s_araddr[31:20] :
                    s_awvalid ? s_awaddr[31:20] :
                    12'd0;

    // =================================================
    // DEFAULTS
    // =================================================
    always @(*) begin
        // Master ready
        s_arready = 0;
        s_awready = 0;
        s_wready  = 0;

        s_rvalid  = 0;
        s_bvalid  = 0;
        s_rdata   = 32'h0;

        // ROM
        m_rom_arvalid = 0;
        m_rom_araddr  = 0;
        m_rom_rready  = 0;

        // SRAM
        m_sram_arvalid = 0;
        m_sram_araddr  = 0;
        m_sram_rready  = 0;
        m_sram_awvalid = 0;
        m_sram_awaddr  = 0;
        m_sram_wvalid  = 0;
        m_sram_wdata   = 0;
        m_sram_bready  = 0;

        // APB
        m_apb_arvalid = 0;
        m_apb_araddr  = 0;
        m_apb_rready  = 0;
        m_apb_awvalid = 0;
        m_apb_awaddr  = 0;
        m_apb_wvalid  = 0;
        m_apb_wdata   = 0;
        m_apb_bready  = 0;
    end

    // =================================================
    // READ PATH
    // =================================================
    always @(*) begin
        if (s_arvalid) begin
            case (s_araddr[31:20])

                ROM_REGION: begin
                    m_rom_arvalid = s_arvalid;
                    m_rom_araddr  = s_araddr;
                    s_arready     = m_rom_arready;

                    s_rvalid      = m_rom_rvalid;
                    s_rdata       = m_rom_rdata;
                    m_rom_rready  = s_rready;
                end

                SRAM_REGION: begin
                    m_sram_arvalid = s_arvalid;
                    m_sram_araddr  = s_araddr;
                    s_arready      = m_sram_arready;

                    s_rvalid       = m_sram_rvalid;
                    s_rdata        = m_sram_rdata;
                    m_sram_rready  = s_rready;
                end

                APB_REGION: begin
                    m_apb_arvalid = s_arvalid;
                    m_apb_araddr  = s_araddr;
                    s_arready     = m_apb_arready;

                    s_rvalid      = m_apb_rvalid;
                    s_rdata       = m_apb_rdata;
                    m_apb_rready  = s_rready;
                end

            endcase
        end
    end

    // =================================================
    // WRITE PATH
    // =================================================
    always @(*) begin
        if (s_awvalid && s_wvalid) begin
            case (s_awaddr[31:20])

                SRAM_REGION: begin
                    m_sram_awvalid = s_awvalid;
                    m_sram_awaddr  = s_awaddr;
                    m_sram_wvalid  = s_wvalid;
                    m_sram_wdata   = s_wdata;

                    s_awready      = m_sram_awready;
                    s_wready       = m_sram_wready;

                    s_bvalid       = m_sram_bvalid;
                    m_sram_bready  = s_bready;
                end

                APB_REGION: begin
                    m_apb_awvalid = s_awvalid;
                    m_apb_awaddr  = s_awaddr;
                    m_apb_wvalid  = s_wvalid;
                    m_apb_wdata   = s_wdata;

                    s_awready     = m_apb_awready;
                    s_wready      = m_apb_wready;

                    s_bvalid      = m_apb_bvalid;
                    m_apb_bready  = s_bready;
                end

            endcase
        end
    end

endmodule
