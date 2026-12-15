module lz_normalizer(
    input [10:0] x,
    output [9:0] y,
    output no_shift3,
    output no_shift2,
    output no_shift1_a,
    output no_shift1_b,
    output no_shift0,
    output low3_nonzero
);
    wire top4_nonzero;
    wire mid4_nonzero;

    wire [10:0] shift4;
    wire [10:0] shift8;
    wire [10:0] stage48;

    wire [10:0] shift1;
    wire [10:0] shift2;
    wire [10:0] shift3;

    or_reduce #(.W(4)) u_top4(
        .x(x[10:7]), .y(top4_nonzero)
    );

    or_reduce #(.W(4)) u_mid4(
        .x(x[6:3]), .y(mid4_nonzero)
    );

    or2 u_top8(
        .a(top4_nonzero), .b(mid4_nonzero),
        .y(no_shift3)
    );

    or_reduce #(.W(3)) u_low3(
        .x(x[2:0]), .y(low3_nonzero)
    );

    mux2 u_no_shift2(
        .sel(no_shift3),
        .d1(top4_nonzero),
        .d0(low3_nonzero),
        .y(no_shift2)
    );

    assign shift4 = {x[6:0], 4'b0000};
    assign shift8 = {x[2:0], 8'b00000000};

    genvar i;
    generate
        for (i = 0; i < 11; i = i + 1) begin : g_shift48
            mux4 u_mux(
                .s1(no_shift3), .s0(no_shift2),
                .d3(x[i]),
                .d2(shift4[i]),
                .d1(shift8[i]),
                .d0(1'b0),
                .y(stage48[i])
            );
        end
    endgenerate

    assign no_shift1_a = stage48[10];
    assign no_shift1_b = stage48[9];

    mux2_or u_no_shift0(
        .x1(stage48[10]), .x2(stage48[9]),
        .d1(stage48[10]), .d0(stage48[8]),
        .y(no_shift0)
    );

    assign shift1 = {stage48[9:0], 1'b0};
    assign shift2 = {stage48[8:0], 2'b00};
    assign shift3 = {stage48[7:0], 3'b000};

    genvar j;
    generate
        for (j = 0; j < 10; j = j + 1) begin : g_shift21
            mux4_or u_mux(
                .s1a(stage48[10]), .s1b(stage48[9]),
                .s0(no_shift0),
                .d3(stage48[j]),
                .d2(shift1[j]),
                .d1(shift2[j]),
                .d0(shift3[j]),
                .y(y[j])
            );
        end
    endgenerate
endmodule
