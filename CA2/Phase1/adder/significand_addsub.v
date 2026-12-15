module significand_addsub(
    input [10:0] big,
    input [10:0] small_sig,
    input sub, nsub,
    output [10:0] sum,
    output cout
);

    wire [10:0] p;
    wire [11:0] carry;

    assign carry[0] = sub;

    genvar i;
    generate
        for (i = 0; i < 11; i = i + 1) begin : g_bit

            xor3_sel u_p(
                .a(big[i]),
                .b(small_sig[i]),
                .s(sub),
                .ns(nsub),
                .y(p[i])
            );

            xor2 u_sum(
                .a(p[i]),
                .b(carry[i]),
                .y(sum[i])
            );

            mux2 u_carry(
                .sel(p[i]),
                .d1(carry[i]),
                .d0(big[i]),
                .y(carry[i+1])
            );

        end
    endgenerate

    assign cout = carry[11];

endmodule