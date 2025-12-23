module led_driver (
    input wire clk,                  // System clock (Unused in combinational logic)
    input wire rst_n,                // Active-low reset (Unused in combinational logic)
    input wire error_flag,           // System Error Flag
    input wire op_running,           // Operation in progress (Unused in current map)
    input wire config_mode,          // Configuration mode active (Unused in current map)
    input wire uart_rx_active,       // UART RX activity (Unused in current map)
    input wire uart_tx_active,       // UART TX activity (Unused in current map)
    input wire btn_confirm_debug,    // Debug: raw button state (S0)
    input wire btn_reset_debug,      // Debug: raw button state (S1)
    input wire [4:0] fsm_state_debug,// Debug: FSM state index
    input wire [2:0] sw_debug,       // Debug: raw switch values
    output wire [7:0] led            // 8-bit LED output
);

    // ========================================================================
    // LED Mapping Configuration
    // ========================================================================
    // Currently configured for Debugging mode to visualize internal states.
    //
    // LED[2:0] : Lower 3 bits of FSM state index (Visual check of state transitions)
    // LED[5:3] : Raw state of Switches [2:0] (Verifies physical switch polarity)
    // LED[6]   : Raw state of Confirm Button S0 (Verifies physical button press)
    // LED[7]   : Error Flag (Visual indicator of error condition like invalid input)
    
    assign led[2:0] = fsm_state_debug[2:0];   // Monitor FSM LSBs
    assign led[5:3] = sw_debug;               // Monitor Switch Levels
    assign led[6]   = btn_confirm_debug;      // Monitor Button S0
    assign led[7]   = error_flag;             // Error Indicator (K1 on board)

endmodule
