`timescale 1ns / 1ps

module tb_matrix_calc_top;

    reg clk;
    reg rst_n;
    reg uart_rx;
    wire uart_tx;
    reg [7:0] sw;
    reg [4:0] btn; // 0:Confirm
    wire [7:0] led;
    wire [7:0] seg_an;
    wire [7:0] seg_seg;

    matrix_calc_top u_dut (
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
    
    // UART Tasks
    parameter BIT_PERIOD = 8680; // 115200 baud @ 1ns resolution (approx)

    task uart_send_byte;
        input [7:0] data;
        integer i;
        begin
            uart_rx = 0; // Start bit
            #BIT_PERIOD;
            for (i=0; i<8; i=i+1) begin
                uart_rx = data[i];
                #BIT_PERIOD;
            end
            uart_rx = 1; // Stop bit
            #BIT_PERIOD;
        end
    endtask

    initial begin
        // Init
        rst_n = 0;
        uart_rx = 1;
        sw = 0;
        btn = 0;
        
        #100;
        rst_n = 1;
        #100;
        
        // Test 1: Enter Input Mode
        sw = 0; // Input Mode
        btn[0] = 1; // Confirm
        #20 btn[0] = 0;
        
        // Test 2: Send Matrix Dims (2 x 2)
        // Send "2"
        uart_send_byte("2");
        // Send Space (Delimiter)
        uart_send_byte(" ");
        // Send "2"
        uart_send_byte("2");
        // Send Newline
        uart_send_byte(8'h0A); 
        
        #100000; // Wait for processing
        
        $finish;
    end

endmodule
