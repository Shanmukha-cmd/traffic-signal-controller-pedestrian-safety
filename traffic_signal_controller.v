`timescale 1ns / 1ps

module traffic_signal_controller #(
    parameter integer CLK_FREQ_HZ = 100_000_000,
    parameter integer DEBOUNCE_MS = 20
) (
    input  wire        clk,
    input  wire        btnC,       // Active-high system reset
    input  wire        btnU,       // Active-high pedestrian request
    output reg  [15:0] led,
    output wire [6:0]  seg,        // Basys 3 segments: a,b,c,d,e,f,g (active-low)
    output wire        dp,         // Decimal point (active-low)
    output wire [3:0]  an          // Digit enables (active-low)
);

    localparam [3:0]
        S_NS_GREEN  = 4'd0,
        S_NS_YELLOW = 4'd1,
        S_ALL_TO_EW = 4'd2,
        S_EW_GREEN  = 4'd3,
        S_EW_YELLOW = 4'd4,
        S_PED_WALK  = 4'd5,
        S_PED_FLASH = 4'd6,
        S_ALL_TO_NS = 4'd7,
        S_ALL_TO_PED = 4'd8;

    localparam integer T_NS_GREEN  = 10;
    localparam integer T_NS_YELLOW = 3;
    localparam integer T_ALL_RED   = 1;
    localparam integer T_EW_GREEN  = 10;
    localparam integer T_EW_YELLOW = 3;
    localparam integer T_PED_WALK  = 7;
    localparam integer T_PED_FLASH = 3;

    reg [3:0] state;
    reg [7:0] seconds_left;
    reg [31:0] tick_counter;
    wire second_tick;

    // Synchronize and debounce the pedestrian push-button.
    wire pedestrian_press;
    button_debounce #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .DEBOUNCE_MS(DEBOUNCE_MS)
    ) u_ped_button (
        .clk(clk),
        .reset(btnC),
        .button_in(btnU),
        .press_pulse(pedestrian_press)
    );

    // Generate a one-clock pulse once per second.
    assign second_tick = (tick_counter == CLK_FREQ_HZ - 1);

    always @(posedge clk) begin
        if (btnC)
            tick_counter <= 0;
        else if (second_tick)
            tick_counter <= 0;
        else
            tick_counter <= tick_counter + 1'b1;
    end

    // Remember a pedestrian request until it is safely served.
    reg pedestrian_pending;
    always @(posedge clk) begin
        if (btnC)
            pedestrian_pending <= 1'b0;
        else begin
            if (pedestrian_press)
                pedestrian_pending <= 1'b1;
            if ((state == S_PED_WALK) && second_tick && (seconds_left == 1))
                pedestrian_pending <= 1'b0;
        end
    end

    // Main traffic-light finite-state machine.
    always @(posedge clk) begin
        if (btnC) begin
            state        <= S_NS_GREEN;
            seconds_left <= T_NS_GREEN;
        end else if (second_tick) begin
            if (seconds_left > 1) begin
                seconds_left <= seconds_left - 1'b1;
            end else begin
                case (state)
                    S_NS_GREEN: begin
                        state <= S_NS_YELLOW;
                        seconds_left <= T_NS_YELLOW;
                    end
                    S_NS_YELLOW: begin
                        state <= S_ALL_TO_EW;
                        seconds_left <= T_ALL_RED;
                    end
                    S_ALL_TO_EW: begin
                        state <= S_EW_GREEN;
                        seconds_left <= T_EW_GREEN;
                    end
                    S_EW_GREEN: begin
                        state <= S_EW_YELLOW;
                        seconds_left <= T_EW_YELLOW;
                    end
                    S_EW_YELLOW: begin
                        if (pedestrian_pending) begin
                            state <= S_ALL_TO_PED;
                            seconds_left <= T_ALL_RED;
                        end else begin
                            state <= S_ALL_TO_NS;
                            seconds_left <= T_ALL_RED;
                        end
                    end
                    S_ALL_TO_PED: begin
                        state <= S_PED_WALK;
                        seconds_left <= T_PED_WALK;
                    end
                    S_PED_WALK: begin
                        state <= S_PED_FLASH;
                        seconds_left <= T_PED_FLASH;
                    end
                    S_PED_FLASH: begin
                        state <= S_ALL_TO_NS;
                        seconds_left <= T_ALL_RED;
                    end
                    default: begin
                        state <= S_NS_GREEN;
                        seconds_left <= T_NS_GREEN;
                    end
                endcase
            end
        end
    end

    // LED mapping:
    // led[2:0] = North/South red, yellow, green
    // led[5:3] = East/West red, yellow, green
    // led[6]   = Pedestrian DON'T WALK
    // led[7]   = Pedestrian WALK
    // led[15:8] reserved
    always @* begin
        led = 16'b0;
        // Default safe condition: all vehicle directions red.
        led[0] = 1'b1;
        led[3] = 1'b1;
        led[6] = 1'b1;

        case (state)
            S_NS_GREEN: begin
                led[0] = 1'b0; led[2] = 1'b1;
                led[6] = 1'b1;
            end
            S_NS_YELLOW: begin
                led[0] = 1'b0; led[1] = 1'b1;
                led[6] = 1'b1;
            end
            S_ALL_TO_EW: begin
                led[0] = 1'b1; led[3] = 1'b1;
            end
            S_EW_GREEN: begin
                led[3] = 1'b0; led[5] = 1'b1;
                led[6] = 1'b1;
            end
            S_EW_YELLOW: begin
                led[3] = 1'b0; led[4] = 1'b1;
                led[6] = 1'b1;
            end
            S_PED_WALK: begin
                led[0] = 1'b1; led[3] = 1'b1;
                led[7] = 1'b1;
                led[6] = 1'b0;
            end
            S_PED_FLASH: begin
                led[0] = 1'b1; led[3] = 1'b1;
                led[7] = seconds_left[0]; // Flash WALK indication.
                led[6] = 1'b0;
            end
            S_ALL_TO_NS: begin
                led[0] = 1'b1; led[3] = 1'b1;
            end
            default: begin
                led[0] = 1'b1; led[3] = 1'b1;
                led[6] = 1'b1;
            end
        endcase
    end

    seven_segment_countdown #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ)
    ) u_display (
        .clk(clk),
        .reset(btnC),
        .value(seconds_left),
        .seg(seg),
        .dp(dp),
        .an(an)
    );

endmodule
