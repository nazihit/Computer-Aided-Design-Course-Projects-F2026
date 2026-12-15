module mul_row_last
(
    input [11:0] s,
    input [9:0] fa,
    output [11:0] hp
);

    wire [10:0] c;

    mul_half_adder u_k0 (
        .a(s[0]),
        .b(fa[0]),
        .sum(hp[0]),
        .cout(c[0])
    );

    genvar k;

    generate
        for (k = 1; k < 10; k = k + 1) begin : g_fa
            mul_full_adder u_fa (
                .a(s[k]),
                .b(fa[k]),
                .cin(c[k-1]),
                .sum(hp[k]),
                .cout(c[k])
            );
        end
    endgenerate

    mul_full_adder_one u_k10 (
        .a(s[10]),
        .b(c[9]),
        .sum(hp[10]),
        .cout(c[10])
    );

    xor2 u_k11 (
        .a(s[11]),
        .b(c[10]),
        .y(hp[11])
    );

endmodule


