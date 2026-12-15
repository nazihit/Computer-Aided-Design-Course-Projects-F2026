module mul_row_low
(
    input [10:0] s,
    input [10:1] pp,
    input d0,
    input a0,
    output [10:2] sum,
    output c10
);

    wire [10:0] c;

    and3 u_k0 (
        .a(s[0]),
        .b(d0),
        .c(a0),
        .y(c[0])
    );

    maj3 u_k1 (
        .a(s[1]),
        .b(pp[1]),
        .c(c[0]),
        .y(c[1])
    );

    genvar k;

    generate
        for (k = 2; k < 11; k = k + 1) begin : g_fa
            mul_full_adder u_fa (
                .a(s[k]),
                .b(pp[k]),
                .cin(c[k-1]),
                .sum(sum[k]),
                .cout(c[k])
            );
        end
    endgenerate

    assign c10 = c[10];

endmodule