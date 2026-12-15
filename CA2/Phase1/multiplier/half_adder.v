module mul_half_adder
(
    input a,
    input b,
    output sum,
    output cout
);

    xor2 u_sum (
        .a(a),
        .b(b),
        .y(sum)
    );

    and2 u_cout (
        .a(a),
        .b(b),
        .y(cout)
    );

endmodule