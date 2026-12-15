module mul_sig_array
(
    input  [9:0] fa,
    input  [9:0] fb,
    output [11:0] hp
);

    wire [12:0] m3;

    wire [12:0] pp0;
    wire [12:0] pp1;
    wire [12:0] pp2;
    wire [12:0] pp3;
    wire [12:0] pp4;

    wire [10:0] s1;
    wire [11:0] s2;
    wire [11:0] s3;
    wire [11:0] s4;
    wire [11:0] s5;

    mul_triple u_m3 (
        .fa(fa),
        .m3(m3)
    );

    mul_pp_digit #(.K0(2)) u_pp0 (
        .d1(fb[1]),
        .d0(fb[0]),
        .fa(fa),
        .m3(m3),
        .pp(pp0)
    );

    mul_pp_digit #(.K0(1)) u_pp1 (
        .d1(fb[3]),
        .d0(fb[2]),
        .fa(fa),
        .m3(m3),
        .pp(pp1)
    );

    mul_pp_digit #(.K0(1)) u_pp2 (
        .d1(fb[5]),
        .d0(fb[4]),
        .fa(fa),
        .m3(m3),
        .pp(pp2)
    );

    mul_pp_digit #(.K0(1)) u_pp3 (
        .d1(fb[7]),
        .d0(fb[6]),
        .fa(fa),
        .m3(m3),
        .pp(pp3)
    );

    mul_pp_digit #(.K0(1)) u_pp4 (
        .d1(fb[9]),
        .d0(fb[8]),
        .fa(fa),
        .m3(m3),
        .pp(pp4)
    );

    assign s1 = pp0[12:2];

    mul_row_add_first u_r1 (
        .s(s1),
        .pp(pp1),
        .d0(fb[2]),
        .a0(fa[0]),
        .ns(s2)
    );

    mul_row_add u_r2 (
        .s(s2),
        .pp(pp2),
        .d0(fb[4]),
        .a0(fa[0]),
        .ns(s3)
    );

    mul_row_add u_r3 (
        .s(s3),
        .pp(pp3),
        .d0(fb[6]),
        .a0(fa[0]),
        .ns(s4)
    );

    mul_row_add u_r4 (
        .s(s4),
        .pp(pp4),
        .d0(fb[8]),
        .a0(fa[0]),
        .ns(s5)
    );

    mul_row_last u_last (
        .s(s5),
        .fa(fa),
        .hp(hp)
    );

endmodule