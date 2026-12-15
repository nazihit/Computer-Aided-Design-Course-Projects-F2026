module ripple_subtractor_cin1 #(parameter W = 5)(
    input [W-1:0] a, b,
    output [W-1:0] sum
);
    wire [W-1:1] carry;
    wire p_msb;

    xor2 u_sum0(
        .a(a[0]), .b(b[0]), .y(sum[0])
    );

    orn2 u_carry0(
        .a(a[0]), .b(b[0]), .y(carry[1])
    );

    genvar i;
    generate
        for (i = 1; i < W-1; i = i + 1) begin : g_bit
            full_subtractor u_fs(
                .a(a[i]), .b(b[i]),
                .cin(carry[i]),
                .sum(sum[i]),
                .cout(carry[i+1])
            );
        end
    endgenerate

    xnor2 u_msb_p(
        .a(a[W-1]), .b(b[W-1]), .y(p_msb)
    );

    xor2 u_msb_sum(
        .a(p_msb), .b(carry[W-1]), .y(sum[W-1])
    );
endmodule


module ripple_adder_cin1 #(parameter W = 5)(
    input [W-1:0] a, b,
    output [W-1:0] sum,
    output cout
);
    wire [W:1] carry;

    xnor2 u_sum0(
        .a(a[0]), .b(b[0]), .y(sum[0])
    );

    or2 u_carry0(
        .a(a[0]), .b(b[0]), .y(carry[1])
    );

    genvar i;
    generate
        for (i = 1; i < W; i = i + 1) begin : g_bit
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