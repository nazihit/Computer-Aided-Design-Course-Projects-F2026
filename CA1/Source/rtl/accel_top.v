module accel_top #(
    parameter W_INIT_FILE = "sram_w.mem",
    parameter X_INIT_FILE = "sram_x.mem"
) (
    input          clk,
    input          rst,
    input          start,
    output         done,
    output [159:0] logits
);
    // [Step TOP-01] Declare the flat control/status interconnect between controller and datapath.
    wire         w_rd_valid;
    wire         pp_full;
    wire         pp_empty;
    wire         w_rd_en;
    wire [9:0]   w_rd_addr;
    wire         x_rd_en;
    wire [6:0]   x_rd_addr;
    wire         bias_load;
    wire [1:0]   bias_load_row;
    wire [4:0]   bias_idx;
    wire         sel_l2;
    wire [2:0]   mul_lane;
    wire [2:0]   hid_rd_idx;
    wire         pp_wr_en;
    wire         pp_wr_zero;
    wire         pp_rd_en;
    wire         acc_en;
    wire         acc_first;
    wire         hid_we;
    wire [2:0]   hid_wr_idx;
    wire         out_we;
    wire [3:0]   out_wr_idx;

    // [Step TOP-02] Instantiate the controller and connect all sequencing/control signals.
    controller u_ctrl (
        .clk(clk), .rst(rst), .start(start),
        .w_rd_valid(w_rd_valid), .pp_full(pp_full), .pp_empty(pp_empty),
        .w_rd_en(w_rd_en), .w_rd_addr(w_rd_addr),
        .x_rd_en(x_rd_en), .x_rd_addr(x_rd_addr),
        .bias_load(bias_load), .bias_load_row(bias_load_row), .bias_idx(bias_idx),
        .sel_l2(sel_l2), .mul_lane(mul_lane), .hid_rd_idx(hid_rd_idx),
        .pp_wr_en(pp_wr_en), .pp_wr_zero(pp_wr_zero), .pp_rd_en(pp_rd_en),
        .acc_en(acc_en), .acc_first(acc_first),
        .hid_we(hid_we), .hid_wr_idx(hid_wr_idx),
        .out_we(out_we), .out_wr_idx(out_wr_idx), .done(done)
    );

    // [Step TOP-03] Instantiate datapath and forward the two SRAM-image parameters.
    datapath #(
        .W_INIT_FILE(W_INIT_FILE),
        .X_INIT_FILE(X_INIT_FILE)
    ) u_dp (
        .clk(clk), .rst(rst),
        .w_rd_en(w_rd_en), .w_rd_addr(w_rd_addr),
        .x_rd_en(x_rd_en), .x_rd_addr(x_rd_addr),
        .bias_load(bias_load), .bias_load_row(bias_load_row), .bias_idx(bias_idx),
        .sel_l2(sel_l2), .mul_lane(mul_lane), .hid_rd_idx(hid_rd_idx),
        .pp_wr_en(pp_wr_en), .pp_wr_zero(pp_wr_zero), .pp_rd_en(pp_rd_en),
        .acc_en(acc_en), .acc_first(acc_first),
        .hid_we(hid_we), .hid_wr_idx(hid_wr_idx),
        .out_we(out_we), .out_wr_idx(out_wr_idx),
        .w_rd_valid(w_rd_valid), .pp_full(pp_full), .pp_empty(pp_empty),
        .logits(logits)
    );
endmodule
