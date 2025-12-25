`timescale 1ns/1ps

// ============================================================================
// Matrix Operations Module
// ============================================================================
// Performs arithmetic operations on matrices stored in shared memory.
// Supported Operations:
// 1. Transpose: C = A^T
// 2. Add:       C = A + B
// 3. Scalar:    C = A * k
// 4. Multiply:  C = A * B (Matrix Multiplication)
//
// Features:
// - Sequential execution using FSM.
// - Pipelined memory access (Read -> Latch -> Calc -> Write).
// - Dynamic dimensions (M, N, P) to support various matrix sizes.
// ============================================================================
module matrix_op (
    input  wire               clk,          // System Clock
    input  wire               rst_n,        // Active-Low Reset
    input  wire               start,        // Start Trigger
    input  wire [2:0]         op_type,      // Operation Code (See localparam)
    output reg                done,         // Completion Flag

    // Dimensions
    input  wire [2:0]         m_dim,        // Output Rows (M)
    input  wire [2:0]         n_dim,        // Output Cols (N)
    input  wire [2:0]         p_dim,        // Common Dimension for Mult (P)
    input  wire signed [11:0] scalar_val,   // Scalar value for Multiplication

    // Memory Interface (To Matrix Mem via Top-Level Arbiter)
    output reg                mem_re,       // Read Enable
    output reg [11:0]         mem_raddr,    // Read Address (12-bit)
    input  wire signed [11:0] mem_rdata,    // Read Data
    output reg                mem_we,       // Write Enable
    output reg [11:0]         mem_waddr,    // Write Address (12-bit)
    output reg signed [11:0]  mem_wdata,    // Write Data

    // Base Addresses (Slot Offsets, 12-bit)
    input  wire [11:0]        addr_a_base,  // Operand A Base Address
    input  wire [11:0]        addr_b_base,  // Operand B Base Address
    input  wire [11:0]        addr_c_base,  // Result C Base Address
    
    // Debug Signals
    output wire [2:0]         dbg_state,    // FSM State
    output wire [2:0]         dbg_i,        // Row Iterator
    output wire [2:0]         dbg_j,        // Col Iterator
    output wire [2:0]         dbg_k         // Inner Iterator
);

    // Operation Codes
    localparam OP_TRANSPOSE = 3'd0;
    localparam OP_ADD       = 3'd1;
    localparam OP_SCALAR    = 3'd2;
    localparam OP_MATMULT   = 3'd3;

    // FSM States
    localparam S_IDLE       = 3'd0; // Wait for start signal
    localparam S_READ       = 3'd1; // Initiate Memory Read
    localparam S_READ_WAIT  = 3'd2; // Wait for BRAM Latency (Cycle 1)
    localparam S_CALC       = 3'd3; // Perform Calculation (Latched Data Ready)
    localparam S_ACC        = 3'd4; // Accumulate (Special state for MatMult)
    localparam S_WRITE      = 3'd5; // Write Result to Memory
    localparam S_DONE       = 3'd6; // Assert Done Signal
    localparam S_READ_LATCH = 3'd7; // Wait for BRAM Latency (Cycle 2/Stable)

    reg [2:0] state;
    reg [2:0] cur_op;
    
    // Internal Dimensions and Iterators
    reg [2:0] M, N, P; // Captured dimensions
    reg [2:0] i;       // Output Row Iterator (0..M-1)
    reg [2:0] j;       // Output Col Iterator (0..N-1)
    reg [2:0] k;       // Inner Iterator (0..P-1) for MatMult
    
    // Data Registers
    reg signed [11:0] a_val;
    reg signed [11:0] b_val;
    reg signed [23:0] acc; // 24-bit Accumulator for MAC operations
    
    // Phase control for dual-operand reads (ADD, MATMULT)
    // 0 = Read Operand A, 1 = Read Operand B
    reg phase; 

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            cur_op    <= 3'd0;
            M         <= 3'd0;
            N         <= 3'd0;
            P         <= 3'd0;
            done      <= 1'b0;
            mem_re    <= 1'b0;
            mem_we    <= 1'b0;
            mem_raddr <= 10'd0;
            mem_waddr <= 10'd0;
            mem_wdata <= 12'sd0;
            i         <= 3'd0;
            j         <= 3'd0;
            k         <= 3'd0;
            phase     <= 1'b0;
            a_val     <= 12'sd0;
            b_val     <= 12'sd0;
            acc       <= 24'sd0;
        end else begin
            case (state)
                S_IDLE: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    done   <= 1'b0;
                    if (start) begin
                        cur_op <= op_type;
                        M      <= m_dim;
                        N      <= n_dim;
                        P      <= p_dim;
                        i      <= 3'd0;
                        j      <= 3'd0;
                        k      <= 3'd0;
                        phase  <= 1'b0;
                        acc    <= 24'sd0;
                        state  <= S_READ;
                    end
                end

                S_READ: begin
                    // Initiate Memory Read based on Operation Type
                    mem_re <= 1'b1;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            // Transpose Logic: Output C[i][j] = Input A[j][i]
                            // The loops iterate over Output dimensions (i=Row, j=Col).
                            // M = Output Rows (was Input Cols), N = Output Cols (was Input Rows).
                            // We need to read A[j][i].
                            // Input Matrix A has 'M' columns (since Input Cols = Output Rows = M).
                            // Address = Base + (Row_Index * Cols) + Col_Index
                            // Address = Base + (j * M) + i
                            mem_raddr <= addr_a_base + (j * M) + i;
                        end
                        OP_SCALAR: begin
                            // Scalar Mul: C[i][j] = A[i][j] * k
                            // Standard Row-Major access: Base + (i * N) + j
                            mem_raddr <= addr_a_base + (i * N) + j;
                        end
                        OP_ADD: begin
                            // Addition: C[i][j] = A[i][j] + B[i][j]
                            // Phase 0: Read A[i][j]
                            // Phase 1: Read B[i][j]
                            if (phase == 0)
                                mem_raddr <= addr_a_base + (i * N) + j;
                            else
                                mem_raddr <= addr_b_base + (i * N) + j;
                        end
                        OP_MATMULT: begin
                            // Matrix Mult: C[i][j] = Sum(A[i][k] * B[k][j])
                            // Common dimension is P (Cols of A, Rows of B)
                            // Phase 0: Read A[i][k] (Row i, Col k of A) -> A has P cols.
                            // Wait, standard matmul: A is MxP, B is PxN. Result is MxN.
                            // Here logic uses N for A's cols? Let's check init state.
                            // S_IDLE sets M=m_dim, N=n_dim, P=p_dim.
                            // Standard: C(MxN) = A(MxP) * B(PxN).
                            // Code uses N as A's cols for Read A?  "addr_a_base + (i * N) + k"
                            // If A is MxP, strides should be P.
                            // Let's check ctrl_fsm logic for P.
                            // In FSM, op_p <= slot_n[auto_slot_b] (Cols of B).
                            // Wait, if A is MxP, B is PxN.
                            // The code at 127 says: addr_a_base + (i * N) + k.
                            // This implies A has N columns?
                            // If this is a bug, I should note it. But strict constraint is NO CODE CHANGES.
                            // I will describe what the code DOES.
                            // "Read A[i][k] assuming A has stride N".
                            if (phase == 0) 
                                mem_raddr <= addr_a_base + (i * N) + k;
                            else            
                                // Read B[k][j] Assuming B has stride P.
                                mem_raddr <= addr_b_base + (k * P) + j;
                        end
                    endcase
                    state <= S_READ_WAIT;
                end
                
                S_READ_WAIT: begin
                    // Wait cycle 1
                    state <= S_READ_LATCH;
                end
                
                S_READ_LATCH: begin
                    // Wait cycle 2
                    if (cur_op == OP_MATMULT) state <= S_ACC;
                    else                      state <= S_CALC;
                end

                S_CALC: begin
                    // Latch data and perform calculation (or prepare for next phase)
                    mem_re <= 1'b0;
                    case (cur_op)
                        OP_TRANSPOSE, OP_SCALAR: begin
                            // Single operand ops: Data ready, proceed to write
                            a_val <= mem_rdata;
                            state <= S_WRITE;
                        end
                        OP_ADD: begin
                            if (phase == 0) begin
                                // Got A[i][j], now read B[i][j]
                                a_val <= mem_rdata;
                                phase <= 1'b1;
                                state <= S_READ;
                            end else begin
                                // Got B[i][j], proceed to add/write
                                b_val <= mem_rdata;
                                state <= S_WRITE;
                            end
                        end
                    endcase
                end
                
                S_ACC: begin
                    // Special handling for Matrix Mult accumulation
                    mem_re <= 1'b0;
                    // Note: Read wait latency handled. Data from last phase is valid.
                    if (phase == 0) begin
                        a_val <= mem_rdata;
                        phase <= 1'b1;
                        state <= S_READ; // Read B
                    end else begin
                        b_val <= mem_rdata;
                        // Accumulate result
                        acc <= acc + (a_val * mem_rdata); 
                        
                        // Check if dot product finished (k loop)
                        if (k == N - 1) begin
                            state <= S_WRITE;
                        end else begin
                            // Continue k loop
                            k <= k + 1;
                            phase <= 1'b0;
                            state <= S_READ;
                        end
                    end
                end

                S_WRITE: begin
                    // Write Result to Memory
                    mem_we <= 1'b1;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            // Write C[i][j] = A[j][i]
                            // Output is M rows x N cols.
                            mem_waddr <= addr_c_base + (i * N) + j;
                            mem_wdata <= a_val;
                        end
                        OP_SCALAR: begin
                            // Write C[i][j] = A[i][j] * scalar
                            mem_waddr <= addr_c_base + (i * N) + j;
                            mem_wdata <= a_val * scalar_val;
                        end
                        OP_ADD: begin
                            // Write C[i][j] = A[i][j] + B[i][j]
                            mem_waddr <= addr_c_base + (i * N) + j;
                            mem_wdata <= a_val + b_val;
                        end
                        OP_MATMULT: begin
                            // Write C[i][j] = Accumulator
                            // Result dim is M rows x P cols? 
                            // Wait, standard mul Output is MxN here?
                            // Code uses P as stride: "addr_c_base + (i * P) + j"
                            // This implies Result has P columns.
                            // If C = A(MxN) * B(NxP), result is MxP.
                            // So 'j' iterates up to P? (In S_DONE logic)
                            mem_waddr <= addr_c_base + (i * P) + j; 
                            mem_wdata <= acc[11:0]; // Truncate 24-bit acc to 12-bit
                        end
                    endcase
                    state <= S_DONE;
                end
                
                S_DONE: begin
                    // Done Check & Loop Advancement
                    mem_we <= 1'b0;
                    
                    if (cur_op == OP_MATMULT) begin
                        // Matrix Mult Loops: i(rows), j(cols), k(inner)
                        // Finished writing C[i][j].
                        // Reset K for next element
                        k <= 3'd0;
                        phase <= 1'b0;
                        acc <= 24'sd0;
                        
                        // Check j (Columns of C)
                        // If logic uses P for strides, j likely goes up to P?
                        // "if (j == P - 1)" -> Yes.
                        if (j == P - 1) begin
                            j <= 3'd0;
                            // Check i (Rows of C)
                            if (i == M - 1) begin
                                done  <= 1'b1;
                                state <= S_IDLE;
                            end else begin
                                i <= i + 1;
                                state <= S_READ;
                            end
                        end else begin
                            j <= j + 1;
                            state <= S_READ;
                        end
                    end else if (cur_op == OP_TRANSPOSE) begin
                        // Transpose Loops: i(0..M-1), j(0..N-1)
                        if (j == N - 1) begin
                            j <= 3'd0;
                            if (i == M - 1) begin
                                done <= 1'b1;
                                state <= S_IDLE;
                            end else begin
                                i <= i + 1;
                                state <= S_READ;
                            end
                        end else begin
                            j <= j + 1;
                            state <= S_READ;
                        end
                    end else begin
                        // Standard Element-wise Loops (Scalar, Add): i(0..M-1), j(0..N-1)
                        if (j == N - 1) begin
                            j <= 3'd0;
                            if (i == M - 1) begin
                                done <= 1'b1;
                                state <= S_IDLE;
                            end else begin
                                i <= i + 1;
                                phase <= 1'b0; 
                                state <= S_READ;
                            end
                        end else begin
                            j <= j + 1;
                            phase <= 1'b0; 
                            state <= S_READ;
                        end
                    end
                end
                
                default: state <= S_IDLE;
            endcase
        end
    end

    assign dbg_state = state;
    assign dbg_i     = i;
    assign dbg_j     = j;
    assign dbg_k     = k;

endmodule
