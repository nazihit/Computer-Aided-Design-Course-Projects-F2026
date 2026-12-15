module mul_triple
(
    input  [9:0] fa,
    output [12:0] m3
);

    wire [10:1] c;

    assign m3[0] = fa[0];

    mul_half_adder u_b1 (
        .a(fa[1]),
        .b(fa[0]),
        .sum(m3[1]),
        .cout(c[1])
    );

    genvar k;

    generate
        for (k = 2; k < 10; k = k + 1) begin : g_fa
            mul_full_adder u_fa (
                .a(fa[k]),
                .b(fa[k-1]),
                .cin(c[k-1]),
                .sum(m3[k]),
                .cout(c[k])
            );
        end
    endgenerate

    mul_full_adder_one u_b10 (
        .a(fa[9]),
        .b(c[9]),
        .sum(m3[10]),
        .cout(c[10])
    );

    not1 u_b11 (
        .a(c[10]),
        .y(m3[11])
    );

    assign m3[12] = c[10];

endmodule