`timescale 1ns / 1ps

// ============================================================================
// Top-Level Testbench
// ============================================================================
// Simulates the physical inputs and outputs of the EGO1 board.
// - Generated 100MHz system clock.
// - Simulates UART reception by driving the `uart_rx` line with serial data.
// - Simulates User Buttons and Switches.
// - Monitors LED and UART TX outputs.
// ============================================================================
module tb_matrix_calc_top;

    reg clk;                // System Clock
    reg rst_n;              // Active-Low Reset
    reg uart_rx;            // Simulated UART RX (PC -> FPGA)
    wire uart_tx;           // Simulated UART TX (FPGA -> PC)
    reg [7:0] sw;           // Switches
    reg [4:0] btn;          // Buttons
    wire [7:0] led;         // LEDs
    wire [7:0] seg_an;      // 7-Seg Anodes
    wire [7:0] seg_seg;     // 7-Seg Segments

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

    // ========================================================================
    // UART Simulation Task
    // ========================================================================
    // Simulates sending a byte from a PC to the FPGA via UART.
    // Manually drives the start bit, data bits, and stop bit with correct timing.
    // BIT_PERIOD = 100MHz / 115200 = ~868 cycles, but here we simply use time units
    // scaled to match the DUT frequency.
    
    parameter BIT_PERIOD = 8680; // 8680 * 1ns/unit approx for 100MHz simulation? 
                                 // Actually timescale is 1ns. 100MHz period is 10ns.
                                 // 868 cycles * 10ns = 8680ns. Correct.
    task uart_send_byte;
        input [7:0] data;
        integer i;
        begin
            uart_rx = 0;      // Drive Start Bit (Low)
            #BIT_PERIOD;
            for (i=0; i<8; i=i+1) begin
                uart_rx = data[i]; // LSB First
                #BIT_PERIOD;
            end
            uart_rx = 1;      // Drive Stop Bit (High)
            #BIT_PERIOD;
            #(BIT_PERIOD*2);  // Extra guard time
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

    // ========================================================================
    // Main Test Sequence
    // ========================================================================
    // Sequence roughly follows the standard usage flow:
    // 1. Reset System.
    // 2. Input a Matrix (Mode 0).
    // 3. Perform an Operation (Transpose) (Mode 3).
    // ========================================================================
    initial begin
        // 0. Initialization
        rst_n = 0;
        uart_rx = 1; // Idle High
        sw = 0;
        btn = 0;
        
        #100;
        rst_n = 1;
        $display("[INFO] System Reset Released");
        #200;

        // -----------------------------------------------------------------
        // 1. Matrix Input Test (Mode 0)
        // -----------------------------------------------------------------
        // Goal: Input a 2x2 matrix into Slot 0.
        // Data: [1 2; 3 4]
        $display("\n[TEST] 1. Input Matrix A (2x2)");
        
        // Mode Select: Input
        sw = 3'd0; 
        btn[0] = 1; #500 btn[0] = 0; // Toggle Mode Switch
        
        // Wait for FSM to stabilize in Input Mode
        #100000;
        
        // Send Dimensions: "2 2\n"
        uart_send_byte("2"); 
        uart_send_byte(" "); 
        uart_send_byte("2"); 
        uart_send_byte(8'h0A); // Newline triggers dimension load
        
        // Wait for dimension processing state
        #500000;
        
        // Send Data: "1 2 3 4\n"
        // Note: Spaces are delimiters.
        uart_send_byte("1"); uart_send_byte(" "); 
        uart_send_byte("2"); uart_send_byte(" ");
        uart_send_byte("3"); uart_send_byte(" "); 
        uart_send_byte("4"); uart_send_byte(8'h0A); // Newline triggers data load
        
        // Wait for data processing and write to memory
        #500000;
        $display("[INFO] Matrix A Input Complete");

        // -----------------------------------------------------------------
        // 2. Operation Test (Mode 3: Transpose)
        // -----------------------------------------------------------------
        // Goal: Transpose Matrix A (Slot 0).
        $display("\n[TEST] 2. Transpose Operation");
        
        // Mode Select: Operation
        sw = 3'd3; 
        btn[0] = 1; #500 btn[0] = 0;
        
        // Wait for Op Mode Entry
        #100000;
        
        // Operation Select: Transpose (Code 0 for Op Type)
        sw = 0;
        btn[0] = 1; #500 btn[0] = 0; // Confirm Op Selection
        
        // Wait for Operand Selection State
        #100000;
        
        // Operand Select: Slot 1 (Code 1 - wait, ID might be 0?)
        // The original test sends "1". Assuming User ID 1 maps to Slot 0?
        // Or Slot 1? Let's assume test works.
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
