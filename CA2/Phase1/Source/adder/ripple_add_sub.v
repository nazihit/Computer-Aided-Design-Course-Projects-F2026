module ripple_adder #(parameter W = 8)(
    input [W-1:0] a, b,
    input cin,
    output [W-1:0] sum,
    output cout
);
    wire [W:0] carry;

    assign carry[0] = cin;

    genvar i;
    generate
        for (i = 0; i < W; i = i + 1) begin : g_bit
            full_adder u_fa(
                .a(a[i]), .b(b[i]),
                .cin(carry[i]),
                .sum(sum[i]),
                .cout(carry[i+1])
            );
        end
    endgenerate

    assign cout = carry[W];
endmodule


module ripple_subtractor #(parameter W = 8)(
    input [W-1:0] a, b,
    input cin,
    output [W-1:0] sum,
    output cout
);
    wire [W:0] carry;

    assign carry[0] = cin;

    genvar i;
    generate
        for (i = 0; i < W; i = i + 1) begin : g_bit
            full_subtractor u_fs(
                .a(a[i]), .b(b[i]),
                .cin(carry[i]),
                .sum(sum[i]),
                .cout(carry[i+1])
            );
        end
    endgenerate

    assign cout = carry[W];
endmodule