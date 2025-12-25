// ============================================================================
// Seven-Segment Display Driver (Multiplexed)
// ============================================================================
// Drives the 8-digit 7-segment display on the EGO1 board.
//
// Features:
// - Time-division multiplexing to drive 8 digits using shared segment lines.
// - Supports displaying:
//   - Matrix Dimensions (M, N) on leftmost digits (0, 1).
//   - Operation Status Character on digit 3.
// - Refresh Rate: ~380 Hz per digit (Flicker-free).
//
// Hardware Note:
// - EGO1 Display: Common Cathode.
// - Digit Select (AN): Active High.
// - Segment Lines (CA-CG, DP): Active High.
// ============================================================================
module seg_driver (
    input wire clk,          // System Clock (100MHz)
    input wire rst_n,        // Active-Low Reset
    input wire [3:0] op_char_idx, // Operation Char Index (0:Blank, 1:t, 2:A, 3:b, 4:C, 5:J)
    input wire [3:0] dim_m,       // Row Dimension (0-9) to display on Digit 0
    input wire [3:0] dim_n,       // Col Dimension (0-9) to display on Digit 1
    input wire conv_mode,         // Convolution mode flag (display cycles when high)
    input wire [15:0] conv_cycles, // Convolution cycle count (0-9999 displayed)
    output reg [7:0] seg_an,      // Digit Anode Select (Active High)
    output reg [7:0] seg_seg      // Segment Cathode Pattern (Active High)
);

    // ========================================================================
    // Multiplexing Logic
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
    // Maps 4-bit value to segments (Active High).
    // Mapping: Bit order [DP, G, F, E, D, C, B, A]
    // A=0, B=1, ... G=6, DP=7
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
    // Custom Character Patterns
    // ========================================================================
    // Special symbols for operation status.
    function [7:0] get_char_code;
        input [3:0] idx;
        begin
            case (idx)
                4'd1: get_char_code = 8'b01111000; // 't' - Transpose
                4'd2: get_char_code = 8'b01110111; // 'A' - Add
                4'd3: get_char_code = 8'b01111100; // 'b' - Sub (or Base) - Actually 'b' shape
                4'd4: get_char_code = 8'b00111001; // 'C' - Calc / Conv
                4'd5: get_char_code = 8'b00011110; // 'J' - Matrix Mult (looks like hook)
                default: get_char_code = 8'b00000000; // Blank
            endcase
        end
    endfunction

    always @(*) begin
        // Defaults: All off
        seg_an = 8'h00;
        seg_seg = 8'h00;

        case (scan_sel)
            // seg_an[0] (leftmost) - dim_m (rows)
            3'd0: begin
                seg_an = 8'b00000001;  // bit 0 active
                seg_seg = get_hex_code(dim_m);
            end
            
            // seg_an[1] - dim_n (columns)
            3'd1: begin
                seg_an = 8'b00000010;  // bit 1 active
                seg_seg = get_hex_code(dim_n);
            end
            
            // seg_an[3] (H1) - operation character
            3'd3: begin
                seg_an = 8'b00001000;  // bit 3 active
                seg_seg = get_char_code(op_char_idx);
            end

            // seg_an[2], 4, 5, 6, 7 - conv cycles or blank
            3'd2: begin
                seg_an = 8'h00;
                seg_seg = 8'h00;
            end
            
            // Rightmost 4 digits (4-7): Conv cycles display (thousands, hundreds, tens, ones)
            3'd4: begin
                if (conv_mode) begin
                    seg_an = 8'b00010000; // bit 4 active
                    seg_seg = get_hex_code((conv_cycles / 1000) % 10); // Thousands
                end else begin
                    seg_an = 8'h00;
                    seg_seg = 8'h00;
                end
            end
            3'd5: begin
                if (conv_mode) begin
                    seg_an = 8'b00100000; // bit 5 active
                    seg_seg = get_hex_code((conv_cycles / 100) % 10); // Hundreds
                end else begin
                    seg_an = 8'h00;
                    seg_seg = 8'h00;
                end
            end
            3'd6: begin
                if (conv_mode) begin
                    seg_an = 8'b01000000; // bit 6 active
                    seg_seg = get_hex_code((conv_cycles / 10) % 10); // Tens
                end else begin
                    seg_an = 8'h00;
                    seg_seg = 8'h00;
                end
            end
            3'd7: begin
                if (conv_mode) begin
                    seg_an = 8'b10000000; // bit 7 active (rightmost)
                    seg_seg = get_hex_code(conv_cycles % 10); // Ones
                end else begin
                    seg_an = 8'h00;
                    seg_seg = 8'h00;
                end
            end
        endcase
    end

endmodule
