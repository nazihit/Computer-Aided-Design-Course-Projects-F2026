module align_shifter #(parameter W = 11)(
    input [W-1:0] x,
    input [4:0] amount,
    output [W-1:0] y
);
    wire [W-1:0] stage1;
    wire [W+2:0] padded1 = {3'b000, x};
    wire [W+11:0] padded2 = {12'b000000000000, stage1};

    wire hi2;

    or2 u_hi2(
        .a(amount[2]), .b(amount[4]), .y(hi2)
    );

    genvar k;
    generate
        for (k = 0; k < W; k = k + 1) begin : g_shift
            mux4 u_low(
                .s1(amount[1]), .s0(amount[0]),
                .d3(padded1[k+3]),
                .d2(padded1[k+2]),
                .d1(padded1[k+1]),
                .d0(padded1[k]),
                .y(stage1[k])
            );

            mux4_or u_high(
                .s1a(amount[3]), .s1b(amount[4]), .s0(hi2),
                .d3(padded2[k+12]),
                .d2(padded2[k+8]),
                .d1(padded2[k+4]),
                .d0(padded2[k]),
                .y(y[k])
            );
        end
    endgenerate
endmodule
