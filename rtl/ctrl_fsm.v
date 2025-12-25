module ctrl_fsm (
    input  wire              clk,            // System clock
    input  wire              rst_n,          // Active-low reset

    input  wire [7:0]        sw,             // Slide switches input
    input  wire              btn_confirm,    // Confirm button (Pulse)
    input  wire              btn_reset,      // Reset button (Pulse)

    input  wire [31:0]       parsed_val,     // Value parsed from UART input
    input  wire              val_valid,      // Flag indicating parsed_val is valid
    input  wire              is_neg,         // Flag indicating parsed number is negative
    input  wire              cmd_nl,         // Newline command received

    output reg               start_print,    // Start signal for UART printing
    output reg  [3:0]        print_type,     // Type of data to print (e.g., decimal, char)
    output reg  [31:0]       print_val,      // Value to be printed
    input  wire              print_done,     // Handshake signal from UART display

    output reg               mem_global_we,  // Global memory write enable
    output reg  [11:0]       mem_addr,       // Memory address (12-bit for 4096 words)
    output reg  signed [11:0] mem_wdata,     // Memory write data
    input  wire signed [11:0] mem_rdata,     // Memory read data

    output reg               op_start,       // Start signal for Matrix Operation
    output reg  [2:0]        op_mode,        // Operation mode (Add, Mult, etc.)
    input  wire              op_done,        // Operation complete signal

    output reg  [2:0]        op_m,           // Operand A rows
    output reg  [2:0]        op_n,           // Operand A cols
    output reg  [2:0]        op_p,           // Operand B cols
    output reg  signed [11:0] op_scalar,     // Scalar value for scalar multiplication

    output reg  [11:0]       addr_a,         // Base address for Operand A
    output reg  [11:0]       addr_b,         // Base address for Operand B
    output reg  [11:0]       addr_c,         // Base address for Result

    output reg               rng_start,      // Start signal for Random Number Generator
    output reg  [2:0]        rng_rows,       // RNG matrix rows
    output reg  [2:0]        rng_cols,       // RNG matrix columns
    output reg  [1:0]        rng_cnt,        // Number of matrices to generate
    output reg  [11:0]       rng_slot_addr_0,// Address for first generated matrix
    output reg  [11:0]       rng_slot_addr_1,// Address for second generated matrix
    input  wire              rng_done,       // RNG complete signal

    output reg               timer_start,    // Start countdown timer
    input  wire              timer_timeout,  // Timeout signal
    input  wire [7:0]        timer_val,      // Current timer value

    output reg               error_flag,     // Error status flag
    output reg  [3:0]        seg_op_char,    // Character code for 7-segment display
    output wire [3:0]        seg_dim_m,      // Matrix rows for 7-seg display
    output wire [3:0]        seg_dim_n,      // Matrix cols for 7-seg display
    output reg               op_running,     // Operation running flag
    output reg               conv_mode,      // Convolution mode active (for 7-seg cycles display)
    output reg  [15:0]       conv_cycles_display, // Captured conv cycles for display
    input  wire [31:0]       conv_cycles_in, // Conv cycles from conv2d module
    output reg  [3:0]        cfg_max_mat,    // Config: Max matrices per size
    output reg  signed [11:0] cfg_val_min,   // Config: Min element value
    output reg  signed [11:0] cfg_val_max,   // Config: Max element value
    output reg  [7:0]        cfg_tmr_val,    // Config: Timer duration
    output wire [5:0]        debug_state     // Debug: FSM state index
);

    // =========================================================================
    // FSM State Definitions
    // =========================================================================
    
    // Main Control States
    localparam S_RESET            = 5'd0;
    localparam S_MAIN_MENU        = 5'd1;
    localparam S_MODE_DECODE      = 5'd2; // Decode selected mode from switches

    // Matrix Input States
    localparam S_IN_WAIT_DIM      = 5'd3; // Wait for matrix dimensions
    localparam S_IN_WAIT_DATA     = 5'd4; // Wait for matrix data
    localparam S_IN_SAVE          = 5'd5; // Save matrix to memory
    localparam S_IN_DONE          = 5'd6; // Input sequence complete

    // Random Generation States
    localparam S_GEN_WAIT_SPEC    = 5'd7; // Wait for RNG specifications
    localparam S_GEN_RUN          = 5'd8; // Run RNG
    localparam S_GEN_DONE         = 5'd9; // RNG complete

    // Display / Query States
    localparam S_DISP_WAIT_QUERY  = 5'd10; // Wait for display query/filter
    localparam S_DISP_OUTPUT      = 5'd11; // Output matrix element
    localparam S_DISP_DONE        = 5'd12; // Display complete

    // Operation Control States
    localparam S_OP_SELECT_TYPE   = 5'd13; // Select operation type
    localparam S_OP_SHOW_STOCK    = 5'd14; // Show available matrices
    localparam S_OP_OPERAND_SELECT= 5'd15; // Select operands
    localparam S_OP_CHECK         = 5'd16; // Check operand compatibility
    localparam S_ERROR            = 5'd17; // Error state
    localparam S_COUNTDOWN        = 5'd18; // Countdown timer active
    localparam S_TIMEOUT          = 5'd19; // Timeout occurred
    localparam S_EXECUTE_OP       = 5'd20; // Execute operation
    localparam S_SHOW_RESULT      = 5'd21; // Display operation result
    localparam S_BACK_TO_MENU     = 5'd22; // Return to main menu
    
    // Configuration States
    localparam S_CFG_WAIT         = 5'd23; // Wait for config input
    localparam S_CFG_APPLY        = 5'd24; // Apply configuration
    localparam S_CFG_DONE         = 5'd25; // Configuration complete

    // Sub-states for Display Logic (Latencies and Formatting)
    localparam S_SHOW_READ_WAIT   = 5'd26; // Wait for memory read in SHOW_RESULT
    localparam S_DISP_READ_WAIT   = 5'd27; // Wait for memory read in DISP_OUTPUT
    localparam S_DISP_LATCH       = 5'd28; // Latch data for display
    localparam S_SHOW_LATCH       = 5'd29; // Latch data for result show
    localparam S_DISP_DELIM       = 5'd30; // Print delimiter in DISP
    localparam S_SHOW_DELIM       = 5'd31; // Print delimiter in SHOW

    // Operation Constants
    localparam OP_TRANSPOSE       = 3'd0;
    localparam OP_ADD             = 3'd1;
    localparam OP_SCALAR          = 3'd2;
    localparam OP_MATMULT         = 3'd3;

    // Memory Layout Constants
    // Dynamic Slot Management: 128 slots (0-127), each 32 words = 4096 total
    // Result buffer at address 3072 (slot 96+) to avoid collision with input slots
    localparam [11:0] RESULT_BASE = 12'd3072;
    localparam MAX_SLOTS = 128;
    
    // Allocation States
    localparam S_ALLOC_SLOT       = 6'd32; // Find target slot before save
    localparam S_ALLOC_SCAN       = 6'd33; // Scanning slots for allocation
    
    // Display Stats States
    localparam S_DISP_COUNT       = 6'd34; // Count total matrices
    localparam S_DISP_STATS       = 6'd35; // Print "TOTAL: X" header
    
    // Auto-select States
    localparam S_AUTO_SELECT      = 6'd36; // Init auto-select operands
    localparam S_AUTO_SCAN        = 6'd37; // Scan for valid operands
    localparam S_AUTO_PICK        = 6'd38; // Randomly pick from candidates
    
    // Manual ID Lookup States
    localparam S_FIND_SLOT        = 6'd39; // Init find slot by matrix ID
    localparam S_FIND_SLOT_SCAN   = 6'd40; // Scanning slots for ID match
    
    // UART Feedback States
    localparam S_PRINT_OP_A       = 6'd41; // Print "A=M#X"
    localparam S_PRINT_OP_B       = 6'd42; // Print "B=M#Y"
    localparam S_PRINT_WAIT       = 6'd43; // Wait for print to finish
    localparam S_DISP_STATS_SCAN  = 6'd44; // Scan for per-size stats
    localparam S_DISP_STATS_PRINT = 6'd45; // Print per-size stats
    localparam S_VALIDATE_OP      = 6'd46; // Validate operand dimensions
    
    // Manual Selection States (m, n, x)
    localparam S_SEL_WAIT_MN      = 6'd47; // Wait for m, n input
    localparam S_SEL_WAIT_X       = 6'd48; // Wait for x (index) input
    localparam S_SEL_FIND         = 6'd49; // Scan slots for right dimensions
    localparam S_SEL_PICK         = 6'd50; // Pick x-th matching slot
    localparam S_SEL_SHOW         = 6'd51; // Show selected matrix ID
    localparam S_DISP_WAIT_FILTER_N = 6'd52; // Wait for filter N input
    localparam S_GEN_ALLOC        = 6'd53; // Allocate slots for RNG (size-matched)
    localparam S_IN_CHECK_VALS    = 6'd54; // Check validation result for manual input
    localparam S_OP_COMPLETE      = 6'd55; // Post-operation: Continue/Switch/Exit
    
    // Matrix Echo States (Display operand contents after selection)
    localparam S_ECHO_INIT        = 6'd56; // Initialize echo parameters
    localparam S_ECHO_READ        = 6'd57; // Read memory for echo
    localparam S_ECHO_LATCH       = 6'd58; // Latch and start print
    localparam S_ECHO_PRINT       = 6'd59; // Wait for print done
    localparam S_ECHO_DELIM       = 6'd60; // Print delimiter, check if done

    // =========================================================================
    // Internal Signals & Registers
    // =========================================================================

    reg [5:0] state;             // Current FSM state
    assign debug_state = state;  // Expose state for debugging
    reg [2:0] mode_sel;          // Selected operation mode from switches

    reg [2:0] dim_m;             // Current Matrix Rows
    reg [2:0] dim_n;             // Current Matrix Cols
    
    // Multiplex 7-segment display output: Show timer in COUNTDOWN, else dimensions
    assign seg_dim_m = (state == S_COUNTDOWN) ? (timer_val >= 8'd100 ? 4'd9 : timer_val / 8'd10) : {1'b0, dim_m};
    assign seg_dim_n = (state == S_COUNTDOWN) ? (timer_val >= 8'd100 ? 4'd9 : timer_val % 8'd10) : {1'b0, dim_n};
    
    reg signed [11:0] elements [0:24]; // Temporary buffer for matrix elements (5x5 max)
    reg [4:0] elem_count;        // Count of elements received

    // Dynamic Slot Metadata Arrays (128 slots)
    reg [127:0] slot_valid;          // Bitmask: 1 = slot in use
    reg [2:0]  slot_m [0:127];       // Rows per slot
    reg [2:0]  slot_n [0:127];       // Cols per slot
    reg [7:0]  slot_id [0:127];      // Unique Matrix ID per slot
    reg [7:0]  next_matrix_id;       // Global sequential ID counter
    
    // Slot Allocation Registers (7-bit for 128 slots)
    reg [6:0]  target_slot;          // Result of allocation (0-127)
    reg [7:0]  alloc_scan_idx;       // Scan index (8 bits for loop termination)
    reg [6:0]  alloc_size_count;     // Count of same-size matrices found
    reg [6:0]  alloc_empty_slot;     // Access to first empty slot found
    reg [6:0]  alloc_oldest_slot;    // Access to oldest same-size slot (for FIFO replacement)
    reg [7:0]  alloc_oldest_id;      // Smallest ID found (tracking oldest)
    reg        alloc_found_empty;    // Flag: found an empty slot
    
    reg [6:0] current_slot;          // Current slot being processed (0-127)
    reg [1:0] gen_param_idx;         // Parameter index for RNG setup
    reg [1:0] gen_matrices_left;     // Counter for multi-matrix generation
    
    // Display/Print State Registers
    reg [6:0] print_idx;   // Linear index for printing elements
    reg [3:0] print_row;   // Row iterator for printing
    reg [3:0] print_col;   // Column iterator for printing
    reg       print_busy;  // Status flag: printing in progress
    reg       is_conv;     // Flag: printing convolution result (fixed 8x10)
    reg       header_printed;  // Flag: matrix header has been output
    reg       stats_printed;   // Flag: stats header has been output
    
    // Stats Counting Registers
    reg [7:0] stats_total;     // Total count of valid matrices
    reg [7:0] stats_scan_idx;  // Iterator for stats scanning
    reg [3:0] stats_size_m;    // Current M size being counted
    reg [3:0] stats_size_n;    // Current N size being counted
    reg [7:0] stats_size_count;// Count of matrices with current dimensions
    
    // Auto-Select Registers (7-bit for 128 slots)
    reg [6:0] auto_slot_a;     // Selected slot index for Operand A
    reg [6:0] auto_slot_b;     // Selected slot index for Operand B
    reg [6:0] auto_cand_count; // Number of valid candidates found
    reg [7:0] auto_scan_idx;   // Iterator for auto-select scanning
    reg       auto_mode;       // Flag: auto-select mode active
    
    // Manual ID Lookup Registers (7-bit for 128 slots)
    reg [7:0] find_target_id;   // Matrix ID to search for
    reg [6:0] find_slot_result; // Found slot index
    reg       find_slot_found;  // Flag: ID match found
    reg [7:0] find_scan_idx;    // Iterator for lookup
    reg [1:0] operand_count;    // Operand state: 0=Waiting A, 1=Waiting B
    
    // Display Filter Registers
    reg [2:0] filter_m;        // Filter: Target Rows (0 = disabled/unset)
    reg [2:0] filter_n;        // Filter: Target Cols
    reg       filter_active;   // Flag: filtering is active
    
    // RNG Allocator Registers (7-bit for 128 slots)
    reg [7:0] gen_scan_idx;    // Iterator for RNG allocation
    reg [6:0] gen_slot_0;      // Allocated Slot 0
    reg [6:0] gen_slot_1;      // Allocated Slot 1
    reg [2:0] gen_found_count; // Count of usable slots found during scan
    
    // Manual Selection by Dimension Registers (7-bit for 128 slots)
    reg [2:0] sel_m, sel_n;       // Desired dimensions
    reg [6:0] sel_x;              // Desired index (e.g., 5th matrix of size 3x3)
    reg [6:0] sel_match_count;    // Logic: Count of matches found so far
    reg [6:0] sel_match_slot_0, sel_match_slot_1;  // Storage for matched slot indices
    reg [7:0] sel_scan_idx;       // Iterator for selection
    reg [1:0] sel_input_phase;    // Input State: 0=Wait M, 1=Wait N, 2=Wait X
    
    // Echo State Registers (for displaying matrix contents after selection)
    reg [6:0] echo_slot;          // Slot to echo
    reg [2:0] echo_dim_m;         // Rows of matrix to echo
    reg [2:0] echo_dim_n;         // Cols of matrix to echo
    reg [5:0] echo_next_state;    // State to return to after echo complete
    reg [6:0] echo_idx;           // Current element index in echo
    reg [3:0] echo_row;           // Current row in echo print
    reg [3:0] echo_col;           // Current col in echo print
    
    // Configuration Buffers
    reg [1:0] cfg_idx;            // Config input index
    reg [3:0] next_max_mat;       // Temp buffer: Max mats
    reg signed [11:0] next_val_min; // Temp buffer: Min Val
    reg signed [11:0] next_val_max; // Temp buffer: Max Val
    reg [7:0] next_tmr_val;       // Temp buffer: Timer Val
    
    // Input Line Buffer (Max 25 elements + 2 dimensions)
    reg signed [11:0] input_buffer [0:26];  // Buffer for one full command line
    reg [4:0] input_idx;                    // Current buffer write index
    reg       line_started;                 // Flag: input line has begun
    
    // Matrix Echo Registers (7-bit for 128 slots)
    reg [6:0] echo_slot;                    // Slot to echo (0-127)
    reg [5:0] echo_next_state;              // State to return after echo complete
    reg [2:0] echo_dim_m;                   // Echo matrix rows
    reg [2:0] echo_dim_n;                   // Echo matrix cols
    
    integer i; // Loop iterator

    // =========================================================================
    // Main FSM Logic
    // =========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset all critical registers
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
            
            // RNG Defaults
            rng_rows     <= 3'd0;
            rng_cols     <= 3'd0;
            rng_cnt      <= 2'd0;
            rng_slot_addr_0 <= 10'd0;
            rng_slot_addr_1 <= 10'd32;
            
            // Operation Defaults
            op_m         <= 3'd0;
            op_n         <= 3'd0;
            op_p         <= 3'd0;
            op_scalar    <= 12'sd0;
            addr_a       <= 10'd0;  // Will be computed dynamically from slot logic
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
            conv_mode    <= 1'b0;  // Conv mode off at reset
            conv_cycles_display <= 16'd0;
            header_printed <= 1'b0;
            stats_printed  <= 1'b0;
            
            // Stats registers (8-bit for 128 slots)
            stats_total    <= 8'd0;
            stats_scan_idx <= 8'd0;
            
            // Auto-select registers (7-bit for 128 slots)
            auto_slot_a    <= 7'd0;
            auto_slot_b    <= 7'd0;
            auto_cand_count<= 7'd0;
            auto_scan_idx  <= 8'd0;
            auto_mode      <= 1'b0;
            
            // Find slot registers (7-bit for 128 slots)
            find_target_id   <= 8'd0;
            find_slot_result <= 7'd0;
            find_slot_found  <= 1'b0;
            find_scan_idx    <= 8'd0;
            operand_count    <= 2'd0;
            
            // Filter registers
            filter_m      <= 3'd0;
            filter_n      <= 3'd0;
            filter_active <= 1'b0;
            
            // Echo registers
            echo_slot     <= 7'd0;
            echo_dim_m    <= 3'd0;
            echo_dim_n    <= 3'd0;
            echo_next_state <= 6'd0;
            echo_idx      <= 7'd0;
            echo_row      <= 4'd0;
            echo_col      <= 4'd0;
            
            // Config Defaults
            cfg_max_mat  <= 4'd2;  // Default: Max 2 matrices per size
            cfg_val_min  <= 12'sd0;
            cfg_val_max  <= 12'sd9;
            cfg_tmr_val  <= 8'd10; // Default: 10s timeout
            cfg_idx      <= 2'd0;
            input_idx    <= 5'd0;
            line_started <= 1'b0;
            
            // Dynamic Slot Array Initialization (128 slots)
            slot_valid   <= 128'd0;  // All slots empty
            next_matrix_id <= 8'd1;
            
            // Allocation registers (7-bit for 128 slots)
            target_slot      <= 7'd0;
            alloc_scan_idx   <= 8'd0;
            alloc_size_count <= 7'd0;
            alloc_empty_slot <= 7'd0;
            alloc_oldest_slot<= 7'd0;
            alloc_oldest_id  <= 8'hFF;  // Max value for comparison
            alloc_found_empty<= 1'b0;
            
            // Manual selection registers (7-bit for 128 slots)
            sel_m            <= 3'd0;
            sel_n            <= 3'd0;
            sel_x            <= 7'd0;
            sel_match_count  <= 7'd0;
            sel_match_slot_0 <= 7'd0;
            sel_match_slot_1 <= 7'd0;
            sel_scan_idx     <= 8'd0;
            sel_input_phase  <= 2'd0;
            
            // Initialize slot arrays (Verilog-2001 compatible loop)
            for (i = 0; i < MAX_SLOTS; i = i + 1) begin
                slot_m[i]  <= 3'd0;
                slot_n[i]  <= 3'd0;
                slot_id[i] <= 8'd0;
            end
        end else begin
            // Default Signal Behavior
            start_print   <= 1'b0;
            op_start      <= 1'b0;
            rng_start     <= 1'b0;
            timer_start   <= 1'b0;
            mem_global_we <= 1'b0;

            // ============================================================
            // Global S1 (btn_reset) Handler: Return to Main Menu
            // ============================================================
            // Pressing S1 from any state will abort current operation and
            // return to main menu. Excluded states: S_RESET, S_MAIN_MENU
            if (btn_reset && state != S_RESET && state != S_MAIN_MENU) begin
                error_flag   <= 1'b0;
                op_running   <= 1'b0;
                input_idx    <= 5'd0;
                line_started <= 1'b0;
                print_busy   <= 1'b0;
                start_print  <= 1'b1;
                print_type   <= 4'd5;  // Print "[MENU]" message
                print_val    <= 32'd0;
                state        <= S_MAIN_MENU;
            end else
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
                    conv_mode    <= 1'b0;  // Clear conv mode display
                    
                    if (btn_confirm) begin
                        mode_sel <= sw[7:5];
                        state    <= S_MODE_DECODE;
                    end
                end

                S_MODE_DECODE: begin
                    case (mode_sel)
                        3'd0: begin // Matrix Input Mode
                            dim_m      <= 3'd0;
                            dim_n      <= 3'd0;
                            elem_count <= 5'd0;
                            state      <= S_IN_WAIT_DIM;
                        end
                        3'd1: begin // Matrix Generation Mode
                            gen_param_idx <= 2'd0;
                            state         <= S_GEN_WAIT_SPEC;
                        end
                        3'd2: state <= S_DISP_WAIT_QUERY; // Global Display
                        3'd3: state <= S_OP_SELECT_TYPE;  // Matrix Operation
                        3'd4: begin // System Configuration Mode
                            cfg_idx <= 2'd0;
                            state   <= S_CFG_WAIT;
                        end
                        default: state <= S_MAIN_MENU;
                    endcase
                end

                // ============================================================
                // Matrix Input FSM States
                // ============================================================
                S_IN_WAIT_DIM: begin
                    // Single-line input: M N e1 e2 e3 ... (all on one line)
                    // Collect all values until newline
                    if (val_valid) begin
                        // Gap 12b: Input Robustness - Prevent Buffer Overflow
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
                            // Extract dimensions from first two values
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
                            // Check if index is within matrix size
                            if (i < {3'd0, dim_m} * {3'd0, dim_n}) begin
                                if (i + 2 < input_idx) begin
                                    // Value exists in buffer - validate magnitude (-999 to 999)
                                    if (input_buffer[i + 2] > 12'sd999 || input_buffer[i + 2] < -12'sd999) begin
                                        error_flag <= 1'b1;
                                    end
                                    elements[i] <= input_buffer[i + 2];
                                end else begin
                                    // Missing value - pad with 0
                                    elements[i] <= 12'sd0;
                                end
                            end
                        end
                        // Calculate total element count (max 25)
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
                        // Update slot metadata after all elements written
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

                // ============================================================
                // Random Matrix Generation States
                // ============================================================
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
                                // Number of matrices to generate
                                rng_cnt       <= parsed_val[1:0];
                                gen_param_idx <= 2'd0;
                                // Initialize scan for slot allocation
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
                    // Update metadata for the allocated slots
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

                // ============================================================
                // Global Display FSM States
                // ============================================================
                S_DISP_WAIT_QUERY: begin
                    // Initialize print settings and valid slot stats
                    print_idx <= 7'd0;
                    print_row <= 4'd0;
                    print_col <= 4'd0;
                    print_busy <= 1'b0;
                    header_printed <= 1'b0;
                    stats_printed <= 1'b0;
                    stats_total <= 5'd0;
                    stats_scan_idx <= 4'd0;
                    current_slot <= 5'd0;
                    
                    // Branch based on input: specific filter or show all
                    if (val_valid) begin
                        // Parsed value is M (rows) for filter
                        filter_m <= parsed_val[2:0];
                        state <= S_DISP_WAIT_FILTER_N;
                    end else if (btn_confirm) begin
                        // No filter provided - show all valid matrices
                        filter_active <= 1'b0;
                        state <= S_DISP_COUNT;
                    end
                end
                
                S_DISP_WAIT_FILTER_N: begin
                    // Wait for N (cols) filter value
                    if (val_valid) begin
                        filter_n <= parsed_val[2:0];
                        filter_active <= 1'b1;
                        state <= S_DISP_COUNT;
                    end
                end

                S_DISP_OUTPUT: begin
                    // Wait for current element print to complete
                    if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Check for End of Row to insert Newline
                        if (print_col + 1 >= dim_n) begin
                            start_print <= 1'b1;
                            print_type <= 4'd3; // Newline
                        end else begin
                            start_print <= 1'b1;
                            print_type <= 4'd4; // Space
                        end
                        print_busy <= 1'b1;
                        state <= S_DISP_DELIM;
                    end
                end

                S_DISP_DELIM: begin
                    // Wait for delimiter (space/newline) print to complete
                    if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        print_idx <= print_idx + 1;
                        
                        // Wrap column counter for row tracking
                        if (print_col + 1 >= {1'b0, dim_n}) begin
                            print_col <= 4'd0;
                            print_row <= print_row + 1;
                        end

                        // Check if all matrix elements are printed
                        // Use 6-bit extension to prevent 3-bit multiplication overflow
                        if (print_idx + 1 < {3'd0, dim_m} * {3'd0, dim_n}) begin
                            // Calculate Address: current_slot_base + element_index
                            mem_addr <= ({current_slot[3:0], 5'd0}) + print_idx + 1;
                            state <= S_DISP_READ_WAIT;
                        end else begin
                            // Matrix complete, move to next slot
                            current_slot <= current_slot + 1;
                            state <= S_DISP_DONE;
                        end
                    end
                end
                
                S_DISP_READ_WAIT: begin
                    // Print matrix ID header at start of each matrix
                    if (!header_printed) begin
                        if (!print_busy) begin
                            start_print <= 1'b1;
                            print_type <= 4'd6;  // TYPE_HEADER: prints "Matrix ID:" format
                            // Get slot ID (from metadata)
                            print_val <= {24'd0, slot_id[current_slot[3:0]]};
                            print_busy <= 1'b1;
                        end else if (print_done) begin
                            header_printed <= 1'b1;
                            print_busy <= 1'b0;
                            start_print <= 1'b0;
                        end
                    end else begin
                        // Wait state for BRAM read latency (Data assumes stable here)
                        state <= S_DISP_LATCH;
                    end
                end

                S_DISP_LATCH: begin
                    // Latch data from memory to print buffer
                    start_print <= 1'b1;
                    print_type <= 4'd2; // Signed decimal format
                    print_val <= {{20{mem_rdata[11]}}, mem_rdata}; // Sign extension
                    print_busy <= 1'b1;
                    state <= S_DISP_OUTPUT;
                end

                S_DISP_DONE: begin
                    // Iterate through all slots to find next valid matrix
                    if (current_slot < MAX_SLOTS) begin
                        if (slot_valid[current_slot[3:0]]) begin
                            // Check against active filter
                            if (!filter_active || (slot_m[current_slot[3:0]] == filter_m && slot_n[current_slot[3:0]] == filter_n)) begin
                                // Valid match found - setup display
                                dim_m <= slot_m[current_slot[3:0]];
                                dim_n <= slot_n[current_slot[3:0]];
                                mem_addr <= ({current_slot[3:0], 5'd0}); // Slot Base Address
                                print_idx <= 7'd0;
                                print_row <= 4'd0;
                                print_col <= 4'd0;
                                header_printed <= 1'b0;
                                state <= S_DISP_READ_WAIT;
                            end else begin
                                // Filter mismatch
                                current_slot <= current_slot + 1;
                            end
                        end else begin
                            // Empty slot
                            current_slot <= current_slot + 1;
                        end
                    end else begin
                        // All slots scanned, return to menu
                        filter_active <= 1'b0;
                        state <= S_MAIN_MENU;
                    end
                end

                // ============================================================
                // Operation Selection FSM States
                // ============================================================
                S_OP_SELECT_TYPE: begin
                    // Map switches to Operation Type
                    case (sw[7:5])
                        3'd0: begin op_mode <= OP_TRANSPOSE; seg_op_char <= 4'd1; end
                        3'd1: begin op_mode <= OP_ADD;       seg_op_char <= 4'd2; end
                        3'd2: begin op_mode <= OP_SCALAR;    seg_op_char <= 4'd3; end
                        3'd3: begin op_mode <= OP_MATMULT;   seg_op_char <= 4'd4; end
                        3'd4: begin op_mode <= 3'd4;         seg_op_char <= 4'd5; end // New op (Conv)
                        default: begin op_mode <= OP_ADD;    seg_op_char <= 4'd0; end
                    endcase
                    if (btn_confirm)
                        state <= S_OP_SHOW_STOCK;
                end

                S_OP_SHOW_STOCK: begin
                    // Initialize operand selection
                    operand_count <= 2'd0;
                    sel_input_phase <= 2'd0;
                    state <= S_OP_OPERAND_SELECT;
                end

                S_OP_OPERAND_SELECT: begin
                    // Scalar mode special case: wait for scalar value input
                    if (op_mode == OP_SCALAR && operand_count == 2'd1) begin
                        if (btn_confirm) begin
                            if (sw[3:0] > 4'd9) begin
                                // Validation: Scalar must be 0-9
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
                        // Parse matrix selection dimensions
                        // Logic same for Scalar (first operand) and others
                        sel_m <= parsed_val[2:0];
                        sel_input_phase <= 2'd1;  // Advance to wait for N
                        error_flag <= 1'b0;
                        state <= S_SEL_WAIT_MN;
                    end else if (btn_confirm) begin
                        // No manual input? Enter Auto-Select Mode
                        auto_mode <= 1'b1;
                        operand_count <= 2'd0;
                        state <= S_AUTO_SELECT;
                    end
                end

                S_OP_CHECK: begin
                    // Configuration for result dimensions based on operation
                    if (op_mode == 3'd4) begin
                        // Convolution: Fixed 8x10 output
                        is_conv <= 1'b1;
                        op_m <= 3'd5;  // Safety default
                        op_n <= 3'd5;  // Safety default
                    end else begin
                        is_conv <= 1'b0;
                        if (op_mode == OP_MATMULT) begin
                            // MatMul: (MxN) * (NxP) -> MxP
                            op_m <= slot_m[0];  // from A
                            op_n <= slot_n[0];  // common dim
                            op_p <= slot_n[1];  // from B
                        end else if (op_mode == OP_TRANSPOSE) begin
                            // Transpose: MxN -> NxM
                            op_m <= slot_n[0];  // Rows = Input Cols
                            op_n <= slot_m[0];  // Cols = Input Rows
                            op_p <= slot_m[0];
                        end else begin
                            // Add/Scalar: Dimensions unchanged
                            op_m <= slot_m[0];
                            op_n <= slot_n[0];
                            op_p <= slot_n[0];
                        end
                    end
                    // Default Operands (Auto/Manual sets ID, here we map to Addr)
                    // Note: This block assumes operands moved to S0/S1 or addressed directly
                    // This logic seems simplified for 'Auto' where it uses fixed slots 0/1?? 
                    // Verify: manual selection logic writes to addr_a/b elsewhere?
                    addr_a <= 10'd0;    // Slot 0 Base
                    addr_b <= 10'd32;   // Slot 1 Base
                    addr_c <= RESULT_BASE;
                    state  <= S_VALIDATE_OP;
                end

                S_VALIDATE_OP: begin
                    // Strict Compatibility Check before Execution
                    error_flag <= 1'b0;
                    is_conv <= (op_mode == 3'd4);
                    state <= S_EXECUTE_OP; // Default path
                    
                    case (op_mode)
                        OP_ADD: begin
                            // Addition: Match Rows and Cols
                            if (slot_valid[addr_a[8:5]] && slot_valid[addr_b[8:5]]) begin
                                if (slot_m[addr_a[8:5]] != slot_m[addr_b[8:5]] || slot_n[addr_a[8:5]] != slot_n[addr_b[8:5]]) begin
                                    error_flag <= 1'b1; state <= S_ERROR;
                                end
                            end else begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                        OP_MATMULT: begin
                            // Multiplication: A_Cols must equal B_Rows
                            if (slot_valid[addr_a[8:5]] && slot_valid[addr_b[8:5]]) begin
                                if (slot_n[addr_a[8:5]] != slot_m[addr_b[8:5]]) begin
                                    error_flag <= 1'b1; state <= S_ERROR;
                                end
                            end else begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                        OP_TRANSPOSE, OP_SCALAR: begin
                            // Single Operand Check
                            if (!slot_valid[addr_a[8:5]]) begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                        3'd4: begin  // CONVOLUTION
                            // Requires two operands: Image and Kernel
                            if (!slot_valid[addr_a[8:5]] || !slot_valid[addr_b[8:5]]) begin
                                error_flag <= 1'b1; state <= S_ERROR;
                            end
                        end
                    endcase
                end

                S_EXECUTE_OP: begin
                    // Trigger Matrix Operation Module
                    op_start   <= 1'b1;
                    op_running <= 1'b1;
                    
                    if (op_done) begin
                        op_running <= 1'b0;
                        op_start   <= 1'b0;
                        
                        // Capture conv cycles for 7-seg display if convolution
                        if (is_conv) begin
                            conv_mode <= 1'b1;
                            conv_cycles_display <= conv_cycles_in[15:0];
                        end
                        
                        // Prepare for Result Display
                        print_idx  <= 7'd0;
                        print_row  <= 4'd0;
                        print_col  <= 4'd0;
                        print_busy <= 1'b0;
                        mem_addr   <= RESULT_BASE;
                        state      <= S_SHOW_READ_WAIT;
                    end
                end

                S_SHOW_RESULT: begin
                    // Similar to S_DISP_OUTPUT but for Operation Results
                    if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Newline formatting based on result matrix dimensions
                        if (is_conv) begin
                            if (print_col >= 4'd9) begin // Fixed 10 cols
                                start_print <= 1'b1; print_type <= 4'd3;
                            end else begin
                                start_print <= 1'b1; print_type <= 4'd4;
                            end
                        end else if (op_mode == OP_MATMULT) begin
                            // MatMul output cols = op_p
                            if (print_col + 1 >= {1'b0, op_p}) begin
                                start_print <= 1'b1; print_type <= 4'd3;
                            end else begin
                                start_print <= 1'b1; print_type <= 4'd4;
                            end
                        end else begin
                            // Other ops output cols = op_n
                            if (print_col + 1 >= {1'b0, op_n}) begin
                                start_print <= 1'b1; print_type <= 4'd3;
                            end else begin
                                start_print <= 1'b1; print_type <= 4'd4;
                            end
                        end
                        print_busy <= 1'b1;
                        state <= S_SHOW_DELIM;
                    end
                end

                S_SHOW_DELIM: begin
                    // Handle Delimiter and Address Navigation for Results
                    if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        print_idx <= print_idx + 1;
                        
                        // Row wrapping logic
                        if (is_conv) begin
                            if (print_col >= 4'd9) begin
                                print_col <= 4'd0;
                                print_row <= print_row + 1;
                            end
                            // Total count check (8x10 = 80)
                            if (print_idx + 1 < 7'd80) begin
                                mem_addr <= RESULT_BASE + print_idx + 1;
                                state <= S_SHOW_READ_WAIT;
                            end else begin
                                state <= S_BACK_TO_MENU;
                            end
                        end else if (op_mode == OP_MATMULT) begin
                            if (print_col + 1 >= {1'b0, op_p}) begin
                                print_col <= 4'd0;
                                print_row <= print_row + 1;
                            end
                            // Total count: M * P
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
                            // Total count: M * N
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
                    // Memory Read Latency
                    state <= S_SHOW_LATCH;
                end

                S_SHOW_LATCH: begin
                    // Data Valid - Start Print
                    start_print <= 1'b1;
                    print_type <= 4'd2; // Signed Decimal
                    print_val <= {{20{mem_rdata[11]}}, mem_rdata};
                    print_busy <= 1'b1;
                    state <= S_SHOW_RESULT;
                end

                S_BACK_TO_MENU: begin
                    seg_op_char <= 4'd0;  // Reset 7-Seg
                    
                    // Print conv cycles to UART if convolution mode
                    if (is_conv && !print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd12;  // TYPE_CYCLES
                        print_val <= {16'd0, conv_cycles_display};
                        print_busy <= 1'b1;
                    end else if (is_conv && print_busy && print_done) begin
                        print_busy <= 1'b0;
                        start_print <= 1'b0;
                        state <= S_OP_COMPLETE; // Go to post-op workflow
                    end else if (!is_conv) begin
                        state <= S_OP_COMPLETE; // Non-conv: go directly
                    end
                end

                S_ERROR: begin
                    // Error Handling State
                    error_flag  <= 1'b1;
                    timer_start <= 1'b1; // Start standard error timeout
                    state       <= S_COUNTDOWN;
                end

                S_COUNTDOWN: begin
                    // During countdown, user can re-input operands (M N X)
                    if (timer_timeout) begin
                        error_flag <= 1'b0;
                        state      <= S_TIMEOUT;
                    end
                    
                    // Accept operand input via UART (M, N, X sequence)
                    if (val_valid) begin
                        case (sel_input_phase)
                            2'd0: begin
                                sel_m <= parsed_val[2:0];
                                sel_input_phase <= 2'd1;
                            end
                            2'd1: begin
                                sel_n <= parsed_val[2:0];
                                sel_input_phase <= 2'd2;
                            end
                            2'd2: begin
                                sel_x <= parsed_val[3:0];
                                // Input complete, wait for confirm
                            end
                        endcase
                        error_flag <= 1'b0; // Clear error on new input
                    end
                    
                    // On confirm: validate input and proceed
                    if (btn_confirm) begin
                        if (sel_input_phase == 2'd2) begin
                            // Input complete, go validate
                            sel_scan_idx <= 5'd0;
                            sel_match_count <= 4'd0;
                            sel_match_slot_0 <= 4'd0;
                            sel_match_slot_1 <= 4'd0;
                            error_flag <= 1'b0;
                            state <= S_SEL_FIND;
                        end else begin
                            // Incomplete input, return to main menu
                            error_flag <= 1'b0;
                            state <= S_MAIN_MENU;
                        end
                    end
                end

                S_TIMEOUT: begin
                    // Timeout expiry handling - Return to Operand Select
                    operand_count <= 2'd0;
                    sel_input_phase <= 2'd0;
                    state <= S_OP_OPERAND_SELECT;
                end

                // ============================================================
                // System Configuration FSM States
                // ============================================================
                S_CFG_WAIT: begin
                    if (val_valid) begin
                        case (cfg_idx)
                            2'd0: begin // Max Matrices per size
                                next_max_mat <= parsed_val[3:0];
                                cfg_idx <= 2'd1;
                            end
                            2'd1: begin // Min Value Limit
                                next_val_min <= parsed_val[11:0];
                                if (is_neg) next_val_min <= -parsed_val[11:0];
                                cfg_idx <= 2'd2;
                            end
                            2'd2: begin // Max Value Limit
                                next_val_max <= parsed_val[11:0];
                                if (is_neg) next_val_max <= -parsed_val[11:0];
                                cfg_idx <= 2'd3;
                            end
                            2'd3: begin // Timer Value
                                next_tmr_val <= parsed_val[7:0];
                                cfg_idx <= 2'd0;
                                state <= S_CFG_APPLY;
                            end
                        endcase
                    end
                end

                S_CFG_APPLY: begin
                    // Apply all config modifications atomically
                    // Clamp max matrices per size to 1-5
                    if (next_max_mat < 4'd1)
                        cfg_max_mat <= 4'd1;
                    else if (next_max_mat > 4'd5)
                        cfg_max_mat <= 4'd5;
                    else
                        cfg_max_mat <= next_max_mat;
                    
                    cfg_val_min <= next_val_min;
                    cfg_val_max <= next_val_max;
                    // Clamp timer value to 5-15 seconds
                    if (next_tmr_val < 8'd5)
                        cfg_tmr_val <= 8'd5;
                    else if (next_tmr_val > 8'd15)
                        cfg_tmr_val <= 8'd15;
                    else
                        cfg_tmr_val <= next_tmr_val;
                    state <= S_CFG_DONE;
                end

                S_CFG_DONE: begin
                    state <= S_MAIN_MENU;
                end

                // ============================================================
                // Slot Allocation Logic (S_ALLOC_*)
                // Finds best slot for new matrix: Empty > Oldest Replaced
                // ============================================================
                S_ALLOC_SLOT: begin
                    // Initialize search
                    alloc_scan_idx   <= 4'd0;
                    alloc_size_count <= 4'd0;
                    alloc_empty_slot <= 4'd0;
                    alloc_oldest_slot<= 4'd0;
                    alloc_oldest_id  <= 8'hFF;  // Initialize with Max Value
                    alloc_found_empty<= 1'b0;
                    state <= S_ALLOC_SCAN;
                end

                S_ALLOC_SCAN: begin
                    if (alloc_scan_idx < MAX_SLOTS) begin
                        // Check Slot Status
                        if (!slot_valid[alloc_scan_idx]) begin
                            // Found Empty
                            if (!alloc_found_empty) begin
                                alloc_empty_slot  <= alloc_scan_idx;
                                alloc_found_empty <= 1'b1;
                            end
                        end else if (slot_m[alloc_scan_idx] == dim_m && slot_n[alloc_scan_idx] == dim_n) begin
                            // Found Same-Size Occupied - Track ID for replacement policy
                            alloc_size_count <= alloc_size_count + 1;
                            if (slot_id[alloc_scan_idx] < alloc_oldest_id) begin
                                alloc_oldest_id   <= slot_id[alloc_scan_idx];
                                alloc_oldest_slot <= alloc_scan_idx;
                            end
                        end
                        alloc_scan_idx <= alloc_scan_idx + 1;
                    end else begin
                        // Decision Phase
                        if (alloc_size_count < cfg_max_mat) begin
                            // Quota not exceeded
                            if (alloc_found_empty) begin
                                target_slot <= alloc_empty_slot;
                            end else begin
                                // Fallback (Unexpected if memory not full)
                                target_slot <= alloc_oldest_slot;
                            end
                        end else begin
                            // Quota exceeded: Replace oldest of same size
                            target_slot <= alloc_oldest_slot;
                        end
                        state <= S_IN_SAVE;
                    end
                end

                // ============================================================
                // Global Statistics Display (S_DISP_STATS_*)
                // ============================================================
                S_DISP_COUNT: begin
                    // Count total valid matrices
                    if (stats_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[stats_scan_idx])
                            stats_total <= stats_total + 1;
                        stats_scan_idx <= stats_scan_idx + 1;
                    end else begin
                        state <= S_DISP_STATS;
                    end
                end

                S_DISP_STATS: begin
                    // Print Total Count Header
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd7;  // Special Type: "TOTAL: X"
                        print_val <= {27'd0, stats_total};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        stats_printed <= 1'b1;
                        
                        // Setup loop for per-size breakdown
                        stats_size_m <= 4'd1;
                        stats_size_n <= 4'd1;
                        stats_scan_idx <= 4'd0;
                        stats_size_count <= 5'd0;
                        state <= S_DISP_STATS_SCAN;
                    end
                end

                S_DISP_STATS_SCAN: begin
                    // Count frequency of current size (M x N)
                    if (stats_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[stats_scan_idx] && 
                            slot_m[stats_scan_idx] == stats_size_m[2:0] && 
                            slot_n[stats_scan_idx] == stats_size_n[2:0]) begin
                            stats_size_count <= stats_size_count + 1;
                        end
                        stats_scan_idx <= stats_scan_idx + 1;
                    end else begin
                        // Scan complete for this size
                        if (stats_size_count > 0) begin
                            state <= S_DISP_STATS_PRINT;
                        end else begin
                            // No matrices of this size, skip to next size
                            if (stats_size_n < 5) begin
                                stats_size_n <= stats_size_n + 1;
                                stats_scan_idx <= 5'd0;
                                stats_size_count <= 5'd0;
                            end else if (stats_size_m < 5) begin
                                stats_size_m <= stats_size_m + 1;
                                stats_size_n <= 4'd1;
                                stats_scan_idx <= 5'd0;
                                stats_size_count <= 5'd0;
                            end else begin
                                // All sizes checked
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
                            // All sizes done - End Stats Phase
                            current_slot <= 5'd0;
                            state <= S_DISP_DONE;
                        end
                    end
                end

                // ============================================================
                // Auto-Select Logic (S_AUTO_*)
                // Randomly helps user pick valid operands from available slots
                // ============================================================
                S_AUTO_SELECT: begin
                    // Initialize scan for random candidates
                    auto_scan_idx <= 4'd0;
                    auto_cand_count <= 4'd0;
                    auto_slot_a <= 4'd0;
                    auto_slot_b <= 4'd0;
                    state <= S_AUTO_SCAN;
                end

                S_AUTO_SCAN: begin
                    // Scan slots with randomized offset
                    if (auto_scan_idx < MAX_SLOTS) begin
                        // Use matrix_id as random offset to vary selection
                        if (slot_valid[(auto_scan_idx + next_matrix_id[3:0]) & 4'hF]) begin
                            // Pick candidates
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
                        state <= S_AUTO_PICK;
                    end
                end

                S_AUTO_PICK: begin
                    // Convolution Special Case: Image fixed to Slot 0, Kernel from auto-select
                    if (op_mode == 3'd4) begin
                        // CONVOLUTION: addr_a = Slot 0 (Image), addr_b = first found slot (Kernel)
                        if (slot_valid[0] && auto_cand_count >= 1) begin
                            addr_a <= 10'd0;  // Slot 0 for Image
                            addr_b <= ({auto_slot_a, 5'd0});  // First found slot as Kernel
                            dim_m <= slot_m[0];
                            dim_n <= slot_n[0];
                            op_p <= slot_n[auto_slot_a];
                            is_conv <= 1'b1;
                            op_m <= 3'd5; op_n <= 3'd5;
                        end else begin
                            // Error: Slot 0 not valid for convolution
                            error_flag <= 1'b1;
                            state <= S_ERROR;
                        end
                    end else begin
                        // Normal Operation: Use auto-selected slots
                        if (auto_cand_count >= 1) begin
                            addr_a <= ({auto_slot_a, 5'd0});
                            dim_m <= slot_m[auto_slot_a];
                            dim_n <= slot_n[auto_slot_a];
                        end
                        if (auto_cand_count >= 2) begin
                            addr_b <= ({auto_slot_b, 5'd0});
                            op_p <= slot_n[auto_slot_b];
                        end
                        
                        // Set Dimensions based on Op Mode
                        if (op_mode == OP_MATMULT) begin
                            is_conv <= 1'b0;
                            op_m <= slot_m[auto_slot_a];
                            op_n <= slot_n[auto_slot_a];
                        end else if (op_mode == OP_TRANSPOSE) begin
                            is_conv <= 1'b0;
                            op_m <= slot_n[auto_slot_a];
                            op_n <= slot_m[auto_slot_a];
                            op_p <= slot_m[auto_slot_a];
                        end else begin
                            is_conv <= 1'b0;
                            op_m <= slot_m[auto_slot_a];
                            op_n <= slot_n[auto_slot_a];
                            op_p <= slot_n[auto_slot_a];
                        end
                    end
                    
                    // Auto-Scalar Generation (0-9)
                    if (op_mode == OP_SCALAR) begin
                         if (next_matrix_id[3:0] > 9)
                             op_scalar <= {8'd0, next_matrix_id[3:0]} - 12'd10;
                         else
                             op_scalar <= {8'd0, next_matrix_id[3:0]};
                    end
                    
                    // Skip to error on convolution failure, otherwise proceed
                    if (!(op_mode == 3'd4 && (!slot_valid[0] || auto_cand_count < 1))) begin
                        addr_c <= RESULT_BASE;
                        auto_mode <= 1'b0;
                        state <= S_PRINT_OP_A;
                    end
                end

                // ============================================================
                // Find Slot by ID (S_FIND_*)
                // Lookup physical slot index from logical matrix ID
                // ============================================================
                S_FIND_SLOT: begin
                    find_scan_idx   <= 8'd0;
                    find_slot_found <= 1'b0;
                    find_slot_result<= 7'd0;
                    state <= S_FIND_SLOT_SCAN;
                end

                S_FIND_SLOT_SCAN: begin
                    if (find_scan_idx < MAX_SLOTS) begin
                        // Check if current slot ID matches target
                        if (slot_valid[find_scan_idx] && slot_id[find_scan_idx] == find_target_id) begin
                            find_slot_result <= find_scan_idx;
                            find_slot_found  <= 1'b1;
                            
                            // Check Operand Phase (First A or Second B)
                            if (operand_count == 2'd0) begin
                                // Found Operand A
                                addr_a <= ({find_scan_idx, 5'd0});
                                dim_m  <= slot_m[find_scan_idx];
                                dim_n  <= slot_n[find_scan_idx];
                                
                                // Handling for Single-Operand Modes
                                if (op_mode == 3'd0 || op_mode == 3'd4) begin
                                    operand_count <= 2'd0;
                                    addr_c <= RESULT_BASE;
                                    
                                    if (op_mode == 3'd4) begin
                                        // CONVOLUTION: Single selection implies Kernel (Slot B)
                                        // Image (Slot A) defaults to Slot 0
                                        addr_a <= 10'd0; // Default Image
                                        addr_b <= ({find_scan_idx, 5'd0}); // User Selected Kernel
                                        
                                        is_conv <= 1'b1;
                                        op_m <= 3'd5; op_n <= 3'd5;
                                    end else begin
                                        // TRANSPOSE: Selection is Operand A
                                        addr_a <= ({find_scan_idx, 5'd0});
                                        is_conv <= 1'b0;
                                        op_m <= slot_n[find_scan_idx]; // Swap Output Dims
                                        op_n <= slot_m[find_scan_idx];
                                    end
                                    state <= S_VALIDATE_OP;
                                end else begin
                                    // ADD/MULT: Need Second Operand
                                    addr_a <= ({find_scan_idx, 5'd0});
                                    op_m   <= slot_m[find_scan_idx];
                                    op_n   <= slot_n[find_scan_idx];
                                    operand_count <= 2'd1;
                                    state <= S_OP_OPERAND_SELECT;
                                end
                            end else begin
                                // Found Operand B
                                addr_b <= ({find_scan_idx, 5'd0});
                                op_p   <= slot_n[find_scan_idx];
                                operand_count <= 2'd0;
                                addr_c <= RESULT_BASE;
                                is_conv <= 1'b0;
                                state  <= S_VALIDATE_OP;
                            end
                        end else begin
                            find_scan_idx <= find_scan_idx + 1;
                        end
                    end else begin
                        // ID Not Found
                        error_flag <= 1'b1;
                        state <= S_OP_OPERAND_SELECT;
                    end
                end

                // ============================================================
                // Feedback Printing for Auto-Select
                // ============================================================
                S_PRINT_OP_A: begin
                    // Convolution: skip A echo (image is fixed in ROM), go directly to print B (kernel)
                    if (is_conv) begin
                        state <= S_PRINT_OP_B;
                    end else if (!print_busy) begin
                        start_print <= 1'b1;
                        print_type <= 4'd8;  // TYPE_OP_A ("A=")
                        print_val <= {24'd0, slot_id[auto_slot_a]};
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        start_print <= 1'b0;
                        // Setup echo for matrix A
                        echo_slot <= auto_slot_a;
                        echo_dim_m <= slot_m[auto_slot_a];
                        echo_dim_n <= slot_n[auto_slot_a];
                        echo_next_state <= S_PRINT_OP_B;
                        state <= S_ECHO_INIT;
                    end
                end

                S_PRINT_OP_B: begin
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        if (op_mode == OP_SCALAR) begin
                            // Print scalar value for scalar multiplication
                            print_type <= 4'd11;  // TYPE_SCALAR ("S=")
                            print_val <= {{20{op_scalar[11]}}, op_scalar}; // Sign extend scalar
                        end else if (is_conv) begin
                            // Convolution: Print kernel ID (kernel is in auto_slot_a for conv)
                            print_type <= 4'd9;  // TYPE_OP_B ("B=") - using B for kernel
                            print_val <= {24'd0, slot_id[auto_slot_a]};
                        end else begin
                            // Print operand B for other operations
                            print_type <= 4'd9;  // TYPE_OP_B ("B=")
                            print_val <= {24'd0, slot_id[auto_slot_b]};
                        end
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        start_print <= 1'b0;
                        if (op_mode == OP_SCALAR) begin
                            // Scalar mode: no B matrix to echo, go directly to validation
                            state <= S_VALIDATE_OP;
                        end else if (is_conv) begin
                            // Convolution: echo the kernel (auto_slot_a)
                            echo_slot <= auto_slot_a;
                            echo_dim_m <= slot_m[auto_slot_a];
                            echo_dim_n <= slot_n[auto_slot_a];
                            echo_next_state <= S_VALIDATE_OP;
                            state <= S_ECHO_INIT;
                        end else begin
                            // Setup echo for matrix B
                            echo_slot <= auto_slot_b;
                            echo_dim_m <= slot_m[auto_slot_b];
                            echo_dim_n <= slot_n[auto_slot_b];
                            echo_next_state <= S_VALIDATE_OP;
                            state <= S_ECHO_INIT;
                        end
                    end
                end

                S_PRINT_WAIT: begin
                    // Generic wait state for single feedback
                    if (print_done) begin
                        print_busy <= 1'b0;
                        state <= S_OP_OPERAND_SELECT;
                    end
                end

                // ============================================================
                // Manual Selection by Dimensions (M N X)
                // Select x-th matrix of size MxN
                // ============================================================
                S_SEL_WAIT_MN: begin
                    // Waiting for N input (M parsed in prev state)
                    if (val_valid) begin
                        if (sel_input_phase == 2'd1) begin
                            sel_n <= parsed_val[2:0];
                            // Validate Range (1-5)
                            if (sel_m < 3'd1 || sel_m > 3'd5 || 
                                parsed_val[2:0] < 3'd1 || parsed_val[2:0] > 3'd5) begin
                                error_flag <= 1'b1;
                                timer_start <= 1'b1;
                                state <= S_COUNTDOWN;
                            end else begin
                                sel_input_phase <= 2'd2; // Advance to X
                                state <= S_SEL_WAIT_X;
                            end
                        end
                    end
                end
                
                S_SEL_WAIT_X: begin
                    // Wait for X input (Instance Index)
                    if (val_valid) begin
                        sel_x <= parsed_val[3:0];
                        if (parsed_val[3:0] < 4'd1) begin
                            error_flag <= 1'b1;
                            timer_start <= 1'b1;
                            state <= S_COUNTDOWN;
                        end else begin
                            // Start Find Scan
                            sel_scan_idx <= 5'd0;
                            sel_match_count <= 4'd0;
                            sel_match_slot_0 <= 4'd0;
                            sel_match_slot_1 <= 4'd0;
                            state <= S_SEL_FIND;
                        end
                    end
                end
                
                S_SEL_FIND: begin
                    // Scan slots matching specified dimensions
                    if (sel_scan_idx < MAX_SLOTS) begin
                        if (slot_valid[sel_scan_idx] && 
                            slot_m[sel_scan_idx] == sel_m && 
                            slot_n[sel_scan_idx] == sel_n) begin
                            // Store first 2 matches (usually enough for user pick 1 or 2)
                            if (sel_match_count == 0) begin
                                sel_match_slot_0 <= sel_scan_idx[3:0];
                            end else if (sel_match_count == 1) begin
                                sel_match_slot_1 <= sel_scan_idx[3:0];
                            end
                            sel_match_count <= sel_match_count + 1;
                        end
                        sel_scan_idx <= sel_scan_idx + 1;
                    end else begin
                        state <= S_SEL_PICK;
                    end
                end
                
                S_SEL_PICK: begin
                    // Verify selection valid
                    if (sel_x > sel_match_count || sel_match_count == 0) begin
                        error_flag <= 1'b1;
                        timer_start <= 1'b1;
                        state <= S_COUNTDOWN;
                    end else begin
                        // Apply Selection based on Operand Count (A or B)
                        if (operand_count == 2'd0) begin
                            // First Operand A
                            if (sel_x == 4'd1)
                                addr_a <= ({sel_match_slot_0, 5'd0});
                            else
                                addr_a <= ({sel_match_slot_1, 5'd0});
                            
                            // Save logical ID equivalent for printing
                            if (sel_x == 4'd1) auto_slot_a <= sel_match_slot_0;
                            else               auto_slot_a <= sel_match_slot_1;
                            
                            // Handle Dimensions & Special Modes
                            if (op_mode == OP_TRANSPOSE) begin
                                op_m <= sel_n; op_n <= sel_m; // Swap Dims
                            end else if (op_mode == 3'd4) begin
                                // CONVOLUTION: Single Pick = Kernel B
                                auto_slot_b <= (sel_x == 4'd1) ? sel_match_slot_0 : sel_match_slot_1;
                                addr_a <= 10'd0; // Default Image
                                if (sel_x == 4'd1) addr_b <= ({sel_match_slot_0, 5'd0});
                                else               addr_b <= ({sel_match_slot_1, 5'd0});
                                is_conv <= 1'b1;
                            end else begin
                                op_m <= sel_m; op_n <= sel_n;
                            end
                            dim_m <= sel_m; dim_n <= sel_n;
                        end else begin
                            // Second Operand B
                            if (sel_x == 4'd1) addr_b <= ({sel_match_slot_0, 5'd0});
                            else               addr_b <= ({sel_match_slot_1, 5'd0});
                            
                            if (sel_x == 4'd1) auto_slot_b <= sel_match_slot_0;
                            else               auto_slot_b <= sel_match_slot_1;
                            op_p <= sel_n;
                        end
                        state <= S_SEL_SHOW; // Show feedback
                    end
                end
                
                S_SEL_SHOW: begin
                    // Print confirmation "M#ID"
                    if (!print_busy) begin
                        start_print <= 1'b1;
                        // Determined what to print (A or B)
                        if (operand_count == 2'd0) begin
                            if (op_mode == 3'd4) begin
                                print_type <= 4'd9; // Conv: Selected B (Kernel)
                                print_val <= {24'd0, slot_id[auto_slot_b]};
                            end else begin
                                print_type <= 4'd8; // Normal: Selected A
                                print_val <= {24'd0, slot_id[auto_slot_a]};
                            end
                        end else begin
                            print_type <= 4'd9; // Second Operand B
                            print_val <= {24'd0, slot_id[auto_slot_b]};
                        end
                        print_busy <= 1'b1;
                    end else if (print_done) begin
                        print_busy <= 1'b0;
                        
                        // Setup echo for the selected matrix
                        if (operand_count == 2'd0) begin
                            if (op_mode == 3'd4) begin
                                // Conv: echo kernel (B)
                                echo_slot <= auto_slot_b;
                                echo_dim_m <= slot_m[auto_slot_b];
                                echo_dim_n <= slot_n[auto_slot_b];
                            end else begin
                                // Normal: echo A
                                echo_slot <= auto_slot_a;
                                echo_dim_m <= slot_m[auto_slot_a];
                                echo_dim_n <= slot_n[auto_slot_a];
                            end
                            
                            // Determine return state after echo
                            if (op_mode == OP_TRANSPOSE || op_mode == 3'd4) begin
                                addr_c <= RESULT_BASE;
                                echo_next_state <= S_VALIDATE_OP;
                            end else if (op_mode == OP_SCALAR) begin
                                operand_count <= 2'd1;
                                echo_next_state <= S_OP_OPERAND_SELECT;
                            end else begin
                                operand_count <= 2'd1;
                                sel_input_phase <= 2'd0;
                                echo_next_state <= S_OP_OPERAND_SELECT;
                            end
                        end else begin
                            // Second Op: echo B
                            echo_slot <= auto_slot_b;
                            echo_dim_m <= slot_m[auto_slot_b];
                            echo_dim_n <= slot_n[auto_slot_b];
                            is_conv <= 1'b0;
                            addr_c <= RESULT_BASE;
                            echo_next_state <= S_VALIDATE_OP;
                        end
                        state <= S_ECHO_INIT;
                    end
                end


                // ============================================================
                // Post-Operation Workflow Control (S_OP_COMPLETE)
                // User can: Continue same op, Switch op type, or Exit to menu
                // ============================================================
                S_OP_COMPLETE: begin
                    if (btn_confirm) begin
                        case (sw[7:5])
                            3'd0: begin op_mode <= OP_TRANSPOSE; seg_op_char <= 4'd1; end
                            3'd1: begin op_mode <= OP_ADD;       seg_op_char <= 4'd2; end
                            3'd2: begin op_mode <= OP_SCALAR;    seg_op_char <= 4'd3; end
                            3'd3: begin op_mode <= OP_MATMULT;   seg_op_char <= 4'd4; end
                            3'd4: begin op_mode <= 3'd4;         seg_op_char <= 4'd5; end // Conv
                            default: begin
                                // SW[7:5] = 5/6/7 -> Return to Main Menu
                                state <= S_MAIN_MENU;
                            end
                        endcase
                        // If valid op selected (0-4), go to operand selection
                        if (sw[7:5] <= 3'd4) begin
                            operand_count <= 2'd0;
                            sel_input_phase <= 2'd0;
                            state <= S_OP_OPERAND_SELECT;
                        end
                    end
                end


                // ============================================================
                // Matrix Echo States (Display operand contents)
                // ============================================================
                S_ECHO_INIT: begin
                    // Initialize counters for matrix echo
                    print_idx <= 7'd0;
                    print_row <= 4'd0;
                    print_col <= 4'd0;
                    print_busy <= 1'b0;
                    // Set memory address to start of echo_slot
                    mem_addr <= ({echo_slot, 5'd0});
                    state <= S_ECHO_READ;
                end

                S_ECHO_READ: begin
                    // Wait one cycle for BRAM read latency
                    state <= S_ECHO_LATCH;
                end

                S_ECHO_LATCH: begin
                    // Latch data and start printing
                    start_print <= 1'b1;
                    print_type <= 4'd2; // Signed decimal
                    print_val <= {{20{mem_rdata[11]}}, mem_rdata};
                    print_busy <= 1'b1;
                    state <= S_ECHO_PRINT;
                end

                S_ECHO_PRINT: begin
                    // Wait for print to complete
                    if (print_done) begin
                        print_busy <= 1'b0;
                        // Print delimiter (space or newline)
                        if (print_col + 1 >= {1'b0, echo_dim_n}) begin
                            start_print <= 1'b1;
                            print_type <= 4'd3; // Newline
                        end else begin
                            start_print <= 1'b1;
                            print_type <= 4'd4; // Space
                        end
                        print_busy <= 1'b1;
                        state <= S_ECHO_DELIM;
                    end
                end

                S_ECHO_DELIM: begin
                    // Wait for delimiter print, advance counters
                    if (print_done) begin
                        print_busy <= 1'b0;
                        print_col <= print_col + 1;
                        print_idx <= print_idx + 1;

                        // Wrap column counter
                        if (print_col + 1 >= {1'b0, echo_dim_n}) begin
                            print_col <= 4'd0;
                            print_row <= print_row + 1;
                        end

                        // Check if all elements printed
                        if (print_idx + 1 < {3'd0, echo_dim_m} * {3'd0, echo_dim_n}) begin
                            // More elements: read next
                            mem_addr <= ({echo_slot, 5'd0}) + print_idx + 1;
                            state <= S_ECHO_READ;
                        end else begin
                            // Echo complete: go to next state
                            state <= echo_next_state;
                        end
                    end
                end

                default: state <= S_MAIN_MENU;
            endcase

            // RNG Pulse Logic (Strobe rng_start for one cycle in S_GEN_RUN)
            if (state == S_GEN_RUN && rng_start)
                rng_start <= 1'b0;
        end
    end

endmodule
