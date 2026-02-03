`timescale 1ns/1ps

module top_soc_tb;

    // Clock
    logic clk;

    // Interface
    soc_if soc_if_inst (.clk(clk));

    // DUT
    top_soc dut (
        .clk   (clk),
        .rst_n (soc_if_inst.rst_n)
    );

    // Clock generation (100 MHz)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test program instance
    soc_test test (soc_if_inst);

endmodule
