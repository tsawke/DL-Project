module conv2d (
    input wire clk,
    input wire rst_n,
    input wire start,
    output reg done,
    
    // Kernel Access (RAM)
    input wire [9:0] kernel_addr_base,
    output reg mem_re,
    output reg [9:0] mem_raddr,
    input wire signed [11:0] mem_rdata, // Kernel Val
    
    // Result Write (RAM)
    output reg mem_we,
    output reg [9:0] mem_waddr,
    output reg signed [11:0] mem_wdata,
    input wire [9:0] result_addr_base,
    
    // ROM Access (Image)
    output reg [3:0] rom_row,
    output reg [3:0] rom_col,
    input wire [3:0] rom_data,
    
    output reg [31:0] cycle_count
);

    parameter IMG_H = 10;
    parameter IMG_W = 12;
    parameter K_SZ  = 3;
    
    localparam OUT_H = IMG_H - K_SZ + 1; // 8
    localparam OUT_W = IMG_W - K_SZ + 1; // 10
    
    localparam S_IDLE       = 4'd0;
    localparam S_LOAD_K_REQ = 4'd1;
    localparam S_LOAD_K_WAIT= 4'd2;
    localparam S_LOAD_K_ACK = 4'd3;
    localparam S_CALC_REQ   = 4'd4;
    localparam S_CALC_WAIT  = 4'd5;
    localparam S_CALC_ACC   = 4'd6;
    localparam S_WRITE      = 4'd7;
    localparam S_DONE       = 4'd8;
    
    reg [3:0] state;
    
    // Kernel Cache
    reg signed [11:0] kernel [0:8];
    reg [3:0] k_cnt; 
    
    // Iterators
    reg [3:0] out_r; 
    reg [3:0] out_c; 
    reg [1:0] kr;    
    reg [1:0] kc;    
    
    reg signed [31:0] acc; 
    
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
                S_LOAD_K_REQ: begin
                    if (k_cnt == 9) begin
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
                    mem_re <= 0;
                    state <= S_LOAD_K_ACK;
                end
                
                S_LOAD_K_ACK: begin
                    kernel[k_cnt] <= mem_rdata;
                    k_cnt <= k_cnt + 1;
                    state <= S_LOAD_K_REQ;
                end
                
                // Calculation Loop
                S_CALC_REQ: begin
                    // Request ROM data at out_r+kr, out_c+kc
                    rom_row <= out_r + kr;
                    rom_col <= out_c + kc;
                    state <= S_CALC_WAIT;
                end
                
                S_CALC_WAIT: begin
                    // Wait for ROM access (1 cycle latency)
                    state <= S_CALC_ACC;
                end
                
                S_CALC_ACC: begin
                    // Accumulate
                    acc <= acc + ({{28{1'b0}}, rom_data} * {{20{kernel[kr*3+kc][11]}}, kernel[kr*3+kc]});
                    
                    if (kc == 2) begin
                        kc <= 0;
                        if (kr == 2) begin
                            kr <= 0;
                            state <= S_WRITE;
                        end else begin
                            kr <= kr + 1;
                            state <= S_CALC_REQ;
                        end
                    end else begin
                        kc <= kc + 1;
                        state <= S_CALC_REQ;
                    end
                end
                
                S_WRITE: begin
                    mem_we <= 1;
                    mem_waddr <= result_addr_base + (out_r * OUT_W) + out_c;
                    mem_wdata <= acc[11:0]; // Truncate to 12-bit
                    
                    if (out_c == OUT_W - 1) begin
                        out_c <= 0;
                        if (out_r == OUT_H - 1) begin
                            state <= S_DONE;
                            out_r <= 0; // Reset for cleanliness
                        end else begin
                            out_r <= out_r + 1;
                            state <= S_CALC_REQ; 
                            acc <= 0; // Reset Acc for next pixel
                             mem_we <= 1; // Keep high for this cycle? No. state transition
                        end
                    end else begin
                        out_c <= out_c + 1;
                        state <= S_CALC_REQ; // Go back to calc next pixel
                        acc <= 0;
                    end
                end 
                // Wait, logic flaw in S_WRITE:
                // I set mem_we=1. FSM moves to S_CALC_REQ (or DONE) next cycle.
                // In next cycle, I must deassert mem_we.
                // But my default else clause doesn't clear mem_we.
                // I should clear signal flags in every state or default block?
                // I'll add "mem_we <= 0" in default or specific next states.
                
                S_DONE: begin
                    mem_we <= 0;
                    done <= 1;
                    if (!start) state <= S_IDLE;
                end
            endcase
            
            // Cleanup WE logic
            if (state == S_WRITE) begin
                // We set mem_we <= 1.
                // Next state must clear it?
                // Actually easier to set pulse.
                // Let's add a state S_WRITE_WAIT to clear it? 
                // Or just clear it in S_CALC_REQ/S_DONE.
            end
            if (state != S_WRITE) mem_we <= 0;
        end
    end

endmodule
