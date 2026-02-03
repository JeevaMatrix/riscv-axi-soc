// Generate next instruction address location (STALL-AWARE)

module program_counter (
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,        // NEW
    input  wire [31:0] PC_in,
    output reg  [31:0] PC_out
);

    always @(posedge clk or posedge rst) begin
        if (rst)
            PC_out <= 32'b0;
        else if (!stall)
            PC_out <= PC_in;   // update ONLY when not stalled
        else
            PC_out <= PC_out;  // hold PC during stall
    end

endmodule
