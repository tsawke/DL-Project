// ============================================================================
// Matrix Memory Module
// ============================================================================
// Shared storage for all matrix data in the system.
// Functionally acts as a Dual-Port BRAM:
// - Port A: Write-only (shared by FSM, RNG, ALU, Conv via arbitration in Top)
// - Port B: Read-only (shared by FSM, ALU, Conv via arbitration in Top)
//
// Capacity: 1024 words x 12 bits
// - Address Space: 10 bits (0-1023)
// - Word Size: 12 bits (Signed integer)
// - Map: 16 Slots * 64 words/slot = 1024 words total.
// ============================================================================
module matrix_mem (
    input  wire              clk,    // System Clock
    input  wire              we,     // Write Enable
    input  wire [9:0]        w_addr, // Write Address
    input  wire signed [11:0] w_data,// Write Data
    input  wire [9:0]        r_addr, // Read Address
    output reg  signed [11:0] r_data // Read Data
);

    // BRAM inference: 1024 x 12-bit signed memory
    // Initialized to zero by FPGA configuration (typically)
    reg signed [11:0] mem [0:1023];

    // Synchronous Read/Write Logic
    // Standard inference pattern for Block RAM
    always @(posedge clk) begin
        if (we)
            mem[w_addr] <= w_data;
        // Read is synchronous
        r_data <= mem[r_addr];
    end

endmodule
