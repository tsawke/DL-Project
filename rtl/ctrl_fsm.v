module ctrl_fsm (
    input  wire              clk,
    input  wire              rst_n,

    input  wire [7:0]        sw,
    input  wire              btn_confirm,
    input  wire              btn_reset,

    input  wire [31:0]       parsed_val,
    input  wire              val_valid,
    input  wire              is_neg,
    input  wire              cmd_nl,

    output reg               start_print,
    output reg  [3:0]        print_type,
    output reg  [31:0]       print_val,
    input  wire              print_done,

    output reg               mem_global_we,
    output reg  [9:0]        mem_addr,
    output reg  signed [11:0] mem_wdata,
    input  wire signed [11:0] mem_rdata,

    output reg               op_start,
    output reg  [2:0]        op_mode,
    input  wire              op_done,

    output reg  [2:0]        op_m,
    output reg  [2:0]        op_n,
    output reg  [2:0]        op_p,
    output reg  signed [11:0] op_scalar,

    output reg  [9:0]        addr_a,
    output reg  [9:0]        addr_b,
    output reg  [9:0]        addr_c,

    output reg               rng_start,
    output reg  [2:0]        rng_rows,
    output reg  [2:0]        rng_cols,
    output reg  [1:0]        rng_cnt,
    input  wire              rng_done,

    output reg               timer_start,
    input  wire              timer_timeout,

    output reg               error_flag,
    output reg  [3:0]        seg_op_char,
    output wire [2:0]        seg_dim_m,    // Matrix rows for display
    output wire [2:0]        seg_dim_n,    // Matrix columns for display
    output reg               op_running,
    output reg  [3:0]        cfg_max_mat,
    output reg  signed [11:0] cfg_val_min,
    output reg  signed [11:0] cfg_val_max,
    output reg  [7:0]        cfg_tmr_val,
    output wire [4:0]        debug_state   // Debug: current FSM state
);

    localparam S_RESET            = 5'd0;
    localparam S_MAIN_MENU        = 5'd1;
    localparam S_MODE_DECODE      = 5'd2;

    localparam S_IN_WAIT_DIM      = 5'd3;
    localparam S_IN_WAIT_DATA     = 5'd4;
    localparam S_IN_SAVE          = 5'd5;
    localparam S_IN_DONE          = 5'd6;

    localparam S_GEN_WAIT_SPEC    = 5'd7;
    localparam S_GEN_RUN          = 5'd8;
    localparam S_GEN_DONE         = 5'd9;

    localparam S_DISP_WAIT_QUERY  = 5'd10;
    localparam S_DISP_OUTPUT      = 5'd11;
    localparam S_DISP_DONE        = 5'd12;

    localparam S_OP_SELECT_TYPE   = 5'd13;
    localparam S_OP_SHOW_STOCK    = 5'd14;
    localparam S_OP_OPERAND_SELECT= 5'd15;
    localparam S_OP_CHECK         = 5'd16;
    localparam S_ERROR            = 5'd17;
    localparam S_COUNTDOWN        = 5'd18;
    localparam S_TIMEOUT          = 5'd19;
    localparam S_EXECUTE_OP       = 5'd20;
    localparam S_SHOW_RESULT      = 5'd21;
    localparam S_BACK_TO_MENU     = 5'd22;
    localparam S_CFG_WAIT         = 5'd23;
    localparam S_CFG_APPLY        = 5'd24;
    localparam S_CFG_DONE         = 5'd25;
    localparam S_SHOW_READ_WAIT   = 5'd26;  // Wait for memory read in SHOW_RESULT
    localparam S_DISP_READ_WAIT   = 5'd27;  // Wait for memory read in DISP_OUTPUT
    localparam S_DISP_LATCH       = 5'd28;  // Extra cycle to latch data
    localparam S_SHOW_LATCH       = 5'd29;  // Extra cycle to latch data
    localparam S_DISP_DELIM       = 5'd30;  // Wait for delimiter print in DISP
    localparam S_SHOW_DELIM       = 5'd31;  // Wait for delimiter print in SHOW

    localparam OP_TRANSPOSE       = 3'd0;
    localparam OP_ADD             = 3'd1;
    localparam OP_SCALAR          = 3'd2;
    localparam OP_MATMULT         = 3'd3;

    localparam [9:0] SLOT0_BASE   = 10'd0;
    localparam [9:0] SLOT1_BASE   = 10'd32;
    localparam [9:0] SLOT2_BASE   = 10'd64;

    reg [4:0] state;
    assign debug_state = state;  // Expose state for debugging
    reg [2:0] mode_sel;

    reg [2:0] dim_m;
    reg [2:0] dim_n;
    assign seg_dim_m = dim_m;  // Export for seven-segment display
    assign seg_dim_n = dim_n;  // Export for seven-segment display
    reg signed [11:0] elements [0:24];
    reg [4:0] elem_count;

    // Slot Dimensions Tracking
    reg [2:0] slot0_m, slot0_n;
    reg [2:0] slot1_m, slot1_n;
    
    // Matrix ID System
    reg [7:0] slot0_id;       // Matrix ID for slot 0
    reg [7:0] slot1_id;       // Matrix ID for slot 1
    reg [7:0] next_matrix_id; // Global sequential ID counter

    reg [1:0] current_slot;
    reg [1:0] gen_param_idx;
    
    // Display/Print state
    reg [6:0] print_idx;   // Index for printing matrix elements (7 bits for conv 8x10=80)
    reg [3:0] print_row;   // 4 bits for conv output rows (up to 8)
    reg [3:0] print_col;   // 4 bits for conv output cols (up to 10)
    reg       print_busy;  // Waiting for print_done
    reg       is_conv;     // Flag for convolution mode (8x10 output)
    reg       header_printed;  // Flag: matrix ID header has been printed

    // Config buffering
    reg [1:0] cfg_idx;
    reg [3:0] next_max_mat;
    reg signed [11:0] next_val_min;
    reg signed [11:0] next_val_max;
    reg [7:0] next_tmr_val;

    // Single-line input buffer (max 25 elements + 2 dims)
    reg signed [11:0] input_buffer [0:26];  // Buffer for entire line
    reg [4:0] input_idx;                    // Current input index (0=M, 1=N, 2+=elements)
    reg       line_started;                 // Flag: first value received

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_RESET;
            error_flag   <= 1'b0;
            op_running   <= 1'b0;
            current_slot <= 2'd0;
            seg_op_char  <= 4'd0;
            start_print  <= 1'b0;
            mem_global_we<= 1'b0;
            op_start     <= 1'b0;
            rng_start    <= 1'b0;
            timer_start  <= 1'b0;
            dim_m        <= 3'd0;
            dim_n        <= 3'd0;
            elem_count   <= 5'd0;
            rng_rows     <= 3'd0;
            rng_cols     <= 3'd0;
            rng_cnt      <= 2'd0;
            op_m         <= 3'd0;
            op_n         <= 3'd0;
            op_p         <= 3'd0;
            op_scalar    <= 12'sd0;
            addr_a       <= SLOT0_BASE;
            addr_b       <= SLOT1_BASE;
            addr_c       <= SLOT2_BASE;
            gen_param_idx<= 2'd0;
            
            // Print state defaults
            print_idx    <= 7'd0;
            print_row    <= 4'd0;
            print_col    <= 4'd0;
            print_busy   <= 1'b0;
            is_conv      <= 1'b0;
            header_printed <= 1'b0;
            
            // Config Defaults
            cfg_max_mat  <= 4'd2;
            slot0_m      <= 3'd0;
            slot0_n      <= 3'd0;
            slot1_m      <= 3'd0;
            slot1_n      <= 3'd0;
            cfg_val_min  <= 12'sd0;
            cfg_val_max  <= 12'sd9;
            cfg_tmr_val  <= 8'd10;
            cfg_idx      <= 2'd0;
            input_idx    <= 5'd0;
            line_started <= 1'b0;
            
            // Matrix ID defaults
            slot0_id       <= 8'd0;
            slot1_id       <= 8'd0;
            next_matrix_id <= 8'd1;
        end else begin
            start_print   <= 1'b0;
            op_start      <= 1'b0;
            rng_start     <= 1'b0;
            timer_start   <= 1'b0;
            mem_global_we <= 1'b0;

            case (state)
                S_RESET: begin
                    state        <= S_MAIN_MENU;
                    current_slot <= 2'd0;
                    dim_m        <= 3'd0;
                    dim_n        <= 3'd0;
                    elem_count   <= 5'd0;
                end

                S_MAIN_MENU: begin
                    if (btn_confirm) begin
                        mode_sel <= sw[7:5];
                        state    <= S_MODE_DECODE;
                    end
                end

                S_MODE_DECODE: begin
                    case (mode_sel)
                        3'd0: begin
                            dim_m      <= 3'd0;
                            dim_n      <= 3'd0;
                            elem_count <= 5'd0;
                            state      <= S_IN_WAIT_DIM;
                        end
                        3'd1: begin
                            gen_param_idx <= 2'd0;
                            state         <= S_GEN_WAIT_SPEC;
                        end
                        3'd2: state <= S_DISP_WAIT_QUERY;
                        3'd3: state <= S_OP_SELECT_TYPE;
                        3'd4: begin // Config Mode
                            cfg_idx <= 2'd0;
                            state   <= S_CFG_WAIT;
                        end
                        default: state <= S_MAIN_MENU;
                    endcase
                end

                S_IN_WAIT_DIM: begin
                    // Single-line input: M N e1 e2 e3 ... (all on one line)
                    // Collect all values until newline
                    if (val_valid) begin
                        input_buffer[input_idx] <= parsed_val[11:0];
                        input_idx <= input_idx + 1;
                        line_started <= 1'b1;
                        error_flag <= 1'b0;  // Clear error on new input
                    end
                    
                    // On newline: validate and process entire line
                    if (cmd_nl && line_started) begin
                        // Need at least 2 values (M and N)
                        if (input_idx < 5'd2) begin
                            error_flag   <= 1'b1;
                            input_idx    <= 5'd0;
                            line_started <= 1'b0;
                        end else begin
                            // Extract dimensions
                            dim_m <= input_buffer[0][2:0];
                            dim_n <= input_buffer[1][2:0];
                            state <= S_IN_WAIT_DATA;
                        end
                    end
                end

                S_IN_WAIT_DATA: begin
                    // Validate dimensions (1-5)
                    if (dim_m < 3'd1 || dim_m > 3'd5 || dim_n < 3'd1 || dim_n > 3'd5) begin
                        error_flag   <= 1'b1;
                        input_idx    <= 5'd0;
                        line_started <= 1'b0;
                        state        <= S_IN_WAIT_DIM;  // Wait for re-input
                    end else begin
                        // Validate all element values (0-9)
                        // Elements start at input_buffer[2]
                        error_flag <= 1'b0;
                        for (i = 0; i < 25; i = i + 1) begin
                            if (i < dim_m * dim_n) begin
                                if (i + 2 < input_idx) begin
                                    // Value exists in buffer - validate
                                    if (input_buffer[i + 2] > 12'sd9 || input_buffer[i + 2] < 12'sd0) begin
                                        error_flag <= 1'b1;
                                    end
                                    elements[i] <= input_buffer[i + 2];
                                end else begin
                                    // Missing value - pad with 0
                                    elements[i] <= 12'sd0;
                                end
                            end
                        end
                        elem_count <= dim_m * dim_n;
                        
                        // Check if any validation error
                        if (error_flag) begin
                            input_idx    <= 5'd0;
                            line_started <= 1'b0;
                            state        <= S_IN_WAIT_DIM;  // Wait for re-input
                        end else begin
                            state <= S_IN_SAVE;
                        end
                    end
                end

                S_IN_SAVE: begin
                    if (elem_count > 0) begin
                        mem_addr      <= ({current_slot,5'd0}) + (elem_count - 5'd1);
                        mem_wdata     <= elements[elem_count - 5'd1];
                        mem_global_we <= 1'b1;
                        elem_count    <= elem_count - 5'd1;
                    end else begin
                        if (current_slot == 2'd0) begin
                            slot0_m  <= dim_m;
                            slot0_n  <= dim_n;
                            slot0_id <= next_matrix_id;
                            next_matrix_id <= next_matrix_id + 1;
                        end else if (current_slot == 2'd1) begin
                            slot1_m  <= dim_m;
                            slot1_n  <= dim_n;
                            slot1_id <= next_matrix_id;
                            next_matrix_id <= next_matrix_id + 1;
                        end
                        
                        // Reset input state for next matrix
                        input_idx    <= 5'd0;
                        line_started <= 1'b0;
                        
                        if (current_slot < (cfg_max_mat - 1)) // Enforce max matrices
                            current_slot <= current_slot + 1;
                        state <= S_IN_DONE;
                    end
                end

                S_IN_DONE: begin
                    state <= S_MAIN_MENU;
                end

                S_GEN_WAIT_SPEC: begin
                    if (val_valid) begin
                        case (gen_param_idx)
                            2'd0: begin
                                // Validate rows: 1-5
                                if (parsed_val[2:0] < 3'd1 || parsed_val[2:0] > 3'd5) begin
                                    error_flag <= 1'b1;
                                end else begin
                                    error_flag    <= 1'b0;
                                    rng_rows      <= parsed_val[2:0];
                                    dim_m         <= parsed_val[2:0];
                                    gen_param_idx <= 2'd1;
                                end
                            end
                            2'd1: begin
                                // Validate cols: 1-5
                                if (parsed_val[2:0] < 3'd1 || parsed_val[2:0] > 3'd5) begin
                                    error_flag <= 1'b1;
                                end else begin
                                    error_flag    <= 1'b0;
                                    rng_cols      <= parsed_val[2:0];
                                    dim_n         <= parsed_val[2:0];
                                    gen_param_idx <= 2'd2;
                                end
                            end
                            2'd2: begin
                                rng_cnt       <= parsed_val[1:0];
                                gen_param_idx <= 2'd0;
                                state         <= S_GEN_RUN;
                            end
                        endcase
                    end
                end

                S_GEN_RUN: begin
                    rng_start <= 1'b1;
                    if (rng_done)
                        state <= S_GEN_DONE;
                end

                S_GEN_DONE: begin
                    // Save slot dimensions and assign IDs for generated matrices
                    // rng_cnt was the number of matrices to generate (1 or 2)
                    slot0_m <= rng_rows;
                    slot0_n <= rng_cols;
                    slot0_id <= next_matrix_id;
                    if (rng_cnt >= 2'd2) begin
                        slot1_m <= rng_rows;
                        slot1_n <= rng_cols;
                        slot1_id <= next_matrix_id + 1;
                        next_matrix_id <= next_matrix_id + 2;
                    end else begin
                        next_matrix_id <= next_matrix_id + 1;
                    end
                    state <= S_MAIN_MENU;
                end

                S_DISP_WAIT_QUERY: begin
                    // Initialize print state for display
                    print_idx <= 7'd0;
                    print_row <= 4'd0;
                    print_col <= 4'd0;
                    print_busy <= 1'b0;
                    header_printed <= 1'b0;  // Need to print header
                    // Reset to Slot 0
                    current_slot <= 2'd0;
                    dim_m <= slot0_m;
                    dim_n <= slot0_n;
                    // Set first address immediately
                    mem_addr <= SLOT0_BASE;
                    state <= S_DISP_READ_WAIT;
                end

                S_DISP_OUTPUT: begin
                    // Called after printing a value. Wait for value print done.
                    if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Check if we need newline (end of row)
                        if (print_col + 1 >= dim_n) begin
                            // Print newline
                            start_print <= 1'b1;
                            print_type <= 4'd3; // Newline
                        end else begin
                            // Print space
                            start_print <= 1'b1;
                            print_type <= 4'd4; // Space
                        end
                        print_busy <= 1'b1;
                        state <= S_DISP_DELIM;
                    end
                end

                S_DISP_DELIM: begin
                    // Wait for delimiter print done
                    if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        print_idx <= print_idx + 1;
                        
                        // Handle row counter
                        if (print_col + 1 >= {1'b0, dim_n}) begin
                            print_col <= 4'd0;
                            print_row <= print_row + 1;
                        end

                        // Check if more elements to print
                        if (print_idx + 1 < dim_m * dim_n) begin
                            mem_addr <= (current_slot == 2'd0 ? SLOT0_BASE : SLOT1_BASE) + print_idx + 1;
                            state <= S_DISP_READ_WAIT;
                        end else begin
                            state <= S_DISP_DONE;
                        end
                    end
                end
                
                S_DISP_READ_WAIT: begin
                    // Print matrix ID header first if not already printed
                    if (!header_printed) begin
                        if (!print_busy) begin
                            // Start printing header
                            start_print <= 1'b1;
                            print_type <= 4'd6;  // TYPE_HEADER: prints "M#X:"
                            // Use slot ID for header
                            print_val <= {24'd0, (current_slot == 2'd0) ? slot0_id : slot1_id};
                            print_busy <= 1'b1;
                        end else if (print_done) begin
                            // Header print completed
                            header_printed <= 1'b1;
                            print_busy <= 1'b0;
                            start_print <= 1'b0;
                        end
                    end else begin
                        // Header already printed, proceed to read memory
                        // Wait one cycle for RAM access then go to latch
                        state <= S_DISP_LATCH;
                    end
                end

                S_DISP_LATCH: begin
                    // Memory data is now valid
                    start_print <= 1'b1;
                    print_type <= 4'd2; // Signed decimal
                    print_val <= {{20{mem_rdata[11]}}, mem_rdata}; // Sign extend
                    print_busy <= 1'b1;
                    state <= S_DISP_OUTPUT;
                end

                S_DISP_DONE: begin
                    // Check if we need to print Slot 1
                    if (current_slot == 2'd0 && slot1_m > 3'd0) begin
                        // Move to Slot 1
                        current_slot <= 2'd1;
                        dim_m <= slot1_m;
                        dim_n <= slot1_n;
                        mem_addr <= SLOT1_BASE;
                        print_idx <= 7'd0;
                        print_row <= 4'd0;
                        print_col <= 4'd0;
                        header_printed <= 1'b0;  // Reset for Slot 1 header
                        state <= S_DISP_READ_WAIT;
                    end else begin
                        state <= S_MAIN_MENU;
                    end
                end

                S_OP_SELECT_TYPE: begin
                    case (sw[7:5])
                        3'd0: begin op_mode <= OP_TRANSPOSE; seg_op_char <= 4'd1; end
                        3'd1: begin op_mode <= OP_ADD;       seg_op_char <= 4'd2; end
                        3'd2: begin op_mode <= OP_SCALAR;    seg_op_char <= 4'd3; end
                        3'd3: begin op_mode <= OP_MATMULT;   seg_op_char <= 4'd4; end
                        3'd4: begin op_mode <= 3'd4;         seg_op_char <= 4'd5; end
                        default: begin op_mode <= OP_ADD;    seg_op_char <= 4'd0; end
                    endcase
                    if (btn_confirm)
                        state <= S_OP_SHOW_STOCK;
                end

                S_OP_SHOW_STOCK: begin
                    state <= S_OP_OPERAND_SELECT;
                end

                S_OP_OPERAND_SELECT: begin
                    if (val_valid) begin
                        if (op_mode == OP_SCALAR)
                            op_scalar <= parsed_val[11:0];
                        state <= S_OP_CHECK;
                    end
                    if (btn_confirm)
                        state <= S_OP_CHECK;
                end

                S_OP_CHECK: begin
                    // For convolution, output size is 8x10 (fixed)
                    // For other ops, output size is dim_m x dim_n
                    if (op_mode == 3'd4) begin
                        // Convolution: output is 8x10, use flag
                        is_conv <= 1'b1;
                        op_m <= dim_m;  // Keep original for other purposes
                        op_n <= dim_n;
                    end else begin
                        is_conv <= 1'b0;
                        if (op_mode == OP_MATMULT) begin
                            op_m <= slot0_m;
                            op_n <= slot0_n;
                            op_p <= slot1_n;
                        end else begin
                            op_m <= dim_m;
                            op_n <= dim_n;
                            op_p <= dim_n;
                        end
                    end
                    addr_a <= SLOT0_BASE;
                    addr_b <= SLOT1_BASE;
                    addr_c <= SLOT2_BASE;
                    state  <= S_EXECUTE_OP;
                end

                S_EXECUTE_OP: begin
                    op_start   <= 1'b1;
                    op_running <= 1'b1;
                    if (op_done) begin
                        op_running <= 1'b0;
                        op_start   <= 1'b0; // Release control of memory address mux
                        // Initialize print state for result output
                        print_idx  <= 7'd0;
                        print_row  <= 4'd0;
                        print_col  <= 4'd0;
                        print_busy <= 1'b0;
                        // Set first address immediately
                        mem_addr   <= SLOT2_BASE;
                        state      <= S_SHOW_READ_WAIT;
                    end
                end

                S_SHOW_RESULT: begin
                    // Called after printing a value. Wait for value print done.
                    if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Check if we need newline (end of row)
                        // Conv: 10 cols, others: op_n cols
                        if (is_conv) begin
                            if (print_col >= 4'd9) begin
                                start_print <= 1'b1;
                                print_type <= 4'd3; // Newline
                            end else begin
                                start_print <= 1'b1;
                                print_type <= 4'd4; // Space
                            end
                        end else if (op_mode == OP_MATMULT) begin
                            // MatMult result is op_m x op_p
                            if (print_col + 1 >= {1'b0, op_p}) begin
                                start_print <= 1'b1;
                                print_type <= 4'd3; // Newline
                            end else begin
                                start_print <= 1'b1;
                                print_type <= 4'd4; // Space
                            end
                        end else begin
                            if (print_col + 1 >= {1'b0, op_n}) begin
                                start_print <= 1'b1;
                                print_type <= 4'd3; // Newline
                            end else begin
                                start_print <= 1'b1;
                                print_type <= 4'd4; // Space
                            end
                        end
                        print_busy <= 1'b1;
                        state <= S_SHOW_DELIM;
                    end
                end

                S_SHOW_DELIM: begin
                    // Wait for delimiter print done
                    if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        print_idx <= print_idx + 1;
                        
                        // Handle row counter
                        if (is_conv) begin
                            if (print_col >= 4'd9) begin
                                print_col <= 4'd0;
                                print_row <= print_row + 1;
                            end
                            // Check if more elements to print (80 total)
                            if (print_idx < 7'd79) begin
                                mem_addr <= SLOT2_BASE + print_idx + 1;
                                state <= S_SHOW_READ_WAIT;
                            end else begin
                                state <= S_BACK_TO_MENU;
                            end
                        end else if (op_mode == OP_MATMULT) begin
                            // MatMult result is op_m x op_p
                            if (print_col + 1 >= {1'b0, op_p}) begin
                                print_col <= 4'd0;
                                print_row <= print_row + 1;
                            end
                            // Check if more elements to print (op_m * op_p)
                            if (print_idx + 1 < op_m * op_p) begin
                                mem_addr <= SLOT2_BASE + print_idx + 1;
                                state <= S_SHOW_READ_WAIT;
                            end else begin
                                state <= S_BACK_TO_MENU;
                            end
                        end else begin
                            if (print_col + 1 >= {1'b0, op_n}) begin
                                print_col <= 4'd0;
                                print_row <= print_row + 1;
                            end
                            // Check if more elements to print
                            if (print_idx + 1 < op_m * op_n) begin
                                mem_addr <= SLOT2_BASE + print_idx + 1;
                                state <= S_SHOW_READ_WAIT;
                            end else begin
                                state <= S_BACK_TO_MENU;
                            end
                        end
                    end
                end

                S_SHOW_READ_WAIT: begin
                    // Wait one cycle for RAM access
                    state <= S_SHOW_LATCH;
                end

                S_SHOW_LATCH: begin
                    // Memory data is now valid
                    start_print <= 1'b1;
                    print_type <= 4'd2; // Signed decimal
                    print_val <= {{20{mem_rdata[11]}}, mem_rdata};
                    print_busy <= 1'b1;
                    state <= S_SHOW_RESULT;
                end

                S_BACK_TO_MENU: begin
                    state <= S_MAIN_MENU;
                end

                S_ERROR: begin
                    error_flag  <= 1'b1;
                    timer_start <= 1'b1;
                    state       <= S_COUNTDOWN;
                end

                S_COUNTDOWN: begin
                    if (timer_timeout) begin
                        error_flag <= 1'b0;
                        state      <= S_TIMEOUT;
                    end
                    if (btn_confirm) begin
                        error_flag <= 1'b0;
                        state      <= S_MAIN_MENU;
                    end
                end

                S_TIMEOUT: begin
                    state <= S_MAIN_MENU;
                end

                S_CFG_WAIT: begin
                    if (val_valid) begin
                        case (cfg_idx)
                            2'd0: begin
                                next_max_mat <= parsed_val[3:0];
                                cfg_idx <= 2'd1;
                            end
                            2'd1: begin
                                next_val_min <= parsed_val[11:0];
                                if (is_neg) next_val_min <= -parsed_val[11:0];
                                cfg_idx <= 2'd2;
                            end
                            2'd2: begin
                                next_val_max <= parsed_val[11:0];
                                if (is_neg) next_val_max <= -parsed_val[11:0];
                                cfg_idx <= 2'd3;
                            end
                            2'd3: begin
                                next_tmr_val <= parsed_val[7:0];
                                cfg_idx <= 2'd0;
                                state <= S_CFG_APPLY;
                            end
                        endcase
                    end
                end

                S_CFG_APPLY: begin
                    cfg_max_mat <= next_max_mat;
                    cfg_val_min <= next_val_min;
                    cfg_val_max <= next_val_max;
                    cfg_tmr_val <= next_tmr_val;
                    state <= S_CFG_DONE;
                end

                S_CFG_DONE: begin
                    state <= S_MAIN_MENU;
                end

                default: state <= S_MAIN_MENU;
            endcase

            if (state == S_GEN_RUN && rng_start)
                rng_start <= 1'b0;
        end
    end

endmodule
