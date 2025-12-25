// ============================================================================
// Matrix Memory Module
// ============================================================================
// Shared storage for all matrix data in the system.
// Functionally acts as a Dual-Port BRAM:
// - Port A: Write-only (shared by FSM, RNG, ALU, Conv via arbitration in Top)
// - Port B: Read-only (shared by FSM, ALU, Conv via arbitration in Top)
//
// Capacity: 4096 words x 12 bits (Expanded for 128 slots)
// - Address Space: 12 bits (0-4095)
// - Word Size: 12 bits (Signed integer, range: -2048 to +2047)
// - Map: 128 Slots * 32 words/slot = 4096 words total.
// - Result Buffer: Address 3072-4095 (slot 96+)
// ============================================================================
module matrix_mem (
    input  wire              clk,    // System Clock
    input  wire              we,     // Write Enable
    input  wire [11:0]       w_addr, // Write Address (12-bit for 4096 words)
    input  wire signed [11:0] w_data,// Write Data
    input  wire [11:0]       r_addr, // Read Address (12-bit for 4096 words)
    output reg  signed [11:0] r_data // Read Data
);

    // BRAM inference: 4096 x 12-bit signed memory
    // Uses approximately 6KB of Block RAM (< 3% of Artix-7 capacity)
    reg signed [11:0] mem [0:4095];

    // Synchronous Read/Write Logic
    // Standard inference pattern for Block RAM
    always @(posedge clk) begin
        if (we)
            mem[w_addr] <= w_data;
        // Read is synchronous
        r_data <= mem[r_addr];
    end

endmodule

