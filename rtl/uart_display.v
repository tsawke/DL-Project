module uart_display (
    input wire clk,
    input wire rst_n,
    
    // Interface to UART TX
    input wire tx_busy,
    output reg [7:0] tx_data,
    output reg tx_valid,
    
    // Interface to Control Logic
    input wire start_print,
    input wire [3:0] print_type, // 0: N/A, 1: Dec, 2: Signed, 3: Newline, 4: Space, 5: Char
    input wire [31:0] print_value,
    output reg print_done
);

    localparam S_IDLE       = 4'd0;
    localparam S_PREP       = 4'd1;
    localparam S_DABBLE     = 4'd2;
    localparam S_CONVERT    = 4'd3;
    localparam S_ALIGN      = 4'd4;
    localparam S_PRINT_REQ  = 4'd5;
    localparam S_PRINT_WAIT = 4'd6;
    localparam S_DONE       = 4'd7;

    localparam TYPE_DEC     = 4'd1;
    localparam TYPE_SIGNED  = 4'd2;
    localparam TYPE_NEWLINE = 4'd3;
    localparam TYPE_SPACE   = 4'd4;
    localparam TYPE_CHAR    = 4'd5;
    localparam TYPE_HEADER  = 4'd6;  // Matrix header "M#X:" where X is print_value[7:0]
    localparam TYPE_STATS   = 4'd7;  // Stats "TOTAL: X\r\n" where X is print_value[4:0]
    localparam TYPE_OP_A    = 4'd8;  // "A=M#X\r\n" where X is print_value[7:0]
    localparam TYPE_OP_B    = 4'd9;  // "B=M#Y\r\n" where Y is print_value[7:0]
    localparam TYPE_SIZE    = 4'd10; // "MxNxX " where M=val[11:8], N=val[7:4], X=val[3:0]
    
    localparam ALIGN_WIDTH  = 6; // Fixed column width for left alignment

    reg [3:0] state;
    
    // Double Dabble Registers
    reg [31:0] bin_scratch;
    reg [39:0] bcd_scratch; // 10 BCD digits
    reg [5:0]  iter;
    reg is_neg;

    // Output Buffer
    reg [7:0] buffer [0:15];
    reg [4:0] buf_len;
    reg [4:0] print_idx;
    
    integer i;
    reg [3:0] nibble;
    reg leading_zeros;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            tx_data <= 0;
            tx_valid <= 0;
            print_done <= 0;
            buf_len <= 0;
            print_idx <= 0;
            bin_scratch <= 0;
            bcd_scratch <= 0;
            iter <= 0;
            is_neg <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    print_done <= 0;
                    tx_valid <= 0;
                    if (start_print) begin
                        state <= S_PREP;
                        buf_len <= 0;
                        bcd_scratch <= 0;
                        iter <= 0;
                    end
                end

                S_PREP: begin
                    case (print_type)
                        TYPE_NEWLINE: begin
                            buffer[0] <= 8'h0D; // \r
                            buffer[1] <= 8'h0A; // \n
                            buf_len <= 2;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_SPACE: begin
                            buffer[0] <= 8'h09; // Tab for alignment
                            buf_len <= 1;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_CHAR: begin
                            buffer[0] <= print_value[7:0];
                            buf_len <= 1;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_HEADER: begin
                            // Print "M#XX:\r\n" where XX is print_value[7:0] (1-99)
                            buffer[0] <= 8'h4D;  // 'M'
                            buffer[1] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                // 2-digit: use division for tens, modulo for ones
                                buffer[2] <= (print_value[7:0] / 10) + 8'h30;  // tens digit
                                buffer[3] <= (print_value[7:0] % 10) + 8'h30;  // ones digit
                                buffer[4] <= 8'h3A;  // ':'
                                buffer[5] <= 8'h0D;  // '\r'
                                buffer[6] <= 8'h0A;  // '\n'
                                buf_len <= 7;
                            end else begin
                                // 1-digit
                                buffer[2] <= print_value[3:0] + 8'h30;  // digit
                                buffer[3] <= 8'h3A;  // ':'
                                buffer[4] <= 8'h0D;  // '\r'
                                buffer[5] <= 8'h0A;  // '\n'
                                buf_len <= 6;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_STATS: begin
                            // Print "TOTAL: XX\r\n" where XX is print_value[4:0] (0-16)
                            buffer[0] <= 8'h54;  // 'T'
                            buffer[1] <= 8'h4F;  // 'O'
                            buffer[2] <= 8'h54;  // 'T'
                            buffer[3] <= 8'h41;  // 'A'
                            buffer[4] <= 8'h4C;  // 'L'
                            buffer[5] <= 8'h3A;  // ':'
                            buffer[6] <= 8'h20;  // ' '
                            // Two-digit number (0-16)
                            if (print_value[4:0] >= 5'd10) begin
                                buffer[7] <= 8'h31;  // '1'
                                buffer[8] <= (print_value[4:0] - 5'd10) + 8'h30;
                            end else begin
                                buffer[7] <= print_value[4:0] + 8'h30;  // Single digit
                                buffer[8] <= 8'h0D;  // '\r'
                            end
                            buffer[9] <= (print_value[4:0] >= 5'd10) ? 8'h0D : 8'h0A;  // '\r' or '\n'
                            buffer[10] <= 8'h0A;  // '\n'
                            buf_len <= (print_value[4:0] >= 5'd10) ? 11 : 10;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_OP_A: begin
                            // Print "A=M#XX\r\n" where XX is print_value[7:0]
                            buffer[0] <= 8'h41;  // 'A'
                            buffer[1] <= 8'h3D;  // '='
                            buffer[2] <= 8'h4D;  // 'M'
                            buffer[3] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                buffer[4] <= (print_value[7:0] / 10) + 8'h30;  // tens
                                buffer[5] <= (print_value[7:0] % 10) + 8'h30;  // ones
                                buffer[6] <= 8'h0D;  // '\r'
                                buffer[7] <= 8'h0A;  // '\n'
                                buf_len <= 8;
                            end else begin
                                buffer[4] <= print_value[3:0] + 8'h30;  // digit
                                buffer[5] <= 8'h0D;  // '\r'
                                buffer[6] <= 8'h0A;  // '\n'
                                buf_len <= 7;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_OP_B: begin
                            // Print "B=M#XX\r\n" where XX is print_value[7:0]
                            buffer[0] <= 8'h42;  // 'B'
                            buffer[1] <= 8'h3D;  // '='
                            buffer[2] <= 8'h4D;  // 'M'
                            buffer[3] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                buffer[4] <= (print_value[7:0] / 10) + 8'h30;  // tens
                                buffer[5] <= (print_value[7:0] % 10) + 8'h30;  // ones
                                buffer[6] <= 8'h0D;  // '\r'
                                buffer[7] <= 8'h0A;  // '\n'
                                buf_len <= 8;
                            end else begin
                                buffer[4] <= print_value[3:0] + 8'h30;  // digit
                                buffer[5] <= 8'h0D;  // '\r'
                                buffer[6] <= 8'h0A;  // '\n'
                                buf_len <= 7;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_SIZE: begin
                            // Print "MxNxX " where M,N are dims, X is count
                            buffer[0] <= print_value[11:8] + 8'h30;  // M digit
                            buffer[1] <= 8'h78;  // 'x'
                            buffer[2] <= print_value[7:4] + 8'h30;   // N digit
                            buffer[3] <= 8'h78;  // 'x'
                            buffer[4] <= print_value[3:0] + 8'h30;   // count digit
                            buffer[5] <= 8'h20;  // ' ' space separator
                            buf_len <= 6;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_DEC: begin
                            bin_scratch <= print_value;
                            is_neg <= 0;
                            state <= S_DABBLE;
                        end
                        TYPE_SIGNED: begin
                            if (print_value[31]) begin
                                bin_scratch <= ~print_value + 1;
                                is_neg <= 1;
                            end else begin
                                bin_scratch <= print_value;
                                is_neg <= 0;
                            end
                            state <= S_DABBLE;
                        end
                        default: state <= S_DONE;
                    endcase
                end

                S_DABBLE: begin
                    if (iter == 32) begin
                        state <= S_CONVERT;
                        iter <= 9; // Use iter as digit index (9 down to 0)
                        leading_zeros <= 1;
                        if (is_neg) begin
                            buffer[0] <= "-";
                            buf_len <= 1;
                        end else begin
                            buf_len <= 0;
                        end
                    end else begin
                        // Shift-Add-3
                        // Logic: Loop over BCD nibbles. If >=5, add 3.
                        // Implemented using a temporary variable for clarity in procedural block
                        // But for synthesizable logic inside clocked block:
                        for (i=0; i<10; i=i+1) begin
                            if (bcd_scratch[i*4 +: 4] >= 5)
                                bcd_scratch[i*4 +: 4] = bcd_scratch[i*4 +: 4] + 3;
                        end
                        // Shift
                        bcd_scratch = {bcd_scratch[38:0], bin_scratch[31]};
                        bin_scratch = {bin_scratch[30:0], 1'b0};
                        
                        iter <= iter + 1;
                    end
                end

                S_CONVERT: begin
                    // Extract digits from BCD (iter = 9..0)
                    // We use the 'iter' register as a down-counter
                    
                    // Note: accessing bcd_scratch with variable index might infer mux.
                    // This is acceptable.
                    nibble = bcd_scratch[iter*4 +: 4];
                    
                    if (iter == 0) begin
                        // Last digit: always print if we haven't printed anything (value 0)
                        // OR if it's non-zero.
                        // Actually if value is 0, leading_zeros is true. We MUST print '0'.
                        buffer[buf_len] <= nibble + 48;
                        buf_len <= buf_len + 1;
                        state <= S_ALIGN;
                    end else begin
                        if (nibble != 0 || !leading_zeros) begin
                            leading_zeros <= 0;
                            buffer[buf_len] <= nibble + 48;
                            buf_len <= buf_len + 1;
                        end
                        iter <= iter - 1; // iter is 6 bits, check underflow? No, 9..0
                    end
                end

                S_ALIGN: begin
                    // Left-align: skip padding, add single tab separator
                    // Previously: right-aligned with padding spaces
                    // Now: just add tab and print immediately
                    buffer[buf_len] <= 8'h09;  // Tab separator
                    buf_len <= buf_len + 1;
                    state <= S_PRINT_REQ;
                    print_idx <= 0;
                end

                S_PRINT_REQ: begin
                    if (print_idx < buf_len) begin
                        if (!tx_busy) begin
                            tx_data <= buffer[print_idx];
                            tx_valid <= 1;
                            state <= S_PRINT_WAIT;
                        end
                    end else begin
                        state <= S_DONE;
                    end
                end

                S_PRINT_WAIT: begin
                    tx_valid <= 0;
                    // Wait for busy or allow 1 cycle
                    // Assume tx_busy goes high or TX accepts data.
                    // Simple logic:
                    print_idx <= print_idx + 1;
                    state <= S_PRINT_REQ;
                end

                S_DONE: begin
                    print_done <= 1;
                    if (!start_print) state <= S_IDLE;
                end
            endcase
            
            // Blocking optimization fix:
            // In S_DABBLE, I used blocking assignments (=) for immediate update.
            // This is allowed in always blocks but discouraged mixed with <=.
            // However, for algorithmic steps it works.
        end
    end

endmodule
