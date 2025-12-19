module countdown_timer #(
    parameter CLK_FREQ = 100000000
) (
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [7:0] init_val,
    output reg [7:0] count,
    output reg timeout
);

    reg [31:0] ticks;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 0;
            timeout <= 0;
            ticks <= 0;
        end else begin
            if (start) begin
                count <= init_val;
                timeout <= 0;
                ticks <= 0;
            end else if (count > 0 && !timeout) begin
                if (ticks == CLK_FREQ - 1) begin
                    ticks <= 0;
                    count <= count - 1;
                    if (count == 1) timeout <= 1;
                end else begin
                    ticks <= ticks + 1;
                end
            end
        end
    end

endmodule
