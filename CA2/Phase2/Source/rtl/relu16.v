module relu16 (
    input [15:0] x,
    output [15:0] y
);

    wire frac0;
    wire frac1;
    wire frac2;
    wire frac_nz;

    wire exp_hi;
    wire exp_ones;

    wire is_nan;
    wire clear_result;


    or4 u_frac0 (
        .a(x[9]),
        .b(x[8]),
        .c(x[7]),
        .d(x[6]),
        .y(frac0)
    );

    or4 u_frac1 (
        .a(x[5]),
        .b(x[4]),
        .c(x[3]),
        .d(x[2]),
        .y(frac1)
    );

    or2 u_frac2 (
        .a(x[1]),
        .b(x[0]),
        .y(frac2)
    );

    or4 u_frac_nz (
        .a(frac0),
        .b(frac1),
        .c(frac2),
        .d(1'b0),
        .y(frac_nz)
    );


    and3 u_exp_hi (
        .a(x[14]),
        .b(x[13]),
        .c(x[12]),
        .y(exp_hi)
    );

    and3 u_exp_ones (
        .a(exp_hi),
        .b(x[11]),
        .c(x[10]),
        .y(exp_ones)
    );

    and2 u_nan (
        .a(exp_ones),
        .b(frac_nz),
        .y(is_nan)
    );


    or2 u_clear (
        .a(x[15]),
        .b(is_nan),
        .y(clear_result)
    );


    genvar i;

    generate
        for (i = 0; i < 16; i = i + 1) begin : g_relu

            andn2 u_bit (
                .a(x[i]),
                .b(clear_result),
                .y(y[i])
            );

        end
    endgenerate

endmodule