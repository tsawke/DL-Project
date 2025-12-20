// Seven-Segment Driver for Ego1 (Common Cathode = Active High)
// Ego1 has 8 digits: seg_an[0] is LEFTMOST, seg_an[7] is RIGHTMOST
// Display layout: [seg_an[0]] [seg_an[1]] ... [seg_an[7]]
// We use: dim_m on seg_an[0], dim_n on seg_an[1], op_char on seg_an[7]
module seg_driver (
    input wire clk,
    input wire rst_n,
    input wire [3:0] op_char_idx, // 0:None, 1:T, 2:A, 3:b, 4:C, 5:J
    input wire [2:0] dim_m,       // Matrix rows (0-7)
    input wire [2:0] dim_n,       // Matrix columns (0-7)
    output reg [7:0] seg_an,      // Digit select (Active High for Ego1)
    output reg [7:0] seg_seg      // Segments (Active High for Ego1)
);

    // Multiplexing counter - use 3 bits for 8 digits
    reg [17:0] refresh_cnt;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            refresh_cnt <= 18'd0;
        else
            refresh_cnt <= refresh_cnt + 1;
    end
    
    wire [2:0] scan_sel = refresh_cnt[17:15]; // 8 states for 8 digits

    // Segment codes for Common Cathode (Active High)
    // Bit order: DP G F E D C B A (bit7 to bit0)
    function [7:0] get_hex_code;
        input [3:0] val;
        begin
            case (val)
                4'h0: get_hex_code = 8'b00111111; // 0
                4'h1: get_hex_code = 8'b00000110; // 1
                4'h2: get_hex_code = 8'b01011011; // 2
                4'h3: get_hex_code = 8'b01001111; // 3
                4'h4: get_hex_code = 8'b01100110; // 4
                4'h5: get_hex_code = 8'b01101101; // 5
                4'h6: get_hex_code = 8'b01111101; // 6
                4'h7: get_hex_code = 8'b00000111; // 7
                4'h8: get_hex_code = 8'b01111111; // 8
                4'h9: get_hex_code = 8'b01101111; // 9
                default: get_hex_code = 8'b00000000; // Blank
            endcase
        end
    endfunction

    // Character codes for operation display (Common Cathode)
    function [7:0] get_char_code;
        input [3:0] idx;
        begin
            case (idx)
                4'd1: get_char_code = 8'b01111000; // t
                4'd2: get_char_code = 8'b01110111; // A
                4'd3: get_char_code = 8'b01111100; // b
                4'd4: get_char_code = 8'b00111001; // C
                4'd5: get_char_code = 8'b00011110; // J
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
                seg_seg = get_hex_code({1'b0, dim_m});
            end
            
            // seg_an[1] - dim_n (columns)
            3'd1: begin
                seg_an = 8'b00000010;  // bit 1 active
                seg_seg = get_hex_code({1'b0, dim_n});
            end
            
            // seg_an[2] to seg_an[6] - blank
            3'd2, 3'd3, 3'd4, 3'd5, 3'd6: begin
                seg_an = 8'h00;
                seg_seg = 8'h00;
            end
            
            // seg_an[7] (rightmost) - operation character
            3'd7: begin
                seg_an = 8'b10000000;  // bit 7 active
                seg_seg = get_char_code(op_char_idx);
            end
        endcase
    end

endmodule
