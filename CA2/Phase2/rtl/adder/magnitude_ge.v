module magnitude_ge #(parameter W = 8)(
    input [W-1:0] a, b,
    output ge
);
    wire [W:0] state;

    assign state[0] = 1'b1;

    genvar i;
    generate
        for (i = 0; i < W; i = i + 1) begin : g_bit
            mux4 u_cmp(
                .s1(a[i]), .s0(b[i]),
                .d3(state[i]), .d2(1'b1),
                .d1(1'b0), .d0(state[i]),
                .y(state[i+1])
            );
        end
    endgenerate

    assign ge = state[W];
endmodule