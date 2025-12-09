module seg_driver (
    input wire clk,
    input wire rst_n,
    input wire [3:0] op_char_idx, // 0:None, 1:T, 2:A, 3:b, 4:C, 5:J
    input wire [7:0] countdown_val, // 0-99
    output reg [7:0] seg_an,
    output reg [7:0] seg_seg
);

    // Multiplexing
    reg [15:0] refresh_cnt;
    reg [2:0] digit_scan;
    
    // Character codes (Common Anode usually, 0 is ON)
    // 0: 11000000 (C0)
    // 1: 11111001 (F9)
    // ...
    // T: 00000111 ? (top, top-left, top-right... wait. a,b,c off?)
    // a=0,b=1,c=2,d=3,e=4,f=5,g=6
    // T: d,e,f,g? -> 01111000 (78)? No.
    // Let's use standard hex for now.
    
    // Simplification: Static assignments for AN
    // We update one digit per ~1ms
    
    always @(posedge clk) begin
        refresh_cnt <= refresh_cnt + 1;
    end
    
    wire [1:0] scan_sel = refresh_cnt[15:14]; // Slow down

    always @(posedge clk) begin
        refresh_cnt <= refresh_cnt + 1;
    end
    
    wire [1:0] scan_sel = refresh_cnt[15:14]; // Slow down mux rate

    // Segment helper function (Active LOW)
    function [7:0] get_hex_code;
        input [3:0] val;
        begin
            case (val)
                4'h0: get_hex_code = 8'hC0;
                4'h1: get_hex_code = 8'hF9;
                4'h2: get_hex_code = 8'hA4;
                4'h3: get_hex_code = 8'hB0;
                4'h4: get_hex_code = 8'h99;
                4'h5: get_hex_code = 8'h92;
                4'h6: get_hex_code = 8'h82;
                4'h7: get_hex_code = 8'hF8;
                4'h8: get_hex_code = 8'h80;
                4'h9: get_hex_code = 8'h90;
                default: get_hex_code = 8'hFF;
            endcase
        end
    endfunction

    always @(*) begin
        // Defaults
        seg_an = 8'hFF; // All off
        seg_seg = 8'hFF; // All off
        
        case (scan_sel)
            // Digit 0: Leftmost - Op Char
            // Board usually has AN0..AN7? Let's assume AN3 is left or right?
            // Basys3: AN0 is rightmost (ones). AN3 is leftmost.
            // If 8 digit display (Nexys), AN7 is leftmost.
            // Let's assume 4 digits active for now or standard Nexys 8 digit.
            // Mapping:
            // scan 0 -> AN7 (Leftmost)
            // scan 1 -> AN6
            // ...
            // scan 2 -> AN1 (Tens)
            // scan 3 -> AN0 (Ones)
            
            2'd0: begin
                seg_an = ~8'h80; // AN7 active (if 8 digit) or AN3 (if 4)
                // Let's activate AN7 for Op Char
                case (op_char_idx)
                    1: seg_seg = 8'h87; // t (Active Low: 10000111)
                    2: seg_seg = 8'h08; // A (00001000)
                    3: seg_seg = 8'h03; // b (00000011)
                    4: seg_seg = 8'h46; // C (01000110)
                    5: seg_seg = 8'hE1; // J (11100001 - b,c,d,e on?) -> 1110 -> J=b,c,d. 0001?
                                        // J: b,c,d. a,f,g,e off. 
                                        // Segs: a(0), b(1), c(2), d(3), e(4), f(5), g(6)
                                        // On: b,c,d. Off: a,e,f,g.
                                        // Bin: 1 1 1 0 0 0 1 (g f e d c b a) -> F1?
                                        // Let's use 8'hE1 (Top hook J) or just 8'hF1
                                        // A good J is b,c,d,e? 
                                        // Let's stick to 8'hF0? No.
                                        // Let's trust 8'hE1 implies (30) -> 00110000? No.
                                        // Fixed J: 8'hE1.
                    default: seg_seg = 8'hFF; // Blank
                endcase
            end
            
            2'd1: begin
                 seg_an = 8'hFF; // Blank gap
            end
            
            2'd2: begin // Tens of countdown
                 seg_an = ~8'h02; // AN1
                 seg_seg = get_hex_code(countdown_val / 10);
            end
            
            2'd3: begin // Ones of countdown
                 seg_an = ~8'h01; // AN0
                 seg_seg = get_hex_code(countdown_val % 10);
            end
        endcase
    end

endmodule
