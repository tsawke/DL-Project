// ============================================================================
// Random Matrix Generator Module
// ============================================================================
// Fills allocated matrix slots with pseudo-random integers within a bounded range.
// 
// Logic:
// 1. Accepts a starting random 8-bit value from RNG module.
// 2. Scales the value to fits within [val_min, val_max].
// 3. Iterates through rows and columns to write the entire matrix to memory.
// 4. Supports generating up to 2 matrices sequentially (count=1 or 2).
// ============================================================================
module rand_matrix_gen (
    input  wire              clk,           // System Clock
    input  wire              rst_n,         // Active-Low Reset
    input  wire              start,         // Start Trigger
    input  wire [2:0]        rows,          // Matrix Rows
    input  wire [2:0]        cols,          // Matrix Cols
    input  wire [1:0]        count,         // Number of Matrices to Generate (1 or 2)
    input  wire signed [11:0] val_min,      // Lower Bound
    input  wire signed [11:0] val_max,      // Upper Bound
    input  wire [9:0]        slot_addr_0,   // Base Addr for Matrix 1
    input  wire [9:0]        slot_addr_1,   // Base Addr for Matrix 2 (Optional)
    output reg               done,          // Completion Flag
    output reg               rng_enable,    // Enable Signal for LFSR RNG core
    input  wire [7:0]        rng_data,      // Raw 8-bit RNG data input
    output reg               mem_we,        // Memory Write Enable
    output reg  [9:0]        mem_addr,      // Memory Address
    output reg  signed [11:0] mem_wdata     // Memory Data (Scaled Random Value)
);

    localparam S_IDLE = 2'b00;
    localparam S_GEN  = 2'b01;
    localparam S_DONE = 2'b10;

    reg [1:0] state;
    reg [2:0] cnt_matrix;
    reg [2:0] cnt_row;
    reg [2:0] cnt_col;

    // ========================================================================
    // Value Scaling Logic
    // ========================================================================
    // Convert 8-bit raw random number (0-255) to range [min, max].
    // Formula: Value = Min + (Raw % Range)
    
    // 1. Calculate Range Size: Max - Min + 1
    wire signed [12:0] range = (val_max - val_min) + 1;
    wire [7:0] rand_val = rng_data; 
    
    // 2. Modulo Operation: Limit randomness to range size.
    // Note: Division/Modulo is expensive in hardware. 
    // Here we assume the synthesis tool infers a divider or we rely on small range optimization.
    // Safety: Prevent Division by Zero if max < min (though FSM prevents this).
    wire signed [12:0] safe_range = (range > 0) ? range : 13'd10;
    
    // 3. Offset Calculation
    wire signed [12:0] mod_res = {5'd0, rand_val} % safe_range;
    
    // 4. Final Result
    wire signed [11:0] final_val = val_min + mod_res[11:0];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            done        <= 1'b0;
            rng_enable  <= 1'b0;
            mem_we      <= 1'b0;
            mem_addr    <= 10'd0;
            mem_wdata   <= 12'sd0;
            cnt_matrix  <= 3'd0;
            cnt_row     <= 3'd0;
            cnt_col     <= 3'd0;
        end else begin
            case (state)
            case (state)
                S_IDLE: begin
                    done       <= 1'b0;
                    mem_we     <= 1'b0;
                    rng_enable <= 1'b0;
                    if (start) begin
                        // Initialize counters and transition to generation state
                        cnt_matrix <= 3'd0;
                        cnt_row    <= 3'd0;
                        cnt_col    <= 3'd0;
                        rng_enable <= 1'b1; // Turn on RNG
                        state      <= S_GEN;
                    end
                end

                S_GEN: begin
                    // Write current random value to memory
                    mem_we    <= 1'b1;
                    mem_wdata <= final_val;
                    
                    // Determine Write Address
                    // Base Address + (Row * Cols) + Col
                    if (cnt_matrix == 3'd0)
                        mem_addr <= slot_addr_0 + (cnt_row * cols) + cnt_col;
                    else
                        mem_addr <= slot_addr_1 + (cnt_row * cols) + cnt_col;

                    // Increment Counters (Column -> Row -> Matrix)
                    if (cnt_col == cols - 1) begin
                        cnt_col <= 3'd0;
                        if (cnt_row == rows - 1) begin
                            cnt_row <= 3'd0;
                            // Check if we need to generate a second matrix
                            if (cnt_matrix == count - 1) begin
                                // All matrices generated
                                rng_enable <= 1'b0;
                                mem_we     <= 1'b0;
                                state      <= S_DONE;
                            end else begin
                                // Move to next matrix
                                cnt_matrix <= cnt_matrix + 3'd1;
                            end
                        end else begin
                            cnt_row <= cnt_row + 3'd1;
                        end
                    end else begin
                        cnt_col <= cnt_col + 3'd1;
                    end
                end

                S_DONE: begin
                    // Signal Completion
                    mem_we <= 1'b0;
                    done   <= 1'b1;
                    if (!start)
                        state <= S_IDLE; // Wait for handshake (start low)
                end

                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

endmodule
