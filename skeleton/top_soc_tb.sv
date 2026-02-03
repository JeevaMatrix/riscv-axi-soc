`timescale 1ns/1ps

module top_soc_tb;

    // ---------------------------------
    // Clock & Reset
    // ---------------------------------
    reg clk;
    reg rst_n;

    // ---------------------------------
    // DUT
    // ---------------------------------
    top_soc dut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    // ---------------------------------
    // Clock generation: 100 MHz
    // ---------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;   // 10 ns period
    end

    // ---------------------------------
    // Reset sequence
    // ---------------------------------
    initial begin
        rst_n = 0;
        #50;
        rst_n = 1;
    end


    initial begin
        #600;  // wait for program to execute

        $display("==== FINAL STATE ====");

        // CPU registers
        $display("x2 (base reg) = 0x%08h", dut.cpu.regFile.registers[2]);
        $display("x3 (data reg) = 0x%08h", dut.cpu.regFile.registers[3]);

        // GPIO peripheral
        $display("GPIO PRDATA = 0x%08h", dut.gpio.reg_data);

        // ID counter peripheral
        $display("ID Counter : peripheral ID = 0x%08h", dut.cpu.regFile.registers[3]);
    end

    // ---------------------------------
    // Simulation control
    // ---------------------------------
    initial begin
        // Waveform dump
        $dumpfile("top_soc.vcd");
        $dumpvars(0, top_soc_tb);

        // Run long enough to see boot + a few instructions
        #2000;

        // //x1
        // $display("x1 = %d", dut.cpu.regFile.registers[1]);
        // //x2
        // $display("x2 = %d", dut.cpu.regFile.registers[2]);
        // //x3
        // $display("x3 = %d", dut.cpu.regFile.registers[3]);

        $display("Simulation finished");
        $finish;
    end

endmodule
