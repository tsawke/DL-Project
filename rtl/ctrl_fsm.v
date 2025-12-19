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
    output reg               op_running,
    output reg  [3:0]        cfg_max_mat,
    output reg  signed [11:0] cfg_val_min,
    output reg  signed [11:0] cfg_val_max,
    output reg  [7:0]        cfg_tmr_val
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

    localparam OP_TRANSPOSE       = 3'd0;
    localparam OP_ADD             = 3'd1;
    localparam OP_SCALAR          = 3'd2;
    localparam OP_MATMULT         = 3'd3;

    localparam [9:0] SLOT0_BASE   = 10'd0;
    localparam [9:0] SLOT1_BASE   = 10'd32;
    localparam [9:0] SLOT2_BASE   = 10'd64;

    reg [4:0] state;
    reg [2:0] mode_sel;

    reg [2:0] dim_m;
    reg [2:0] dim_n;
    reg signed [11:0] elements [0:24];
    reg [4:0] elem_count;

    reg [1:0] current_slot;
    reg [1:0] gen_param_idx;
    
    // Display/Print state
    reg [4:0] print_idx;   // Index for printing matrix elements
    reg [2:0] print_row;
    reg [2:0] print_col;
    reg       print_busy;  // Waiting for print_done

    // Config buffering
    reg [1:0] cfg_idx;
    reg [3:0] next_max_mat;
    reg signed [11:0] next_val_min;
    reg signed [11:0] next_val_max;
    reg [7:0] next_tmr_val;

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
            print_idx    <= 5'd0;
            print_row    <= 3'd0;
            print_col    <= 3'd0;
            print_busy   <= 1'b0;
            
            // Config Defaults
            cfg_max_mat  <= 4'd2;
            cfg_val_min  <= 12'sd0;
            cfg_val_max  <= 12'sd9;
            cfg_tmr_val  <= 8'd10;
            cfg_idx      <= 2'd0;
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
                        mode_sel <= sw[2:0];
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
                    if (val_valid) begin
                        if (dim_m == 3'd0) begin
                            dim_m <= parsed_val[2:0];
                        end else begin
                            dim_n      <= parsed_val[2:0];
                            elem_count <= 5'd0;
                            state      <= S_IN_WAIT_DATA;
                        end
                    end
                end

                S_IN_WAIT_DATA: begin
                    if (val_valid) begin
                        if (elem_count < 5'd25) begin
                            elements[elem_count] <= parsed_val[11:0]; // Check range against cfg_val_min/max if needed, but sticking to basic
                            elem_count           <= elem_count + 5'd1;
                        end
                    end
                    if (elem_count == dim_m * dim_n && dim_m != 3'd0 && dim_n != 3'd0)
                        state <= S_IN_SAVE;
                end

                S_IN_SAVE: begin
                    if (elem_count > 0) begin
                        mem_addr      <= ({current_slot,5'd0}) + (elem_count - 5'd1);
                        mem_wdata     <= elements[elem_count - 5'd1];
                        mem_global_we <= 1'b1;
                        elem_count    <= elem_count - 5'd1;
                    end else begin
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
                                rng_rows      <= parsed_val[2:0];
                                gen_param_idx <= 2'd1;
                            end
                            2'd1: begin
                                rng_cols      <= parsed_val[2:0];
                                gen_param_idx <= 2'd2;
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
                    state <= S_MAIN_MENU;
                end

                S_DISP_WAIT_QUERY: begin
                    // Initialize print state for display
                    print_idx <= 5'd0;
                    print_row <= 3'd0;
                    print_col <= 3'd0;
                    print_busy <= 1'b0;
                    state <= S_DISP_OUTPUT;
                end

                S_DISP_OUTPUT: begin
                    // Output matrix from slot 0 (current_slot)
                    if (!print_busy) begin
                        if (print_idx < dim_m * dim_n) begin
                            // Set up read address
                            mem_addr <= ({current_slot, 5'd0}) + print_idx;
                            // Trigger print of the value
                            start_print <= 1'b1;
                            print_type <= 4'd2; // Signed decimal
                            print_val <= {{20{mem_rdata[11]}}, mem_rdata}; // Sign extend
                            print_busy <= 1'b1;
                        end else begin
                            state <= S_DISP_DONE;
                        end
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        if (print_col + 1 >= dim_n) begin
                            // End of row, print newline
                            start_print <= 1'b1;
                            print_type <= 4'd3; // Newline
                            print_col <= 3'd0;
                            print_row <= print_row + 1;
                        end else begin
                            // Print space between elements
                            start_print <= 1'b1;
                            print_type <= 4'd4; // Space
                        end
                        print_idx <= print_idx + 1;
                    end
                end

                S_DISP_DONE: begin
                    state <= S_MAIN_MENU;
                end

                S_OP_SELECT_TYPE: begin
                    case (sw[2:0])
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
                    op_m <= dim_m;
                    op_n <= dim_n;
                    op_p <= dim_n;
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
                        // Initialize print state for result output
                        print_idx  <= 5'd0;
                        print_row  <= 3'd0;
                        print_col  <= 3'd0;
                        print_busy <= 1'b0;
                        state      <= S_SHOW_RESULT;
                    end
                end

                S_SHOW_RESULT: begin
                    // Output result matrix (stored in SLOT2)
                    if (!print_busy) begin
                        if (print_idx < op_m * op_n) begin
                            mem_addr <= SLOT2_BASE + print_idx;
                            start_print <= 1'b1;
                            print_type <= 4'd2; // Signed decimal
                            print_val <= {{20{mem_rdata[11]}}, mem_rdata};
                            print_busy <= 1'b1;
                        end else begin
                            state <= S_BACK_TO_MENU;
                        end
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        if (print_col + 1 >= op_n) begin
                            start_print <= 1'b1;
                            print_type <= 4'd3; // Newline
                            print_col <= 3'd0;
                            print_row <= print_row + 1;
                        end else begin
                            start_print <= 1'b1;
                            print_type <= 4'd4; // Space
                        end
                        print_idx <= print_idx + 1;
                    end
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
