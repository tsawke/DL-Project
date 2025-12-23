// ============================================================================
// UART Transmitter
// ============================================================================
// Transmits 8-bit serial data via UART protocol (8N1).
//
// Parameters:
// - CLKS_PER_BIT: Clock cycles per bit period (e.g., 100MHz / 115200 baud = 868).
//
// Logic:
// - Drives Line High (Idle).
// - Drives Start Bit (Low).
// - Serializes Data Bits (LSB First).
// - Drives Stop Bit (High).
// ============================================================================
module uart_tx #(
    parameter CLKS_PER_BIT = 868
)(
    input wire clk,             // System Clock
    input wire rst_n,           // Active-Low Reset
    input wire [7:0] tx_data,   // Byte to Transmit
    input wire tx_valid,        // Transmission Trigger
    output reg tx,              // Serial Output Line
    output reg tx_busy          // Busy Flag
);

    localparam S_IDLE       = 3'b000;
    localparam S_TX_START   = 3'b001;
    localparam S_TX_DATA    = 3'b010;
    localparam S_TX_STOP    = 3'b011;
    localparam S_CLEANUP    = 3'b100;

    reg [2:0] state;
    reg [15:0] clk_count;
    reg [2:0] bit_index;
    reg [7:0] tx_data_r;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            clk_count <= 0;
            bit_index <= 0;
            tx_data_r <= 0;
            tx <= 1'b1; // Idle high
            tx_busy <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    tx <= 1'b1;
                    clk_count <= 0;
                    bit_index <= 0;
                    if (tx_valid) begin
                        tx_data_r <= tx_data;
                        tx_busy <= 1'b1;
                        state <= S_TX_START;
                    end else begin
                        tx_busy <= 0;
                    end
                end

                S_TX_START: begin
                    // Drive Start Bit (Low)
                    tx <= 1'b0; 
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        state <= S_TX_DATA;
                    end
                end

                S_TX_DATA: begin
                    // Serialize Data Bits (LSB First)
                    tx <= tx_data_r[bit_index];
                    
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        if (bit_index < 7) begin
                            bit_index <= bit_index + 1;
                        end else begin
                            bit_index <= 0;
                            state <= S_TX_STOP;
                        end
                    end
                end

                S_TX_STOP: begin
                    tx <= 1'b1; // Stop bit
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count <= 0;
                        state <= S_CLEANUP;
                    end
                end

                S_CLEANUP: begin
                    tx_busy <= 0;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
