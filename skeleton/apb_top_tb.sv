`timescale 1ns/1ps

module apb_top_tb;

    // -------------------------------------------------
    // Clock & Reset
    // -------------------------------------------------
    logic clk;
    logic rst_n;

    initial clk = 0;
    always #5 clk = ~clk;   // 100 MHz

    initial begin
        rst_n = 0;
        #20;
        rst_n = 1;
    end

    // -------------------------------------------------
    // CPU / request interface
    // -------------------------------------------------
    logic        req_valid;
    logic        req_write;
    logic [31:0] req_addr;
    logic [31:0] req_wdata;

    wire         req_ready;
    wire [31:0]  req_rdata;
    wire         req_error;

    // -------------------------------------------------
    // GPIO signals
    // -------------------------------------------------
    logic [7:0] gpio_in;
    wire  [7:0] gpio_out;
    wire  [7:0] gpio_dir;

    // -------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------
    apb_top dut (
        .clk       (clk),
        .rst_n     (rst_n),

        .req_valid (req_valid),
        .req_write (req_write),
        .req_addr  (req_addr),
        .req_wdata (req_wdata),

        .req_ready (req_ready),
        .req_rdata (req_rdata),
        .req_error (req_error),

        .gpio_in   (gpio_in),
        .gpio_out  (gpio_out),
        .gpio_dir  (gpio_dir)
    );

    // -------------------------------------------------
    // APB-style CPU WRITE task
    // -------------------------------------------------
    task automatic cpu_write(input [31:0] addr, input [31:0] data);
        begin
            @(posedge clk);
            req_valid <= 1'b1;
            req_write <= 1'b1;
            req_addr  <= addr;
            req_wdata <= data;

            // wait for transaction completion
            wait (req_ready == 1'b1);

            @(posedge clk);
            req_valid <= 1'b0;
            req_write <= 1'b0;
            req_addr  <= 32'h0;
            req_wdata <= 32'h0;
        end
    endtask

    // -------------------------------------------------
    // APB-style CPU READ task
    // -------------------------------------------------
    task automatic cpu_read(input [31:0] addr, output [31:0] data);
        begin
            @(posedge clk);
            req_valid <= 1'b1;
            req_write <= 1'b0;
            req_addr  <= addr;

            wait (req_ready == 1'b1);
            data = req_rdata;

            @(posedge clk);
            data = req_rdata;
            req_valid <= 1'b0;
            req_addr  <= 32'h0;
        end
    endtask

    initial begin
        $dumpfile("apb_top.vcd");
        $dumpvars(0, apb_top_tb);
    end

    // -------------------------------------------------
    // Test sequence
    // -------------------------------------------------
    initial begin
        logic [31:0] rdata;
        // defaults
        req_valid = 0;
        req_write = 0;
        req_addr  = 0;
        req_wdata = 0;
        gpio_in   = 8'h00;

        // wait for reset
        wait (rst_n == 1'b1);
        $display("=== RESET RELEASED ===");

        // -------------------------------------------------
        // SLAVE 0 : GPIO TEST
        // -------------------------------------------------
        $display("=== GPIO TEST START ===");

        // Set GPIO inputs
        gpio_in = 8'h3C;

        // Set direction to output
        cpu_write(32'h0000_0004, 32'hFF);

        // Write GPIO data
        cpu_write(32'h0000_0000, 32'hFA);

        // Read GPIO STATUS
        cpu_read(32'h0000_0008, rdata);
        $display("GPIO STATUS READ = 0x%08X", rdata);


        // -------------------------------------------------
        // SLAVE 1 : ID + COUNTER TEST
        // -------------------------------------------------
        $display("=== ID + COUNTER TEST START ===");

        // Read peripheral ID
        cpu_read(32'h0000_1000, rdata);
        $display("PERIPHERAL ID = 0x%08X", rdata);

        // Enable counter
        cpu_write(32'h0000_1004, 32'h1);

        // Let counter run
        repeat (10) @(posedge clk);

        // Read counter value
        cpu_read(32'h0000_1008, rdata);
        $display("COUNTER VALUE = %0d", rdata);

        // -------------------------------------------------
        // DONE
        // -------------------------------------------------
        $display("=== TEST COMPLETED SUCCESSFULLY ===");
        #20;
        $finish;
    end

endmodule
