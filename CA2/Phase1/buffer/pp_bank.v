module pp_bank #(parameter W = 16, parameter DEPTH = 7) (
    input clk,
    input rst,
    input en,
    input wr,
    input rd_n,
    input wr_last,
    input rd_last_n,
    input [W-1:0] din,
    output [W*DEPTH-1:0] words,
    output full
);
    genvar k;
    generate
        for (k = 0; k < DEPTH; k = k + 1) begin : slot
            if (k == 0) begin : head
                s2_reg #(.W(W)) u_word (
                    .clk(clk), .rst(rst),
                    .d00({W{1'b0}}), .d01({W{1'b0}}), .d10(words[0 +: W]), .d11(din),
                    .a1(rd_n), .b1(en), .a0(wr), .b0(en),
                    .q(words[0 +: W])
                );
            end else begin : body
                s2_reg #(.W(W)) u_word (
                    .clk(clk), .rst(rst),
                    .d00(words[(k-1)*W +: W]), .d01({W{1'b0}}), .d10(words[k*W +: W]), .d11(words[(k-1)*W +: W]),
                    .a1(rd_n), .b1(en), .a0(wr), .b0(en),
                    .q(words[k*W +: W])
                );
            end
        end
    endgenerate

    // set on the last write into this bank, cleared on the last read out of it
    s2_reg #(.W(1)) u_full (
        .clk(clk), .rst(rst),
        .d00(1'b0), .d01(1'b0), .d10(full), .d11(1'b1),
        .a1(rd_last_n), .b1(en), .a0(wr_last), .b0(en),
        .q(full)
    );
endmodule