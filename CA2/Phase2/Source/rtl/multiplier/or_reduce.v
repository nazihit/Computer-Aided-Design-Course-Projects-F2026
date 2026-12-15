module mul_or_reduce #(parameter W = 10)
(
    input  [W-1:0] x,
    output y
);

    localparam CELLS = (W + 1) / 3;
    localparam PADW  = 3 * CELLS + 1;

    wire [PADW-1:0] xp;
    wire [CELLS:0] c;

    assign xp = x;
    assign c[0] = xp[0];

    genvar k;

    generate
        for (k = 0; k < CELLS; k = k + 1) begin : g_or
            or4 u_or (
                .a(xp[3*k+1]),
                .b(xp[3*k+2]),
                .c(xp[3*k+3]),
                .d(c[k]),
                .y(c[k+1])
            );
        end
    endgenerate

    assign y = c[CELLS];

endmodule
