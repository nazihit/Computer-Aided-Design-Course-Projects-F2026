module actel_s2_sync_en #(parameter W = 16)
(
    input clk,
    input rst,
    input en_a,
    input en_b,
    input [W-1:0] d,
    output [W-1:0] q
);

    s2_reg #(.W(W)) u_reg (
        .clk(clk),
        .rst(1'b0),

        .d00(q),
        .d01(d),
        .d10({W{1'b0}}),
        .d11({W{1'b0}}),

        .a1(rst),
        .b1(1'b0),
        .a0(en_a),
        .b0(en_b),

        .q(q)
    );

endmodule


// W-bit 2:1 multiplexer.

module actel_mux_bus #(parameter W = 16)
(
    input sel,
    input [W-1:0] d1,
    input [W-1:0] d0,
    output [W-1:0] y
);

    genvar i;

    generate
        for (i = 0; i < W; i = i + 1) begin : g_mux
            mux2 u_mux (
                .sel(sel),
                .d1(d1[i]),
                .d0(d0[i]),
                .y(y[i])
            );
        end
    endgenerate

endmodule


// Decoder for register-file addresses.
// Supports N <= 12 and 4-bit address inputs.

module actel_decode12 #(parameter N = 8)
(
    input [3:0] addr,
    output [N-1:0] sel
);

    wire [3:0] low_dec;
    wire [2:0] high_dec;

    nor2 u_low0 (
        .a(addr[1]),
        .b(addr[0]),
        .y(low_dec[0])
    );

    andn2 u_low1 (
        .a(addr[0]),
        .b(addr[1]),
        .y(low_dec[1])
    );

    andn2 u_low2 (
        .a(addr[1]),
        .b(addr[0]),
        .y(low_dec[2])
    );

    and2 u_low3 (
        .a(addr[1]),
        .b(addr[0]),
        .y(low_dec[3])
    );


    nor2 u_high0 (
        .a(addr[3]),
        .b(addr[2]),
        .y(high_dec[0])
    );

    andn2 u_high1 (
        .a(addr[2]),
        .b(addr[3]),
        .y(high_dec[1])
    );

    andn2 u_high2 (
        .a(addr[3]),
        .b(addr[2]),
        .y(high_dec[2])
    );


    genvar i;

    generate
        for (i = 0; i < N; i = i + 1) begin : g_decode

            localparam [3:0] INDEX = i;

            and2 u_select (
                .a(low_dec[INDEX[1:0]]),
                .b(high_dec[INDEX[3:2]]),
                .y(sel[i])
            );

        end
    endgenerate

endmodule


// 16-to-1, 16-bit multiplexer.

module actel_mux16_bus
(
    input [255:0] words,
    input [3:0] sel,
    output [15:0] y
);

    wire [15:0] level0;
    wire [15:0] level1;
    wire [15:0] level2;

    genvar i;

    generate
        for (i = 0; i < 16; i = i + 1) begin : g_mux

            mux4 u_mux0 (
                .s1(sel[1]),
                .s0(sel[0]),
                .d3(words[48+i]),
                .d2(words[32+i]),
                .d1(words[16+i]),
                .d0(words[i]),
                .y(level0[i])
            );

            mux4 u_mux1 (
                .s1(sel[1]),
                .s0(sel[0]),
                .d3(words[112+i]),
                .d2(words[96+i]),
                .d1(words[80+i]),
                .d0(words[64+i]),
                .y(level1[i])
            );

            mux4 u_mux2 (
                .s1(sel[1]),
                .s0(sel[0]),
                .d3(words[176+i]),
                .d2(words[160+i]),
                .d1(words[144+i]),
                .d0(words[128+i]),
                .y(level2[i])
            );

            mux4 u_final (
                .s1(sel[3]),
                .s0(sel[2]),
                .d3(1'b0),
                .d2(level2[i]),
                .d1(level1[i]),
                .d0(level0[i]),
                .y(y[i])
            );

        end
    endgenerate

endmodule

// 7-to-1, 16-bit multiplexer.

module actel_mux7_bus
(
    input [111:0] words,
    input [2:0] lane,
    output [15:0] y
);

    wire [15:0] low_group;
    wire [15:0] high_group;

    genvar i;

    generate
        for (i = 0; i < 16; i = i + 1) begin : g_mux

            mux4 u_low (
                .s1(lane[1]),
                .s0(lane[0]),
                .d3(words[48+i]),
                .d2(words[32+i]),
                .d1(words[16+i]),
                .d0(words[i]),
                .y(low_group[i])
            );

            mux4 u_high (
                .s1(lane[1]),
                .s0(lane[0]),
                .d3(1'b0),
                .d2(words[96+i]),
                .d1(words[80+i]),
                .d0(words[64+i]),
                .y(high_group[i])
            );

            mux2 u_final (
                .sel(lane[2]),
                .d1(high_group[i]),
                .d0(low_group[i]),
                .y(y[i])
            );

        end
    endgenerate

endmodule