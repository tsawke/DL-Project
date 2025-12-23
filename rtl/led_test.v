// ============================================================================
// Simple LED Test Module for EGO1 Board
// ============================================================================
// This module provides a basic hardware sanity check:
// 1. Blinks LED[0] and LED[7] using a counter to verify clock.
// 2. Maps buttons and switches directly to LEDs for I/O verification.
// 3. Enables all 7-segment displays to show '8' to check segment connectivity.
// 4. Implements a UART loopback (echo) to test serial communication.
// ============================================================================
module led_test (
    input  wire       clk,          // System clock
    input  wire       rst_n,        // Reset Input (Board specific polarity, usually P15)
    input  wire       uart_rx_in,   // UART RX Input
    output wire       uart_tx_out,  // UART TX Output (Loopback)
    input  wire [7:0] sw,           // Dip Switches
    input  wire [4:0] btn,          // Push Buttons (Active HIGH)
    output wire [7:0] led,          // LEDs
    output wire [7:0] seg_an,       // 7-Segment Anodes
    output wire [7:0] seg_seg       // 7-Segment Cathodes
);

    // ========================================================================
    // Internal Counter
    // ========================================================================
    // 26-bit counter for generating visible blink rates from high-speed clock.
    reg [25:0] counter;
    
    always @(posedge clk) begin
        counter <= counter + 1;
    end

    // ========================================================================
    // LED Output Mapping
    // ========================================================================
    // Visual feedback for all inputs.
    // LED[0] : Slow Blink (~0.67s at 100MHz) - Verifies Clock
    // LED[1] : Reset Signal State - Verifies Reset Button
    // LED[2] : Button S0 State
    // LED[3] : Button S1 State
    // LED[4] : Switch 0 State
    // LED[5] : Switch 1 State
    // LED[6] : Switch 2 State
    // LED[7] : Fast Blink - Verifies Clock
    
    assign led[0] = counter[25];     // Heartbeat (Slow)
    assign led[1] = rst_n;           // Reset State Monitor
    assign led[2] = btn[0];          // Button 0 Monitor
    assign led[3] = btn[1];          // Button 1 Monitor
    assign led[4] = sw[0];           // Switch 0 Monitor
    assign led[5] = sw[1];           // Switch 1 Monitor
    assign led[6] = sw[2];           // Switch 2 Monitor
    assign led[7] = counter[24];     // Heartbeat (Fast)

    // ========================================================================
    // 7-Segment Display Driver
    // ========================================================================
    // Static test pattern: Display "8" on active digits.
    // Common Cathode configuration assumed (check board specs).
    // Note: seg_an behavior depends on circuit (Active High vs Low).
    assign seg_an = 8'b00001111;     // Enable lower 4 digits (Active Logic varies)
    assign seg_seg = 8'b01111111;    // Segments A-G ON = "8" (Active High assumed)

    // ========================================================================
    // UART Loopback
    // ========================================================================
    // Direct hardware loopback for echo testing.
    assign uart_tx_out = uart_rx_in;

endmodule
