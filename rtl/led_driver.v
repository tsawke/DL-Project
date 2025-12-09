module led_driver (
    input wire clk,
    input wire rst_n,
    input wire error_flag,
    input wire op_running,
    input wire config_mode,
    input wire uart_rx_active,
    input wire uart_tx_active,
    output wire [7:0] led
);

    assign led[0] = error_flag;
    assign led[1] = op_running;
    assign led[2] = config_mode;
    assign led[3] = uart_rx_active;
    assign led[4] = uart_tx_active;
    assign led[7:5] = 3'b0; // Reserved

endmodule
