`timescale 1ns/1ps

module matrix_op (
    input  wire               clk,
    input  wire               rst_n,

    input  wire               start,
    input  wire [2:0]         op_type,
    output reg                done,

    // Dimensions
    input  wire [2:0]         m_dim,
    input  wire [2:0]         n_dim,
    input  wire [2:0]         p_dim, // For matrix mult (NxP)
    input  wire signed [11:0] scalar_val,

    // Memory Interface
    output reg                mem_re,
    output reg [9:0]          mem_raddr,
    input  wire signed [11:0] mem_rdata,
    output reg                mem_we,
    output reg [9:0]          mem_waddr,
    output reg signed [11:0]  mem_wdata,

    // Base Addresses
    input  wire [9:0]         addr_a_base,
    input  wire [9:0]         addr_b_base,
    input  wire [9:0]         addr_c_base,
    
    // Debug
    output wire [2:0]         dbg_state,
    output wire [2:0]         dbg_i,
    output wire [2:0]         dbg_j,
    output wire [2:0]         dbg_k
);

    localparam OP_TRANSPOSE = 3'd0;
    localparam OP_ADD       = 3'd1;
    localparam OP_SCALAR    = 3'd2;
    localparam OP_MATMULT   = 3'd3;

    localparam S_IDLE       = 3'd0;
    localparam S_READ       = 3'd1;
    localparam S_READ_WAIT  = 3'd2; // Added latency state
    localparam S_CALC       = 3'd3;
    localparam S_ACC        = 3'd4; // For MATMULT accumulator
    localparam S_WRITE      = 3'd5;
    localparam S_DONE       = 3'd6;
    localparam S_READ_LATCH = 3'd7; // Second latency state

    reg [2:0] state;
    reg [2:0] cur_op;
    reg [2:0] M, N, P;
    reg [2:0] i, j, k;
    
    reg signed [11:0] a_val;
    reg signed [11:0] b_val;
    reg signed [23:0] acc;
    
    // For operations requiring two reads (ADD, MATMULT)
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
                    // Set read address based on operation and indices
                    mem_re <= 1'b1;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            // Read A[j][i] - M holds output rows (= input cols)
                            // For input MxN transposed to NxM: m_dim=N, n_dim=M
                            // Original input has n_dim columns, so stride is n_dim
                            // Wait - m_dim is OUTPUT rows = INPUT cols
                            // Input address: j * (input_cols) + i = j * M + i
                            mem_raddr <= addr_a_base + (j * M) + i;
                        end
                        OP_SCALAR: begin
                            // Read A[i][j]
                            mem_raddr <= addr_a_base + (i * N) + j;
                        end
                        OP_ADD: begin
                            if (phase == 0) // Read A[i][j]
                                mem_raddr <= addr_a_base + (i * N) + j;
                            else            // Read B[i][j]
                                mem_raddr <= addr_b_base + (i * N) + j;
                        end
                        OP_MATMULT: begin
                            if (phase == 0) // Read A[i][k]
                                mem_raddr <= addr_a_base + (i * N) + k;
                            else            // Read B[k][j]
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
                    mem_re <= 1'b0;
                    case (cur_op)
                        OP_TRANSPOSE, OP_SCALAR: begin
                            a_val <= mem_rdata;
                            state <= S_WRITE;
                        end
                        OP_ADD: begin
                            if (phase == 0) begin
                                a_val <= mem_rdata;
                                phase <= 1'b1;
                                state <= S_READ; // Read next operand
                            end else begin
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
                    mem_we <= 1'b1;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            // Write C[i][j] = A[j][i]
                            // Output is M rows × N cols, stride = N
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
                            // Write C[i][j] = acc
                            mem_waddr <= addr_c_base + (i * P) + j; // Result is MxP
                            mem_wdata <= acc[11:0]; // Truncate to 12 bits
                        end
                    endcase
                    state <= S_DONE;
                end
                
                S_DONE: begin
                    mem_we <= 1'b0;
                    
                    if (cur_op == OP_MATMULT) begin
                        // Inner loop for MATMULT is k, handled in S_ACC/S_WRITE
                        // Here we just finished writing C[i][j] after k loop
                        k <= 3'd0;
                        phase <= 1'b0;
                        acc <= 24'sd0;
                        
                        if (j == P - 1) begin
                            j <= 3'd0;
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
                        // Input is N×M (original), Output is M×N (swapped)
                        // Loop i from 0 to M-1 (output rows)
                        // Loop j from 0 to N-1 (output cols)  
                        // Read A[j][i], Write C[i][j]
                        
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
                        // SCALAR and ADD: Loop i (0..M-1), j (0..N-1)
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
