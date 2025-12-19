module matrix_calc_top #(
    parameter CLK_FREQ = 100000000
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       uart_rx_in,
    output wire       uart_tx_out,
    input  wire [7:0] sw,
    input  wire [4:0] btn,
    output wire [7:0] led,
    output wire [7:0] seg_an,
    output wire [7:0] seg_seg
);

    wire [7:0]  rx_data, tx_data;
    wire        rx_valid, tx_valid, tx_busy;

    wire [31:0] parsed_val;
    wire        val_valid, is_neg, cmd_nl;

    wire        start_print, print_done;
    wire [3:0]  print_type;
    wire [31:0] print_val;

    wire        mem_we_fsm, mem_we_rng, mem_we_op;
    wire [9:0]  mem_addr_fsm, mem_addr_rng, mem_raddr_op, mem_waddr_op;
    wire signed [11:0] mem_wdata_fsm, mem_wdata_rng, mem_wdata_op, mem_rdata;

    wire        rng_start, rng_done, rng_en;
    wire [7:0]  rng_data;
    wire [2:0]  rng_r, rng_c;
    wire [1:0]  rng_cnt;

    wire        op_start, op_done;
    wire [2:0]  op_mode, op_m, op_n, op_p;
    wire signed [11:0] op_scalar;
    wire [9:0]  addr_a, addr_b, addr_c;

    wire        tmr_start, tmr_out;
    wire [7:0]  tmr_val = 8'd10;
    wire [7:0]  tmr_cnt;

    wire        err_flag, op_run;
    wire [3:0]  s_char;

    wire        conv_start, conv_done;
    wire        mem_we_conv, mem_re_conv;
    wire [9:0]  mem_raddr_conv, mem_waddr_conv;
    wire signed [11:0] mem_wdata_conv;
    wire [31:0] conv_cycles;

    assign conv_start   = op_start && (op_mode == 3'd4);
    wire  std_op_start  = op_start && (op_mode != 3'd4);

    reg        final_we;
    reg [9:0]  final_waddr;
    reg signed [11:0] final_wdata;
    wire [9:0] final_raddr;
    
    // Config Wires
    wire [3:0]  cfg_max_mat;
    wire signed [11:0] cfg_val_min;
    wire signed [11:0] cfg_val_max;
    wire [7:0]  cfg_tmr_val;

    always @(*) begin
        if (mem_we_fsm) begin
            final_we    = 1'b1;
            final_waddr = mem_addr_fsm;
            final_wdata = mem_wdata_fsm;
        end else if (mem_we_rng) begin
            final_we    = 1'b1;
            final_waddr = mem_addr_rng;
            final_wdata = mem_wdata_rng;
        end else if (mem_we_op) begin
            final_we    = 1'b1;
            final_waddr = mem_waddr_op;
            final_wdata = mem_wdata_op;
        end else if (mem_we_conv) begin
            final_we    = 1'b1;
            final_waddr = mem_waddr_conv;
            final_wdata = mem_wdata_conv;
        end else begin
            final_we    = 1'b0;
            final_waddr = 10'd0;
            final_wdata = 12'sd0;
        end
    end

    assign final_raddr = mem_re_conv ? mem_raddr_conv : mem_raddr_op;

    wire u_op_done;
    wire combined_op_done = (op_mode == 3'd4) ? conv_done : u_op_done;

    uart_rx u_rx (
        .clk(clk),
        .rst_n(rst_n),
        .rx(uart_rx_in),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    uart_tx u_tx (
        .clk(clk),
        .rst_n(rst_n),
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .tx(uart_tx_out),
        .tx_busy(tx_busy)
    );

    uart_cmd_parser u_par (
        .clk(clk),
        .rst_n(rst_n),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .parsed_value(parsed_val),
        .value_valid(val_valid),
        .is_negative_out(is_neg),
        .cmd_newline(cmd_nl)
    );

    uart_display u_disp (
        .clk(clk),
        .rst_n(rst_n),
        .tx_busy(tx_busy),
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .start_print(start_print),
        .print_type(print_type),
        .print_value(print_val),
        .print_done(print_done)
    );

    matrix_mem u_mem (
        .clk(clk),
        .we(final_we),
        .w_addr(final_waddr),
        .w_data(final_wdata),
        .r_addr(final_raddr),
        .r_data(mem_rdata)
    );

    rng u_rng_src (
        .clk(clk),
        .rst_n(rst_n),
        .enable(rng_en),
        .random_out(rng_data)
    );

    rand_matrix_gen u_rgen (
        .clk(clk),
        .rst_n(rst_n),
        .start(rng_start),
        .rows(rng_r),
        .cols(rng_c),
        .count(rng_cnt),
        .done(rng_done),
        .rng_enable(rng_en),
        .rng_data(rng_data),
        .mem_we(mem_we_rng),
        .mem_addr(mem_addr_rng),
        .mem_wdata(mem_wdata_rng)
    );

    matrix_op u_op (
        .clk(clk),
        .rst_n(rst_n),
        .start(std_op_start),
        .op_type(op_mode),
        .done(u_op_done),
        .m_dim(op_m),
        .n_dim(op_n),
        .p_dim(op_p),
        .scalar_val(op_scalar),
        .mem_re(),
        .mem_raddr(mem_raddr_op),
        .mem_rdata(mem_rdata),
        .mem_we(mem_we_op),
        .mem_waddr(mem_waddr_op),
        .mem_wdata(mem_wdata_op),
        .addr_a_base(addr_a),
        .addr_b_base(addr_b),
        .addr_c_base(addr_c)
    );

    // ROM Signals
    wire [3:0] rom_row, rom_col, rom_data;

    input_image_rom u_rom (
        .clk(clk),
        .x(rom_row),
        .y(rom_col),
        .data_out(rom_data)
    );

    conv2d u_conv (
        .clk(clk),
        .rst_n(rst_n),
        .start(conv_start),
        .done(conv_done),
        .kernel_addr_base(addr_b),
        .mem_re(mem_re_conv),
        .mem_raddr(mem_raddr_conv),
        .mem_rdata(mem_rdata), // Read Kernel from RAM
        .mem_we(mem_we_conv),
        .mem_waddr(mem_waddr_conv),
        .mem_wdata(mem_wdata_conv),
        .result_addr_base(addr_c),
        .rom_row(rom_row),     // Output to ROM
        .rom_col(rom_col),
        .rom_data(rom_data),   // Input from ROM
        .cycle_count(conv_cycles)
    );

    countdown_timer #(.CLK_FREQ(CLK_FREQ)) u_tmr (
        .clk(clk),
        .rst_n(rst_n),
        .start(tmr_start),
        .init_val(cfg_tmr_val),
        .count(tmr_cnt),
        .timeout(tmr_out)
    );

    led_driver u_led (
        .clk(clk),
        .rst_n(rst_n),
        .error_flag(err_flag),
        .op_running(op_run),
        .config_mode(sw[2]),
        .uart_rx_active(val_valid),
        .uart_tx_active(tx_valid),
        .led(led)
    );

    seg_driver u_seg (
        .clk(clk),
        .rst_n(rst_n),
        .op_char_idx(s_char),
        .countdown_val(tmr_cnt),
        .seg_an(seg_an),
        .seg_seg(seg_seg)
    );

    ctrl_fsm u_ctrl (
        .clk(clk),
        .rst_n(rst_n),
        .sw(sw),
        .btn_confirm(btn[0]),
        .btn_reset(btn[1]),
        .parsed_val(parsed_val),
        .val_valid(val_valid),
        .is_neg(is_neg),
        .cmd_nl(cmd_nl),
        .start_print(start_print),
        .print_type(print_type),
        .print_val(print_val),
        .print_done(print_done),
        .mem_global_we(mem_we_fsm),
        .mem_addr(mem_addr_fsm),
        .mem_wdata(mem_wdata_fsm),
        .mem_rdata(mem_rdata),
        .op_start(op_start),
        .op_mode(op_mode),
        .op_done(combined_op_done),
        .op_m(op_m),
        .op_n(op_n),
        .op_p(op_p),
        .op_scalar(op_scalar),
        .addr_a(addr_a),
        .addr_b(addr_b),
        .addr_c(addr_c),
        .rng_start(rng_start),
        .rng_rows(rng_r),
        .rng_cols(rng_c),
        .rng_cnt(rng_cnt),
        .rng_done(rng_done),
        .timer_start(tmr_start),
        .timer_timeout(tmr_out),
        .error_flag(err_flag),
        .seg_op_char(s_char),
        .op_running(op_run),
        .cfg_max_mat(cfg_max_mat),
        .cfg_val_min(cfg_val_min),
        .cfg_val_max(cfg_val_max),
        .cfg_tmr_val(cfg_tmr_val)
    );

endmodule
