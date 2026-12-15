module or_reduce #(parameter W = 4)(
    input [W-1:0] x,
    output y
);
    localparam CELLS = (W + 1) / 3;
    localparam PADW = (3 * CELLS) + 1;

    wire [PADW-1:0] padded;
    wire [CELLS:0] chain;

    assign padded[W-1:0] = x;

    genvar p;
    generate
        for (p = W; p < PADW; p = p + 1) begin : g_pad
            assign padded[p] = 1'b0;
        end
    endgenerate

    assign chain[0] = padded[0];

    genvar k;
    generate
        for (k = 0; k < CELLS; k = k + 1) begin : g_cell
            or4 u_or(
                .a(padded[3*k+1]),
                .b(padded[3*k+2]),
                .c(padded[3*k+3]),
                .d(chain[k]),
                .y(chain[k+1])
            );
        end
    endgenerate

    assign y = chain[CELLS];
endmodule








