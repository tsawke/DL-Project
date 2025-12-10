`timescale 1ns/1ps

module matrix_op (
    input  wire               clk,
    input  wire               rst_n,

    input  wire               start,
    input  wire [2:0]         op_type,
    output reg                done,

    input  wire [2:0]         m_dim,
    input  wire [2:0]         n_dim,
    input  wire [2:0]         p_dim,
    input  wire signed [11:0] scalar_val,

    output reg                mem_re,
    output reg  [9:0]         mem_raddr,
    input  wire signed [11:0] mem_rdata,

    output reg                mem_we,
    output reg  [9:0]         mem_waddr,
    output reg signed [11:0]  mem_wdata,

    input  wire [9:0]         addr_a_base,
    input  wire [9:0]         addr_b_base,
    input  wire [9:0]         addr_c_base,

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
    localparam S_WAIT1      = 3'd2;
    localparam S_WAIT2      = 3'd3;
    localparam S_CALC       = 3'd4;
    localparam S_WRITE      = 3'd5;
    localparam S_NEXT       = 3'd6;
    localparam S_DONE       = 3'd7;

    reg [2:0] state;

    reg [2:0] cur_op;
    reg [2:0] M, N, P;

    reg [2:0] i;
    reg [2:0] j;
    reg [2:0] k;

    reg       phase;          // ¶Ô ADD/MATMULT£º0 ¶Á A£¬1 ¶Á B

    reg signed [11:0] a_val;
    reg signed [11:0] b_val;
    reg signed [23:0] acc;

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
                    mem_we <= 1'b0;
                    mem_re <= 1'b1;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            mem_raddr <= addr_a_base + (j * N) + i;
                        end
                        OP_SCALAR: begin
                            mem_raddr <= addr_a_base + (i * N) + j;
                        end
                        OP_ADD: begin
                            if (!phase)
                                mem_raddr <= addr_a_base + (i * N) + j;
                            else
                                mem_raddr <= addr_b_base + (i * N) + j;
                        end
                        OP_MATMULT: begin
                            if (!phase)
                                mem_raddr <= addr_a_base + (i * N) + k;
                            else
                                mem_raddr <= addr_b_base + (k * P) + j;
                        end
                        default: begin
                            mem_raddr <= addr_a_base;
                        end
                    endcase
                    state <= S_WAIT1;
                end

                S_WAIT1: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    state  <= S_WAIT2;
                end

                S_WAIT2: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    case (cur_op)
                        OP_TRANSPOSE,
                        OP_SCALAR: begin
                            a_val <= mem_rdata;
                            state <= S_CALC;
                        end
                        OP_ADD: begin
                            if (!phase) begin
                                a_val  <= mem_rdata;
                                phase  <= 1'b1;
                                state  <= S_READ;
                            end else begin
                                b_val  <= mem_rdata;
                                phase  <= 1'b0;
                                state  <= S_CALC;
                            end
                        end
                        OP_MATMULT: begin
                            if (!phase) begin
                                a_val  <= mem_rdata;
                                phase  <= 1'b1;
                                state  <= S_READ;
                            end else begin
                                b_val  <= mem_rdata;
                                acc    <= acc + a_val * mem_rdata;
                                phase  <= 1'b0;
                                if (k == N - 1)
                                    state <= S_CALC;
                                else begin
                                    k     <= k + 3'd1;
                                    state <= S_READ;
                                end
                            end
                        end
                        default: begin
                            state <= S_IDLE;
                        end
                    endcase
                end

                S_CALC: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    case (cur_op)
                        OP_TRANSPOSE: begin
                            mem_waddr <= addr_c_base + (i * M) + j;
                            mem_wdata <= a_val;
                        end
                        OP_SCALAR: begin
                            mem_waddr <= addr_c_base + (i * N) + j;
                            mem_wdata <= a_val * scalar_val;
                        end
                        OP_ADD: begin
                            mem_waddr <= addr_c_base + (i * N) + j;
                            mem_wdata <= a_val + b_val;
                        end
                        OP_MATMULT: begin
                            mem_waddr <= addr_c_base + (i * P) + j;
                            mem_wdata <= acc[11:0];
                            acc       <= 24'sd0;
                            k         <= 3'd0;
                        end
                        default: begin
                            mem_waddr <= addr_c_base;
                            mem_wdata <= 12'sd0;
                        end
                    endcase
                    state <= S_WRITE;
                end

                S_WRITE: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b1;
                    state  <= S_NEXT;
                end

                S_NEXT: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    if (cur_op == OP_TRANSPOSE) begin
                        if (j == M - 1) begin
                            j <= 3'd0;
                            if (i == N - 1)
                                state <= S_DONE;
                            else begin
                                i     <= i + 3'd1;
                                state <= S_READ;
                            end
                        end else begin
                            j     <= j + 3'd1;
                            state <= S_READ;
                        end
                    end else if (cur_op == OP_MATMULT) begin
                        if (j == P - 1) begin
                            j <= 3'd0;
                            if (i == M - 1)
                                state <= S_DONE;
                            else begin
                                i     <= i + 3'd1;
                                state <= S_READ;
                            end
                        end else begin
                            j     <= j + 3'd1;
                            state <= S_READ;
                        end
                    end else begin
                        if (j == N - 1) begin
                            j <= 3'd0;
                            if (i == M - 1)
                                state <= S_DONE;
                            else begin
                                i     <= i + 3'd1;
                                state <= S_READ;
                            end
                        end else begin
                            j     <= j + 3'd1;
                            state <= S_READ;
                        end
                    end
                end

                S_DONE: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    done   <= 1'b1;
                    if (!start)
                        state <= S_IDLE;
                end

                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

    assign dbg_state = state;
    assign dbg_i     = i;
    assign dbg_j     = j;
    assign dbg_k     = k;

endmodule
