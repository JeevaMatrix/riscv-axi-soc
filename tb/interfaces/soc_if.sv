interface soc_if (input logic clk);

    // Reset
    logic rst_n;

    // Clocking block for TB
    clocking cb @(posedge clk);
        default input #1step output #1step;
        output rst_n;
    endclocking

    // Modports
    modport TB  (clocking cb);
    modport DUT (input clk, rst_n);

endinterface
