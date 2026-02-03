//take out register addresses from the instruction
//initialize the registers with random value from tb or from actual memory

// Register file with stall-safe writeback

module reg_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        reg_write,
    input  wire        stall,        // NEW
    input  wire [4:0]  rs1, rs2, rd,
    input  wire [31:0] write_data, 
    output wire [31:0] read_data_1,
    output wire [31:0] read_data_2
);

    reg [31:0] registers [31:0];
    integer k;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (k = 0; k < 32; k = k + 1)
                registers[k] <= 0;
        end
        else if (reg_write && !stall && rd != 5'd0) begin
            registers[rd] <= write_data;
        end
    end

    assign read_data_1 = registers[rs1];
    assign read_data_2 = registers[rs2];

endmodule
