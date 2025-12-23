// ============================================================================
// UART Receiver
// ============================================================================
// Receives 8-bit serial data via UART protocol (8N1).
//
// Parameters:
// - CLKS_PER_BIT: Clock cycles per bit period (e.g., 100MHz / 115200 baud = 868).
//
// Logic:
// - Detects Start Bit (High-to-Low transition).
// - Samples data at the middle of each bit period.
// - Serializes bits into a byte.
// ============================================================================
module uart_rx #(
    parameter CLKS_PER_BIT = 868
)(
    input wire clk,             // System Clock
    input wire rst_n,           // Active-Low Reset
    input wire rx,              // Serial Input Line
    output reg [7:0] rx_data,   // Received Byte
    output reg rx_valid         // Data Sync Pulse
);

    localparam S_IDLE       = 3'b000;
    localparam S_RX_START   = 3'b001;
    localparam S_RX_DATA    = 3'b010;
    localparam S_RX_STOP    = 3'b011;
    localparam S_CLEANUP    = 3'b100;

    reg [2:0] state;
    reg [15:0] clk_count;       // Baud Rate Counter
    reg [2:0] bit_index;        // Bit position (0-7)
    reg [7:0] rx_data_r;        // Shift Register
    reg rx_sync_1, rx_sync_2;   // Synchronization Registers

    // ========================================================================
    // Input Synchronization
    // ========================================================================
    // Double buffer the asynchronous RX input to prevent metastability.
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
                    // Check middle of Start Bit
                    if (clk_count == (CLKS_PER_BIT - 1) / 2) begin
                        if (rx_in == 1'b0) begin
                            // Start bit confirmed invalid (still low)
                            clk_count <= 0;
                            state <= S_RX_DATA;
                        end else begin
                            // Glitch detected, return to IDLE
                            state <= S_IDLE;
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_RX_DATA: begin
                    // Receive 8 Bits
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        rx_data_r[bit_index] <= rx_in; // Sample data
                        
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
