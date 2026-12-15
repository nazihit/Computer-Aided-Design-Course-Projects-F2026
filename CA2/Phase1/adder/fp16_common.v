module fp16_nonzero(
    input [15:0] x,
    output nz
);
    wire exp_low_nonzero;
    wire fraction_nonzero;

    or_reduce #(.W(4)) u_exp(
        .x(x[13:10]), .y(exp_low_nonzero)
    );

    or_reduce #(.W(10)) u_fraction(
        .x(x[9:0]), .y(fraction_nonzero)
    );

    and_or2 u_valid(
        .x1(exp_low_nonzero),
        .x2(x[14]),
        .b(fraction_nonzero),
        .y(nz)
    );
endmodule