module datapath #(
    parameter W_INIT_FILE = "sram_w.mem",
    parameter X_INIT_FILE = "sram_x.mem"
) (
    input          clk,
    input          rst,
    input          w_rd_en,
    input  [9:0]   w_rd_addr,
    input          x_rd_en,
    input  [6:0]   x_rd_addr,
    input          bias_load,
    input  [1:0]   bias_load_row,
    input  [4:0]   bias_idx,
    input          sel_l2,
    input  [2:0]   mul_lane,
    input  [2:0]   hid_rd_idx,
    input          pp_wr_en,
    input          pp_wr_zero,
    input          pp_rd_en,
    input          acc_en,
    input          acc_first,
    input          hid_we,
    input  [2:0]   hid_wr_idx,
    input          out_we,
    input  [3:0]   out_wr_idx,
    output         w_rd_valid,
    output         pp_full,
    output         pp_empty,
    output [159:0] logits
);

    wire [111:0] w_rd_data;
    wire [111:0] x_rd_data;
    wire         x_rd_valid;
    wire [15:0]  w_lane;
    wire [15:0]  x_lane;
    wire [15:0]  hid_rd_data;
    wire [15:0]  op_b;
    wire [15:0]  prod;
    wire [15:0]  pp_din;
    wire [15:0]  pp_dout;
    wire         pp_sel;
    wire [15:0]  out_unused_rd_data;
    wire [15:0]  bias_val;
    wire [15:0]  acc_val;
    wire [15:0]  relu_y;
    wire [127:0] hidden_all;
    wire [159:0] output_all;

    sram #(
        .DEPTH(919),
        .ADDR_W(10),
        .INIT_FILE(W_INIT_FILE)
    ) u_sram_w (
        .clk(clk), .rst(rst),
        .rd_en(w_rd_en), .rd_addr(w_rd_addr),
        .rd_valid(w_rd_valid), .rd_data(w_rd_data)
    );

    sram #(
        .DEPTH(112),
        .ADDR_W(7),
        .INIT_FILE(X_INIT_FILE)
    ) u_sram_x (
        .clk(clk), .rst(rst),
        .rd_en(x_rd_en), .rd_addr(x_rd_addr),
        .rd_valid(x_rd_valid), .rd_data(x_rd_data)
    );

    row_reg7 u_row_w (
        .clk(clk), .rst(rst), .load(w_rd_valid),
        .d(w_rd_data), .lane(mul_lane), .q(w_lane)
    );

    row_reg7 u_row_x (
        .clk(clk), .rst(rst), .load(x_rd_valid),
        .d(x_rd_data), .lane(mul_lane), .q(x_lane)
    );

    bias_regs u_bias (
        .clk(clk), .rst(rst), .load(bias_load),
        .load_row(bias_load_row), .d(w_rd_data),
        .sel(bias_idx), .q(bias_val)
    );

    regfile16 #(.N(8), .IDX_W(3)) u_hid (
        .clk(clk), .rst(rst), .we(hid_we),
        .wr_idx(hid_wr_idx), .wr_data(relu_y),
        .rd_idx(hid_rd_idx), .rd_data(hid_rd_data),
        .all_q(hidden_all)
    );

    actel_mux_bus #(.W(16)) u_op_b_mux (
    	.sel(sel_l2),
    	.d1(hid_rd_data),
        .d0(x_lane),
        .y(op_b)
    );

    fp16_mul u_mul (
        .a(w_lane), .b(op_b), .y(prod)
    );

    actel_mux_bus #(.W(16)) u_pp_din_mux (
    	.sel(pp_wr_zero),
    	.d1(16'h0000),
    	.d0(prod),
    	.y(pp_din)
    );

    ping_pong_buffer u_pp (
        .clk(clk), .rst(rst),
        .wr_en(pp_wr_en), .rd_en(pp_rd_en), .din(pp_din),
        .dout(pp_dout), .full(pp_full), .empty(pp_empty), .sel(pp_sel)
    );

    acc_unit u_acc (
        .clk(clk), .rst(rst), .en(acc_en), .first(acc_first),
        .bias(bias_val), .addend(pp_dout), .acc(acc_val)
    );

    relu16 u_relu (
        .x(acc_val), .y(relu_y)
    );

    regfile16 #(.N(10), .IDX_W(4)) u_out (
        .clk(clk), .rst(rst), .we(out_we),
        .wr_idx(out_wr_idx), .wr_data(acc_val),
        .rd_idx(4'd0), .rd_data(out_unused_rd_data), .all_q(output_all)
    );

    assign logits = output_all;
endmodule
