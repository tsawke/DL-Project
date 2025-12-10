module matrix_mem (
    input  wire              clk,
    input  wire              we,
    input  wire [9:0]        w_addr,
    input  wire signed [11:0] w_data,
    input  wire [9:0]        r_addr,
    output reg  signed [11:0] r_data
);

    reg signed [11:0] mem [0:1023];

    always @(posedge clk) begin
        if (we)
            mem[w_addr] <= w_data;
        r_data <= mem[r_addr];
    end

endmodule
