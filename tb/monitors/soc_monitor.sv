class soc_monitor;

    virtual soc_if.TB vif;
    virtual top_soc   dut;
    soc_scoreboard    sb;

    function new(
        virtual soc_if.TB vif,
        virtual top_soc   dut,
        soc_scoreboard    sb
    );
        this.vif = vif;
        this.dut = dut;
        this.sb  = sb;
    endfunction

    // Sample GPIO every clock cycle
    task monitor_gpio();

        forever begin
            @(vif.cb);
            sb.check_gpio_cycle(dut.gpio.reg_data);
        end

    endtask

endclass
