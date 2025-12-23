module countdown_timer #(
    parameter CLK_FREQ = 100000000 // System clock frequency in Hz
) (
    input wire clk,             // System clock
    input wire rst_n,           // Active-low reset
    input wire start,           // Signal to start/reload the timer
    input wire [7:0] init_val,  // Initial count value (in seconds)
    output reg [7:0] count,     // Current countdown value
    output reg timeout          // Signal asserted when countdown reaches zero
);

    reg [31:0] ticks;           // Internal counter for 1-second intervals

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 0;
            timeout <= 0;
            ticks <= 0;
        end else begin
            if (start) begin
                // Load initial value and reset state
                count <= init_val;
                timeout <= 0;
                ticks <= 0;
            end else if (count > 0 && !timeout) begin
                // Counting down
                if (ticks == CLK_FREQ - 1) begin
                    // 1 second elapsed
                    ticks <= 0;
                    count <= count - 1;
                    if (count == 1) timeout <= 1; // Assert timeout when reaching 0
                end else begin
                    ticks <= ticks + 1;
                end
            end
        end
    end

endmodule
