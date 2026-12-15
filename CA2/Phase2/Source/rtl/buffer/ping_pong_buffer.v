module ping_pong_buffer(
    input clk,
    input rst,
    input wr_en,
    input rd_en,
    input [15:0] din,
    output [15:0] dout,
    output full,
    output empty,
    output sel
);
    wire sel_n;
    wire wr;
    wire rd;
    wire rd_n;
    wire wr_last;
    wire rd_last_n;
    wire wr_at_end;
    wire rd_at_end;
    wire [2:0] wr_idx;
    wire [2:0] rd_idx;
    wire [1:0] block_full;

    pp_controller u_ctrl (
        .clk(clk), .rst(rst),
        .wr_en(wr_en), .rd_en(rd_en),
        .block_full(block_full), .wr_at_end(wr_at_end), .rd_at_end(rd_at_end),
        .sel(sel), .sel_n(sel_n), .full(full), .empty(empty),
        .wr(wr), .rd(rd), .rd_n(rd_n), .wr_last(wr_last), .rd_last_n(rd_last_n)
    );

    pp_index_counter u_wr_idx (
        .clk(clk), .rst(rst), .inc(wr), .q(wr_idx), .last(wr_at_end)
    );

    pp_index_counter u_rd_idx (
        .clk(clk), .rst(rst), .inc(rd), .q(rd_idx), .last(rd_at_end)
    );

    pp_register_file #(.W(16), .DEPTH(7)) u_rf (
        .clk(clk), .rst(rst),
        .sel(sel), .sel_n(sel_n),
        .wr(wr), .rd(rd), .rd_n(rd_n), .wr_last(wr_last), .rd_last_n(rd_last_n),
        .din(din), .dout(dout), .block_full(block_full)
    );
endmodule
