`timescale 1ns / 1ps

module button_debounce #(
    parameter integer CLK_FREQ_HZ = 100_000_000,
    parameter integer DEBOUNCE_MS = 20
) (
    input  wire clk,
    input  wire reset,
    input  wire button_in,
    output reg  press_pulse
);
    localparam integer RAW_COUNT_MAX = (CLK_FREQ_HZ / 1000) * DEBOUNCE_MS;
    localparam integer COUNT_MAX = (RAW_COUNT_MAX < 1) ? 1 : RAW_COUNT_MAX;
    localparam integer COUNT_WIDTH = (COUNT_MAX <= 1) ? 1 : $clog2(COUNT_MAX + 1);

    reg sync_ff1, sync_ff2;
    reg stable_state;
    reg [COUNT_WIDTH-1:0] debounce_count;

    always @(posedge clk) begin
        if (reset) begin
            sync_ff1 <= 1'b0;
            sync_ff2 <= 1'b0;
        end else begin
            sync_ff1 <= button_in;
            sync_ff2 <= sync_ff1;
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            stable_state  <= 1'b0;
            debounce_count <= 0;
            press_pulse   <= 1'b0;
        end else begin
            press_pulse <= 1'b0;
            if (sync_ff2 == stable_state) begin
                debounce_count <= 0;
            end else if (debounce_count >= COUNT_MAX - 1) begin
                stable_state <= sync_ff2;
                debounce_count <= 0;
                if (sync_ff2)
                    press_pulse <= 1'b1;
            end else begin
                debounce_count <= debounce_count + 1'b1;
            end
        end
    end
endmodule
