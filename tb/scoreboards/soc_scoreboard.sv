class soc_scoreboard;

    // Expected stable value
    logic [31:0] exp_gpio;
    bit          gpio_expected_valid;

    function new();
        exp_gpio              = 32'h0;
        gpio_expected_valid   = 0;
    endfunction

    // Called when firmware is EXPECTED to update GPIO
    task expect_gpio_change(logic [31:0] value);
        exp_gpio            = value;
        gpio_expected_valid = 1;
        $display("[SB] Expect GPIO to become %h", value);
    endtask

    // Called EVERY cycle with actual value
    task check_gpio_cycle(logic [31:0] actual);

        // Before expectation is set → GPIO must stay 0
        if (!gpio_expected_valid) begin
            if (actual !== 32'h0)
                $fatal("[SB] GPIO changed too early! act=%h", actual);
        end
        // After expectation → GPIO must match expected
        else begin
            if (actual !== exp_gpio)
                $fatal("[SB] GPIO mismatch! exp=%h act=%h",
                       exp_gpio, actual);
        end
    endtask

endclass
