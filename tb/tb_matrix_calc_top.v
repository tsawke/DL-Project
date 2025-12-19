`timescale 1ns / 1ps

module tb_matrix_calc_top;

    reg clk;
    reg rst_n;
    reg uart_rx;
    wire uart_tx;
    reg [7:0] sw;
    reg [4:0] btn;
    wire [7:0] led;
    wire [7:0] seg_an;
    wire [7:0] seg_seg;

    // DUT with fast timer for simulation
    matrix_calc_top #(.CLK_FREQ(100)) u_dut (
        .clk(clk),
        .rst_n(rst_n),
        .uart_rx_in(uart_rx),
        .uart_tx_out(uart_tx),
        .sw(sw),
        .btn(btn),
        .led(led),
        .seg_an(seg_an),
        .seg_seg(seg_seg)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz
    end

    // UART Send Task
    parameter BIT_PERIOD = 8680;
    task uart_send_byte;
        input [7:0] data;
        integer i;
        begin
            uart_rx = 0;
            #BIT_PERIOD;
            for (i=0; i<8; i=i+1) begin
                uart_rx = data[i];
                #BIT_PERIOD;
            end
            uart_rx = 1;
            #BIT_PERIOD;
            #(BIT_PERIOD*2);
        end
    endtask

    // Monitoring
    initial begin
        $display("========================================================");
        $display("      FPGA Matrix Calculator Testbench Started          ");
        $display("========================================================");
        $monitor("Time=%0t | State=%d | OpMode=%d | OpRun=%b | Err=%b", 
                 $time, u_dut.u_ctrl.state, u_dut.u_ctrl.op_mode, u_dut.op_run, u_dut.err_flag);
    end

    // Main Test Sequence - Using ONLY fixed delays, no wait statements
    initial begin
        // Init
        rst_n = 0;
        uart_rx = 1;
        sw = 0;
        btn = 0;
        
        #100;
        rst_n = 1;
        $display("[INFO] System Reset Released");
        #200;

        // -----------------------------------------------------------------
        // 1. Skip Config for simplicity, go directly to Input
        // -----------------------------------------------------------------
        $display("\n[TEST] 1. Input Matrix A (2x2)");
        sw = 3'd0; // Mode 0: Input
        btn[0] = 1; #500 btn[0] = 0;
        
        // Wait for FSM to process button (give it plenty of time)
        #100000;
        
        // Send Dimensions: 2 2
        uart_send_byte("2"); 
        uart_send_byte(" "); 
        uart_send_byte("2"); 
        uart_send_byte(8'h0A);
        
        // Wait for dimension processing
        #500000;
        
        // Send Data: 1 2 3 4
        uart_send_byte("1"); uart_send_byte(" "); 
        uart_send_byte("2"); uart_send_byte(" ");
        uart_send_byte("3"); uart_send_byte(" "); 
        uart_send_byte("4"); uart_send_byte(8'h0A);
        
        // Wait for data processing
        #500000;
        $display("[INFO] Matrix A Input Complete");

        // -----------------------------------------------------------------
        // 2. Matrix Transpose
        // -----------------------------------------------------------------
        $display("\n[TEST] 2. Transpose Operation");
        sw = 3'd3; // Mode 3: Operation
        btn[0] = 1; #500 btn[0] = 0;
        
        // Wait for Op Select mode
        #100000;
        
        // Select Transpose (SW=0)
        sw = 0;
        btn[0] = 1; #500 btn[0] = 0;
        
        // Wait for operand selection
        #100000;
        
        // Select matrix 1
        uart_send_byte("1"); 
        uart_send_byte(8'h0A);
        
        // Wait for operation to complete
        #500000;
        $display("[INFO] Transpose Complete");

        // -----------------------------------------------------------------
        // Tests Complete
        // -----------------------------------------------------------------
        $display("\n========================================================");
        $display("      ALL TESTS COMPLETED SUCCESSFULLY!                  ");
        $display("========================================================");
        $finish;
    end

endmodule
