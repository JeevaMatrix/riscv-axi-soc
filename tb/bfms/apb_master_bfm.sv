class apb_master_bfm;

    virtual soc_if.TB vif;

    function new(virtual soc_if.TB vif);
        this.vif = vif;
    endfunction

    // -----------------------------
    // APB WRITE
    // -----------------------------
    task write(input logic [31:0] addr,
               input logic [31:0] data);
        // SETUP phase
        vif.cb.PSEL   <= 1;
        vif.cb.PWRITE <= 1;
        vif.cb.PADDR  <= addr;
        vif.cb.PWDATA <= data;
        vif.cb.PENABLE<= 0;
        @(vif.cb);

        // ACCESS phase
        vif.cb.PENABLE <= 1;
        @(vif.cb);

        // Wait for ready
        while (!vif.cb.PREADY)
            @(vif.cb);

        // IDLE
        vif.cb.PSEL    <= 0;
        vif.cb.PENABLE <= 0;
        vif.cb.PWRITE  <= 0;
    endtask

    // -----------------------------
    // APB READ
    // -----------------------------
    task read(input  logic [31:0] addr,
              output logic [31:0] data);
        // SETUP
        vif.cb.PSEL   <= 1;
        vif.cb.PWRITE <= 0;
        vif.cb.PADDR  <= addr;
        vif.cb.PENABLE<= 0;
        @(vif.cb);

        // ACCESS
        vif.cb.PENABLE <= 1;
        @(vif.cb);

        while (!vif.cb.PREADY)
            @(vif.cb);

        data = vif.cb.PRDATA;

        // IDLE
        vif.cb.PSEL    <= 0;
        vif.cb.PENABLE <= 0;
    endtask

endclass
