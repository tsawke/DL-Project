module rand_matrix_gen (
    input wire clk,
    input wire rst_n,
    
    // Control interface
    input wire start,
    input wire [2:0] rows,    // 1-5
    input wire [2:0] cols,    // 1-5
    input wire [1:0] count,   // 1-2
    output reg done,
    
    // RNG interface
    output reg rng_enable,
    input wire [7:0] rng_data,
    
    // Memory interface
    output reg mem_we,
    output reg [6:0] mem_addr,
    output reg [7:0] mem_wdata
);

    localparam S_IDLE  = 2'b00;
    localparam S_GEN   = 2'b01;
    localparam S_DONE  = 2'b10;

    reg [1:0] state;
    reg [2:0] cnt_matrix;
    reg [2:0] cnt_row;
    reg [2:0] cnt_col;
    
    // Address mapping helper needed?
    // Assuming simple linear mapping: Matrix 0 starts at 0, Matrix 1 starts as M*N?
    // For simplicitly in this project, we might hardcode slots.
    // Slot 0: Addr 0..24 (max 5x5)
    // Slot 1: Addr 25..49
    // Logic needs to know where to write.
    // Let's assume Slot 0 base = 0, Slot 1 base = 32 (power of 2 ease).
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            done <= 0;
            rng_enable <= 0;
            mem_we <= 0;
            cnt_matrix <= 0;
            cnt_row <= 0;
            cnt_col <= 0;
        end else begin
            case (state)
                S_IDLE: begin
                    done <= 0;
                    if (start) begin
                        cnt_matrix <= 0;
                        cnt_row <= 0;
                        cnt_col <= 0;
                        state <= S_GEN;
                        rng_enable <= 1; // Start cycling RNG
                    end
                end

                S_GEN: begin
                    mem_we <= 1;
                    
                    // Simple Modulo 10 for 0-9 range
                    mem_wdata <= (rng_data % 10); 
                    
                    // Compute Address
                    // Base + Row*Col_Width + Col? NO, row-major flat.
                    // Base + Row*cols + col ?
                    // Actually, since we fill linearly, we can just increment addr?
                    // But we need to support variable matrix sizes.
                    // Let's adhere to "stored at specific slots".
                    // Slot 0: 0. 
                    // Slot 1: 32.
                    if (cnt_matrix == 0) 
                        mem_addr <= (cnt_row * cols) + cnt_col;
                    else
                        mem_addr <= 32 + (cnt_row * cols) + cnt_col;
                    
                    // Increment counters
                    if (cnt_col == cols - 1) begin
                        cnt_col <= 0;
                        if (cnt_row == rows - 1) begin
                            cnt_row <= 0;
                            if (cnt_matrix == count - 1) begin
                                state <= S_DONE;
                                rng_enable <= 0;
                            end else begin
                                cnt_matrix <= cnt_matrix + 1;
                            end
                        end else begin
                            cnt_row <= cnt_row + 1;
                        end
                    end else begin
                        cnt_col <= cnt_col + 1;
                    end
                end

                S_DONE: begin
                    mem_we <= 0;
                    done <= 1;
                    if (!start) begin
                        state <= S_IDLE;
                    end
                end
            endcase
        end
    end

endmodule
