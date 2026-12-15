module mul_row_add
(
    input [11:0] s,
    input [12:0] pp,
    input d0,
    input a0,
    output [11:0] ns
);

    wire c10;
    wire c11;

    mul_row_low u_low (
        .s(s[10:0]),
        .pp(pp[10:1]),
        .d0(d0),
        .a0(a0),
        .sum(ns[8:0]),
        .c10(c10)
    );

    mul_full_adder u_k11 (
        .a(s[11]),
        .b(pp[11]),
        .cin(c10),
        .sum(ns[9]),
        .cout(c11)
    );

    mul_half_adder u_k12 (
        .a(pp[12]),
        .b(c11),
        .sum(ns[10]),
        .cout(ns[11])
    );

endmodule


module mul_row_add_first
(
    input [10:0] s,
    input [12:0] pp,
    input d0,
    input a0,
    output [11:0] ns
);

    wire c10;
    wire c11;

    mul_row_low u_low (
        .s(s),
        .pp(pp[10:1]),
        .d0(d0),
        .a0(a0),
        .sum(ns[8:0]),
        .c10(c10)
    );

    mul_half_adder u_k11 (
        .a(pp[11]),
        .b(c10),
        .sum(ns[9]),
        .cout(c11)
    );

    mul_half_adder u_k12 (
        .a(pp[12]),
        .b(c11),
        .sum(ns[10]),
        .cout(ns[11])
    );

endmodule