// ============================================================================
// Random Matrix Generator Module
// ============================================================================
// Fills allocated matrix slots with pseudo-random integers within a bounded range.
// 
// Timing Optimization (3-Stage Pipeline):
// - S_PREP: Compute and register range from val_min/val_max
// - S_SCALE: Compute scaled value using registered range  
// - S_GEN: Write registered result to memory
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
    input  wire [11:0]       slot_addr_0,   // Base Addr for Matrix 1 (12-bit)
    input  wire [11:0]       slot_addr_1,   // Base Addr for Matrix 2 (12-bit)
    output reg               done,          // Completion Flag
    output reg               rng_enable,    // Enable Signal for LFSR RNG core
    input  wire [7:0]        rng_data,      // Raw 8-bit RNG data input
    output reg               mem_we,        // Memory Write Enable
    output reg  [11:0]       mem_addr,      // Memory Address (12-bit)
    output reg  signed [11:0] mem_wdata     // Memory Data (Scaled Random Value)
);

    // FSM States
    localparam S_IDLE  = 3'b000;
    localparam S_PREP  = 3'b001;  // Stage 1: Pre-compute range
    localparam S_SCALE = 3'b010;  // Stage 2: Compute scaled value
    localparam S_GEN   = 3'b011;  // Stage 3: Write to memory
    localparam S_DONE  = 3'b100;

    reg [2:0] state;
    reg [2:0] cnt_matrix;
    reg [2:0] cnt_row;
    reg [2:0] cnt_col;
    
    // Pipeline registers
    reg [7:0] safe_range_r;         // Registered safe range
    reg signed [11:0] val_min_r;    // Registered val_min
    reg signed [11:0] scaled_result_r;
    reg [9:0] addr_r;

    // ========================================================================
    // Stage 1 Combinational: Range calculation (used in S_PREP)
    // ========================================================================
    wire signed [12:0] range_comb = (val_max - val_min) + 1;
    wire [7:0] safe_range_comb = (range_comb > 0 && range_comb < 256) ? range_comb[7:0] : 8'd10;

    // ========================================================================
    // Stage 2 Combinational: Scaling (uses registered range)
    // ========================================================================
    wire [15:0] scaled_product = rng_data * safe_range_r;
    wire [7:0] scaled_val = scaled_product[15:8];
    wire [7:0] clamped_val = (scaled_val >= safe_range_r) ? (safe_range_r - 8'd1) : scaled_val;
    wire signed [11:0] final_val_comb = val_min_r + {{4{1'b0}}, clamped_val};
    
    // Address calculation (used in S_SCALE)
    wire [9:0] addr_comb = (cnt_matrix == 3'd0) ? 
                           (slot_addr_0 + (cnt_row * cols) + cnt_col) :
                           (slot_addr_1 + (cnt_row * cols) + cnt_col);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= S_IDLE;
            done            <= 1'b0;
            rng_enable      <= 1'b0;
            mem_we          <= 1'b0;
            mem_addr        <= 10'd0;
            mem_wdata       <= 12'sd0;
            cnt_matrix      <= 3'd0;
            cnt_row         <= 3'd0;
            cnt_col         <= 3'd0;
            safe_range_r    <= 8'd10;
            val_min_r       <= 12'sd0;
            scaled_result_r <= 12'sd0;
            addr_r          <= 10'd0;
        end else begin
            case (state)
                S_IDLE: begin
                    done       <= 1'b0;
                    mem_we     <= 1'b0;
                    rng_enable <= 1'b0;
                    if (start) begin
                        cnt_matrix <= 3'd0;
                        cnt_row    <= 3'd0;
                        cnt_col    <= 3'd0;
                        rng_enable <= 1'b1;
                        state      <= S_PREP;
                    end
                end

                // Stage 1: Compute and register range
                S_PREP: begin
                    mem_we       <= 1'b0;
                    safe_range_r <= safe_range_comb;
                    val_min_r    <= val_min;
                    state        <= S_SCALE;
                end

                // Stage 2: Compute scaled value using registered range
                S_SCALE: begin
                    mem_we          <= 1'b0;
                    scaled_result_r <= final_val_comb;
                    addr_r          <= addr_comb;
                    state           <= S_GEN;
                end

                // Stage 3: Write to memory and advance counters
                S_GEN: begin
                    mem_we    <= 1'b1;
                    mem_wdata <= scaled_result_r;
                    mem_addr  <= addr_r;

                    // Increment counters
                    if (cnt_col == cols - 1) begin
                        cnt_col <= 3'd0;
                        if (cnt_row == rows - 1) begin
                            cnt_row <= 3'd0;
                            if (cnt_matrix == count - 1) begin
                                rng_enable <= 1'b0;
                                mem_we     <= 1'b0;
                                state      <= S_DONE;
                            end else begin
                                cnt_matrix <= cnt_matrix + 3'd1;
                                state      <= S_SCALE; // Range already computed
                            end
                        end else begin
                            cnt_row <= cnt_row + 3'd1;
                            state   <= S_SCALE;
                        end
                    end else begin
                        cnt_col <= cnt_col + 3'd1;
                        state   <= S_SCALE;
                    end
                end

                S_DONE: begin
                    mem_we <= 1'b0;
                    done   <= 1'b1;
                    if (!start)
                        state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule

