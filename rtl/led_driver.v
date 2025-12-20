module led_driver (
    input wire clk,
    input wire rst_n,
    input wire error_flag,
    input wire op_running,
    input wire config_mode,
    input wire uart_rx_active,
    input wire uart_tx_active,
    input wire btn_confirm_debug,   // Debug: raw button state
    input wire btn_reset_debug,     // Debug: raw button state
    input wire [4:0] fsm_state_debug, // Debug: FSM state
    input wire [2:0] sw_debug,      // Debug: raw switch values
    output wire [7:0] led
);

    // LED[2:0] = FSM state (lower 3 bits for visibility)
    // LED[5:3] = SW[2:0] raw values (debug switch polarity)
    // LED[6] = btn_confirm (S0) pressed
    // LED[7] = uart_rx_active
    
    assign led[2:0] = fsm_state_debug[2:0];  // Show FSM state
    assign led[5:3] = sw_debug;               // Show raw switch values
    assign led[6] = btn_confirm_debug;        // S0 button
    assign led[7] = error_flag;               // Error indicator (K1)

endmodule
