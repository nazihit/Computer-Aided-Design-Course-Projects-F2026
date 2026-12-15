module pp_register_file #(parameter W = 16, parameter DEPTH = 7) (
    input clk,
    input rst,
    input sel,
    input sel_n,
    input wr,
    input rd,
    input rd_n,
    input wr_last,
    input rd_last_n,
    input [W-1:0] din,
    output [W-1:0] dout,
    output [1:0] block_full
);
    wire [W*DEPTH-1:0] bank0;
    wire [W*DEPTH-1:0] bank1;

    pp_bank #(.W(W), .DEPTH(DEPTH)) u_bank0 (
        .clk(clk), .rst(rst), .en(sel_n),
        .wr(wr), .rd_n(rd_n), .wr_last(wr_last), .rd_last_n(rd_last_n),
        .din(din), .words(bank0), .full(block_full[0])
    );

    pp_bank #(.W(W), .DEPTH(DEPTH)) u_bank1 (
        .clk(clk), .rst(rst), .en(sel),
        .wr(wr), .rd_n(rd_n), .wr_last(wr_last), .rd_last_n(rd_last_n),
        .din(din), .words(bank1), .full(block_full[1])
    );

    s2_reg #(.W(W)) u_dout (
        .clk(clk), .rst(rst),
        .d00(dout), .d01(bank1[(DEPTH-1)*W +: W]), .d10(dout), .d11(bank0[(DEPTH-1)*W +: W]),
        .a1(sel), .b1(1'b0), .a0(rd), .b0(1'b1),
        .q(dout)
    );
endmodule