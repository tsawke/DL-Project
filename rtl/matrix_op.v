module matrix_op (
    input  wire              clk,
    input  wire              rst_n,

    input  wire              start,
    input  wire [2:0]        op_type,      // 0:T,1:Add,2:Scalar,3:MatMult
    output reg               done,

    input  wire [2:0]        m_dim,
    input  wire [2:0]        n_dim,
    input  wire [2:0]        p_dim,
    input  wire signed [11:0] scalar_val,

    output reg               mem_re,
    output reg  [9:0]        mem_raddr,
    input  wire signed [11:0] mem_rdata,

    output reg               mem_we,
    output reg  [9:0]        mem_waddr,
    output reg signed [11:0] mem_wdata,

    input  wire [9:0]        addr_a_base,
    input  wire [9:0]        addr_b_base,
    input  wire [9:0]        addr_c_base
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

    reg [2:0] state;
    reg [2:0] i;
    reg [2:0] j;
    reg [2:0] k;

    reg signed [11:0] op_a_val;
    reg signed [11:0] op_b_val;
    reg signed [23:0] acc;

    wire last_k_mult   = (k == n_dim - 1);
    wire last_j_mult   = (j == p_dim - 1);
    wire last_i_mult   = (i == m_dim - 1);

    wire last_col_nonmult =
        (op_type == OP_TRANSPOSE) ? (j == m_dim - 1) : (j == n_dim - 1);

    wire last_row_nonmult =
        (op_type == OP_TRANSPOSE) ? (i == n_dim - 1) : (i == m_dim - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            done      <= 1'b0;
            mem_re    <= 1'b0;
            mem_we    <= 1'b0;
            mem_raddr <= 10'd0;
            mem_waddr <= 10'd0;
            mem_wdata <= 12'sd0;
            i         <= 3'd0;
            j         <= 3'd0;
            k         <= 3'd0;
            op_a_val  <= 12'sd0;
            op_b_val  <= 12'sd0;
            acc       <= 24'sd0;
        end else begin
            case (state)
                S_IDLE: begin
                    done   <= 1'b0;
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    if (start) begin
                        i    <= 3'd0;
                        j    <= 3'd0;
                        k    <= 3'd0;
                        acc  <= 24'sd0;
                        state <= S_READ_A;
                    end
                end

                S_READ_A: begin
                    mem_we <= 1'b0;
                    mem_re <= 1'b1;
                    if (op_type == OP_MATMULT) begin
                        mem_raddr <= addr_a_base + (i * n_dim) + k;
                    end else if (op_type == OP_TRANSPOSE) begin
                        mem_raddr <= addr_a_base + (j * n_dim) + i;
                    end else begin
                        mem_raddr <= addr_a_base + (i * n_dim) + j;
                    end
                    if (op_type == OP_ADD || op_type == OP_MATMULT)
                        state <= S_READ_B;
                    else
                        state <= S_CALC;
                end

                S_READ_B: begin
                    mem_re   <= 1'b1;
                    mem_we   <= 1'b0;
                    op_a_val <= mem_rdata;
                    if (op_type == OP_MATMULT) begin
                        mem_raddr <= addr_b_base + (k * p_dim) + j;
                    end else begin
                        mem_raddr <= addr_b_base + (i * n_dim) + j;
                    end
                    state <= S_CALC;
                end

                S_CALC: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    if (op_type == OP_ADD) begin
                        op_b_val <= mem_rdata;
                    end else if (op_type == OP_MATMULT) begin
                        op_b_val <= mem_rdata;
                        acc      <= acc + op_a_val * mem_rdata;
                    end else begin
                        op_a_val <= mem_rdata;
                    end
                    state <= S_WRITE;
                end

                S_WRITE: begin
                    mem_we <= 1'b0;
                    mem_re <= 1'b0;
                    if (op_type == OP_MATMULT) begin
                        state <= S_NEXT;
                    end else begin
                        mem_we <= 1'b1;
                        if (op_type == OP_TRANSPOSE) begin
                            mem_waddr <= addr_c_base + (i * m_dim) + j;
                            mem_wdata <= op_a_val;
                        end else if (op_type == OP_ADD) begin
                            mem_waddr <= addr_c_base + (i * n_dim) + j;
                            mem_wdata <= op_a_val + op_b_val;
                        end else begin
                            mem_waddr <= addr_c_base + (i * n_dim) + j;
                            mem_wdata <= op_a_val * scalar_val;
                        end
                        state <= S_NEXT;
                    end
                end

                S_NEXT: begin
                    mem_we <= 1'b0;
                    mem_re <= 1'b0;
                    if (op_type == OP_MATMULT) begin
                        if (last_k_mult) begin
                            mem_we    <= 1'b1;
                            mem_waddr <= addr_c_base + (i * p_dim) + j;
                            mem_wdata <= acc[11:0];
                            acc       <= 24'sd0;
                            k         <= 3'd0;
                            if (last_j_mult) begin
                                j <= 3'd0;
                                if (last_i_mult) begin
                                    state <= S_DONE;
                                end else begin
                                    i     <= i + 3'd1;
                                    state <= S_READ_A;
                                end
                            end else begin
                                j     <= j + 3'd1;
                                state <= S_READ_A;
                            end
                        end else begin
                            k     <= k + 3'd1;
                            state <= S_READ_A;
                        end
                    end else begin
                        if (last_col_nonmult) begin
                            j <= 3'd0;
                            if (last_row_nonmult) begin
                                state <= S_DONE;
                            end else begin
                                i     <= i + 3'd1;
                                state <= S_READ_A;
                            end
                        end else begin
                            j     <= j + 3'd1;
                            state <= S_READ_A;
                        end
                    end
                end

                S_DONE: begin
                    mem_we <= 1'b0;
                    mem_re <= 1'b0;
                    done   <= 1'b1;
                    if (!start) begin
                        state <= S_IDLE;
                    end
                end

                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

endmodule
