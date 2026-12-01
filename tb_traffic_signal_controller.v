`timescale 1ns / 1ps

module tb_traffic_signal_controller;
    // Small clock frequency keeps the simulation short.
    localparam integer TEST_CLK_HZ = 1000;

    reg clk = 0;
    reg btnC = 1;
    reg btnU = 0;
    wire [15:0] led;
    wire [6:0] seg;
    wire dp;
    wire [3:0] an;

    traffic_signal_controller #(
        .CLK_FREQ_HZ(TEST_CLK_HZ),
        .DEBOUNCE_MS(1)
    ) dut (
        .clk(clk),
        .btnC(btnC),
        .btnU(btnU),
        .led(led),
        .seg(seg),
        .dp(dp),
        .an(an)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("traffic_signal_controller.vcd");
        $dumpvars(0, tb_traffic_signal_controller);

        repeat (3) @(posedge clk);
        btnC = 0;

        // Initial state should show North/South green.
        repeat (2) @(posedge clk);
        if (led[2] !== 1'b1 || led[5] !== 1'b0)
            $error("Expected NS green at startup.");

        // Request a pedestrian crossing. Button is held long enough
        // for the debounce filter in this accelerated test configuration.
        btnU = 1;
        repeat (8) @(posedge clk);
        btnU = 0;

        // Run through a full traffic cycle and pedestrian service window.
        repeat (45000) @(posedge clk);

        $display("Simulation completed. Inspect waveform for FSM and pedestrian service.");
        $finish;
    end
endmodule
