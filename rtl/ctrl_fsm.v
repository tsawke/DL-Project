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
    output reg  [9:0]        rng_slot_addr_0,  // Base address for RNG slot 0
    output reg  [9:0]        rng_slot_addr_1,  // Base address for RNG slot 1
    input  wire              rng_done,

    output reg               timer_start,
    input  wire              timer_timeout,
    input  wire [7:0]        timer_val,   // Current countdown value

    output reg               error_flag,
    output reg  [3:0]        seg_op_char,
    output wire [3:0]        seg_dim_m,    // Matrix rows for display
    output wire [3:0]        seg_dim_n,    // Matrix columns for display
    output reg               op_running,
    output reg  [3:0]        cfg_max_mat,
    output reg  signed [11:0] cfg_val_min,
    output reg  signed [11:0] cfg_val_max,
    output reg  [7:0]        cfg_tmr_val,
    output wire [5:0]        debug_state   // Debug: current FSM state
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

    // Dynamic Slot Management: 16 slots (0-15), each 32 words
    // Result buffer at address 512 to avoid collision
    localparam [9:0] RESULT_BASE  = 10'd512;
    localparam MAX_SLOTS = 16;
    
    // New states for slot allocation
    localparam S_ALLOC_SLOT       = 6'd32;  // Find target slot before save
    localparam S_ALLOC_SCAN       = 6'd33;  // Scanning slots for allocation
    
    // New states for display stats
    localparam S_DISP_COUNT       = 6'd34;  // Count total matrices
    localparam S_DISP_STATS       = 6'd35;  // Print "TOTAL: X" header
    
    // New states for auto-select operands
    localparam S_AUTO_SELECT      = 6'd36;  // Auto-select operands
    localparam S_AUTO_SCAN        = 6'd37;  // Scanning for valid operands
    localparam S_AUTO_PICK        = 6'd38;  // Random pick from candidates
    
    // New states for manual ID lookup
    localparam S_FIND_SLOT        = 6'd39;  // Find slot by matrix ID
    localparam S_FIND_SLOT_SCAN   = 6'd40;  // Scanning slots for ID match
    
    // New states for UART feedback
    localparam S_PRINT_OP_A       = 6'd41;  // Print "A=M#X"
    localparam S_PRINT_OP_B       = 6'd42;  // Print "B=M#Y"
    localparam S_PRINT_WAIT       = 6'd43;  // Wait for print done
    localparam S_DISP_STATS_SCAN  = 6'd44;  // Scan for per-size stats
    localparam S_DISP_STATS_PRINT = 6'd45;  // Print per-size stats
    localparam S_VALIDATE_OP      = 6'd46;  // Validate operand dimensions
    
    // Manual operand selection by dimension (m, n, x)
    localparam S_SEL_WAIT_MN      = 6'd47;  // Wait for m, n input
    localparam S_SEL_WAIT_X       = 6'd48;  // Wait for x (index) input
    localparam S_SEL_FIND         = 6'd49;  // Scan slots for matching size
    localparam S_SEL_PICK         = 6'd50;  // Pick x-th matching slot
    localparam S_SEL_SHOW         = 6'd51;  // Show selected matrix
    localparam S_DISP_WAIT_FILTER_N = 6'd52;  // Wait for filter N input in echo mode
    localparam S_GEN_ALLOC        = 6'd53;  // Allocate slots for RNG (size-matched)
    localparam S_IN_CHECK_VALS    = 6'd54;  // Check validation result for manual input

    reg [5:0] state;  // 6 bits needed for states 0-33
    assign debug_state = state;  // Expose state for debugging
    reg [2:0] mode_sel;

    reg [2:0] dim_m;
    reg [2:0] dim_n;
    assign seg_dim_m = (state == S_COUNTDOWN) ? (timer_val >= 8'd100 ? 4'd9 : timer_val / 8'd10) : {1'b0, dim_m};
    assign seg_dim_n = (state == S_COUNTDOWN) ? (timer_val >= 8'd100 ? 4'd9 : timer_val % 8'd10) : {1'b0, dim_n};
    reg signed [11:0] elements [0:24];
    reg [4:0] elem_count;

    // Dynamic Slot Metadata Arrays (16 slots)
    reg [15:0] slot_valid;           // Bitmask: 1 = slot in use
    reg [2:0]  slot_m [0:15];        // Rows per slot
    reg [2:0]  slot_n [0:15];        // Cols per slot
    reg [7:0]  slot_id [0:15];       // Matrix ID per slot
    reg [7:0]  next_matrix_id;       // Global sequential ID counter
    
    // Slot allocation working registers
    reg [3:0]  target_slot;          // Result of allocation (0-15)
    reg [4:0]  alloc_scan_idx;       // Scan index - NEEDS 5 BITS for 0-16 loop
    reg [3:0]  alloc_size_count;     // Count of same-size matrices found
    reg [3:0]  alloc_empty_slot;     // First empty slot found
    reg [3:0]  alloc_oldest_slot;    // Oldest same-size slot for overwrite
    reg [7:0]  alloc_oldest_id;      // Smallest ID found (oldest)
    reg        alloc_found_empty;    // Flag: found an empty slot

    reg [4:0] current_slot;  // 5 bits for 0-16 range (to properly compare with MAX_SLOTS=16)
    reg [1:0] gen_param_idx;
    reg [1:0] gen_matrices_left;  // Matrices remaining to generate
    
    // Display/Print state
    reg [6:0] print_idx;   // Index for printing matrix elements (7 bits for conv 8x10=80)
    reg [3:0] print_row;   // 4 bits for conv output rows (up to 8)
    reg [3:0] print_col;   // 4 bits for conv output cols (up to 10)
    reg       print_busy;  // Waiting for print_done
    reg       is_conv;     // Flag for convolution mode (8x10 output)
    reg       header_printed;  // Flag: matrix ID header has been printed
    reg       stats_printed;   // Flag: stats header has been printed
    
    // Stats counting registers
    reg [4:0] stats_total;     // Total valid matrices count (max 16)
    reg [4:0] stats_scan_idx;  // Scan index for counting - NEEDS 5 BITS
    reg [3:0] stats_size_m;    // Current size M for stats loop
    reg [3:0] stats_size_n;    // Current size N for stats loop
    reg [4:0] stats_size_count;// Count of matrices of current size
    
    // Auto-select registers
    reg [3:0] auto_slot_a;     // Selected slot for operand A
    reg [3:0] auto_slot_b;     // Selected slot for operand B
    reg [3:0] auto_cand_count; // Number of valid candidates found
    reg [4:0] auto_scan_idx;   // Scan index for auto-select - NEEDS 5 BITS
    reg       auto_mode;       // Flag: auto-select is active
    
    // Manual ID lookup registers
    reg [7:0] find_target_id;   // ID to search for
    reg [3:0] find_slot_result; // Result slot index
    reg       find_slot_found;  // Flag: found matching slot
    reg [4:0] find_scan_idx;    // Scan index for find - NEEDS 5 BITS
    reg [1:0] operand_count;    // 0=waiting for A, 1=waiting for B
    
    // Display filter registers
    reg [2:0] filter_m;        // Filter size M (0 = no filter)
    reg [2:0] filter_n;        // Filter size N (0 = no filter)
    reg       filter_active;   // Flag: filtering enabled

    // Gen slot allocation registers
    reg [4:0] gen_scan_idx;    // Scan index for slot allocation
    reg [3:0] gen_slot_0;      // First allocated slot index
    reg [3:0] gen_slot_1;      // Second allocated slot index
    reg [1:0] gen_found_count; // Number of size-matched slots found

    // Manual selection by dimension (m, n, x) registers
    reg [2:0] sel_m, sel_n;       // Target dimensions
    reg [3:0] sel_x;              // Target index (1-based)
    reg [3:0] sel_match_count;    // Count of matching slots
    reg [3:0] sel_match_slot_0, sel_match_slot_1;  // Matched slot indices
    reg [4:0] sel_scan_idx;       // Scan index for matching
    reg [1:0] sel_input_phase;    // 0=waiting m, 1=waiting n, 2=waiting x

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
            current_slot <= 5'd0;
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
            rng_slot_addr_0 <= 10'd0;
            rng_slot_addr_1 <= 10'd32;
            op_m         <= 3'd0;
            op_n         <= 3'd0;
            op_p         <= 3'd0;
            op_scalar    <= 12'sd0;
            addr_a       <= 10'd0;  // Will be computed dynamically
            addr_b       <= 10'd32;
            addr_c       <= RESULT_BASE;
            gen_param_idx<= 2'd0;
            gen_matrices_left <= 2'd0;
            
            // Print state defaults
            print_idx    <= 7'd0;
            print_row    <= 4'd0;
            print_col    <= 4'd0;
            print_busy   <= 1'b0;
            is_conv      <= 1'b0;
            header_printed <= 1'b0;
            stats_printed  <= 1'b0;
            
            // Stats registers
            stats_total    <= 5'd0;
            stats_scan_idx <= 4'd0;
            
            // Auto-select registers
            auto_slot_a    <= 4'd0;
            auto_slot_b    <= 4'd0;
            auto_cand_count<= 4'd0;
            auto_scan_idx  <= 4'd0;
            auto_mode      <= 1'b0;
            
            // Find slot registers
            find_target_id   <= 8'd0;
            find_slot_result <= 4'd0;
            find_slot_found  <= 1'b0;
            find_scan_idx    <= 4'd0;
            operand_count    <= 2'd0;
            
            // Filter registers
            filter_m      <= 3'd0;
            filter_n      <= 3'd0;
            filter_active <= 1'b0;
            
            // Config Defaults
            cfg_max_mat  <= 4'd2;  // Max matrices PER SIZE
            cfg_val_min  <= 12'sd0;
            cfg_val_max  <= 12'sd9;
            cfg_tmr_val  <= 8'd10;
            cfg_idx      <= 2'd0;
            input_idx    <= 5'd0;
            line_started <= 1'b0;
            
            // Dynamic Slot Array Initialization
            slot_valid   <= 16'd0;  // All slots empty
            next_matrix_id <= 8'd1;
            
            // Allocation registers
            target_slot      <= 4'd0;
            alloc_scan_idx   <= 4'd0;
            alloc_size_count <= 4'd0;
            alloc_empty_slot <= 4'd0;
            alloc_oldest_slot<= 4'd0;
            alloc_oldest_id  <= 8'hFF;  // Max value
            alloc_found_empty<= 1'b0;
            
            // Manual selection registers
            sel_m            <= 3'd0;
            sel_n            <= 3'd0;
            sel_x            <= 4'd0;
            sel_match_count  <= 4'd0;
            sel_match_slot_0 <= 4'd0;
            sel_match_slot_1 <= 4'd0;
            sel_scan_idx     <= 5'd0;
            sel_input_phase  <= 2'd0;
            
            // Initialize slot arrays (Verilog-2001 compatible loop)
            for (i = 0; i < MAX_SLOTS; i = i + 1) begin
                slot_m[i]  <= 3'd0;
                slot_n[i]  <= 3'd0;
                slot_id[i] <= 8'd0;
            end
        end else begin
            start_print   <= 1'b0;
            op_start      <= 1'b0;
            rng_start     <= 1'b0;
            timer_start   <= 1'b0;
            mem_global_we <= 1'b0;

            case (state)
                S_RESET: begin
                    state        <= S_MAIN_MENU;
                    current_slot <= 5'd0;
                    dim_m        <= 3'd0;
                    dim_n        <= 3'd0;
                    elem_count   <= 5'd0;
                end

                S_MAIN_MENU: begin
                    // Force reset critical input state to prevent lockup
                    input_idx    <= 5'd0;
                    line_started <= 1'b0;
                    error_flag   <= 1'b0;
                    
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
                        // Gap 12b: Input Robustness
                        if (input_idx < 5'd27) begin
                            input_buffer[input_idx] <= parsed_val[11:0];
                            input_idx <= input_idx + 1;
                        end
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
                            // Use 6-bit extension to prevent 3-bit multiplication overflow
                            if (i < {3'd0, dim_m} * {3'd0, dim_n}) begin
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
                        // Use 5-bit result for elem_count (max 25)
                        elem_count <= {3'd0, dim_m} * {3'd0, dim_n};
                        
                        // Give one cycle for error_flag to update from the loop above
                        state <= S_IN_CHECK_VALS;
                    end
                end

                S_IN_CHECK_VALS: begin
                    if (error_flag) begin
                        input_idx    <= 5'd0;
                        line_started <= 1'b0;
                        state        <= S_IN_WAIT_DIM;  // Wait for re-input
                    end else begin
                        // Go to slot allocation first
                        state <= S_ALLOC_SLOT;
                    end
                end

                S_IN_SAVE: begin
                    // Save matrix to target_slot (computed by S_ALLOC_SLOT)
                    if (elem_count > 0) begin
                        // Address = target_slot * 32 + element index
                        mem_addr      <= ({target_slot, 5'd0}) + (elem_count - 5'd1);
                        mem_wdata     <= elements[elem_count - 5'd1];
                        mem_global_we <= 1'b1;
                        elem_count    <= elem_count - 5'd1;
                    end else begin
                        // Update slot metadata
                        slot_valid[target_slot] <= 1'b1;
                        slot_m[target_slot]  <= dim_m;
                        slot_n[target_slot]  <= dim_n;
                        slot_id[target_slot] <= next_matrix_id;
                        next_matrix_id <= next_matrix_id + 1;
                        
                        // Reset input state for next matrix
                        input_idx    <= 5'd0;
                        line_started <= 1'b0;
                        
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
                                // Initialize scan for size-matched slots
                                gen_scan_idx    <= 5'd0;
                                gen_found_count <= 2'd0;
                                gen_slot_0      <= 4'd0;
                                gen_slot_1      <= 4'd1;
                                state         <= S_GEN_ALLOC;
                            end
                        endcase
                    end
                end

                S_GEN_ALLOC: begin
                    if (gen_param_idx == 2'd0) begin
                        // PHASE 1: Priority Scan - Existing Matching Slots (Reuse)
                        if (gen_scan_idx < 5'd16) begin
                            if (slot_valid[gen_scan_idx] && 
                                slot_m[gen_scan_idx] == rng_rows && 
                                slot_n[gen_scan_idx] == rng_cols) begin
                                // MATCH FOUND
                                if (gen_found_count == 2'd0) begin
                                    gen_slot_0 <= gen_scan_idx[3:0];
                                    gen_found_count <= 2'd1;
                                end else if (gen_found_count == 2'd1) begin
                                    gen_slot_1 <= gen_scan_idx[3:0];
                                    gen_found_count <= 2'd2;
                                end
                            end
                            gen_scan_idx <= gen_scan_idx + 5'd1;
                            
                            // Optimization: Exit early if we found enough
                            if (gen_found_count >= rng_cnt) begin
                                gen_scan_idx <= 5'd16; // Force finish current phase
                            end
                        end else begin
                            // End of Phase 1
                            if (gen_found_count >= rng_cnt) begin
                                // Found all needed slots (matches)
                                rng_slot_addr_0 <= {1'b0, gen_slot_0, 5'd0};
                                rng_slot_addr_1 <= {1'b0, gen_slot_1, 5'd0};
                                state <= S_GEN_RUN;
                            end else begin
                                // Need more slots, go to Phase 2 (Empty Scan)
                                gen_param_idx <= 2'd1;
                                gen_scan_idx <= 5'd0;
                            end
                        end
                    end else begin
                        // PHASE 2: Secondary Scan - Empty Slots (New Allocation)
                        if (gen_scan_idx < 5'd16) begin
                            if (!slot_valid[gen_scan_idx]) begin
                                // EMPTY SLOT FOUND
                                if (gen_found_count == 2'd0) begin
                                    gen_slot_0 <= gen_scan_idx[3:0];
                                    gen_found_count <= 2'd1;
                                end else if (gen_found_count == 2'd1) begin
                                    gen_slot_1 <= gen_scan_idx[3:0];
                                    gen_found_count <= 2'd2;
                                end
                            end
                            gen_scan_idx <= gen_scan_idx + 5'd1;
                            
                            // Optimization: Exit early if we found enough
                            // Note: We check (gen_found_count + newly_found) logic ideally, but simplest is next cycle
                            if (gen_found_count >= rng_cnt) begin
                                gen_scan_idx <= 5'd16; // Force finish
                            end
                        end else begin
                            // End of Phase 2
                            // If still missing slots (Memory Full of mismatched matrices), default to 0,1
                            if (gen_found_count == 2'd0) begin
                                gen_slot_0 <= 4'd0;
                                rng_slot_addr_0 <= 10'd0; // Slot 0
                                
                                if (rng_cnt > 2'd1) begin
                                    gen_slot_1 <= 4'd1;
                                    rng_slot_addr_1 <= 10'd32; // Slot 1
                                end
                            end else if (gen_found_count == 2'd1 && rng_cnt > 2'd1) begin
                                // Found 1, need 2. Slot 0 is valid. Slot 1 fallback.
                                rng_slot_addr_0 <= {1'b0, gen_slot_0, 5'd0};
                                gen_slot_1 <= 4'd1; // Fallback
                                rng_slot_addr_1 <= 10'd32; // Slot 1
                            end else begin
                                // Found everything
                                rng_slot_addr_0 <= {1'b0, gen_slot_0, 5'd0};
                                rng_slot_addr_1 <= {1'b0, gen_slot_1, 5'd0};
                            end
                            state <= S_GEN_RUN;
                        end
                    end
                end

                S_GEN_RUN: begin
                    rng_start <= 1'b1;
                    if (rng_done)
                        state <= S_GEN_DONE;
                end

                S_GEN_DONE: begin
                    // Update metadata for the allocated slots (not fixed 0/1)
                    slot_valid[gen_slot_0] <= 1'b1;
                    slot_m[gen_slot_0]  <= rng_rows;
                    slot_n[gen_slot_0]  <= rng_cols;
                    slot_id[gen_slot_0] <= next_matrix_id;
                    
                    if (rng_cnt >= 2'd2) begin
                        slot_valid[gen_slot_1] <= 1'b1;
                        slot_m[gen_slot_1]  <= rng_rows;
                        slot_n[gen_slot_1]  <= rng_cols;
                        slot_id[gen_slot_1] <= next_matrix_id + 1;
                        next_matrix_id <= next_matrix_id + 2;
                    end else begin
                        next_matrix_id <= next_matrix_id + 1;
                    end
                    state <= S_MAIN_MENU;
                end

                S_DISP_WAIT_QUERY: begin
                    // Initialize print and stats state for display
                    print_idx <= 7'd0;
                    print_row <= 4'd0;
                    print_col <= 4'd0;
                    print_busy <= 1'b0;
                    header_printed <= 1'b0;
                    stats_printed <= 1'b0;
                    stats_total <= 5'd0;
                    stats_scan_idx <= 4'd0;
                    current_slot <= 5'd0;
                    
                    // Wait for optional filter input (M N) or proceed with S0
                    if (val_valid) begin
                        // First value is M for filter
                        filter_m <= parsed_val[2:0];
                        state <= S_DISP_WAIT_FILTER_N;
                    end else if (btn_confirm) begin
                        // No filter - show all
                        filter_active <= 1'b0;
                        state <= S_DISP_COUNT;
                    end
                end
                
                S_DISP_WAIT_FILTER_N: begin
                    // Wait for N filter value
                    if (val_valid) begin
                        filter_n <= parsed_val[2:0];
                        filter_active <= 1'b1;
                        state <= S_DISP_COUNT;
                    end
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
                        // Use 6-bit extension to prevent 3-bit multiplication overflow
                        if (print_idx + 1 < {3'd0, dim_m} * {3'd0, dim_n}) begin
                            // Address = current_slot * 32 + element index
                            mem_addr <= ({current_slot[3:0], 5'd0}) + print_idx + 1;
                            state <= S_DISP_READ_WAIT;
                        end else begin
                            // Matrix display complete, increment slot counter
                            current_slot <= current_slot + 1;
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
                            // Use slot ID from dynamic array
                            print_val <= {24'd0, slot_id[current_slot[3:0]]};
                            print_busy <= 1'b1;
                        end else if (print_done) begin
                            // Header print completed
                            header_printed <= 1'b1;
                            print_busy <= 1'b0;
                            start_print <= 1'b0;
                        end
                    end else begin
                        // Header already printed, wait one cycle for BRAM read
                        // (This state provides the required read latency)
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
                    // Find next valid slot (0 to MAX_SLOTS-1)
                    if (current_slot < MAX_SLOTS) begin
                        if (slot_valid[current_slot[3:0]]) begin
                            // Check filter if active
                            if (!filter_active || (slot_m[current_slot[3:0]] == filter_m && slot_n[current_slot[3:0]] == filter_n)) begin
                                // Current slot matches filter (or no filter) - display it
                                dim_m <= slot_m[current_slot[3:0]];
                                dim_n <= slot_n[current_slot[3:0]];
                                mem_addr <= ({current_slot[3:0], 5'd0});  // Address = slot * 32
                                print_idx <= 7'd0;
                                print_row <= 4'd0;
                                print_col <= 4'd0;
                                header_printed <= 1'b0;
                                // Don't increment here - do it in S_DISP_DELIM after display
                                state <= S_DISP_READ_WAIT;
                            end else begin
                                // Filter active but size doesn't match - skip
                                current_slot <= current_slot + 1;
                            end
                        end else begin
                            // Skip empty slot
                            current_slot <= current_slot + 1;
                        end
                    end else begin
                        // All slots scanned
                        filter_active <= 1'b0;  // Reset filter for next time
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
                    // Reset selection state for new operation
                    operand_count <= 2'd0;
                    sel_input_phase <= 2'd0;
                    state <= S_OP_OPERAND_SELECT;
                end

                S_OP_OPERAND_SELECT: begin
                    // Special case: scalar mode needs scalar value input after matrix selection
                    if (op_mode == OP_SCALAR && operand_count == 2'd1) begin
                        // Wait for user to set SW[3:0] and press S0
                        if (btn_confirm) begin
                            if (sw[3:0] > 4'd9) begin
                                // Invalid scalar value
                                error_flag <= 1'b1;
                                timer_start <= 1'b1;
                                state <= S_COUNTDOWN;
                            end else begin
                                op_scalar <= {8'd0, sw[3:0]};
                                addr_c <= RESULT_BASE;
                                state <= S_VALIDATE_OP;
                            end
                        end
                    end else if (val_valid) begin
                        if (op_mode == OP_SCALAR) begin
                            // For scalar mode: first input is m for dimension selection
                            sel_m <= parsed_val[2:0];
                            sel_input_phase <= 2'd1;  // Next: n
                            error_flag <= 1'b0;
                            state <= S_SEL_WAIT_MN;
                        end else begin
                            // For other modes: input sequence is m, n, x
                            // First value is m
                            sel_m <= parsed_val[2:0];
                            sel_input_phase <= 2'd1;  // Next: n
                            error_flag <= 1'b0;
                            state <= S_SEL_WAIT_MN;
                        end
                    end else if (btn_confirm) begin
                        // No input before confirm = Auto-Select Mode
                        auto_mode <= 1'b1;
                        operand_count <= 2'd0;  // Reset operand counter
                        state <= S_AUTO_SELECT;
                    end
                end

                S_OP_CHECK: begin
                    // For convolution, output size is 8x10 (fixed)
                    // For other ops, output size is dim_m x dim_n
                    if (op_mode == 3'd4) begin
                        // Convolution: output is 8x10 (fixed)
                        is_conv <= 1'b1;
                        op_m <= 3'd5;  // Not used for is_conv, but set for safety (max 5 in 3 bits)
                        op_n <= 3'd5;  // Not used for is_conv print loop
                        // Note: is_conv path uses hardcoded 80 elements (8*10)
                    end else begin
                        is_conv <= 1'b0;
                        if (op_mode == OP_MATMULT) begin
                            op_m <= slot_m[0];  // A dimensions
                            op_n <= slot_n[0];
                            op_p <= slot_n[1];  // B cols
                        end else if (op_mode == OP_TRANSPOSE) begin
                            // TRANSPOSE: input MxN -> output NxM
                            // Swap dimensions for result printing
                            op_m <= slot_n[0];  // Output rows = input cols
                            op_n <= slot_m[0];  // Output cols = input rows
                            op_p <= slot_m[0];
                        end else begin
                            // ADD, SCALAR: output same size as input
                            op_m <= slot_m[0];
                            op_n <= slot_n[0];
                            op_p <= slot_n[0];
                        end
                    end
                    // Use slots 0 and 1 as operands, RESULT_BASE for output
                    addr_a <= 10'd0;    // Slot 0 = address 0
                    addr_b <= 10'd32;   // Slot 1 = address 32
                    addr_c <= RESULT_BASE;
                    state  <= S_VALIDATE_OP; // Validate before execute
                end

                S_VALIDATE_OP: begin
                    // Validate operands
                    error_flag <= 1'b0;
                    // Ensure is_conv is correctly set based on mode
                    is_conv <= (op_mode == 3'd4);
                    state <= S_EXECUTE_OP; // Default proceed
                    
                    case (op_mode)
                        OP_ADD: begin
                            // A and B must strictly match (M=M, N=N)
                            if (slot_valid[addr_a[8:5]] && slot_valid[addr_b[8:5]]) begin
                                if (slot_m[addr_a[8:5]] != slot_m[addr_b[8:5]] || slot_n[addr_a[8:5]] != slot_n[addr_b[8:5]]) begin
                                    error_flag <= 1'b1;
                                    state <= S_ERROR;
                                end
                            end else begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                        OP_MATMULT: begin
                            // A cols == B rows
                            if (slot_valid[addr_a[8:5]] && slot_valid[addr_b[8:5]]) begin
                                if (slot_n[addr_a[8:5]] != slot_m[addr_b[8:5]]) begin
                                    error_flag <= 1'b1;
                                    state <= S_ERROR;
                                end
                            end else begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                        OP_TRANSPOSE, OP_SCALAR: begin
                            // Requires slot A to be valid
                            if (!slot_valid[addr_a[8:5]]) begin
                                error_flag <= 1'b1;
                                state <= S_ERROR;
                            end
                        end
                        3'd4: begin  // CONVOLUTION
                            // Requires both slots (Input A + Kernel B)
                            if (!slot_valid[addr_a[8:5]] || !slot_valid[addr_b[8:5]]) begin
                                error_flag <= 1'b1;
                                state <= S_ERROR;
                            end
                        end
                    endcase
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
                        mem_addr   <= RESULT_BASE;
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
                            // Check if more elements to print (80 total, indices 0-79)
                            // print_idx was already incremented at line 807, so check < 80
                            // Use print_idx+1 for address since the increment hasn't taken effect yet
                            if (print_idx + 1 < 7'd80) begin
                                mem_addr <= RESULT_BASE + print_idx + 1;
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
                            // Use 6-bit extension to prevent 3-bit multiplication overflow
                            if (print_idx + 1 < {3'd0, op_m} * {3'd0, op_p}) begin
                                mem_addr <= RESULT_BASE + print_idx + 1;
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
                            // Use 6-bit extension to prevent 3-bit multiplication overflow
                            if (print_idx + 1 < {3'd0, op_m} * {3'd0, op_n}) begin
                                mem_addr <= RESULT_BASE + print_idx + 1;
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
                    seg_op_char <= 4'd0;  // Clear operation display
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
                    // Per 2.4.3.2.c: after timeout, return to operand selection start
                    operand_count <= 2'd0;  // Reset operand counter
                    sel_input_phase <= 2'd0;  // Reset input phase
                    state <= S_OP_OPERAND_SELECT;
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

                // ============================================================
                // Slot Allocation States: Find target slot for new matrix
                // ============================================================
                S_ALLOC_SLOT: begin
                    // Initialize scan variables
                    alloc_scan_idx   <= 4'd0;
                    alloc_size_count <= 4'd0;
                    alloc_empty_slot <= 4'd0;
                    alloc_oldest_slot<= 4'd0;
                    alloc_oldest_id  <= 8'hFF;  // Max ID (will find smaller)
                    alloc_found_empty<= 1'b0;
                    state <= S_ALLOC_SCAN;
                end

                S_ALLOC_SCAN: begin
                    if (alloc_scan_idx < MAX_SLOTS) begin
                        // Check current slot
                        if (!slot_valid[alloc_scan_idx]) begin
                            // Found empty slot
                            if (!alloc_found_empty) begin
                                alloc_empty_slot  <= alloc_scan_idx;
                                alloc_found_empty <= 1'b1;
                            end
                        end else if (slot_m[alloc_scan_idx] == dim_m && slot_n[alloc_scan_idx] == dim_n) begin
                            // Same size - count it and track oldest
                            alloc_size_count <= alloc_size_count + 1;
                            if (slot_id[alloc_scan_idx] < alloc_oldest_id) begin
                                alloc_oldest_id   <= slot_id[alloc_scan_idx];
                                alloc_oldest_slot <= alloc_scan_idx;
                            end
                        end
                        alloc_scan_idx <= alloc_scan_idx + 1;
                    end else begin
                        // Scan complete - decide target slot
                        if (alloc_size_count < cfg_max_mat) begin
                            // Under limit for this size: use empty slot
                            if (alloc_found_empty) begin
                                target_slot <= alloc_empty_slot;
                            end else begin
                                // No empty slot (shouldn't happen if cfg_max_mat < 16)
                                // Fall back to oldest of same size
                                target_slot <= alloc_oldest_slot;
                            end
                        end else begin
                            // At or over limit: overwrite oldest same-size
                            target_slot <= alloc_oldest_slot;
                        end
                        state <= S_IN_SAVE;  // Proceed to save
                    end
                end

                // ============================================================
                // Display Stats States: Count matrices and print header
                // ============================================================
                S_DISP_COUNT: begin
                    // Scan all slots and count valid ones
                    if (stats_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[stats_scan_idx])
                            stats_total <= stats_total + 1;
                        stats_scan_idx <= stats_scan_idx + 1;
                    end else begin
                        // Count complete, print stats
                        state <= S_DISP_STATS;
                    end
                end

                S_DISP_STATS: begin
                    // Print "TOTAL: X" header
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd7;  // TYPE_STATS
                        print_val <= {27'd0, stats_total};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        stats_printed <= 1'b1;
                        
                        // Initialize per-size stats loop (1x1 to 5x5)
                        stats_size_m <= 4'd1;
                        stats_size_n <= 4'd1;
                        stats_scan_idx <= 4'd0;
                        stats_size_count <= 5'd0;
                        state <= S_DISP_STATS_SCAN;
                    end
                end

                S_DISP_STATS_SCAN: begin
                    // Count matrices of size (stats_size_m x stats_size_n)
                    if (stats_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[stats_scan_idx] && 
                            slot_m[stats_scan_idx] == stats_size_m[2:0] && 
                            slot_n[stats_scan_idx] == stats_size_n[2:0]) begin
                            stats_size_count <= stats_size_count + 1;
                        end
                        stats_scan_idx <= stats_scan_idx + 1;
                    end else begin
                        // Scan for this size complete
                        if (stats_size_count > 0) begin
                            state <= S_DISP_STATS_PRINT;
                        end else begin
                            // No matrices of this size, skip print and advance loop
                            if (stats_size_n < 5) begin
                                stats_size_n <= stats_size_n + 1;
                                stats_scan_idx <= 5'd0;
                                stats_size_count <= 5'd0;
                            end else if (stats_size_m < 5) begin
                                stats_size_m <= stats_size_m + 1;
                                stats_size_n <= 4'd1;  // Reset N to 1 (not 0)
                                stats_scan_idx <= 5'd0;
                                stats_size_count <= 5'd0;
                            end else begin
                                // All sizes done (M=5, N=5) - now display matrices
                                current_slot <= 5'd0;
                                state <= S_DISP_DONE;
                            end
                        end
                    end
                end

                S_DISP_STATS_PRINT: begin
                    // Print "MxNxCount "
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd10; // TYPE_SIZE
                        // Encode vals: [11:8]=M, [7:4]=N, [3:0]=Count
                        print_val <= {20'd0, stats_size_m[3:0], stats_size_n[3:0], stats_size_count[3:0]};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        // Continue loop
                        if (stats_size_n < 5) begin
                            stats_size_n <= stats_size_n + 1;
                            stats_scan_idx <= 4'd0;
                            stats_size_count <= 5'd0;
                            state <= S_DISP_STATS_SCAN;
                        end else if (stats_size_m < 5) begin
                            stats_size_m <= stats_size_m + 1;
                            stats_size_n <= 4'd1;
                            stats_scan_idx <= 4'd0;
                            stats_size_count <= 5'd0;
                            state <= S_DISP_STATS_SCAN;
                        end else begin
                            // Done - now display matrices
                            current_slot <= 5'd0;
                            state <= S_DISP_DONE;
                        end
                    end
                end

                // ============================================================
                // Auto-Select States: Find and pick random operands
                // ============================================================
                S_AUTO_SELECT: begin
                    // Initialize scan
                    auto_scan_idx <= 4'd0;
                    auto_cand_count <= 4'd0;
                    auto_slot_a <= 4'd0;
                    auto_slot_b <= 4'd0;
                    state <= S_AUTO_SCAN;
                end

                S_AUTO_SCAN: begin
                    // Find valid slots that can be used as operands
                    // Use randomized starting offset based on next_matrix_id
                    if (auto_scan_idx < MAX_SLOTS) begin
                        // Calculate actual slot index with random offset
                        // This creates variety in candidate selection
                        if (slot_valid[(auto_scan_idx + next_matrix_id[3:0]) & 4'hF]) begin
                            // Pick candidates based on scan order
                            if (auto_cand_count == 0) begin
                                auto_slot_a <= (auto_scan_idx + next_matrix_id[3:0]) & 4'hF;
                                auto_cand_count <= 1;
                            end else if (auto_cand_count == 1) begin
                                auto_slot_b <= (auto_scan_idx + next_matrix_id[3:0]) & 4'hF;
                                auto_cand_count <= 2;
                            end
                        end
                        auto_scan_idx <= auto_scan_idx + 1;
                    end else begin
                        // Scan complete
                        state <= S_AUTO_PICK;
                    end
                end

                S_AUTO_PICK: begin
                    // Use the found slots as operands
                    if (auto_cand_count >= 1) begin
                        // Set addr_a from auto_slot_a
                        addr_a <= ({auto_slot_a, 5'd0});
                        dim_m <= slot_m[auto_slot_a];
                        dim_n <= slot_n[auto_slot_a];
                    end
                    if (auto_cand_count >= 2) begin
                        // Set addr_b from auto_slot_b
                        addr_b <= ({auto_slot_b, 5'd0});
                        op_p <= slot_n[auto_slot_b];
                    end
                    
                    // Set is_conv and op_m/op_n based on operation mode
                    // This is CRITICAL - AUTO_SELECT path bypasses S_OP_CHECK
                    if (op_mode == 3'd4) begin
                        // CONVOLUTION: output is 8x10
                        is_conv <= 1'b1;
                        // op_m/op_n not used for is_conv path, but set for safety
                        op_m <= 3'd5;
                        op_n <= 3'd5;
                    end else if (op_mode == OP_MATMULT) begin
                        is_conv <= 1'b0;
                        op_m <= slot_m[auto_slot_a];
                        op_n <= slot_n[auto_slot_a];
                        // op_p already set above from slot_b
                    end else if (op_mode == OP_TRANSPOSE) begin
                        is_conv <= 1'b0;
                        // TRANSPOSE: input MxN -> output NxM
                        op_m <= slot_n[auto_slot_a];
                        op_n <= slot_m[auto_slot_a];
                        op_p <= slot_m[auto_slot_a];
                    end else begin
                        is_conv <= 1'b0;
                        // ADD, SCALAR: output same size as input
                        op_m <= slot_m[auto_slot_a];
                        op_n <= slot_n[auto_slot_a];
                        op_p <= slot_n[auto_slot_a];
                    end
                    
                    // For scalar mult, use next_matrix_id as pseudo-random scalar (0-9)
                    if (op_mode == OP_SCALAR) begin
                         // Gap 10.4 Fix: Restrict to 0-9
                         if (next_matrix_id[3:0] > 9)
                             op_scalar <= {8'd0, next_matrix_id[3:0]} - 12'd10;
                         else
                             op_scalar <= {8'd0, next_matrix_id[3:0]};
                    end
                    addr_c <= RESULT_BASE;
                    auto_mode <= 1'b0;
                    // Go to print feedback before execute
                    state <= S_PRINT_OP_A;
                end

                // ============================================================
                // Find Slot by ID: Lookup physical slot from matrix ID
                // ============================================================
                S_FIND_SLOT: begin
                    // Initialize scan for ID lookup
                    find_scan_idx   <= 4'd0;
                    find_slot_found <= 1'b0;
                    find_slot_result<= 4'd0;
                    state <= S_FIND_SLOT_SCAN;
                end

                S_FIND_SLOT_SCAN: begin
                    if (find_scan_idx < MAX_SLOTS) begin
                        // Check if current slot matches target ID
                        if (slot_valid[find_scan_idx] && slot_id[find_scan_idx] == find_target_id) begin
                            find_slot_result <= find_scan_idx;
                            find_slot_found  <= 1'b1;
                            // Found! Set address and proceed
                            if (operand_count == 2'd0) begin
                                addr_a <= ({find_scan_idx, 5'd0});
                                dim_m  <= slot_m[find_scan_idx];
                                dim_n  <= slot_n[find_scan_idx];
                                
                                // Check if Single Op (Transpose=0, Conv=4)
                                if (op_mode == 3'd0 || op_mode == 3'd4) begin
                                    operand_count <= 2'd0;
                                    addr_c <= RESULT_BASE;
                                    
                                    if (op_mode == 3'd4) begin
                                        // CONVOLUTION: Single Manual Selection = Kernel (B)
                                        // Image (A) defaults to Slot 0
                                        addr_a <= 10'd0; // Default Image at Slot 0
                                        addr_b <= ({find_scan_idx, 5'd0}); // Selected Kernel
                                        
                                        is_conv <= 1'b1;
                                        op_m <= 3'd5;
                                        op_n <= 3'd5;
                                    end else begin
                                        // TRANSPOSE: Selection = Operand A
                                        addr_a <= ({find_scan_idx, 5'd0});
                                        is_conv <= 1'b0;
                                        op_m <= slot_n[find_scan_idx];
                                        op_n <= slot_m[find_scan_idx];
                                    end
                                    
                                    state <= S_VALIDATE_OP;
                                end else begin
                                    // ADD, MATMULT: Selection = Operand A, wait for B
                                    addr_a <= ({find_scan_idx, 5'd0});
                                    op_m   <= slot_m[find_scan_idx];
                                    op_n   <= slot_n[find_scan_idx];
                                    operand_count <= 2'd1;  // Now expecting B
                                    state <= S_OP_OPERAND_SELECT;  // Wait for next input
                                end
                            end else begin
                                addr_b <= ({find_scan_idx, 5'd0});
                                op_p   <= slot_n[find_scan_idx];
                                operand_count <= 2'd0;  // Reset
                                addr_c <= RESULT_BASE;
                                is_conv <= 1'b0;  // Non-conv ops for dual operands
                                state  <= S_VALIDATE_OP;  // Validate before execute
                            end
                        end else begin
                            find_scan_idx <= find_scan_idx + 1;
                        end
                    end else begin
                        // ID not found - stay in operand select
                        error_flag <= 1'b1;  // Indicate error
                        state <= S_OP_OPERAND_SELECT;
                    end
                end

                // ============================================================
                // Print Operand Feedback States
                // ============================================================
                S_PRINT_OP_A: begin
                    // Print "A=M#X" for operand A feedback
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd8;  // TYPE_OP_A
                        print_val <= {24'd0, slot_id[auto_slot_a]};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        state <= S_PRINT_OP_B;
                    end
                end

                S_PRINT_OP_B: begin
                    // Print "B=M#Y" for operand B feedback
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd9;  // TYPE_OP_B
                        print_val <= {24'd0, slot_id[auto_slot_b]};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        state <= S_VALIDATE_OP;  // Proceed to validate
                    end
                end

                S_PRINT_WAIT: begin
                    // Generic print wait state (for single operand feedback)
                    if (print_done) begin
                        print_busy <= 1'b0;
                        state <= S_OP_OPERAND_SELECT;  // Return to operand select
                    end
                end
                // ============================================================
                // Manual Selection by Dimension States (m, n, x)
                // ============================================================
                S_SEL_WAIT_MN: begin
                    // Wait for n input (m already received)
                    if (val_valid) begin
                        if (sel_input_phase == 2'd1) begin
                            // Got n, validate m and n
                            sel_n <= parsed_val[2:0];
                            // Validate ranges: m and n must be 1-5
                            if (sel_m < 3'd1 || sel_m > 3'd5 || 
                                parsed_val[2:0] < 3'd1 || parsed_val[2:0] > 3'd5) begin
                                error_flag <= 1'b1;
                                timer_start <= 1'b1;
                                state <= S_COUNTDOWN;
                            end else begin
                                sel_input_phase <= 2'd2;  // Next: x
                                state <= S_SEL_WAIT_X;
                            end
                        end
                    end
                end
                
                S_SEL_WAIT_X: begin
                    // Wait for x (index) input
                    if (val_valid) begin
                        sel_x <= parsed_val[3:0];
                        // Validate x >= 1 (will check upper bound after scan)
                        if (parsed_val[3:0] < 4'd1) begin
                            error_flag <= 1'b1;
                            timer_start <= 1'b1;
                            state <= S_COUNTDOWN;
                        end else begin
                            // Start scanning for matching slots
                            sel_scan_idx <= 5'd0;
                            sel_match_count <= 4'd0;
                            sel_match_slot_0 <= 4'd0;
                            sel_match_slot_1 <= 4'd0;
                            state <= S_SEL_FIND;
                        end
                    end
                end
                
                S_SEL_FIND: begin
                    // Scan all slots for matching m x n dimensions
                    if (sel_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[sel_scan_idx] && 
                            slot_m[sel_scan_idx] == sel_m && 
                            slot_n[sel_scan_idx] == sel_n) begin
                            // Found matching slot
                            if (sel_match_count == 0) begin
                                sel_match_slot_0 <= sel_scan_idx[3:0];
                            end else if (sel_match_count == 1) begin
                                sel_match_slot_1 <= sel_scan_idx[3:0];
                            end
                            sel_match_count <= sel_match_count + 1;
                        end
                        sel_scan_idx <= sel_scan_idx + 1;
                    end else begin
                        // Scan complete, go to pick
                        state <= S_SEL_PICK;
                    end
                end
                
                S_SEL_PICK: begin
                    // Validate x is in range and pick the slot
                    if (sel_x > sel_match_count || sel_match_count == 0) begin
                        // x out of range or no matches
                        error_flag <= 1'b1;
                        timer_start <= 1'b1;
                        state <= S_COUNTDOWN;
                    end else begin
                        // Valid selection - set address based on operand_count
                        if (operand_count == 2'd0) begin
                            // First operand (A)
                            if (sel_x == 4'd1)
                                addr_a <= ({sel_match_slot_0, 5'd0});
                            else
                                addr_a <= ({sel_match_slot_1, 5'd0});
                            // Save slot for printing
                            if (sel_x == 4'd1)
                                auto_slot_a <= sel_match_slot_0;
                            else
                                auto_slot_a <= sel_match_slot_1;
                            // Set dimensions
                            // For transpose: swap dimensions for output
                            if (op_mode == OP_TRANSPOSE) begin
                                op_m <= sel_n;  // Output rows = input cols
                                op_n <= sel_m;  // Output cols = input rows
                            end else if (op_mode == 3'd4) begin
                                // CONVOLUTION: Single Selection = Kernel (B)
                                // Handle address override here or in S_SEL_SHOW check
                                auto_slot_b <= (sel_x == 4'd1) ? sel_match_slot_0 : sel_match_slot_1;
                                addr_a <= 10'd0; // Default Image
                                if (sel_x == 4'd1)
                                    addr_b <= ({sel_match_slot_0, 5'd0});
                                else
                                    addr_b <= ({sel_match_slot_1, 5'd0});
                                is_conv <= 1'b1;
                            end else begin
                                op_m <= sel_m;
                                op_n <= sel_n;
                            end
                            dim_m <= sel_m;
                            dim_n <= sel_n;
                        end else begin
                            // Second operand (B)
                            if (sel_x == 4'd1)
                                addr_b <= ({sel_match_slot_0, 5'd0});
                            else
                                addr_b <= ({sel_match_slot_1, 5'd0});
                            // Save slot for printing
                            if (sel_x == 4'd1)
                                auto_slot_b <= sel_match_slot_0;
                            else
                                auto_slot_b <= sel_match_slot_1;
                            op_p <= sel_n;  // For matmult
                        end
                        state <= S_SEL_SHOW;
                    end
                end
                
                S_SEL_SHOW: begin
                    // Print selected matrix feedback
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        if (operand_count == 2'd0) begin
                            if (op_mode == 3'd4) begin
                                // Conv: Selected Kernel (B)
                                print_type <= 4'd9; // TYPE_OP_B
                                print_val <= {24'd0, slot_id[auto_slot_b]};
                            end else begin
                                print_type <= 4'd8;  // TYPE_OP_A
                                print_val <= {24'd0, slot_id[auto_slot_a]};
                            end
                        end else begin
                            print_type <= 4'd9;  // TYPE_OP_B
                            print_val <= {24'd0, slot_id[auto_slot_b]};
                        end
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Determine next step
                        if (operand_count == 2'd0) begin
                            // Just selected first operand
                            if (op_mode == OP_TRANSPOSE || op_mode == 3'd4) begin
                                // Single operand ops: go to check/validate
                                addr_c <= RESULT_BASE;
                                state <= S_VALIDATE_OP;
                            end else if (op_mode == OP_SCALAR) begin
                                // Scalar: go to operand select to wait for scalar input
                                // User will set SW[3:0] and press S0
                                operand_count <= 2'd1;  // Mark as needing scalar input
                                state <= S_OP_OPERAND_SELECT;
                            end else begin
                                // Dual operand: select second
                                operand_count <= 2'd1;
                                sel_input_phase <= 2'd0;
                                state <= S_OP_OPERAND_SELECT;
                            end
                        end else begin
                            // Selected second operand, validate
                            is_conv <= 1'b0;
                            addr_c <= RESULT_BASE;
                            state <= S_VALIDATE_OP;
                        end
                    end
                end

                default: state <= S_MAIN_MENU;
            endcase

            if (state == S_GEN_RUN && rng_start)
                rng_start <= 1'b0;
        end
    end

endmodule
