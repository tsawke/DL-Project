// ============================================================================
// UART Display Formatter
// ============================================================================
// Converts binary values and status codes into ASCII strings for UART transmission.
// Acts as a "Printer Driver" for the system.
//
// Capabilities:
// - Decimal and Signed Integer conversion (32-bit).
// - String Headers (e.g., "M#0:").
// - formatted Statistics (e.g., "TOTAL: 5").
// - Formatting control (Newlines, Spaces/Tabs).
//
// Internal Logic:
// - Uses Double Dabble algorithm for Binary-to-BCD conversion.
// - Buffers output characters to ensure continuous transmission.
// ============================================================================
module uart_display (
    input wire clk,             // System Clock
    input wire rst_n,           // Active-Low Reset
    
    // Interface to UART TX Module
    input wire tx_busy,         // UART TX Busy Flag
    output reg [7:0] tx_data,   // Byte to Transmit
    output reg tx_valid,        // Transmission Trigger
    
    // Control Interface (From FSM)
    input wire start_print,         // Start Trigger
    input wire [3:0] print_type,    // Command Code (See localparams)
    input wire [31:0] print_value,  // Data Payload (Value or Index)
    output reg print_done           // Completion Flag
);

    // ========================================================================
    // State Definitions
    // ========================================================================
    localparam S_IDLE       = 4'd0; // Wait for trigger
    localparam S_PREP       = 4'd1; // Setup buffer based on type
    localparam S_DABBLE     = 4'd2; // Perform Bin-to-BCD conversion
    localparam S_CONVERT    = 4'd3; // Convert BCD to ASCII Digits
    localparam S_ALIGN      = 4'd4; // Handle padding/alignment
    localparam S_PRINT_REQ  = 4'd5; // Request UART TX
    localparam S_PRINT_WAIT = 4'd6; // Wait for UART TX alignment
    localparam S_DONE       = 4'd7; // Signal completion

    // ========================================================================
    // Command Codes (print_type)
    // ========================================================================
    localparam TYPE_DEC     = 4'd1;  // Print Decimal Integer
    localparam TYPE_SIGNED  = 4'd2;  // Print Signed Integer
    localparam TYPE_NEWLINE = 4'd3;  // Print "\r\n"
    localparam TYPE_SPACE   = 4'd4;  // Print Tab/Space
    localparam TYPE_CHAR    = 4'd5;  // Print single ASCII char (LSB of val)
    localparam TYPE_HEADER  = 4'd6;  // Print "M#X:\r\n" (X = val)
    localparam TYPE_STATS   = 4'd7;  // Print "TOTAL: X\r\n"
    localparam TYPE_OP_A    = 4'd8;  // Print "A=M#X\r\n"
    localparam TYPE_OP_B    = 4'd9;  // Print "B=M#Y\r\n"
    localparam TYPE_SIZE    = 4'd10; // Print "MxNxX " (Dimensions)
    localparam TYPE_SCALAR  = 4'd11; // Print "S=X\r\n" (Scalar value)
    localparam TYPE_CYCLES  = 4'd12; // Print "CYCLES:XXXX\r\n" (Conv cycles)
    
    localparam ALIGN_WIDTH  = 6;     // Alignment width (unused in current Tab mode)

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
                    // Prepare Output Buffer based on requested print type
                    case (print_type)
                        TYPE_NEWLINE: begin
                            // Standard CRLF
                            buffer[0] <= 8'h0D; // \r
                            buffer[1] <= 8'h0A; // \n
                            buf_len <= 2;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_SPACE: begin
                            // Tab separator for column alignment
                            buffer[0] <= 8'h09; // \t (Tab)
                            buf_len <= 1;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_CHAR: begin
                            // Single Character
                            buffer[0] <= print_value[7:0];
                            buf_len <= 1;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_HEADER: begin
                            // Matrix Header: "M#XX:\r\n"
                            // XX is index (1-99).
                            buffer[0] <= 8'h4D;  // 'M'
                            buffer[1] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                // 2-Digit Index
                                buffer[2] <= (print_value[7:0] / 10) + 8'h30;
                                buffer[3] <= (print_value[7:0] % 10) + 8'h30;
                                buffer[4] <= 8'h3A;  // ':'
                                buffer[5] <= 8'h0D;  // \r
                                buffer[6] <= 8'h0A;  // \n
                                buf_len <= 7;
                            end else begin
                                // 1-Digit Index
                                buffer[2] <= print_value[3:0] + 8'h30;
                                buffer[3] <= 8'h3A;  // ':'
                                buffer[4] <= 8'h0D;  // \r
                                buffer[5] <= 8'h0A;  // \n
                                buf_len <= 6;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_STATS: begin
                            // Statistics Line: "TOTAL: XX\r\n"
                            // XX is count (0-16).
                            buffer[0] <= 8'h54;  // 'T'
                            buffer[1] <= 8'h4F;  // 'O'
                            buffer[2] <= 8'h54;  // 'T'
                            buffer[3] <= 8'h41;  // 'A'
                            buffer[4] <= 8'h4C;  // 'L'
                            buffer[5] <= 8'h3A;  // ':'
                            buffer[6] <= 8'h20;  // ' '
                            
                            if (print_value[4:0] >= 5'd10) begin
                                buffer[7] <= 8'h31;  // '1' (only 10-16 supported)
                                buffer[8] <= (print_value[4:0] - 5'd10) + 8'h30;
                                buffer[9] <= 8'h0D;
                                buffer[10] <= 8'h0A;
                                buf_len <= 11;
                            end else begin
                                buffer[7] <= print_value[4:0] + 8'h30;
                                buffer[8] <= 8'h0D;
                                buffer[9] <= 8'h0A;
                                buf_len <= 10;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_OP_A: begin
                            // Operand A Feedback: "A=M#XX\r\n"
                            buffer[0] <= 8'h41;  // 'A'
                            buffer[1] <= 8'h3D;  // '='
                            buffer[2] <= 8'h4D;  // 'M'
                            buffer[3] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                buffer[4] <= (print_value[7:0] / 10) + 8'h30;
                                buffer[5] <= (print_value[7:0] % 10) + 8'h30;
                                buffer[6] <= 8'h0D;
                                buffer[7] <= 8'h0A;
                                buf_len <= 8;
                            end else begin
                                buffer[4] <= print_value[3:0] + 8'h30;
                                buffer[5] <= 8'h0D;
                                buffer[6] <= 8'h0A;
                                buf_len <= 7;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_OP_B: begin
                            // Operand B Feedback: "B=M#XX\r\n"
                            buffer[0] <= 8'h42;  // 'B'
                            buffer[1] <= 8'h3D;  // '='
                            buffer[2] <= 8'h4D;  // 'M'
                            buffer[3] <= 8'h23;  // '#'
                            if (print_value[7:0] >= 8'd10) begin
                                buffer[4] <= (print_value[7:0] / 10) + 8'h30;
                                buffer[5] <= (print_value[7:0] % 10) + 8'h30;
                                buffer[6] <= 8'h0D;
                                buffer[7] <= 8'h0A;
                                buf_len <= 8;
                            end else begin
                                buffer[4] <= print_value[3:0] + 8'h30;
                                buffer[5] <= 8'h0D;
                                buffer[6] <= 8'h0A;
                                buf_len <= 7;
                            end
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_SIZE: begin
                            // Dimensions Format: "MxNxX "
                            // M, N are dimensions. X is count (1/2). Spaced for readability.
                            buffer[0] <= print_value[11:8] + 8'h30;  // M digit
                            buffer[1] <= 8'h78;  // 'x'
                            buffer[2] <= print_value[7:4] + 8'h30;   // N digit
                            buffer[3] <= 8'h78;  // 'x'
                            buffer[4] <= print_value[3:0] + 8'h30;   // Count digit
                            buffer[5] <= 8'h20;  // Space
                            buf_len <= 6;
                            state <= S_PRINT_REQ;
                            print_idx <= 0;
                        end
                        TYPE_SCALAR: begin
                            // Scalar Value Format: "S=X\r\n" (Signed integer)
                            // Use signed decimal printing for the value
                            buffer[0] <= 8'h53;  // 'S'
                            buffer[1] <= 8'h3D;  // '='
                            buf_len <= 2;
                            // Prepare for signed decimal conversion
                            if (print_value[31]) begin
                                bin_scratch <= ~print_value + 1;
                                is_neg <= 1;
                            end else begin
                                bin_scratch <= print_value;
                                is_neg <= 0;
                            end
                            state <= S_DABBLE;
                        end
                        TYPE_DEC: begin
                            // Prepare for Decimal Conversion
                            bin_scratch <= print_value;
                            is_neg <= 0;
                            state <= S_DABBLE;
                        end
                        TYPE_SIGNED: begin
                            // Prepare for Signed Decimal Conversion
                            if (print_value[31]) begin
                                bin_scratch <= ~print_value + 1; // 2's complement abs()
                                is_neg <= 1;
                            end else begin
                                bin_scratch <= print_value;
                                is_neg <= 0;
                            end
                            state <= S_DABBLE;
                        end
                        TYPE_CYCLES: begin
                            // Cycles Format: "CYCLES:XXXX\r\n"
                            // Setup prefix buffer then convert value
                            buffer[0] <= 8'h43;  // 'C'
                            buffer[1] <= 8'h59;  // 'Y'
                            buffer[2] <= 8'h43;  // 'C'
                            buffer[3] <= 8'h4C;  // 'L'
                            buffer[4] <= 8'h45;  // 'E'
                            buffer[5] <= 8'h53;  // 'S'
                            buffer[6] <= 8'h3A;  // ':'
                            buf_len <= 7;
                            bin_scratch <= print_value;
                            is_neg <= 0;
                            state <= S_DABBLE;
                        end
                        default: state <= S_DONE;
                    endcase
                end

                S_DABBLE: begin
                    // Binary to BCD Conversion (Double Dabble Algorithm)
                    // Iterates 32 times for a 32-bit integer.
                    if (iter == 32) begin
                        // Conversion Complete
                        state <= S_CONVERT;
                        iter <= 9; // Reset iter to use as BCD digit index (9 down to 0)
                        leading_zeros <= 1; // Flag to suppress leading zeros
                        
                        // Handle Negative Sign
                        if (is_neg) begin
                            buffer[0] <= "-";
                            buf_len <= 1;
                        end else begin
                            buf_len <= 0;
                        end
                    end else begin
                        // Shift-Add-3 Algorithm Step
                        // 1. Loop through all 10 BCD columns (4-bit nibbles).
                        //    If a nibble >= 5, add 3 to it.
                        //    (Implemented with blocking assignment for immediate effect in loop)
                        for (i=0; i<10; i=i+1) begin
                            if (bcd_scratch[i*4 +: 4] >= 5)
                                bcd_scratch[i*4 +: 4] = bcd_scratch[i*4 +: 4] + 3;
                        end
                        
                        // 2. Shift entire BCD+Binary registers left by 1.
                        //    MSB of Binary moves into LSB of BCD.
                        bcd_scratch = {bcd_scratch[38:0], bin_scratch[31]};
                        bin_scratch = {bin_scratch[30:0], 1'b0};
                        
                        iter <= iter + 1;
                    end
                end

                S_CONVERT: begin
                    // BCD to ASCII Conversion
                    // Extract digits from BCD scratch pad (iter = 9 down to 0).
                    
                    // Note: 'iter' acts as the nibble selector.
                    nibble = bcd_scratch[iter*4 +: 4];
                    
                    if (iter == 0) begin
                        // Processing Least Significant Digit (LSD).
                        // Always print the LSD (even if 0) to ensure "0" is printed for value 0.
                        buffer[buf_len] <= nibble + 48; // +48 converts 0..9 to '0'..'9'
                        buf_len <= buf_len + 1;
                        state <= S_ALIGN;
                    end else begin
                        // Processing Higher Order Digits.
                        // Suppress leading zeros unless a non-zero has been found.
                        if (nibble != 0 || !leading_zeros) begin
                            leading_zeros <= 0; // Clear flag once non-zero encountered
                            buffer[buf_len] <= nibble + 48;
                            buf_len <= buf_len + 1;
                        end
                        iter <= iter - 1; // Move to next lower digit
                    end
                end

                S_ALIGN: begin
                    // Post-Value Formatting
                    // Add a Tab character to separate columns.
                    // (Previous logic used fixed-width space padding, now using Tab).
                    buffer[buf_len] <= 8'h09;  // Tab separator
                    buf_len <= buf_len + 1;
                    state <= S_PRINT_REQ;
                    print_idx <= 0;
                end

                S_PRINT_REQ: begin
                    // UART Transmission Loop
                    // Feeds bytes from buffer to UART TX module.
                    if (print_idx < buf_len) begin
                        if (!tx_busy) begin // Wait for UART to be ready
                            tx_data <= buffer[print_idx];
                            tx_valid <= 1; // Pulse valid
                            state <= S_PRINT_WAIT;
                        end
                    end else begin
                        // Buffer transmitted successfully
                        state <= S_DONE;
                    end
                end

                S_PRINT_WAIT: begin
                    // Handshake Wait
                    tx_valid <= 0;
                    // Logic: Move to next byte regardless, assuming UART catches it 
                    // or relies on tx_busy check in S_PRINT_REQ.
                    print_idx <= print_idx + 1;
                    state <= S_PRINT_REQ;
                end

                S_DONE: begin
                    print_done <= 1;
                    state <= S_IDLE; // Immediately return to IDLE to avoid handshake timing issues
                end
            endcase
            
            // Blocking optimization fix:
            // In S_DABBLE, I used blocking assignments (=) for immediate update.
            // This is allowed in always blocks but discouraged mixed with <=.
            // However, for algorithmic steps it works.
        end
    end

endmodule
