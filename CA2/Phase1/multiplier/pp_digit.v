module mul_pp_digit #(parameter K0 = 1)
(
    input d1,
    input d0,
    input [9:0] fa,
    input [12:0] m3,
    output [12:0] pp
);

    wire [11:0] m1x;
    wire [11:0] m2x;

    assign m1x = {1'b0, 1'b1, fa};
    assign m2x = {1'b1, fa, 1'b0};

    genvar k;

    generate
        for (k = K0; k < 12; k = k + 1) begin : g_pp
            mux4 u_pp (
                .s1(d1),
                .s0(d0),
                .d3(m3[k]),
                .d2(m2x[k]),
                .d1(m1x[k]),
                .d0(1'b0),
                .y(pp[k])
            );
        end
    endgenerate

    and3 u_top (
        .a(d1),
        .b(d0),
        .c(m3[12]),
        .y(pp[12])
    );

endmodule
