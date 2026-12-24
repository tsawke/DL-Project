// ============================================================================
// Simple Demo Module for EGO1 Board
// ============================================================================
// Displays static patterns on LEDs and 7-Segment Display
//
// LEDs:    LED5, LED2, LED1, LED0 are ON (pattern: 8'b00100111)
// 7-Seg:   3 3 _ 2 2 4 8 _
//          Digit positions:  0 1 2 3 4 5 6 7 (left to right)
//          Display values:   3 3 _ 2 2 4 8 _ ('_' = blank)
//
// NOTE: EGO1 has TWO groups of 7-segment displays with SEPARATE segment lines:
//       - seg_seg[7:0]  drives digits 0-3 (left group)
//       - seg_seg2[7:0] drives digits 4-7 (right group)
// ============================================================================
module simple_demo (
    input wire clk,           // System Clock (100MHz)
    input wire rst_n,         // Active-Low Reset
    output wire [7:0] led,    // LED outputs (Active High)
    output reg [7:0] seg_an,  // Digit Anode Select (Active High)
    output reg [7:0] seg_seg, // Segment Pattern for digits 0-3 (Active High)
    output reg [7:0] seg_seg2 // Segment Pattern for digits 4-7 (Active High)
);

    // ========================================================================
    // LED Pattern: LED5, LED2, LED1, LED0 are ON
    // ========================================================================
    assign led = 8'b00100111;  // Bits 5, 2, 1, 0 are HIGH

    // ========================================================================
    // 7-Segment Multiplexing Logic
    // ========================================================================
    // Counter for scan timing.
    // 100MHz clock / 2^15 = 3.05 kHz scan rate.
    // 3.05 kHz / 8 digits = ~381 Hz refresh rate per digit.
    
    reg [17:0] refresh_cnt;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            refresh_cnt <= 18'd0;
        else
            refresh_cnt <= refresh_cnt + 1;
    end
    
    wire [2:0] scan_sel = refresh_cnt[17:15]; // Select active digit (0-7)

    // ========================================================================
    // Hexadecimal Digit to 7-Segment Patterns
    // ========================================================================
    // Maps 4-bit value to segments (Active High for Common Cathode).
    // Mapping: Bit order [DP, G, F, E, D, C, B, A]
    //          A=bit0, B=bit1, ... G=bit6, DP=bit7
    //
    //     AAA
    //    F   B
    //    F   B
    //     GGG
    //    E   C
    //    E   C
    //     DDD  .DP
    //
    function [7:0] get_hex_code;
        input [3:0] val;
        begin
            case (val)
                4'h0: get_hex_code = 8'b00111111; // 0 (Segments A,B,C,D,E,F)
                4'h1: get_hex_code = 8'b00000110; // 1 (Segments B,C)
                4'h2: get_hex_code = 8'b01011011; // 2 (Segments A,B,D,E,G)
                4'h3: get_hex_code = 8'b01001111; // 3 (Segments A,B,C,D,G)
                4'h4: get_hex_code = 8'b01100110; // 4 (Segments B,C,F,G)
                4'h5: get_hex_code = 8'b01101101; // 5 (Segments A,C,D,F,G)
                4'h6: get_hex_code = 8'b01111101; // 6 (Segments A,C,D,E,F,G)
                4'h7: get_hex_code = 8'b00000111; // 7 (Segments A,B,C)
                4'h8: get_hex_code = 8'b01111111; // 8 (All except DP)
                4'h9: get_hex_code = 8'b01101111; // 9 (A,B,C,D,F,G)
                default: get_hex_code = 8'b00000000; // Blank
            endcase
        end
    endfunction

    // ========================================================================
    // Display Pattern: 3 3 _ 2 2 4 8 _
    // ========================================================================
    // Digit 0 (leftmost) : 3  -> seg_seg
    // Digit 1            : 3  -> seg_seg
    // Digit 2            : _  -> seg_seg (blank)
    // Digit 3            : 2  -> seg_seg
    // Digit 4            : 2  -> seg_seg2
    // Digit 5            : 4  -> seg_seg2
    // Digit 6            : 8  -> seg_seg2
    // Digit 7 (rightmost): _  -> seg_seg2 (blank)

    always @(*) begin
        // Defaults: All off
        seg_an = 8'h00;
        seg_seg = 8'h00;
        seg_seg2 = 8'h00;

        case (scan_sel)
            // Digit 0 (leftmost) - Display '3' - uses seg_seg
            3'd0: begin
                seg_an = 8'b00000001;      // bit 0 active
                seg_seg = get_hex_code(4'd3);
                seg_seg2 = 8'h00;
            end
            
            // Digit 1 - Display '3' - uses seg_seg
            3'd1: begin
                seg_an = 8'b00000010;      // bit 1 active
                seg_seg = get_hex_code(4'd3);
                seg_seg2 = 8'h00;
            end
            
            // Digit 2 - Blank - uses seg_seg
            3'd2: begin
                seg_an = 8'b00000000;      // off (blank)
                seg_seg = 8'h00;
                seg_seg2 = 8'h00;
            end
            
            // Digit 3 - Display '2' - uses seg_seg
            3'd3: begin
                seg_an = 8'b00001000;      // bit 3 active
                seg_seg = get_hex_code(4'd2);
                seg_seg2 = 8'h00;
            end
            
            // Digit 4 - Display '2' - uses seg_seg2
            3'd4: begin
                seg_an = 8'b00010000;      // bit 4 active
                seg_seg = 8'h00;
                seg_seg2 = get_hex_code(4'd2);
            end
            
            // Digit 5 - Display '4' - uses seg_seg2
            3'd5: begin
                seg_an = 8'b00100000;      // bit 5 active
                seg_seg = 8'h00;
                seg_seg2 = get_hex_code(4'd4);
            end
            
            // Digit 6 - Display '8' - uses seg_seg2
            3'd6: begin
                seg_an = 8'b01000000;      // bit 6 active
                seg_seg = 8'h00;
                seg_seg2 = get_hex_code(4'd8);
            end
            
            // Digit 7 (rightmost) - Blank - uses seg_seg2
            3'd7: begin
                seg_an = 8'b00000000;      // off (blank)
                seg_seg = 8'h00;
                seg_seg2 = 8'h00;
            end
        endcase
    end

endmodule
