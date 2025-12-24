`timescale 1ns / 1ps

module bench_conv_perf;

    reg clk;
    reg rst_n;
    reg start;
    wire done;
    
    // Memory Interface Mocks
    wire [9:0] kernel_addr_base = 10'd0;
    wire mem_re;
    wire [9:0] mem_raddr;
    reg signed [11:0] mem_rdata;
    
    wire mem_we;
    wire [9:0] mem_waddr;
    wire signed [11:0] mem_wdata;
    wire [9:0] result_addr_base = 10'd100;
    
    // ROM Interface
    wire [3:0] rom_row;
    wire [3:0] rom_col;
    wire [3:0] rom_data;
    wire [31:0] cycle_count;

    // Instantiate Unit Under Test (UUT)
    conv2d u_conv (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .done(done),
        .kernel_addr_base(kernel_addr_base),
        .mem_re(mem_re),
        .mem_raddr(mem_raddr),
        .mem_rdata(mem_rdata),
        .mem_we(mem_we),
        .mem_waddr(mem_waddr),
        .mem_wdata(mem_wdata),
        .result_addr_base(result_addr_base),
        .rom_row(rom_row),
        .rom_col(rom_col),
        .rom_data(rom_data),
        .cycle_count(cycle_count)
    );

    // Instantiate Image ROM
    input_image_rom u_rom (
        .clk(clk),
        .x(rom_row),
        .y(rom_col),
        .data_out(rom_data)
    );

    // Clock Gen
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz
    end

    // Memory Mock Logic (Return Dummy Kernel Weights)
    always @(posedge clk) begin
        if (mem_re) begin
            // Return simple weight (e.g., 1) to avoid X states
            mem_rdata <= 12'sd1;
        end
    end

    // Test Sequence
    initial begin
        rst_n = 0;
        start = 0;
        #100;
        rst_n = 1;
        #50;
        
        // Synchronize with clock to avoid race conditions
        @(posedge clk);
        #1; // Small hold to ensure visibility if using blocking, or just use non-blocking
        start <= 1;
        @(posedge clk);
        start <= 0;
        
        // Wait for Done
        wait(done);
        @(posedge clk); // Wait one more cycle for counters to latch final state
        
        // Report Metrics
        $display("--------------------------------------------------");
        $display("PERFORMANCE METRIC: CONV_CYCLES = %d", cycle_count);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule
