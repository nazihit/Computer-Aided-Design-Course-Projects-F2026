module fp16_order(
    input [15:0] a, b,
    output a_ge_b,
    output sign_big,
    output [4:0] exp_big, exp_small,
    output [9:0] frac_big, frac_small
);
    magnitude_ge #(.W(15)) u_compare(
        .a(a[14:0]),
        .b(b[14:0]),
        .ge(a_ge_b)
    );

    mux2 u_sign(
        .sel(a_ge_b),
        .d1(a[15]),
        .d0(b[15]),
        .y(sign_big)
    );

    genvar i;
    generate
        for (i = 0; i < 5; i = i + 1) begin : g_exponent
            mux2 u_big(
                .sel(a_ge_b),
                .d1(a[10+i]),
                .d0(b[10+i]),
                .y(exp_big[i])
            );

            mux2 u_small(
                .sel(a_ge_b),
                .d1(b[10+i]),
                .d0(a[10+i]),
                .y(exp_small[i])
            );
        end

        for (i = 0; i < 10; i = i + 1) begin : g_fraction
            mux2 u_big(
                .sel(a_ge_b),
                .d1(a[i]),
                .d0(b[i]),
                .y(frac_big[i])
            );

            mux2 u_small(
                .sel(a_ge_b),
                .d1(b[i]),
                .d0(a[i]),
                .y(frac_small[i])
            );
        end
    endgenerate
endmodule