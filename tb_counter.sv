`timescale 1ns/1ps
module tb_counter;
    logic clk = 0, button = 0;
    wire [3:0] leds, an0, an1;
    wire [7:0] seg0, seg1;
    top #(.TICK_CYCLES(12), .DEBOUNCE_CYCLES(3))
        dut(clk, button, an0, seg0, an1, seg1, leds);
    always #5 clk = ~clk;
    initial begin
        // A one-cycle glitch must not delay the first count.
        @(negedge clk); button = 1;
        @(negedge clk); button = 0;
        repeat (11) @(negedge clk);
        for (int n = 1; n <= 100; n++) begin
            if (int'(dut.right_count) !== (n % 10) + 1 ||
                int'(leds) !== n / 10 || dut.is_finished !== (n == 100))
                $fatal(1, "Bad count at tick %0d", n);
            repeat (12) @(negedge clk);
        end
        if (!dut.is_finished || leds !== 10) $fatal(1, "Finish did not hold");
        button = 1;
        repeat (8) @(negedge clk);
        if (dut.is_finished || leds !== 0 || dut.right_count !== 1)
            $fatal(1, "Reset failed");
        repeat (12) @(negedge clk);
        if (dut.right_count !== 2) $fatal(1, "Held button retriggered");
        $display("PASS: counter");
        $finish;
    end
endmodule
