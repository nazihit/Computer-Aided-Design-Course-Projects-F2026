module row_reg7 (
    input clk,
    input rst,
    input load,
    input [111:0] d,
    input [2:0] lane,
    output [15:0] q
);

    wire [111:0] words;

    genvar i;

    generate
        for (i = 0; i < 7; i = i + 1) begin : g_word

            actel_s2_sync_en #(.W(16)) u_word (
                .clk(clk),
                .rst(rst),
                .en_a(load),
                .en_b(1'b1),
                .d(d[(16*i) +: 16]),
                .q(words[(16*i) +: 16])
            );

        end
    endgenerate


    actel_mux7_bus u_lane_mux (
        .words(words),
        .lane(lane),
        .y(q)
    );

endmodule