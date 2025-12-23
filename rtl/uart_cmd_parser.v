// ============================================================================
// UART Command Parser (ASCII to Integer)
// ============================================================================
// Parses incoming UART byte stream to extract valid integer values.
//
// Logic:
// - Parses decimal digits ('0'-'9') and accumulates them into a 32-bit integer.
// - Supports negative numbers via leading minus sign ('-').
// - Uses any non-digit character (space, newline, comma, etc.) as a delimiter
//   to mark the end of a value.
// - Detects 'Newline' specifically (CR/LF) to trigger line-based events (e.g., execute).
//
// Outputs:
// - parsed_value: The converted 32-bit signed integer.
// - value_valid: 1-cycle pulse attempting to assert when a full number is parsed.
// ============================================================================
module uart_cmd_parser (
    input wire clk,             // System Clock
    input wire rst_n,           // Active-Low Reset
    
    // UART RX Interface
    input wire [7:0] rx_data,   // Received Byte
    input wire rx_valid,        // Data Valid Pulse
    
    // Parser Output Interface
    output reg [31:0] parsed_value, // Resulting Integer
    output reg value_valid,         // Value Valid Pulse
    output reg is_negative_out,     // Sign Flag for Result
    output reg cmd_newline          // Newline Detected Pulse (Enter Key)
);

    localparam S_IDLE     = 2'b00;
    localparam S_READ_NUM = 2'b01;
    localparam S_OUTPUT   = 2'b10;

    reg [1:0] state;
    reg [31:0] current_val;
    reg is_neg;
    reg has_digits; // To distinguish between "0" and valid 0

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            parsed_value <= 0;
            value_valid <= 0;
            cmd_newline <= 0;
            current_val <= 0;
            is_neg <= 0;
            is_negative_out <= 0;
            has_digits <= 0;
        end else begin
            value_valid <= 0;
            cmd_newline <= 0; // Pulse outputs

            case (state)
            case (state)
                S_IDLE: begin
                    // Wait for first digit or sign
                    if (rx_valid) begin
                        if (rx_data >= "0" && rx_data <= "9") begin
                            // Start of positive number
                            current_val <= (rx_data - "0");
                            is_neg <= 0;
                            has_digits <= 1;
                            state <= S_READ_NUM;
                        end else if (rx_data == "-") begin
                            // Start of negative number
                            current_val <= 0;
                            is_neg <= 1;
                            has_digits <= 0;
                            state <= S_READ_NUM;
                        end else if (rx_data == 13 || rx_data == 10) begin // CR (13) or LF (10)
                            // Direct Newline without number (Empty Enter)
                            cmd_newline <= 1;
                        end
                        // Ignore spaces or other chars in IDLE
                    end
                end

                S_READ_NUM: begin
                    // Accumulate digits until delimiter found
                    if (rx_valid) begin
                        if (rx_data >= "0" && rx_data <= "9") begin
                            // Digit: Accumulate
                            // current_val = current_val * 10 + digit
                            current_val <= (current_val * 10) + (rx_data - "0");
                            has_digits <= 1;
                        end else begin
                            // Delimiter detected (Space, Enter, Letter, etc.)
                            // Finalize number processing
                            if (has_digits) begin
                                if (is_neg) 
                                    parsed_value <= ~current_val + 1; // Apply 2's complement
                                else 
                                    parsed_value <= current_val;
                                
                                is_negative_out <= is_neg;
                                value_valid <= 1; // Pulse valid signal
                            end

                            // Check if the delimiter itself was a Newline
                            if (rx_data == 13 || rx_data == 10) begin
                                cmd_newline <= 1;
                            end
                            
                            // Return to IDLE to wait for next number
                            state <= S_IDLE;
                        end
                    end
                end
                
                default: state <= S_IDLE;
            endcase
        end
    end
    
    // Output assignment optimization to avoid one cycle delay on value_valid
    // actually standard sequential output is fine for this low speed.

endmodule
