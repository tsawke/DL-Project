module uart_rx #(
    parameter CLKS_PER_BIT = 868 // Example: 100MHz clock, 115200 baud -> 100000000/115200 = ~868
)(
    input wire clk,
    input wire rst_n,
    input wire rx,
    output reg [7:0] rx_data,
    output reg rx_valid
);

    localparam S_IDLE       = 3'b000;
    localparam S_RX_START   = 3'b001;
    localparam S_RX_DATA    = 3'b010;
    localparam S_RX_STOP    = 3'b011;
    localparam S_CLEANUP    = 3'b100;

    reg [2:0] state;
    reg [15:0] clk_count;
    reg [2:0] bit_index;
    reg [7:0] rx_data_r;
    reg rx_sync_1, rx_sync_2; // Double buffering for metastability

    // Double buffer the RX line to avoid metastability
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync_1 <= 1'b1;
            rx_sync_2 <= 1'b1;
        end else begin
            rx_sync_1 <= rx;
            rx_sync_2 <= rx_sync_1;
        end
    end
    
    wire rx_in = rx_sync_2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            clk_count <= 0;
            bit_index <= 0;
            rx_data <= 0;
            rx_valid <= 0;
            rx_data_r <= 0; // Temporary storage
        end else begin
            rx_valid <= 0; // Default low
            
            case (state)
                S_IDLE: begin
                    clk_count <= 0;
                    bit_index <= 0;
                    if (rx_in == 1'b0) begin // Start bit detected
                        state <= S_RX_START;
                    end
                end

                S_RX_START: begin
                    // Wait for the middle of the start bit
                    if (clk_count == (CLKS_PER_BIT - 1) / 2) begin
                        if (rx_in == 1'b0) begin
                            clk_count <= 0;
                            state <= S_RX_DATA;
                        end else begin
                            state <= S_IDLE; // False start
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_RX_DATA: begin
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        rx_data_r[bit_index] <= rx_in;
                        
                        if (bit_index < 7) begin
                            bit_index <= bit_index + 1;
                        end else begin
                            bit_index <= 0;
                            state <= S_RX_STOP;
                        end
                    end
                end

                S_RX_STOP: begin
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        rx_valid <= 1'b1;
                        rx_data <= rx_data_r;
                        clk_count <= 0;
                        state <= S_CLEANUP;
                    end
                end

                S_CLEANUP: begin
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
