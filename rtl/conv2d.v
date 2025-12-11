`timescale 1ns/1ps

module conv2d #(
    parameter IMG_H  = 10,
    parameter IMG_W  = 12,
    parameter K      = 3,
    parameter DATA_W = 8,
    parameter SUM_W  = 16
)(
    input  wire                   clk,
    input  wire                   rst,
    input  wire                   start,
    output reg                    done,
    output reg [31:0]             cycle_count,
    output reg                    out_valid,
    output reg [2:0]              out_row,   // 0..7
    output reg [3:0]              out_col,   // 0..9
    output reg signed [SUM_W-1:0] out_pixel
);

    // -----------------------------
    // 内部 image ROM: 10x12，值 = r*IMG_W + c
    // -----------------------------
    reg signed [DATA_W-1:0] image [0:IMG_H*IMG_W-1];

    // initial 里用的循环变量，必须在模块顶层声明
    integer r_init;
    integer c_init;

    // -----------------------------
    // FSM 状态定义
    // -----------------------------
    localparam S_IDLE  = 2'd0;
    localparam S_ACCUM = 2'd1;
    localparam S_WRITE = 2'd2;
    localparam S_DONE  = 2'd3;

    reg [1:0] state;

    // 当前输出坐标 (row, col)
    reg [2:0] cur_row;   // 0..7
    reg [3:0] cur_col;   // 0..9

    // kernel 的内部索引 (0..2)
    reg [1:0] k_row;     // 0..2
    reg [1:0] k_col;     // 0..2

    // 累加器
    reg signed [SUM_W-1:0] acc;

    // 3x3 kernel = [1..9]
    localparam signed [DATA_W-1:0] K00 = 1;
    localparam signed [DATA_W-1:0] K01 = 2;
    localparam signed [DATA_W-1:0] K02 = 3;
    localparam signed [DATA_W-1:0] K10 = 4;
    localparam signed [DATA_W-1:0] K11 = 5;
    localparam signed [DATA_W-1:0] K12 = 6;
    localparam signed [DATA_W-1:0] K20 = 7;
    localparam signed [DATA_W-1:0] K21 = 8;
    localparam signed [DATA_W-1:0] K22 = 9;

    // 输出尺寸
    localparam OUT_H = IMG_H - K + 1; // 8
    localparam OUT_W = IMG_W - K + 1; // 10

    // -----------------------------
    // 从 image ROM 里取像素的函数
    // -----------------------------
    function signed [DATA_W-1:0] get_pixel;
        input [3:0] row;
        input [4:0] col;
        integer idx;
        begin
            idx = row * IMG_W + col;
            get_pixel = image[idx];
        end
    endfunction

    // -----------------------------
    // 初始化 image ROM
    // image[r][c] = r*IMG_W + c
    // -----------------------------
    initial begin
        for (r_init = 0; r_init < IMG_H; r_init = r_init + 1) begin
            for (c_init = 0; c_init < IMG_W; c_init = c_init + 1) begin
                image[r_init*IMG_W + c_init] = r_init*IMG_W + c_init;
            end
        end
    end

    // -----------------------------
    // 主状态机
    // -----------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= S_IDLE;
            done        <= 1'b0;
            cycle_count <= 32'd0;
            out_valid   <= 1'b0;
            out_row     <= 3'd0;
            out_col     <= 4'd0;
            out_pixel   <= {SUM_W{1'b0}};
            cur_row     <= 3'd0;
            cur_col     <= 4'd0;
            k_row       <= 2'd0;
            k_col       <= 2'd0;
            acc         <= {SUM_W{1'b0}};
        end else begin
            // 默认 out_valid 拉低
            out_valid <= 1'b0;

            // 非 IDLE/DONE 状态计数
            if (state != S_IDLE && state != S_DONE) begin
                cycle_count <= cycle_count + 1;
            end

            case (state)
                // -------------------------
                // 等待 start
                // -------------------------
                S_IDLE: begin
                    done        <= 1'b0;
                    cycle_count <= 32'd0;
                    if (start) begin
                        // 从 (0,0) 开始
                        cur_row <= 3'd0;
                        cur_col <= 4'd0;
                        k_row   <= 2'd0;
                        k_col   <= 2'd0;
                        acc     <= {SUM_W{1'b0}};
                        state   <= S_ACCUM;
                    end
                end

                // -------------------------
                // 9 个 cycle 累加 3x3 kernel * 像素
                // -------------------------
                S_ACCUM: begin
                    case ({k_row, k_col})
                        4'b0000: acc <= acc + K00 * get_pixel(cur_row + 0, cur_col + 0);
                        4'b0001: acc <= acc + K01 * get_pixel(cur_row + 0, cur_col + 1);
                        4'b0010: acc <= acc + K02 * get_pixel(cur_row + 0, cur_col + 2);
                        4'b0100: acc <= acc + K10 * get_pixel(cur_row + 1, cur_col + 0);
                        4'b0101: acc <= acc + K11 * get_pixel(cur_row + 1, cur_col + 1);
                        4'b0110: acc <= acc + K12 * get_pixel(cur_row + 1, cur_col + 2);
                        4'b1000: acc <= acc + K20 * get_pixel(cur_row + 2, cur_col + 0);
                        4'b1001: acc <= acc + K21 * get_pixel(cur_row + 2, cur_col + 1);
                        4'b1010: acc <= acc + K22 * get_pixel(cur_row + 2, cur_col + 2);
                        default: acc <= acc;
                    endcase

                    // 更新 kernel index
                    if (k_col == 2) begin
                        k_col <= 0;
                        if (k_row == 2) begin
                            k_row <= 0;
                            // 9 次累加结束，进入写输出
                            state <= S_WRITE;
                        end else begin
                            k_row <= k_row + 1;
                        end
                    end else begin
                        k_col <= k_col + 1;
                    end
                end

                // -------------------------
                // 输出一个像素，对应 (cur_row, cur_col)
                // -------------------------
                S_WRITE: begin
                    out_valid <= 1'b1;
                    out_row   <= cur_row;
                    out_col   <= cur_col;
                    out_pixel <= acc;

                    // 为下一个输出清空累加器
                    acc <= {SUM_W{1'b0}};

                    if (cur_row == OUT_H-1 && cur_col == OUT_W-1) begin
                        // 最后一个输出
                        state <= S_DONE;
                        done  <= 1'b1;
                    end else begin
                        if (cur_col == OUT_W-1) begin
                            cur_col <= 0;
                            cur_row <= cur_row + 1;
                        end else begin
                            cur_col <= cur_col + 1;
                        end
                        state <= S_ACCUM;
                    end
                end

                // -------------------------
                // 完成
                // -------------------------
                S_DONE: begin
                    done      <= 1'b1;
                    out_valid <= 1'b0;
                end

                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end

endmodule
