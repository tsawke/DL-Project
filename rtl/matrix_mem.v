module matrix_mem (
    input wire clk,
    
    // Write Port
    input wire we,                   // Write Enable
    input wire [6:0] w_addr,         // Address logic will depend on architecture. 
                                     // Assumption: Max 5x5 matrix = 25 elements. 
                                     // Max 2 matrices per spec * 5 specs? Or dynamic?
                                     // Simplification: Linear memory.
                                     // 5x5 = 25 words. 2 matrices of each size.
                                     // Let's implement a flat memory space.
                                     // 128 words is enough for small experiments (2 * 5*5 = 50).
                                     // Let's go for 256 depth to be safe.
                                     // Address: Matrix Index (2b) | Row (3b) | Col (3b) -> total 8 bits?
                                     // Or just linear addressing managed by caller.
                                     // Design: Callers manage absolute address.
    input wire [7:0] w_data,         // Elements are small integers (-3..20 or 0..9). 8-bit signed is enough.
    
    // Read Port
    input wire [6:0] r_addr,
    output reg [7:0] r_data
);

    // Xilinx BRAM inference pattern
    reg [7:0] mem [0:127];

    always @(posedge clk) begin
        if (we) begin
            mem[w_addr] <= w_data;
        end
        r_data <= mem[r_addr];
    end

endmodule
