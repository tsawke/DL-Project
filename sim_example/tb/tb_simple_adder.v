`timescale 1ns / 1ps

module tb_simple_adder;

    reg clk;
    reg rst_n;
    reg [3:0] a, b;
    wire [4:0] sum;

    // Instantiate DUT
    simple_adder u_dut (
        .clk(clk),
        .rst_n(rst_n),
        .a(a), .b(b),
        .sum(sum)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz
    end

    // Test Sequence
    initial begin
        $display("Starting Simulation...");
        rst_n = 0;
        a = 0; b = 0;
        #20;
        rst_n = 1;
        #10;
        
        // Test Case 1
        a = 3; b = 4;
        #10;
        if (sum !== 7) $display("Error: 3+4 != %d", sum);
        else $display("Pass: 3+4 = 7");
        
        // Test Case 2
        a = 15; b = 1;
        #10;
        if (sum !== 16) $display("Error: 15+1 != %d", sum);
        else $display("Pass: 15+1 = 16");
        
        $display("Simulation Finished.");
        $finish;
    end

endmodule
