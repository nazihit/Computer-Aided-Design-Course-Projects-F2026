module mul_ripple_adder #(parameter W = 5)
(
    input  [W-1:0] a,
    input  [W-1:0] b,
    input cin,
    output [W-1:0] sum,
    output cout
);

    wire [W:0] c;

    assign c[0] = cin;

    genvar i;

    generate
        for (i = 0; i < W; i = i + 1) begin : g_bit
            mul_full_adder u_fa (
                .a(a[i]),
                .b(b[i]),
                .cin(c[i]),
                .sum(sum[i]),
                .cout(c[i+1])
            );
        end
    endgenerate

    assign cout = c[W];

endmodule