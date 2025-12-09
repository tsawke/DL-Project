module matrix_op (
    input wire clk,
    input wire rst_n,
    
    // Control Interface
    input wire start,
    input wire [2:0] op_type, // 0: Transpose, 1: Add, 2: Scalar, 3: MatMult
    output reg done,
    
    // Matrix Properties
    // Assume max 5x5
    input wire [2:0] m_dim, // Rows A
    input wire [2:0] n_dim, // Cols A (also Rows B for Mult)
    input wire [2:0] p_dim, // Cols B (for Mult)
    input wire [7:0] scalar_val,
    
    // Memory Interface
    output reg mem_re,
    output reg [6:0] mem_raddr,
    input wire [7:0] mem_rdata,

    output reg mem_we,
    output reg [6:0] mem_waddr,
    output reg [7:0] mem_wdata,
    
    // Base address inputs (assumed to be managed by FSM)
    input wire [6:0] addr_a_base,
    input wire [6:0] addr_b_base,
    input wire [6:0] addr_c_base // Result base
);

    localparam OP_TRANSPOSE = 3'd0;
    localparam OP_ADD       = 3'd1;
    localparam OP_SCALAR    = 3'd2;
    localparam OP_MATMULT   = 3'd3;

    localparam S_IDLE       = 3'b000;
    localparam S_READ_A     = 3'b001;
    localparam S_READ_B     = 3'b010;
    localparam S_CALC       = 3'b011;
    localparam S_WRITE      = 3'b100;
    localparam S_NEXT       = 3'b101;
    localparam S_DONE       = 3'b111;

    // Helper wire
    wire [2:0] pre_trans_n = n_dim; 

    reg [2:0] state;
    reg [2:0] i, j, k; // Loop counters
    
    reg signed [15:0] acc; // Accumulator for multiplication
    reg signed [7:0] op_a_val, op_b_val;
    reg [2:0] row_limit;
    reg [2:0] col_limit;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            done <= 0;
            mem_re <= 0;
            mem_we <= 0;
            i <= 0; j <= 0; k <= 0;
            acc <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    done <= 0;
                    if (start) begin
                        i <= 0; j <= 0; k <= 0;
                        acc <= 0;
                        // For MatMult, we need to init accumulator handling
                        // For single element ops, i, j loop is enough
                        state <= (op_type == OP_MATMULT) ? S_READ_A : S_READ_A; // Start logic
                    end
                end

                S_READ_A: begin
                    mem_re <= 1;
                    // Address Calculation
                    // Transpose: Needs A[i][j]? Or just read linearly if we loop differently.
                    // Easier to loop target indices.
                    // Let's loop i, j for ALL operations over RESULT matrix.
                    
                    if (op_type == OP_MATMULT) begin
                         // C[i][j] = sum(A[i][k] * B[k][j])
                         // Address A = BaseA + i*n_dim + k
                         mem_raddr <= addr_a_base + (i * n_dim) + k;
                    end else if (op_type == OP_TRANSPOSE) begin
                        // B[i][j] = A[j][i]. Result loop i (rows of B), j (cols of B).
                        // i goes 0..n_dim-1, j goes 0..m_dim-1.
                        // Read A[j][i]. A dims are m x n.
                        // Addr = Base + j * n_dim + i? No, A has n cols.
                        mem_raddr <= addr_a_base + (j * pre_trans_n) + i; 
                        // Wait, "pre_trans_n"?
                        // Input A is m x n. Result B is n x m.
                        // Loop i (0..n-1), j (0..m-1).
                        // Read A at row j, col i.
                        // Offset = j * n + i.
                    end else begin // ADD, SCALAR
                        // Loop i, j (0..m-1, 0..n-1)
                        // Read A[i][j] = Base + i*n + j
                        mem_raddr <= addr_a_base + (i * n_dim) + j;
                    end
                    state <= (op_type == OP_MATMULT) ? S_READ_B : 
                             (op_type == OP_ADD) ? S_READ_B : S_CALC;
                end
                
                S_READ_B: begin
                    mem_re <= 1;
                    if (op_type == OP_MATMULT) begin
                        // Read B[k][j]. B dims n x p.
                        // Addr = BaseB + k*p + j
                        mem_raddr <= addr_b_base + (k * p_dim) + j;
                    end else begin // ADD
                        // Read B[i][j]
                         mem_raddr <= addr_b_base + (i * n_dim) + j;
                    end
                    // Capture A data from previous cycle (1 cycle latency assumption)
                    // If BRAM has 1 cycle read latency, data from S_READ_A arrives NOW.
                    op_a_val <= mem_rdata; 
                    state <= S_CALC;
                end

                S_CALC: begin
                    // Capture B data if needed
                    if (op_type == OP_ADD || op_type == OP_MATMULT) begin
                        op_b_val <= mem_rdata;
                    end else if (op_type == OP_TRANSPOSE || op_type == OP_SCALAR) begin
                         op_a_val <= mem_rdata; // Late capture for 1-operand modes
                    end
                    
                    state <= S_WRITE; // Or accumulate
                    
                    if (op_type == OP_MATMULT) begin
                        // We are in inner loop k
                        // acc += A * B
                        // Need to wait one cycle for B?
                        // Actually, capturing B happened at clock edge entering S_CALC.
                        // So op_b_val is valid now?
                        // Check cycle timing: S_READ_B -> mem_raddr set. 
                        // Next clock: data available at mem_rdata? Yes (Read First / Sync RAM).
                        // So at posedge entering S_CALC, we latch op_a_val (from A read).
                        // At posedge entering S_WRITE, we latch op_b_val?
                        // This logic is tricky with single port or dual port assumption.
                        // Standard block RAM: Address -> Data out at next edge.
                        // My state machine:
                        // T0: S_READ_A (Set Addr A).
                        // T1: S_READ_B (Set Addr B). Mem outputs A. Latch A? 
                        //     Yes, `op_a_val <= mem_rdata` happens at T1 edge? No, T1 is the STATE.
                        //     At posedge CLK (end of T0), we enter S_READ_B.
                        //     During S_READ_B (T1), `mem_rdata` reflects addr set in T0? Yes.
                        //     So `op_a_val <= mem_rdata` at end of T1 is correct.
                        // T2: S_CALC. Mem outputs B.
                        //     At end of T2, `op_b_val <= mem_rdata`? 
                        //     Wait, Logic says `op_b_val <= mem_rdata` happens at posedge (end of T2)?
                        //     No, `state` update happens at edge.
                        //     So inside always block, `if (state == S_READ_B) op_a_val <= mem_rdata`. 
                        //     This latches A at the transition to S_CALC. Correct.
                        //     Inside `S_CALC`: `op_b_val <= mem_rdata`.
                        //     This latches B at transition to S_WRITE.
                        //     So computation must happen in S_WRITE or later.
                        state <= S_WRITE; // Actually we need a compute state or do it in write
                    end
                end

                S_WRITE: begin
                   mem_we <= 1;
                   if (op_type == OP_MATMULT) begin
                       // We just latched B. Now compute A*B.
                       // And Accumulate.
                       // Multiply Latency? Assume combinatorial for small numbers.
                       acc <= acc + (op_a_val * op_b_val);
                       
                       mem_we <= 0; // Don't write yet! Only at end of K loop.
                       state <= S_NEXT;
                   end else begin
                       // Calculate Result
                       mem_waddr <= addr_c_base + (i * ((op_type==OP_TRANSPOSE)?m_dim:n_dim)) + j;
                       // Transpose: Result B is n x m. offset i*m + j. (Where i is row index 0..n-1)
                       
                       if (op_type == OP_ADD)
                           mem_wdata <= op_a_val + op_b_val;
                       else if (op_type == OP_SCALAR)
                           mem_wdata <= op_a_val * scalar_val; // Check signedness
                       else if (op_type == OP_TRANSPOSE)
                           mem_wdata <= op_a_val;
                           
                       state <= S_NEXT;
                   end
                end
                
                S_NEXT: begin
                    mem_we <= 0;
                    if (op_type == OP_MATMULT) begin
                        if (k == n_dim - 1) begin // End of dot product
                             // Now write result C[i][j]
                             mem_we <= 1;
                             mem_waddr <= addr_c_base + (i * p_dim) + j;
                             mem_wdata <= acc[7:0]; // Truncate or saturate?
                             acc <= 0;
                             k <= 0;
                             // Increment J, I...
                             if (j == p_dim - 1) begin
                                 j <= 0;
                                 if (i == m_dim - 1) begin
                                     state <= S_DONE;
                                 end else begin
                                     i <= i + 1;
                                     state <= S_READ_A; // Restart for new element
                                 end
                             end else begin
                                 j <= j + 1;
                                 state <= S_READ_A;
                             end
                        end else begin
                            k <= k + 1;
                            state <= S_READ_A; // Next item in dot prod
                        end
                    end else begin // Other ops
                        // Transpose: i is row of result (0..n-1), j is col (0..m-1)
                        // Add/Scalar: i is row (0..m-1), j is col (0..n-1)
                        
                        // Hardcoding limits based on op logic above
                        if (op_type == OP_TRANSPOSE) begin
                            row_limit = n_dim; // rows of result
                            col_limit = m_dim; // cols of result
                        end else begin
                            row_limit = m_dim;
                            col_limit = n_dim;
                        end

                        if (j == col_limit - 1) begin
                            j <= 0;
                            if (i == row_limit - 1) begin
                                state <= S_DONE;
                            end else begin
                                i <= i + 1;
                                state <= S_READ_A;
                            end
                        end else begin
                            j <= j + 1;
                            state <= S_READ_A;
                        end
                    end
                end

                // ... Next states (DONE)
                S_DONE: begin
                    done <= 1;
                    if (!start) state <= S_IDLE;
                end
            endcase
         end
     end
     
     
endmodule
