module conv2d (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              start,
    output reg               done,
    input  wire [9:0]        kernel_addr_base,

    output reg               mem_re,
    output reg  [9:0]        mem_raddr,
    input  wire signed [11:0] mem_rdata,

    output reg               mem_we,
    output reg  [9:0]        mem_waddr,
    output reg signed [11:0] mem_wdata,
    input  wire [9:0]        result_addr_base,

    output reg  [31:0]       cycle_count
);

    reg [3:0] rom [0:119];

    initial begin
        rom[0]=3;  rom[1]=7;  rom[2]=2;  rom[3]=9;  rom[4]=0;  rom[5]=5;  rom[6]=1;  rom[7]=8;  rom[8]=4;  rom[9]=6;  rom[10]=3;  rom[11]=2;
        rom[12]=8; rom[13]=1; rom[14]=6; rom[15]=4; rom[16]=7; rom[17]=3; rom[18]=9; rom[19]=0; rom[20]=5; rom[21]=2; rom[22]=8; rom[23]=1;
        rom[24]=4; rom[25]=9; rom[26]=0; rom[27]=2; rom[28]=6; rom[29]=8; rom[30]=3; rom[31]=5; rom[32]=7; rom[33]=1; rom[34]=4; rom[35]=9;
    end

    reg signed [11:0] kernel [0:8];

    localparam S_IDLE       = 3'd0;
    localparam S_LOAD_KERN  = 3'd1;
    localparam S_CALC       = 3'd2;
    localparam S_WRITE      = 3'd3;
    localparam S_DONE       = 3'd4;
    localparam S_NEXT_PIXEL = 3'd5;

    reg [2:0]  state;
    reg [3:0]  row, col;
    reg [1:0]  k_row, k_col;
    reg signed [23:0] acc;
    reg [3:0]  kernel_idx;

    wire [6:0] r_idx = (row + k_row) * 7'd12 + (col + k_col);
    wire signed [11:0] px_val = {8'd0, rom[r_idx]};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            cycle_count <= 32'd0;
            done        <= 1'b0;
            mem_re      <= 1'b0;
            mem_we      <= 1'b0;
            mem_raddr   <= 10'd0;
            mem_waddr   <= 10'd0;
            mem_wdata   <= 12'sd0;
            row         <= 4'd0;
            col         <= 4'd0;
            k_row       <= 2'd0;
            k_col       <= 2'd0;
            acc         <= 24'sd0;
            kernel_idx  <= 4'd0;
        end else begin
            if (state != S_IDLE && state != S_DONE)
                cycle_count <= cycle_count + 32'd1;

            case (state)
                S_IDLE: begin
                    done        <= 1'b0;
                    mem_re      <= 1'b0;
                    mem_we      <= 1'b0;
                    cycle_count <= 32'd0;
                    if (start) begin
                        state      <= S_LOAD_KERN;
                        kernel_idx <= 4'd0;
                    end
                end

                S_LOAD_KERN: begin
                    mem_we    <= 1'b0;
                    mem_re    <= 1'b1;
                    mem_raddr <= kernel_addr_base + kernel_idx;
                    if (kernel_idx != 0)
                        kernel[kernel_idx - 1] <= mem_rdata;
                    if (kernel_idx == 4'd9) begin
                        mem_re     <= 1'b0;
                        state      <= S_CALC;
                        row        <= 4'd0;
                        col        <= 4'd0;
                        k_row      <= 2'd0;
                        k_col      <= 2'd0;
                        acc        <= 24'sd0;
                    end else begin
                        kernel_idx <= kernel_idx + 4'd1;
                    end
                end

                S_CALC: begin
                    mem_re <= 1'b0;
                    mem_we <= 1'b0;
                    acc    <= acc + px_val * kernel[k_row * 3 + k_col];
                    if (k_col == 2) begin
                        k_col <= 2'd0;
                        if (k_row == 2) begin
                            state <= S_WRITE;
                        end else begin
                            k_row <= k_row + 2'd1;
                        end
                    end else begin
                        k_col <= k_col + 2'd1;
                    end
                end

                S_WRITE: begin
                    mem_re    <= 1'b0;
                    mem_we    <= 1'b1;
                    mem_waddr <= result_addr_base + row * 10 + col;
                    mem_wdata <= acc[11:0];
                    state     <= S_NEXT_PIXEL;
                end

                S_NEXT_PIXEL: begin
                    mem_we <= 1'b0;
                    acc    <= 24'sd0;
                    k_row  <= 2'd0;
                    k_col  <= 2'd0;
                    if (col == 4'd9) begin
                        col <= 4'd0;
                        if (row == 4'd7) begin
                            state <= S_DONE;
                        end else begin
                            row   <= row + 4'd1;
                            state <= S_CALC;
                        end
                    end else begin
                        col   <= col + 4'd1;
                        state <= S_CALC;
                    end
                end

                S_DONE: begin
                    mem_re <= 1'b0;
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
