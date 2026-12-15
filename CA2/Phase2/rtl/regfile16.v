module regfile16 #(
    parameter N = 8,
    parameter IDX_W = 3
) (
    input clk,
    input rst,
    input we,
    input [IDX_W-1:0] wr_idx,
    input [15:0] wr_data,
    input [IDX_W-1:0] rd_idx,
    output [15:0] rd_data,
    output [16*N-1:0] all_q
);

    wire [16*N-1:0] entry_q;

    wire [N-1:0] wr_sel;

    wire [3:0] wr_addr;
    wire [3:0] rd_addr;

    wire [255:0] read_words;


    assign wr_addr = wr_idx;
    assign rd_addr = rd_idx;

    assign all_q = entry_q;

    assign read_words = {
        {(16*(16-N)){1'b0}},
        entry_q
    };


    actel_decode12 #(.N(N)) u_write_decoder (
        .addr(wr_addr),
        .sel(wr_sel)
    );


    genvar i;

    generate
        for (i = 0; i < N; i = i + 1) begin : g_register

            actel_s2_sync_en #(.W(16)) u_entry (
                .clk(clk),
                .rst(rst),
                .en_a(wr_sel[i]),
                .en_b(we),
                .d(wr_data),
                .q(entry_q[(16*i) +: 16])
            );

        end
    endgenerate


    actel_mux16_bus u_read_mux (
        .words(read_words),
        .sel(rd_addr),
        .y(rd_data)
    );

endmodule