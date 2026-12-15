module mul_full_adder
(
    input a,
    input b,
    input cin,
    output sum,
    output cout
);

    wire p;

    xor2 u_p (
        .a(a),
        .b(b),
        .y(p)
    );

    xor2 u_sum (
        .a(p),
        .b(cin),
        .y(sum)
    );

    mux2 u_carry (
        .sel(p),
        .d1(cin),
        .d0(a),
        .y(cout)
    );

endmodule

module mul_full_adder_one
(
    input a,
    input b,
    output sum,
    output cout
);

    xnor2 u_sum (
        .a(a),
        .b(b),
        .y(sum)
    );

    or2 u_cout (
        .a(a),
        .b(b),
        .y(cout)
    );

endmodule
