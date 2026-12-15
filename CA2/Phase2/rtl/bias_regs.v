module actel_mux21_bus
(
    input [335:0] words,
    input [4:0] sel,
    output [15:0] y
);

    wire [15:0] g0;
    wire [15:0] g1;
    wire [15:0] g2;
    wire [15:0] g3;
    wire [15:0] g4;
    wire [15:0] g5;

    wire [15:0] low_part;
    wire [15:0] high_part;

    genvar i;

    generate
        for (i = 0; i < 16; i = i + 1) begin : g_mux

            mux4 u_g0 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(words[48+i]),
                .d2(words[32+i]),
                .d1(words[16+i]),
                .d0(words[i]),
                .y(g0[i])
            );

            mux4 u_g1 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(words[112+i]),
                .d2(words[96+i]),
                .d1(words[80+i]),
                .d0(words[64+i]),
                .y(g1[i])
            );

            mux4 u_g2 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(words[176+i]),
                .d2(words[160+i]),
                .d1(words[144+i]),
                .d0(words[128+i]),
                .y(g2[i])
            );

            mux4 u_g3 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(words[240+i]),
                .d2(words[224+i]),
                .d1(words[208+i]),
                .d0(words[192+i]),
                .y(g3[i])
            );

            mux4 u_g4 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(words[304+i]),
                .d2(words[288+i]),
                .d1(words[272+i]),
                .d0(words[256+i]),
                .y(g4[i])
            );

            mux4 u_g5 (
                .s1(sel[1]), .s0(sel[0]),
                .d3(1'b0),
                .d2(1'b0),
                .d1(1'b0),
                .d0(words[320+i]),
                .y(g5[i])
            );

            mux4 u_low (
                .s1(sel[3]), .s0(sel[2]),
                .d3(g3[i]),
                .d2(g2[i]),
                .d1(g1[i]),
                .d0(g0[i]),
                .y(low_part[i])
            );

            mux4 u_high (
                .s1(sel[3]), .s0(sel[2]),
                .d3(1'b0),
                .d2(1'b0),
                .d1(g5[i]),
                .d0(g4[i]),
                .y(high_part[i])
            );

            mux2 u_final (
                .sel(sel[4]),
                .d1(high_part[i]),
                .d0(low_part[i]),
                .y(y[i])
            );

        end
    endgenerate

endmodule



module bias_regs (
    input          clk,
    input          rst,
    input          load,
    input  [1:0]   load_row,
    input  [111:0] d,
    input  [4:0]   sel,
    output [15:0]  q
);

    wire row0;
    wire row1;
    wire row2;

    wire [335:0] entries;


    nor2 u_row0 (
        .a(load_row[1]),
        .b(load_row[0]),
        .y(row0)
    );

    andn2 u_row1 (
        .a(load_row[0]),
        .b(load_row[1]),
        .y(row1)
    );

    andn2 u_row2 (
        .a(load_row[1]),
        .b(load_row[0]),
        .y(row2)
    );


    genvar i;

    generate
        for (i = 0; i < 7; i = i + 1) begin : g_registers

            actel_s2_sync_en #(.W(16)) u_row0_reg (
                .clk(clk),
                .rst(rst),
                .en_a(row0),
                .en_b(load),
                .d(d[16*i +: 16]),
                .q(entries[16*i +: 16])
            );

            actel_s2_sync_en #(.W(16)) u_row1_reg (
                .clk(clk),
                .rst(rst),
                .en_a(row1),
                .en_b(load),
                .d(d[16*i +: 16]),
                .q(entries[16*(i+7) +: 16])
            );

            actel_s2_sync_en #(.W(16)) u_row2_reg (
                .clk(clk),
                .rst(rst),
                .en_a(row2),
                .en_b(load),
                .d(d[16*i +: 16]),
                .q(entries[16*(i+14) +: 16])
            );

        end
    endgenerate


    actel_mux21_bus u_read_mux (
        .words(entries),
        .sel(sel),
        .y(q)
    );

endmodule