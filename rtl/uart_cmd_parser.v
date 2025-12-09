module uart_cmd_parser (
    input wire clk,
    input wire rst_n,
    
    // UART interface
    input wire [7:0] rx_data,
    input wire rx_valid,
    
    // Parser output interface
    output reg [31:0] parsed_value,
    output reg value_valid,
    output reg is_negative_out,
    output reg cmd_newline // Indicates an enter key or delimiter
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
                S_IDLE: begin
                    if (rx_valid) begin
                        if (rx_data >= "0" && rx_data <= "9") begin
                            current_val <= (rx_data - "0");
                            is_neg <= 0;
                            has_digits <= 1;
                            state <= S_READ_NUM;
                        end else if (rx_data == "-") begin
                            current_val <= 0;
                            is_neg <= 1;
                            has_digits <= 0;
                            state <= S_READ_NUM;
                        end else if (rx_data == 13 || rx_data == 10) begin // CR or LF
                            cmd_newline <= 1;
                        end
                        // Ignore spaces in IDLE
                    end
                end

                S_READ_NUM: begin
                    if (rx_valid) begin
                        if (rx_data >= "0" && rx_data <= "9") begin
                            // Accumulate
                            // Check overflow if needed, but for 32 bit ample space
                            current_val <= (current_val * 10) + (rx_data - "0");
                            has_digits <= 1;
                        end else begin
                            // Delimiter (Space, Newline, or anything else)
                            // Finish number
                            if (has_digits) begin
                                if (is_neg) parsed_value <= ~current_val + 1; // 2's complement
                                else parsed_value <= current_val;
                                
                                is_negative_out <= is_neg;
                                value_valid <= 1;
                            end

                            // Check if this delimiter is a newline
                            if (rx_data == 13 || rx_data == 10) begin
                                cmd_newline <= 1;
                            end
                            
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
