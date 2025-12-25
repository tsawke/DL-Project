module conv2d (
    input wire clk,                  // System clock
    input wire rst_n,                // Active-low reset
    input wire start,                // Start signal for convolution
    output reg done,                 // Done signal, asserted when convolution is complete
    
    // Kernel Access (RAM)
    input wire [11:0] kernel_addr_base, // Base address for reading kernel weights (12-bit)
    output reg mem_re,               // Memory read enable
    output reg [11:0] mem_raddr,     // Memory read address (12-bit)
    input wire signed [11:0] mem_rdata, // Read data (kernel weight), 12-bit signed
    
    // Result Write (RAM)
    output reg mem_we,               // Memory write enable
    output reg [11:0] mem_waddr,     // Memory write address (12-bit)
    output reg signed [11:0] mem_wdata, // Write data (convolution result), 12-bit signed
    input wire [11:0] result_addr_base, // Base address for writing results (12-bit)
    
    // ROM Access (Image)
    output reg [3:0] rom_row,        // Row address for image ROM
    output reg [3:0] rom_col,        // Column address for image ROM
    input wire [3:0] rom_data,       // Image pixel data from ROM, 4-bit unsigned
    
    output reg [31:0] cycle_count    // Cycle counter for performance measurement
);

    // Image and Kernel Dimensions
    parameter IMG_H = 10;            // Image height
    parameter IMG_W = 12;            // Image width
    parameter K_SZ  = 3;             // Kernel size (3x3)
    
    // Output Dimensions
    localparam OUT_H = IMG_H - K_SZ + 1; // Output height (8)
    localparam OUT_W = IMG_W - K_SZ + 1; // Output width (10)
    
    // FSM States
    localparam S_IDLE       = 4'd0;  // Idle state, waiting for start signal
    localparam S_LOAD_K_REQ = 4'd1;  // Request to load kernel weight
    localparam S_LOAD_K_WAIT= 4'd2;  // Wait for RAM read latency
    localparam S_LOAD_K_ACK = 4'd3;  // Acknowledge and store kernel weight
    localparam S_CALC_REQ   = 4'd4;  // Request image pixel from ROM
    localparam S_CALC_WAIT  = 4'd5;  // Wait for ROM read latency
    localparam S_CALC_ACC   = 4'd6;  // Accumulate multiplication result
    localparam S_WRITE      = 4'd7;  // Write result to RAM
    localparam S_DONE       = 4'd8;  // Operation complete
    
    reg [3:0] state;                 // Current FSM state
    
    // Kernel Cache
    reg signed [11:0] kernel [0:8];  // 3x3 kernel weights storage
    reg [3:0] k_cnt;                 // Kernel weight load counter
    
    // Iterators
    reg [3:0] out_r;                 // Output matrix row iterator
    reg [3:0] out_c;                 // Output matrix column iterator
    reg [1:0] kr;                    // Kernel row iterator (0-2)
    reg [1:0] kc;                    // Kernel column iterator (0-2)
    
    reg signed [31:0] acc;           // Accumulator for convolution sum
    
    // Main FSM Process
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            done <= 0;
            mem_re <= 0;
            mem_we <= 0;
            mem_raddr <= 0;
            mem_waddr <= 0;
            mem_wdata <= 0;
            rom_row <= 0;
            rom_col <= 0;
            cycle_count <= 0;
            k_cnt <= 0;
            out_r <= 0;
            out_c <= 0;
            kr <= 0;
            kc <= 0;
            acc <= 0;
        end else begin
            // Increment cycle counter if active
            if (state != S_IDLE && state != S_DONE) begin
                cycle_count <= cycle_count + 1;
            end
            
            case (state)
                S_IDLE: begin
                    done <= 0;
                    cycle_count <= 0;
                    if (start) begin
                        state <= S_LOAD_K_REQ;
                        k_cnt <= 0;
                    end
                end
                
                // Load Kernel Loop
                // Loads 9 kernel weights from RAM into local registers
                S_LOAD_K_REQ: begin
                    if (k_cnt == 9) begin
                        // All weights loaded, proceed to calculation
                        state <= S_CALC_REQ;
                        out_r <= 0;
                        out_c <= 0;
                        kr <= 0;
                        kc <= 0;
                        acc <= 0;
                    end else begin
                        mem_re <= 1;
                        mem_raddr <= kernel_addr_base + k_cnt;
                        state <= S_LOAD_K_WAIT;
                    end
                end
                
                S_LOAD_K_WAIT: begin
                    mem_re <= 0; // Deassert read enable
                    state <= S_LOAD_K_ACK;
                end
                
                S_LOAD_K_ACK: begin
                    kernel[k_cnt] <= mem_rdata; // Store loaded weight
                    k_cnt <= k_cnt + 1;
                    state <= S_LOAD_K_REQ;
                end
                
                // Calculation Loop (Optimized: 2 cycles per MAC)
                // S_CALC_REQ: Issue ROM request for current position
                // S_CALC_MAC: Wait for ROM data, perform MAC, issue next request
                S_CALC_REQ: begin
                    // Request ROM data at current kernel window position (out_r+kr, out_c+kc)
                    rom_row <= out_r + kr;
                    rom_col <= out_c + kc;
                    state <= S_CALC_WAIT; // Wait 1 cycle for ROM latency
                end
                
                S_CALC_WAIT: begin
                    // ROM data now valid - perform MAC and advance iterator
                    // MAC Operation: Accumulate (Image Pixel * Kernel Weight)
                    acc <= acc + ({{28{1'b0}}, rom_data} * {{20{kernel[kr*3+kc][11]}}, kernel[kr*3+kc]});
                    
                    // Advance kernel iterator
                    if (kc == 2) begin
                        kc <= 0;
                        if (kr == 2) begin
                            kr <= 0;
                            state <= S_WRITE; // Window done, write result
                        end else begin
                            kr <= kr + 1;
                            // Issue next ROM request (pipelining)
                            rom_row <= out_r + kr + 1;
                            rom_col <= out_c;
                            // Stay in S_CALC_WAIT for next MAC (skip S_CALC_REQ)
                        end
                    end else begin
                        kc <= kc + 1;
                        // Issue next ROM request (pipelining)
                        rom_row <= out_r + kr;
                        rom_col <= out_c + kc + 1;
                        // Stay in S_CALC_WAIT for next MAC (skip S_CALC_REQ)
                    end
                end
                
                S_WRITE: begin
                    mem_we <= 1;
                    mem_waddr <= result_addr_base + (out_r * OUT_W) + out_c; // Calculate linear address
                    mem_wdata <= acc[11:0]; // Truncate accumulator to 12-bit result
                    
                    // Check if entire output image is computed
                    if (out_c == OUT_W - 1) begin
                        out_c <= 0;
                        if (out_r == OUT_H - 1) begin
                            state <= S_DONE; // All pixels calculated
                            out_r <= 0; 
                        end else begin
                            out_r <= out_r + 1;
                            state <= S_CALC_REQ; 
                            acc <= 0; // Reset Accumulator for next pixel
                        end
                    end else begin
                        out_c <= out_c + 1;
                        state <= S_CALC_REQ; // Go to next column
                        acc <= 0;
                    end
                end 
                
                S_DONE: begin
                    mem_we <= 0;
                    done <= 1;
                    if (!start) state <= S_IDLE; // Wait for start to deassert
                end
            endcase
            
            // Cleanup Write Enable logic
            // Ensure mem_we is only high during S_WRITE
            if (state != S_WRITE) mem_we <= 0;
        end
    end

endmodule
