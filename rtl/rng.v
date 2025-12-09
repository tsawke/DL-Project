module rng (
    input wire clk,
    input wire rst_n,
    input wire enable,
    output wire [7:0] random_out
);

    // Linear Feedback Shift Register (LFSR)
    // 8-bit maximal length polynomial: x^8 + x^6 + x^5 + x^4 + 1
    reg [7:0] lfsr_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr_reg <= 8'hA5; // Non-zero seed
        end else if (enable) begin
            lfsr_reg <= {lfsr_reg[6:0], lfsr_reg[7] ^ lfsr_reg[5] ^ lfsr_reg[4] ^ lfsr_reg[3]};
        end
    end
    
    // Output
    // For "random" 0-9 generation, we typically do modulo
    // But strict modulo creates bias if 256 is not multiple of N.
    // For this academic project, modulo is usually accepted.
    assign random_out = lfsr_reg;

endmodule
