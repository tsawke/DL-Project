// ============================================================================
// Random Number Generator (LFSR)
// ============================================================================
// Generates an 8-bit pseudo-random sequence using a Linear Feedback Shift Register.
//
// Polynomial: x^8 + x^6 + x^5 + x^4 + 1
// - Taps: Bits 7, 5, 4, 3 (indices 0-based: 7,5,4,3 corresp to taps 8,6,5,4)
// - Period: 255 (Maximal length for 8 bits, excluding all-zero state)
//
// Usage: Enables random matrix generation.
// ============================================================================
module rng (
    input wire clk,           // System Clock
    input wire rst_n,         // Active-Low Reset
    input wire enable,        // Enable LFSR Shifting
    output wire [7:0] random_out // 8-bit Pseudo-Random Output
);

    reg [7:0] lfsr_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr_reg <= 8'hA5; // Non-zero seed (All-zeros locks up LFSR)
        end else if (enable) begin
            // Feedback Calculation: XNOR/XOR taps
            // Shift left, insert feedback at LSB
            lfsr_reg <= {lfsr_reg[6:0], lfsr_reg[7] ^ lfsr_reg[5] ^ lfsr_reg[4] ^ lfsr_reg[3]};
        end
    end
    
    // Continuous Output Assignment
    assign random_out = lfsr_reg;

endmodule
