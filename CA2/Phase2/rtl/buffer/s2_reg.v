module s2_reg #(parameter W = 16) (
    input clk,
    input rst,
    input [W-1:0] d00,
    input [W-1:0] d01,
    input [W-1:0] d10,
    input [W-1:0] d11,
    input a1,
    input b1,
    input a0,
    input b0,
    output [W-1:0] q
);
    genvar i;
    generate
        for (i = 0; i < W; i = i + 1) begin : gen_bit
            s2 u_s2 (.D00(d00[i]), .D01(d01[i]), .D10(d10[i]), .D11(d11[i]),
                     .A1(a1), .B1(b1), .A0(a0), .B0(b0), .clr(rst), .clk(clk), .out(q[i]));
        end
    endgenerate
endmodule
