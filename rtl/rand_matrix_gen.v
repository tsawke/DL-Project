module rand_matrix_gen (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              start,
    input  wire [2:0]        rows,
    input  wire [2:0]        cols,
    input  wire [1:0]        count,
    output reg               done,
    output reg               rng_enable,
    input  wire [7:0]        rng_data,
    output reg               mem_we,
    output reg  [9:0]        mem_addr,
    output reg  signed [11:0] mem_wdata
);

    localparam S_IDLE = 2'b00;
    localparam S_GEN  = 2'b01;
    localparam S_DONE = 2'b10;

    reg [1:0] state;
    reg [2:0] cnt_matrix;
    reg [2:0] cnt_row;
    reg [2:0] cnt_col;

    wire [7:0] rand_mod10 = rng_data % 8'd10;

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
                S_IDLE: begin
                    done       <= 1'b0;
                    mem_we     <= 1'b0;
                    rng_enable <= 1'b0;
                    if (start) begin
                        cnt_matrix <= 3'd0;
                        cnt_row    <= 3'd0;
                        cnt_col    <= 3'd0;
                        rng_enable <= 1'b1;
                        state      <= S_GEN;
                    end
                end

                S_GEN: begin
                    mem_we    <= 1'b1;
                    mem_wdata <= {4'd0, rand_mod10};
                    if (cnt_matrix == 3'd0)
                        mem_addr <= (cnt_row * cols) + cnt_col;
                    else
                        mem_addr <= 10'd32 + (cnt_row * cols) + cnt_col;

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
                            end
                        end else begin
                            cnt_row <= cnt_row + 3'd1;
                        end
                    end else begin
                        cnt_col <= cnt_col + 3'd1;
                    end
                end

                S_DONE: begin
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

endmodule
