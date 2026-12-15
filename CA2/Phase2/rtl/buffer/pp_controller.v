module pp_controller (
    input clk,
    input rst,
    input wr_en,
    input rd_en,
    input [1:0] block_full,
    input wr_at_end,
    input rd_at_end,
    output sel,
    output sel_n,
    output full,
    output empty,
    output wr,
    output rd,
    output rd_n,
    output wr_last,
    output rd_last_n
);
    wire rd_bank_full;
    wire full_n;
    wire rd_last;
    wire swap_on_wr;
    wire swap_on_wr_ok;
    wire swap_on_rd;
    wire swap;
    wire sel_next;

    c1_not  u_sel_n      (.a(sel), .y(sel_n));

    // full: write bank is full, empty: read bank is not full
    c1_mux2 u_wr_bank_st (.a(block_full[0]), .b(block_full[1]), .s(sel), .y(full));
    c1_mux2 u_rd_bank_st (.a(block_full[1]), .b(block_full[0]), .s(sel), .y(rd_bank_full));
    c1_not  u_empty      (.a(rd_bank_full), .y(empty));
    c1_not  u_full_n     (.a(full), .y(full_n));

    c1_and2 u_wr         (.a(full_n), .s(wr_en), .y(wr));
    c1_and2 u_rd         (.a(rd_bank_full), .s(rd_en), .y(rd));
    c1_not  u_rd_n       (.a(rd), .y(rd_n));

    c1_and2 u_wr_last    (.a(wr_at_end), .s(wr), .y(wr_last));
    c1_and2 u_rd_last    (.a(rd_at_end), .s(rd), .y(rd_last));
    c1_not  u_rd_last_n  (.a(rd_last), .y(rd_last_n));

    // swap banks when the write bank fills and the read bank is empty (or drains
    // this cycle), or when the read bank drains while the write bank is full
    c1_or2  u_swap_wr_ok (.a(rd_last), .s(empty), .y(swap_on_wr_ok));
    c1_and2 u_swap_wr    (.a(swap_on_wr_ok), .s(wr_last), .y(swap_on_wr));
    c1_and2 u_swap_rd    (.a(full), .s(rd_last), .y(swap_on_rd));
    c1_or2  u_swap       (.a(swap_on_rd), .s(swap_on_wr), .y(swap));
    c1_xor2 u_sel_next   (.a(swap), .b(sel), .y(sel_next));

    s2_reg #(.W(1)) u_sel (
        .clk(clk), .rst(rst),
        .d00(sel_next), .d01(sel_next), .d10(sel_next), .d11(sel_next),
        .a1(1'b0), .b1(1'b0), .a0(1'b0), .b0(1'b1),
        .q(sel)
    );
endmodule




module c1_not (input a, output y);
    c1 u_c1 (
        .A0(1'b1), .A1(1'b0), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y)
    );
endmodule
module c1_and2 (input a, input s, output y);
    c1 u_c1 (
        .A0(1'b0), .A1(a), .SA(s), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y)
    );
endmodule
module c1_or2 (input a, input s, output y);
    c1 u_c1 (
        .A0(a), .A1(1'b1), .SA(s), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y)
    );
endmodule
module c1_xor2 (input a, input b, output y);
    c1 u_c1 (
        .A0(1'b0), .A1(1'b1), .SA(a), .B0(1'b1), .B1(1'b0), .SB(a), .S0(b), .S1(1'b0), .f(y)
    );
endmodule
module c1_mux2 (input a, input b, input s, output y);
    c1 u_c1 (
        .A0(a), .A1(a), .SA(1'b0), .B0(b), .B1(b), .SB(1'b1), .S0(s), .S1(1'b0), .f(y)
    );
endmodule