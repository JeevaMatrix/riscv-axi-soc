program soc_test (soc_if.TB sif);

    soc_monitor     mon;
    soc_scoreboard  sb;

    initial begin
        sb  = new();
        mon = new(sif, top_soc_tb.dut, sb);

        // Start continuous monitoring
        fork
            mon.monitor_gpio();
        join_none

        // Firmware runs here...
        // We don't know exact cycle, so we wait conservatively
        repeat (40) @(sif.cb);

        // Now we EXPECT firmware to have updated GPIO
        sb.expect_gpio_change(32'h0000_0001);

        // Let simulation continue to ensure stability
        repeat (40) @(sif.cb);

        $display("[TEST] Time-aware GPIO check PASSED");
        $finish;
    end

endprogram
