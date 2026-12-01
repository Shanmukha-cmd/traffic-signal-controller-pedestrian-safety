`timescale 1ns / 1ps

module seven_segment_countdown #(
    parameter integer CLK_FREQ_HZ = 100_000_000
) (
    input  wire       clk,
    input  wire       reset,
    input  wire [7:0] value,
    output reg  [6:0] seg,
    output wire       dp,
    output reg  [3:0] an
);
    localparam integer REFRESH_COUNT = (CLK_FREQ_HZ / 1000 <= 1) ? 1 : CLK_FREQ_HZ / 1000;
    localparam integer REFRESH_WIDTH = (REFRESH_COUNT <= 1) ? 1 : $clog2(REFRESH_COUNT);

    reg [REFRESH_WIDTH-1:0] refresh_counter;
    reg [1:0] digit_select;
    reg [3:0] digit_value;
    wire [3:0] tens = value / 10;
    wire [3:0] ones = value % 10;

    assign dp = 1'b1; // Decimal point off.

    always @(posedge clk) begin
        if (reset) begin
            refresh_counter <= 0;
            digit_select <= 0;
        end else if (refresh_counter == REFRESH_COUNT - 1) begin
            refresh_counter <= 0;
            digit_select <= digit_select + 1'b1;
        end else begin
            refresh_counter <= refresh_counter + 1'b1;
        end
    end

    always @* begin
        an = 4'b1111;
        digit_value = 4'd0;
        case (digit_select)
            2'd0: begin an = 4'b1110; digit_value = ones; end
            2'd1: begin an = 4'b1101; digit_value = tens; end
            2'd2: begin an = 4'b1011; digit_value = 4'd0; end
            default: begin an = 4'b0111; digit_value = 4'd0; end
        endcase

        case (digit_value)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
endmodule
