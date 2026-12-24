// ============================================================================
// Matrix Calculator Top-Level Module
// ============================================================================
// This is the main entry point for the FPGA implementation. It connects:
// 1. Physical I/O (Buttons, Switches, LEDs, UART)
// 2. Central Control FSM (ctrl_fsm)
// 3. Matrix Memory (matrix_mem)
// 4. Processing Units (matrix_op for ALU, conv2d for Convolution, RNG)
// 5. Display Drivers (7-Segment, UART Display)
//
// It handles clock domain crossing (simple sync), debouncing, and memory
// arbitration between multiple masters (FSM, RNG, ALU, Conv).
// ============================================================================
module matrix_calc_top #(
    parameter CLK_FREQ = 100000000 // System Clock Frequency (100MHz default)
) (
    input  wire       clk,          // System 100MHz Clock
    input  wire       rst_n,        // Active-Low Reset (EGO1 P15, active low functionality)
    input  wire       uart_rx_in,   // UART Receive Line
    output wire       uart_tx_out,  // UART Transmit Line
    input  wire [7:0] sw,           // 8 Slide Switches
    input  wire [4:0] btn,          // 5 Push Buttons (Active HIGH)
    output wire [7:0] led,          // 8 LEDs for status/debug
    output wire [7:0] seg_an,       // 7-Segment Anodes
    output wire [7:0] seg_seg       // 7-Segment Cathodes
);

    // =========================================================================
    // Ego1 Button Polarity
    // Ego1 reset button S6 (P15) is ACTIVE LOW (pressed = LOW)
    // Ego1 general buttons S0-S4 are ACTIVE HIGH (pressed = HIGH)
    // =========================================================================
    wire rst_n_internal = rst_n;  // No inversion needed - S6 is already active-low

    // =========================================================================
    // Button Logic: Synchronization, Debounce, and Edge Detection
    // =========================================================================
    // 1. Synchronization: Double-flop to prevent metastability.
    // 2. Debounce: 1ms filter to ignore mechanical chatter.
    // 3. Edge Detection: Generate single-cycle pulse on rising edge (Press).
    
    reg [4:0] btn_sync_0, btn_sync_1;
    reg [19:0] btn_cnt [4:0]; // 20-bit counter for ~10ms debounce at 100MHz
    wire [4:0] btn_debounced;
    reg [4:0] btn_prev;
    wire [4:0] btn_rising;
    integer i;

    // 1. Synchronize Asynchronous Button Inputs
    always @(posedge clk or negedge rst_n_internal) begin
        if (!rst_n_internal) begin
            btn_sync_0 <= 5'd0;
            btn_sync_1 <= 5'd0;
        end else begin
            btn_sync_0 <= btn;
            btn_sync_1 <= btn_sync_0;
        end
    end

    // 2. Debounce Logic (Approx 1ms stable time required)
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
                        if (cnt == 20'd100000) begin // 1ms thresh (100MHz * 1ms)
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

    // 3. Rising Edge Detection
    always @(posedge clk or negedge rst_n_internal) begin
        if (!rst_n_internal)
            btn_prev <= 5'b0;
        else
            btn_prev <= btn_debounced;
    end
    
    assign btn_rising = btn_debounced & ~btn_prev;

    // =========================================================================
    // Internal Signals
    // =========================================================================
    // UART & Command Parsing
    wire [7:0]  rx_data, tx_data;
    wire        rx_valid, tx_valid, tx_busy;
    wire [31:0] parsed_val;
    wire        val_valid, is_neg, cmd_nl;
    wire        start_print, print_done;
    wire [3:0]  print_type;
    wire [31:0] print_val;

    // Memory Access Buses (12-bit addresses for 4096-word memory)
    wire        mem_we_fsm, mem_we_rng, mem_we_op, mem_re_op;
    wire [11:0] mem_addr_fsm, mem_addr_rng, mem_raddr_op, mem_waddr_op;
    wire signed [11:0] mem_wdata_fsm, mem_wdata_rng, mem_wdata_op, mem_rdata;

    // RNG Signals
    wire        rng_start, rng_done, rng_en;
    wire [7:0]  rng_data;
    wire [2:0]  rng_r, rng_c;
    wire [1:0]  rng_cnt;
    wire [11:0] rng_slot_addr_0, rng_slot_addr_1;


    // Operation Control Signals
    wire        op_start, op_done;
    wire        u_op_done;           // Done signal from matrix_op module
    wire        combined_op_done;    // Combined done signal (matrix_op OR conv2d)
    wire [2:0]  op_mode, op_m, op_n, op_p;
    wire signed [11:0] op_scalar;
    wire [11:0] addr_a, addr_b, addr_c;

    // Peripherals (Timer, LED, Seg)
    wire        tmr_start, tmr_out;
    wire [7:0]  tmr_val = 8'd10;
    wire [7:0]  tmr_cnt;
    wire        err_flag, op_run;
    wire [3:0]  s_char;
    wire [3:0]  seg_dim_m, seg_dim_n;

    // Convolution Accelerator Signals
    wire        conv_start, conv_done;
    wire        mem_we_conv, mem_re_conv;
    wire [11:0] mem_raddr_conv, mem_waddr_conv;
    wire signed [11:0] mem_wdata_conv;
    wire [31:0] conv_cycles;
    
    // Conv cycles display signals
    wire        conv_mode;
    wire [15:0] conv_cycles_display;

    // Operation Type Decoding
    assign conv_start   = op_start && (op_mode == 3'd4);
    wire  std_op_start  = op_start && (op_mode != 3'd4);
    
    // Combined Operation Done Signal - Defined below at line 207 using mux logic
    // (removed duplicate OR-based assignment that was causing bugs)

    // =========================================================================
    // Memory Master Arbitration
    // =========================================================================
    // Priority Mux to control Write Access to shared Matrix Memory.
    // Order: FSM (Highest) > RNG > Matrix Op > Convolution (Lowest)
    // Note: FSM writes during Input/Config. RNG writes during Gen. Ops/Conv write results.
    // These phases are mutually exclusive by FSM design, so priority is technically safe.
    
    reg        final_we;
    reg [11:0]  final_waddr;
    reg signed [11:0] final_wdata;
    wire [11:0] final_raddr;
    
    // Config Signals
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
            final_waddr = 12'd0;
            final_wdata = 12'sd0;
        end
    end

    // Read Address Arbitration
    // Priority: Convolution Read > Operation Read > FSM Read
    // FSM Read is default for display and idle states.
    assign final_raddr = mem_re_conv ? mem_raddr_conv : 
                         (mem_we_op || mem_re_op) ? mem_raddr_op : 
                         mem_addr_fsm;

    wire u_op_done;
    wire combined_op_done = (op_mode == 3'd4) ? conv_done : u_op_done;

    // =========================================================================
    // UART Subsystem
    // =========================================================================
    
    // UART Receiver (Physical Layer)
    uart_rx u_rx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .rx(uart_rx_in),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    // UART Transmitter (Physical Layer)
    uart_tx u_tx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .tx(uart_tx_out),
        .tx_busy(tx_busy)
    );

    // Command Parser (ASCII -> Integer)
    // Converts incoming decimal strings to signed 32-bit integers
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

    // UART Display Driver (Integer -> ASCII)
    // Formats and prints numbers, strings, and matrices to serial output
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

    // =========================================================================
    // Memory & Random Number Generation
    // =========================================================================

    // Shared Matrix Memory (Dual Port RAM)
    // Stores all 16 slot matrices
    matrix_mem u_mem (
        .clk(clk),
        .we(final_we),
        .w_addr(final_waddr),
        .w_data(final_wdata),
        .r_addr(final_raddr),
        .r_data(mem_rdata)
    );

    // Pseudo-Random Number Generator Source (LFSR)
    rng u_rng_src (
        .clk(clk),
        .rst_n(rst_n_internal),
        .enable(rng_en),
        .random_out(rng_data)
    );

    // Matrix Generation Controller
    // Fills allocated slots with random values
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

    // =========================================================================
    // Core Operations (ALU & Accelerator)
    // =========================================================================

    // Matrix Arithmetic Logic Unit (Add, Mult, Scalar, Transpose)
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

    // Data Source for Convolution (Fixed Image)
    // ROM Signals
    wire [3:0] rom_row, rom_col, rom_data;

    input_image_rom u_rom (
        .clk(clk),
        .x(rom_row),
        .y(rom_col),
        .data_out(rom_data)
    );

    // Convolution Accelerator
    // Performs 2D convolution on image from ROM with kernel from Matrix Memory
    conv2d u_conv (
        .clk(clk),
        .rst_n(rst_n_internal),
        .start(conv_start),
        .done(conv_done),
        .kernel_addr_base(addr_b),
        .mem_re(mem_re_conv),
        .mem_raddr(mem_raddr_conv),
        .mem_rdata(mem_rdata), // Read Kernel from RAM Base Address
        .mem_we(mem_we_conv),
        .mem_waddr(mem_waddr_conv),
        .mem_wdata(mem_wdata_conv),
        .result_addr_base(addr_c),
        .rom_row(rom_row),     // Request Row from ROM
        .rom_col(rom_col),     // Request Col from ROM
        .rom_data(rom_data),   // Receive Data from ROM
        .cycle_count(conv_cycles)
    );

    // =========================================================================
    // Peripheral Controllers
    // =========================================================================
    
    // User Inactivity Timer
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

    // LED Status Driver
    led_driver u_led (
        .clk(clk),
        .rst_n(rst_n_internal),
        .error_flag(err_flag),
        .op_running(op_run),
        .config_mode(sw[7]),
        .uart_rx_active(val_valid),
        .uart_tx_active(tx_valid),
        .btn_confirm_debug(btn[0]),     // Debug signal
        .btn_reset_debug(btn[1]),       // Debug signal
        .fsm_state_debug(debug_fsm_state),
        .sw_debug(sw[7:5]),             // Debug signal
        .led(led)
    );

    /* 
    // DEBUG OVERRIDE REMOVED
    assign led = {btn_debounced[0], btn_rising[0], debug_fsm_state[5:0]};
    */

    // 7-Segment Display Driver (Multiplexed)
    // Shows current operation character and matrix dimensions
    seg_driver u_seg (
        .clk(clk),
        .rst_n(rst_n_internal),
        .op_char_idx(s_char),
        .dim_m(seg_dim_m),
        .dim_n(seg_dim_n),
        .conv_mode(conv_mode),
        .conv_cycles(conv_cycles_display),
        .seg_an(seg_an),
        .seg_seg(seg_seg)
    );

    // =========================================================================
    // Central Control
    // =========================================================================
    // Finite State Machine orchestrating the entire system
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
        .conv_mode(conv_mode),
        .conv_cycles_display(conv_cycles_display),
        .conv_cycles_in(conv_cycles),
        .cfg_max_mat(cfg_max_mat),
        .cfg_val_min(cfg_val_min),
        .cfg_val_max(cfg_val_max),
        .cfg_tmr_val(cfg_tmr_val),
        .debug_state(debug_fsm_state)
    );

endmodule
