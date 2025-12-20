// Simple LED Test for Ego1 Board
// This tests basic I/O connectivity
module led_test (
    input  wire       clk,
    input  wire       rst_n,        // P15 - HIGH when pressed
    input  wire       uart_rx_in,
    output wire       uart_tx_out,
    input  wire [7:0] sw,
    input  wire [4:0] btn,          // Active HIGH when pressed
    output wire [7:0] led,
    output wire [7:0] seg_an,
    output wire [7:0] seg_seg
);

    // Simple counter for blinking
    reg [25:0] counter;
    
    always @(posedge clk) begin
        counter <= counter + 1;
    end

    // LED Test:
    // - LED[0] = Blinks every ~0.67 seconds (counter[25])
    // - LED[1] = rst_n state (should be LOW normally, HIGH when reset pressed)
    // - LED[2] = btn[0] state (HIGH when S0 pressed)
    // - LED[3] = btn[1] state (HIGH when S1 pressed)
    // - LED[4] = sw[0] state
    // - LED[5] = sw[1] state
    // - LED[6] = sw[2] state
    // - LED[7] = counter[24] (faster blink)
    
    assign led[0] = counter[25];     // Should blink
    assign led[1] = rst_n;           // Shows reset button state
    assign led[2] = btn[0];          // Shows S0 button
    assign led[3] = btn[1];          // Shows S1 button
    assign led[4] = sw[0];           // Shows SW0
    assign led[5] = sw[1];           // Shows SW1
    assign led[6] = sw[2];           // Shows SW2
    assign led[7] = counter[24];     // Faster blink

    // Seven-segment: Display "8" on all digits to verify
    // Common Cathode: Active HIGH for segments and digit select
    assign seg_an = 8'b00001111;     // Enable first 4 digits
    assign seg_seg = 8'b01111111;    // All segments ON = "8"

    // UART loopback test: Echo received data
    assign uart_tx_out = uart_rx_in;

endmodule
