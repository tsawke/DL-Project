// Seven-Segment Driver for Ego1 (Common Cathode = Active High)
module seg_driver (
    input wire clk,
    input wire rst_n,
    input wire [3:0] op_char_idx, // 0:None, 1:T, 2:A, 3:b, 4:C, 5:J
    input wire [7:0] countdown_val, // 0-99
    output reg [7:0] seg_an,  // Digit select (Active High for Ego1)
    output reg [7:0] seg_seg  // Segments (Active High for Ego1)
);

    // Multiplexing counter
    reg [15:0] refresh_cnt;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            refresh_cnt <= 16'd0;
        else
            refresh_cnt <= refresh_cnt + 1;
    end
    
    wire [1:0] scan_sel = refresh_cnt[15:14]; // ~1ms per digit at 100MHz

    // Segment codes for Common Cathode (Active High)
    // Bit order: DP G F E D C B A (bit7 to bit0)
    function [7:0] get_hex_code;
        input [3:0] val;
        begin
            case (val)
                4'h0: get_hex_code = 8'b00111111; // 0: A B C D E F on
                4'h1: get_hex_code = 8'b00000110; // 1: B C on
                4'h2: get_hex_code = 8'b01011011; // 2: A B D E G on
                4'h3: get_hex_code = 8'b01001111; // 3: A B C D G on
                4'h4: get_hex_code = 8'b01100110; // 4: B C F G on
                4'h5: get_hex_code = 8'b01101101; // 5: A C D F G on
                4'h6: get_hex_code = 8'b01111101; // 6: A C D E F G on
                4'h7: get_hex_code = 8'b00000111; // 7: A B C on
                4'h8: get_hex_code = 8'b01111111; // 8: All on
                4'h9: get_hex_code = 8'b01101111; // 9: A B C D F G on
                default: get_hex_code = 8'b00000000; // Blank
            endcase
        end
    endfunction

    // Character codes for operation display (Common Cathode)
    function [7:0] get_char_code;
        input [3:0] idx;
        begin
            case (idx)
                4'd1: get_char_code = 8'b01111000; // t: D E F G
                4'd2: get_char_code = 8'b01110111; // A: A B C E F G
                4'd3: get_char_code = 8'b01111100; // b: C D E F G
                4'd4: get_char_code = 8'b00111001; // C: A D E F
                4'd5: get_char_code = 8'b00011110; // J: B C D E
                default: get_char_code = 8'b00000000; // Blank
            endcase
        end
    endfunction

    always @(*) begin
        // Defaults: All off (Active High = 0 is off)
        seg_an = 8'h00;
        seg_seg = 8'h00;
        
        case (scan_sel)
            // Display Op Char on leftmost digit (AN3 of first display)
            2'd0: begin
                seg_an = 8'b00001000; // AN3 (BIT4) active
                seg_seg = get_char_code(op_char_idx);
            end
            
            2'd1: begin
                // Blank gap
                seg_an = 8'h00;
                seg_seg = 8'h00;
            end
            
            // Tens of countdown on AN1
            2'd2: begin
                seg_an = 8'b00000010; // AN1 (BIT2) active
                seg_seg = get_hex_code(countdown_val / 10);
            end
            
            // Ones of countdown on AN0
            2'd3: begin
                seg_an = 8'b00000001; // AN0 (BIT1) active
                seg_seg = get_hex_code(countdown_val % 10);
            end
        endcase
    end

endmodule
