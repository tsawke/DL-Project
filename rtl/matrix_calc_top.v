module matrix_calc_top #(
    parameter CLK_FREQ = 100000000
) (
    input  wire       clk,
    input  wire       rst_n,        // Ego1: P15, HIGH when pressed
    input  wire       uart_rx_in,
    output wire       uart_tx_out,
    input  wire [7:0] sw,
    input  wire [4:0] btn,          // Ego1: Active HIGH when pressed
    output wire [7:0] led,
    output wire [7:0] seg_an,
    output wire [7:0] seg_seg
);

    // =========================================================================
    // Ego1 Button Polarity
    // Ego1 reset button S6 (P15) is ACTIVE LOW (pressed = LOW)
    // Ego1 general buttons S0-S4 are ACTIVE HIGH (pressed = HIGH)
    // =========================================================================
    wire rst_n_internal = rst_n;  // No inversion needed - S6 is already active-low

    // =========================================================================
    // Button Debounce & Edge Detection
    // =========================================================================
    reg [4:0] btn_sync_0, btn_sync_1;
    reg [19:0] btn_cnt [4:0]; // 20-bit counter for ~10ms debounce at 100MHz
    wire [4:0] btn_debounced;
    reg [4:0] btn_prev;
    wire [4:0] btn_rising;
    integer i;

    // Synchronize to clock domain
    always @(posedge clk or negedge rst_n_internal) begin
        if (!rst_n_internal) begin
            btn_sync_0 <= 5'd0;
            btn_sync_1 <= 5'd0;
        end else begin
            btn_sync_0 <= btn;
            btn_sync_1 <= btn_sync_0;
        end
    end

    // Debounce Logic
    genvar j;
    generate
        for (j = 0; j < 5; j = j + 1) begin : gen_debounce
            reg [19:0] cnt;
            reg state;
            
            always @(posedge clk or negedge rst_n_internal) begin
                if (!rst_n_internal) begin
                    cnt <= 20'd0;
                    state <= 1'b0;
                end else begin
                    if (btn_sync_1[j] != state) begin
                        cnt <= cnt + 1;
                        if (cnt == 20'd100000) begin // 1ms at 100MHz
                            state <= btn_sync_1[j];
                            cnt <= 20'd0;
                        end
                    end else begin
                        cnt <= 20'd0;
                    end
                end
            end
            assign btn_debounced[j] = state;
        end
    endgenerate

    // Edge Detection
    always @(posedge clk or negedge rst_n_internal) begin
        if (!rst_n_internal)
            btn_prev <= 5'b0;
        else
            btn_prev <= btn_debounced;
    end
    
    assign btn_rising = btn_debounced & ~btn_prev;

    wire [7:0]  rx_data, tx_data;
    wire        rx_valid, tx_valid, tx_busy;

    wire [31:0] parsed_val;
    wire        val_valid, is_neg, cmd_nl;

    wire        start_print, print_done;
    wire [3:0]  print_type;
    wire [31:0] print_val;

    wire        mem_we_fsm, mem_we_rng, mem_we_op, mem_re_op;
    wire [9:0]  mem_addr_fsm, mem_addr_rng, mem_raddr_op, mem_waddr_op;
    wire signed [11:0] mem_wdata_fsm, mem_wdata_rng, mem_wdata_op, mem_rdata;

    wire        rng_start, rng_done, rng_en;
    wire [7:0]  rng_data;
    wire [2:0]  rng_r, rng_c;
    wire [1:0]  rng_cnt;
    wire [9:0]  rng_slot_addr_0, rng_slot_addr_1;

    wire        op_start, op_done;
    wire [2:0]  op_mode, op_m, op_n, op_p;
    wire signed [11:0] op_scalar;
    wire [9:0]  addr_a, addr_b, addr_c;

    wire        tmr_start, tmr_out;
    wire [7:0]  tmr_val = 8'd10;
    wire [7:0]  tmr_cnt;

    wire        err_flag, op_run;
    wire [3:0]  s_char;
    wire [3:0]  seg_dim_m, seg_dim_n;  // Matrix dimensions for display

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

    // Read address selection: FSM reads (display), op reads, conv reads
    // Note: FSM uses mem_addr_fsm for both read and write
    // When FSM is not writing (mem_we_fsm=0), it might be reading
    // FIX: Use mem_re_op to select op read address during matrix operations
    assign final_raddr = mem_re_conv ? mem_raddr_conv : 
                         (mem_we_op || mem_re_op) ? mem_raddr_op : 
                         mem_addr_fsm;  // Default to FSM address for display reads

    wire u_op_done;
    wire combined_op_done = (op_mode == 3'd4) ? conv_done : u_op_done;

    uart_rx u_rx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .rx(uart_rx_in),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    uart_tx u_tx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .tx(uart_tx_out),
        .tx_busy(tx_busy)
    );

    uart_cmd_parser u_par (
        .clk(clk),
        .rst_n(rst_n_internal),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .parsed_value(parsed_val),
        .value_valid(val_valid),
        .is_negative_out(is_neg),
        .cmd_newline(cmd_nl)
    );

    uart_display u_disp (
        .clk(clk),
        .rst_n(rst_n_internal),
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
        .rst_n(rst_n_internal),
        .enable(rng_en),
        .random_out(rng_data)
    );

    rand_matrix_gen u_rgen (
        .clk(clk),
        .rst_n(rst_n_internal),
        .start(rng_start),
        .rows(rng_r),
        .cols(rng_c),
        .count(rng_cnt),
        .val_min(cfg_val_min),
        .val_max(cfg_val_max),
        .slot_addr_0(rng_slot_addr_0),
        .slot_addr_1(rng_slot_addr_1),
        .done(rng_done),
        .rng_enable(rng_en),
        .rng_data(rng_data),
        .mem_we(mem_we_rng),
        .mem_addr(mem_addr_rng),
        .mem_wdata(mem_wdata_rng)
    );

    matrix_op u_op (
        .clk(clk),
        .rst_n(rst_n_internal),
        .start(std_op_start),
        .op_type(op_mode),
        .done(u_op_done),
        .m_dim(op_m),
        .n_dim(op_n),
        .p_dim(op_p),
        .scalar_val(op_scalar),
        .mem_re(mem_re_op),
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
        .rst_n(rst_n_internal),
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
        .rst_n(rst_n_internal),
        .start(tmr_start),
        .init_val(cfg_tmr_val),
        .count(tmr_cnt),
        .timeout(tmr_out)
    );

    // Debug: FSM state wire
    wire [5:0] debug_fsm_state;

    led_driver u_led (
        .clk(clk),
        .rst_n(rst_n_internal),
        .error_flag(err_flag),
        .op_running(op_run),
        .config_mode(sw[7]),
        .uart_rx_active(val_valid),
        .uart_tx_active(tx_valid),
        .btn_confirm_debug(btn[0]),     // Debug: raw button
        .btn_reset_debug(btn[1]),       // Debug: raw button
        .fsm_state_debug(debug_fsm_state), // Debug: FSM state
        .sw_debug(sw[7:5]),             // Debug: raw switch values
        .led(led)
    );

    /* 
    // DEBUG OVERRIDE REMOVED
    assign led = {btn_debounced[0], btn_rising[0], debug_fsm_state[5:0]};
    */

    seg_driver u_seg (
        .clk(clk),
        .rst_n(rst_n_internal),
        .op_char_idx(s_char),
        .dim_m(seg_dim_m),
        .dim_n(seg_dim_n),
        .seg_an(seg_an),
        .seg_seg(seg_seg)
    );

    ctrl_fsm u_ctrl (
        .clk(clk),
        .rst_n(rst_n_internal),
        .sw(sw),
        .btn_confirm(btn_rising[0]),  // Use edge-detected signal
        .btn_reset(btn_rising[1]),    // Use edge-detected signal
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
        .rng_slot_addr_0(rng_slot_addr_0),
        .rng_slot_addr_1(rng_slot_addr_1),
        .rng_done(rng_done),
        .timer_start(tmr_start),
        .timer_timeout(tmr_out),
        .timer_val(tmr_cnt),
        .error_flag(err_flag),
        .seg_op_char(s_char),
        .seg_dim_m(seg_dim_m),
        .seg_dim_n(seg_dim_n),
        .op_running(op_run),
        .cfg_max_mat(cfg_max_mat),
        .cfg_val_min(cfg_val_min),
        .cfg_val_max(cfg_val_max),
        .cfg_tmr_val(cfg_tmr_val),
        .debug_state(debug_fsm_state)
    );

endmodule
