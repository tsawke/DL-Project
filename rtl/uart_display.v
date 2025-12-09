module uart_display (
    input wire clk,
    input wire rst_n,
    
    // Interface to UART TX
    input wire tx_busy,
    output reg [7:0] tx_data,
    output reg tx_valid,
    
    // Interface to Control Logic
    input wire start_print,
    input wire [3:0] print_type, // 0: String(N/A), 1: Dec, 2: Signed, 3: Newline, 4: Space, 5: Char
    input wire [31:0] print_value,
    output reg print_done
);

    localparam S_IDLE       = 4'd0;
    localparam S_PREP       = 4'd1;
    localparam S_DIV        = 4'd2;
    localparam S_STORE      = 4'd3;
    localparam S_SEND_WAIT  = 4'd4;
    localparam S_TX_START   = 4'd5;
    localparam S_TX_WAIT    = 4'd6;
    localparam S_DONE       = 4'd7;

    localparam TYPE_DEC     = 4'd1;
    localparam TYPE_SIGNED  = 4'd2;
    localparam TYPE_NEWLINE = 4'd3;
    localparam TYPE_SPACE   = 4'd4;
    localparam TYPE_CHAR    = 4'd5;

    reg [3:0] state;
    reg [7:0] buffer [0:15]; // Buffer for output string
    reg [4:0] buf_idx;       // Index for filling buffer
    reg [4:0] send_ptr;      // Index for sending (points to current char to send)
    
    reg [31:0] bin_val;
    reg is_neg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            tx_data <= 0;
            tx_valid <= 0;
            print_done <= 0;
            buf_idx <= 0;
            send_ptr <= 0;
            bin_val <= 0;
            is_neg <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    print_done <= 0;
                    tx_valid <= 0;
                    buf_idx <= 0;
                    if (start_print) begin
                        state <= S_PREP;
                    end
                end

                S_PREP: begin
                    case (print_type)
                        TYPE_NEWLINE: begin
                            buffer[0] <= 8'h0D; // \r
                            buffer[1] <= 8'h0A; // \n
                            buf_idx <= 2;
                            state <= S_SEND_WAIT;
                        end
                        TYPE_SPACE: begin
                            buffer[0] <= 8'h20;
                            buf_idx <= 1;
                            state <= S_SEND_WAIT;
                        end
                        TYPE_CHAR: begin
                            buffer[0] <= print_value[7:0];
                            buf_idx <= 1;
                            state <= S_SEND_WAIT;
                        end
                        TYPE_DEC: begin
                            bin_val <= print_value;
                            is_neg <= 0;
                            state <= S_DIV;
                        end
                        TYPE_SIGNED: begin
                            if (print_value[31]) begin
                                bin_val <= ~print_value + 1;
                                is_neg <= 1;
                            end else begin
                                bin_val <= print_value;
                                is_neg <= 0;
                            end
                            state <= S_DIV;
                        end
                        default: state <= S_DONE;
                    endcase
                end

                S_DIV: begin
                    // Iterative Modulo-10 Division
                    // In a real synthesis, this takes logic. 
                    // Since specific operator usage is allowed, we rely on synthesizer optimization 
                    // or assume sufficient timing slack for one division per clock (risky) 
                    // OR we accept multiple clocks. 
                    // For safety in this environment without complex IP, we do one digit extraction:
                    buffer[buf_idx] <= (bin_val % 10) + 48; // "0" is 48
                    buf_idx <= buf_idx + 1;
                    
                    if (bin_val < 10) begin
                        state <= S_STORE;
                    end else begin
                        bin_val <= bin_val / 10;
                    end
                end

                S_STORE: begin
                    if (is_neg) begin
                        buffer[buf_idx] <= "-";
                        buf_idx <= buf_idx + 1;
                    end
                    state <= S_SEND_WAIT;
                    send_ptr <= buf_idx; // Points to one PAST the last valid char (if we incremented)
                                         // Special handling:
                                         // For numbers, we filled 0..N, but in reverse (LSD first).
                                         // buf_idx starts at 0. After S_DIV, buf_idx is count of chars.
                                         // So valid indices are 0..(buf_idx-1).
                                         // We want to print from (buf_idx-1) down to 0.
                                         // For strings (newline, etc), we filled 0..N linearly.
                end

                S_SEND_WAIT: begin
                    // Decide order based on type
                    if (print_type == TYPE_DEC || print_type == TYPE_SIGNED) begin
                        // Number: Reverse order (buf_idx-1 down to 0)
                        // Using send_ptr as current index to send
                        if (state != S_TX_START) begin // First entry logic
                             send_ptr <= buf_idx - 1; 
                             state <= S_TX_START;
                        end
                    end else begin
                        // String/Char: Forward order (0 to buf_idx-1)
                        if (state != S_TX_START) begin
                             send_ptr <= 0;
                             state <= S_TX_START;
                        end
                    end
                end

                S_TX_START: begin
                    if (!tx_busy) begin
                        if ((print_type == TYPE_DEC || print_type == TYPE_SIGNED)) begin
                            // Printing Number (Descending ptr)
                            tx_data <= buffer[send_ptr];
                            tx_valid <= 1;
                            state <= S_TX_WAIT;
                        end else begin
                            // Printing String (Ascending ptr)
                            tx_data <= buffer[send_ptr];
                            tx_valid <= 1;
                            state <= S_TX_WAIT;
                        end
                    end
                end

                S_TX_WAIT: begin
                    tx_valid <= 0;
                    // Wait for busy to assert or check logic
                    // Actually, simple UART TX might latch immediately. 
                    // We assume `tx_busy` goes high soon or we wait a cycle.
                    state <= S_IDLE; // Placeholder for logic
                    
                    // Update Ptr
                    if ((print_type == TYPE_DEC || print_type == TYPE_SIGNED)) begin
                        if (send_ptr == 0) begin
                            state <= S_DONE;
                        end else begin
                            send_ptr <= send_ptr - 1;
                            state <= S_TX_START;
                        end
                    end else begin
                        if (send_ptr == buf_idx - 1) begin
                             state <= S_DONE;
                        end else begin
                             send_ptr <= send_ptr + 1;
                             state <= S_TX_START;
                        end
                    end
                end

                S_DONE: begin
                    print_done <= 1;
                    if (!start_print) begin
                        state <= S_IDLE;
                    end
                end
            endcase
        end
    end

endmodule
