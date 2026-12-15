
// y = a & b                                                    (1 x c1)
module g_and2 (input a, b, output y);
    c1 u (.A0(1'b0), .A1(b), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0),
          .S0(1'b0), .S1(1'b0), .f(y));
endmodule

// y = a | b                                                    (1 x c1)
module g_or2 (input a, b, output y);
    c1 u (.A0(b), .A1(1'b1), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0),
          .S0(1'b0), .S1(1'b0), .f(y));
endmodule

// y = a | b | c | d                                            (1 x c1)
module g_or4 (input a, b, c, d, output y);
    c1 u (.A0(d), .A1(1'b1), .SA(c), .B0(1'b1), .B1(1'b1), .SB(1'b0),
          .S0(a), .S1(b), .f(y));
endmodule

// y = ~(a ^ b)                                                 (1 x c1)
module g_xnor2 (input a, b, output y);
    c1 u (.A0(1'b1), .A1(1'b0), .SA(b), .B0(1'b0), .B1(1'b1), .SB(b),
          .S0(a), .S1(1'b0), .f(y));
endmodule

// y = a & b & c & d                                            (1 x c2)
module g_and4 (input a, b, c, d, output y);
    c2 u (.D00(1'b0), .D01(1'b0), .D10(1'b0), .D11(d),
          .A1(a), .B1(1'b0), .A0(b), .B0(c), .out(y));
endmodule

// y = s ? a1 : a0  -- 2:1 mux                                  (1 x c1)
module g_mux2 (input s, a0, a1, output y);
    c1 u (.A0(a0), .A1(a1), .SA(s), .B0(1'b0), .B1(1'b0), .SB(1'b0),
          .S0(1'b0), .S1(1'b0), .f(y));
endmodule

// Toggle counter bit                                           (1 x s2)
//   next q = set ? 1 : (~nrst ? 0 : q ^ (ta & tb))
//   (set and ~nrst are never active together)
//   The XOR is free: q drives the s1 select and constants/controls go on
//   the data pins, so no inverter cell is needed.
module g_tbit (input clk, rst, ta, tb, set, nrst, output q);
    s2 u (.D00(set), .D01(nrst), .D10(nrst), .D11(set),
          .A1(q), .B1(1'b0), .A0(ta), .B0(tb), .clr(rst), .clk(clk), .out(q));
endmodule

// D flip-flop with load enable                                 (1 x s2)
//   next q = (ea & eb) ? d : q
module g_dffe (input clk, rst, ea, eb, d, output q);
    s2 u (.D00(q), .D01(d), .D10(q), .D11(d),
          .A1(1'b0), .B1(1'b0), .A0(ea), .B0(eb), .clr(rst), .clk(clk), .out(q));
endmodule


module controller (
    input          clk,
    input          rst,
    input          start,
    input          w_rd_valid,
    input          pp_full,
    input          pp_empty,
    output         w_rd_en,
    output [9:0]   w_rd_addr,
    output         x_rd_en,
    output [6:0]   x_rd_addr,
    output         bias_load,
    output [1:0]   bias_load_row,
    output [4:0]   bias_idx,
    output         sel_l2,
    output [2:0]   mul_lane,
    output [2:0]   hid_rd_idx,
    output         pp_wr_en,
    output         pp_wr_zero,
    output         pp_rd_en,
    output         acc_en,
    output         acc_first,
    output         hid_we,
    output [2:0]   hid_wr_idx,
    output         out_we,
    output [3:0]   out_wr_idx,
    output         done
);
    wire st_bias, st_l1s, st_l1r, st_l2s, st_l2r, st_done;
    wire run, ls, nrst_a, nrst_0, nrst_m, r7, x2;

    wire b0, b1;

    wire [9:0] A;
    wire [9:2] P;
    wire eB, eL1, eL2, en_run;
    wire [2:0] h, hn;

    wire l0, l1, l2, l01, busy, bx, nrst_l, recv0, mblk0;
    wire read, rl1, rl2;
    wire rb0, rb1, rb2, rxn, r0, inc;
    wire [3:0] lo;
    wire [2:0] m;
    wire [3:0] q;
    wire pl2, pl3, pl4, inc_m, inc_q, inc_q1, inc_q2;
    wire t0, t1, t2;
    wire r0w, first_blk, lt2, hw, ow;
    wire [2:0] hidx;
    wire [3:0] oidx;
    wire z1, z2, n10, y20;


    s2 u_st_bias (.D00(start), .D01(start), .D10(st_bias), .D11(1'b0),
                  .A1(nrst_a), .B1(st_l1s), .A0(w_rd_valid), .B0(b1),
                  .clr(rst), .clk(clk), .out(st_bias));

    s2 u_st_l1s  (.D00(1'b0), .D01(1'b0), .D10(1'b0), .D11(1'b1),
                  .A1(st_bias), .B1(1'b0), .A0(w_rd_valid), .B0(b1),
                  .clr(rst), .clk(clk), .out(st_l1s));

    s2 u_st_l1r  (.D00(st_l1s), .D01(st_l1s), .D10(1'b1), .D11(1'b0),
                  .A1(st_l1r), .B1(1'b0), .A0(r7), .B0(1'b1),
                  .clr(rst), .clk(clk), .out(st_l1r));

    s2 u_st_l2s  (.D00(1'b0), .D01(1'b0), .D10(1'b0), .D11(1'b1),
                  .A1(st_l1r), .B1(1'b0), .A0(r7), .B0(1'b1),
                  .clr(rst), .clk(clk), .out(st_l2s));

    s2 u_st_l2r  (.D00(st_l2s), .D01(st_l2s), .D10(1'b1), .D11(1'b0),
                  .A1(st_l2r), .B1(1'b0), .A0(x2), .B0(1'b1),
                  .clr(rst), .clk(clk), .out(st_l2r));

    s2 u_st_done (.D00(x2), .D01(x2), .D10(1'b1), .D11(1'b0),
                  .A1(st_done), .B1(1'b0), .A0(start), .B0(1'b1),
                  .clr(rst), .clk(clk), .out(st_done));


    g_and4 u_r7 (.a(hw), .b(hidx[1]), .c(hidx[0]), .d(hidx[2]), .y(r7));

    g_or2 u_run   (.a(st_l1r), .b(st_l2r), .y(run));
    g_or2 u_ls    (.a(st_l1s), .b(st_l2s), .y(ls));
    g_or2 u_sell2 (.a(st_l2s), .b(st_l2r), .y(sel_l2));

    g_or4 u_nra (.a(st_bias), .b(st_l1r), .c(st_l2r), .d(st_l2s), .y(nrst_a));
    g_or4 u_nr0 (.a(st_bias), .b(st_l1r), .c(st_l2r), .d(st_l1s), .y(nrst_0));
    g_or2 u_nrm (.a(st_bias), .b(run), .y(nrst_m));

    assign done = st_done;


    s2 u_b0 (.D00(1'b0), .D01(1'b1), .D10(b0), .D11(1'b0),
             .A1(b1), .B1(b0), .A0(st_bias), .B0(w_rd_valid),
             .clr(rst), .clk(clk), .out(b0));
    g_dffe u_b1 (.clk(clk), .rst(rst), .ea(st_bias), .eb(w_rd_valid), .d(b0), .q(b1));

    g_and2 u_bl (.a(st_bias), .b(w_rd_valid), .y(bias_load));
    c2 u_blr0 (.D00(1'b0), .D01(b0), .D10(1'b0), .D11(1'b0),
               .A1(1'b0), .B1(1'b0), .A0(st_bias), .B0(w_rd_valid), .out(bias_load_row[0]));
    c2 u_blr1 (.D00(1'b0), .D01(b1), .D10(1'b0), .D11(1'b0),
               .A1(1'b0), .B1(1'b0), .A0(st_bias), .B0(w_rd_valid), .out(bias_load_row[1]));


    g_and2 u_p2 (.a(A[0]), .b(A[1]), .y(P[2]));
    genvar gi;
    generate
        for (gi = 3; gi <= 9; gi = gi + 1) begin : pchain
            g_and2 u_p (.a(P[gi-1]), .b(A[gi-1]), .y(P[gi]));
        end
    endgenerate


    g_tbit u_a0 (.clk(clk), .rst(rst), .ta(en_run), .tb(1'b1), .set(st_l1s), .nrst(nrst_0), .q(A[0]));

    g_tbit u_a1 (.clk(clk), .rst(rst), .ta(en_run), .tb(A[0]), .set(1'b0), .nrst(nrst_m), .q(A[1]));

    g_tbit u_a2 (.clk(clk), .rst(rst), .ta(en_run), .tb(P[2]), .set(st_l2s), .nrst(nrst_a), .q(A[2]));

    generate
        for (gi = 3; gi <= 6; gi = gi + 1) begin : amid
            g_tbit u_a (.clk(clk), .rst(rst), .ta(en_run), .tb(P[gi]), .set(1'b0), .nrst(nrst_m), .q(A[gi]));
        end

        for (gi = 7; gi <= 9; gi = gi + 1) begin : ahi
            g_tbit u_a (.clk(clk), .rst(rst), .ta(en_run), .tb(P[gi]), .set(st_l2s), .nrst(nrst_a), .q(A[gi]));
        end
    endgenerate


    g_mux2 u_eb (.s(P[2]), .a0(st_bias), .a1(1'b0), .y(eB));
    c2 u_el1 (.D00(st_l1r), .D01(st_l1r), .D10(st_l1r), .D11(1'b0),
              .A1(A[9]), .B1(1'b0), .A0(A[8]), .B0(A[7]), .out(eL1));
    c2 u_el2 (.D00(st_l2r), .D01(st_l2r), .D10(st_l2r), .D11(1'b0),
              .A1(A[4]), .B1(1'b0), .A0(P[3]), .B0(1'b1), .out(eL2));

    c2 u_enr (.D00(eB), .D01(eB), .D10(eB), .D11(1'b1),
              .A1(eL1), .B1(eL2), .A0(w_rd_valid), .B0(1'b1), .out(en_run));

    c1 u_wen (.A0(en_run), .A1(1'b0), .SA(1'b0), .B0(1'b1), .B1(1'b1), .SB(1'b0),
              .S0(st_l1s), .S1(st_l2s), .f(w_rd_en));


    generate
        for (gi = 7; gi <= 9; gi = gi + 1) begin : wa_hi
            c1 u (.A0(1'b0), .A1(A[gi]), .SA(en_run), .B0(1'b1), .B1(1'b1), .SB(1'b0),
                  .S0(st_l2s), .S1(eB), .f(w_rd_addr[gi]));
        end
        for (gi = 2; gi <= 6; gi = gi + 1) begin : wa_mid
            g_and2 u (.a(en_run), .b(A[gi]), .y(w_rd_addr[gi]));
        end
        for (gi = 0; gi <= 1; gi = gi + 1) begin : wa_lo   // forced 1 in L2_START (899)
            c1 u (.A0(1'b0), .A1(A[gi]), .SA(en_run), .B0(1'b1), .B1(1'b1), .SB(1'b0),
                  .S0(st_l2s), .S1(1'b0), .f(w_rd_addr[gi]));
        end
    endgenerate



    c1 u_xen (.A0(1'b0), .A1(eL1), .SA(w_rd_valid), .B0(1'b1), .B1(1'b1), .SB(1'b0),
              .S0(st_l1s), .S1(1'b0), .f(x_rd_en));


    c2 u_hn0 (.D00(1'b1), .D01(1'b0), .D10(1'b0), .D11(1'b0),          // ~h0 & ~(h1&h2)
              .A1(h[0]), .B1(1'b0), .A0(h[1]), .B0(h[2]), .out(hn[0]));
    c1 u_hn1 (.A0(h[1]), .A1(1'b0), .SA(h[2]), .B0(1'b1), .B1(1'b0), .SB(h[1]),
              .S0(h[0]), .S1(1'b0), .f(hn[1]));
    c1 u_hn2 (.A0(h[2]), .A1(1'b0), .SA(h[1]), .B0(h[2]), .B1(1'b1), .SB(h[1]),
              .S0(h[0]), .S1(1'b0), .f(hn[2]));
    generate
        for (gi = 0; gi < 3; gi = gi + 1) begin : xh
            s2 u (.D00(h[gi]), .D01(hn[gi]), .D10(1'b0), .D11(1'b0),
                  .A1(st_l1s), .B1(1'b0), .A0(x_rd_en), .B0(P[4]),
                  .clr(rst), .clk(clk), .out(h[gi]));
        end
        for (gi = 0; gi < 4; gi = gi + 1) begin : xa_lo
            c2 u (.D00(1'b0), .D01(A[gi]), .D10(1'b0), .D11(1'b0),
                  .A1(1'b0), .B1(1'b0), .A0(w_rd_valid), .B0(eL1), .out(x_rd_addr[gi]));
        end
        for (gi = 4; gi < 7; gi = gi + 1) begin : xa_hi
            c2 u (.D00(1'b0), .D01(h[gi-4]), .D10(1'b0), .D11(1'b0),
                  .A1(1'b0), .B1(1'b0), .A0(w_rd_valid), .B0(eL1), .out(x_rd_addr[gi]));
        end
    endgenerate



    c1 u_pwe (.A0(1'b0), .A1(run), .SA(busy), .B0(1'b0), .B1(1'b0), .SB(1'b0),
              .S0(pp_full), .S1(1'b0), .f(pp_wr_en));

    c2 u_bx (.D00(busy), .D01(busy), .D10(busy), .D11(1'b0),
             .A1(pp_wr_en), .B1(1'b0), .A0(l2), .B0(l1), .out(bx));

    s2 u_busy (.D00(bx), .D01(1'b1), .D10(1'b0), .D11(1'b0),
               .A1(st_l1s), .B1(st_l2s), .A0(run), .B0(w_rd_valid),
               .clr(rst), .clk(clk), .out(busy));


    c1 u_nrl (.A0(1'b1), .A1(1'b0), .SA(start), .B0(run), .B1(1'b0), .SB(w_rd_valid),
              .S0(run), .S1(st_l2s), .f(nrst_l));
    g_and2 u_l01 (.a(l0), .b(l1), .y(l01));
    g_tbit u_l0 (.clk(clk), .rst(rst), .ta(pp_wr_en), .tb(bx),  .set(1'b0), .nrst(nrst_l), .q(l0));
    g_tbit u_l1 (.clk(clk), .rst(rst), .ta(pp_wr_en), .tb(l0),  .set(1'b0), .nrst(nrst_l), .q(l1));
    g_tbit u_l2 (.clk(clk), .rst(rst), .ta(pp_wr_en), .tb(l01), .set(1'b0), .nrst(nrst_l), .q(l2));
    assign mul_lane = {l2, l1, l0};


    g_tbit u_rcv (.clk(clk), .rst(rst), .ta(st_l2r), .tb(w_rd_valid), .set(1'b0), .nrst(nrst_m), .q(recv0));
    s2 u_mblk (.D00(mblk0), .D01(recv0), .D10(1'b0), .D11(1'b0),
               .A1(st_l1s), .B1(st_l2s), .A0(st_l2r), .B0(w_rd_valid),
               .clr(rst), .clk(clk), .out(mblk0));


    c1 u_hri0 (.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(st_l2r), .B1(1'b0), .SB(1'b0),
               .S0(mblk0), .S1(l0), .f(hid_rd_idx[0]));
    c1 u_hri1 (.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(st_l2r), .B1(1'b0), .SB(1'b0),
               .S0(mblk0), .S1(l1), .f(hid_rd_idx[1]));
    c1 u_hri2 (.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(st_l2r), .B1(1'b0), .SB(1'b0),
               .S0(mblk0), .S1(l2), .f(hid_rd_idx[2]));

    c2 u_pwz (.D00(1'b0), .D01(l0), .D10(1'b0), .D11(1'b1),
              .A1(l1), .B1(l2), .A0(pp_wr_en), .B0(mblk0), .out(pp_wr_zero));



    c1 u_rd (.A0(st_l2r), .A1(1'b1), .SA(st_l1r), .B0(1'b0), .B1(1'b0), .SB(1'b0),
             .S0(pp_empty), .S1(1'b0), .f(read));
    assign pp_rd_en = read;

    s2 u_rl1 (.D00(st_l1r), .D01(st_l1r), .D10(1'b0), .D11(1'b0),
              .A1(r7), .B1(pp_empty), .A0(1'b0), .B0(1'b0),
              .clr(rst), .clk(clk), .out(rl1));
    s2 u_rl2 (.D00(st_l2r), .D01(st_l2r), .D10(1'b0), .D11(1'b0),
              .A1(x2), .B1(pp_empty), .A0(1'b0), .B0(1'b0),
              .clr(rst), .clk(clk), .out(rl2));


    g_xnor2 u_rxn (.a(rb2), .b(rb1), .y(rxn));
    s2 u_rb2 (.D00(rb2), .D01(rb1), .D10(1'b1), .D11(1'b1),
              .A1(st_l1s), .B1(st_l2s), .A0(read), .B0(1'b1), .clr(rst), .clk(clk), .out(rb2));
    s2 u_rb1 (.D00(rb1), .D01(rb0), .D10(1'b1), .D11(1'b1),
              .A1(st_l1s), .B1(st_l2s), .A0(read), .B0(1'b1), .clr(rst), .clk(clk), .out(rb1));
    s2 u_rb0 (.D00(rb0), .D01(rxn), .D10(1'b0), .D11(1'b0),
              .A1(st_l1s), .B1(st_l2s), .A0(read), .B0(1'b1), .clr(rst), .clk(clk), .out(rb0));
    g_and2 u_r0  (.a(rb2), .b(rb1), .y(r0));      // rd_req_lane == 0
    g_and2 u_inc (.a(read), .b(r0), .y(inc));     // block counter step


    g_and2 u_pl2 (.a(lo[0]), .b(lo[1]), .y(pl2));
    g_and2 u_pl3 (.a(pl2),   .b(lo[2]), .y(pl3));
    g_and2 u_pl4 (.a(pl3),   .b(lo[3]), .y(pl4));
    g_tbit u_lo0 (.clk(clk), .rst(rst), .ta(inc), .tb(1'b1),  .set(ls), .nrst(1'b1), .q(lo[0]));
    g_tbit u_lo1 (.clk(clk), .rst(rst), .ta(inc), .tb(lo[0]), .set(ls), .nrst(1'b1), .q(lo[1]));
    g_tbit u_lo2 (.clk(clk), .rst(rst), .ta(inc), .tb(pl2),   .set(ls), .nrst(1'b1), .q(lo[2]));
    g_tbit u_lo3 (.clk(clk), .rst(rst), .ta(inc), .tb(pl3),   .set(ls), .nrst(1'b1), .q(lo[3]));
    g_and2 u_im  (.a(inc), .b(pl4), .y(inc_m));


    c2 u_t0 (.D00(1'b1), .D01(1'b0), .D10(1'b1), .D11(1'b1),
             .A1(st_l2r), .B1(m[0]), .A0(m[2]), .B0(m[1]), .out(t0));
    c2 u_t1 (.D00(1'b0), .D01(st_l1r), .D10(1'b1), .D11(1'b1),
             .A1(m[0]), .B1(1'b0), .A0(m[2]), .B0(m[1]), .out(t1));
    c2 u_t2 (.D00(1'b0), .D01(m[1]), .D10(m[1]), .D11(m[1]),
             .A1(m[0]), .B1(1'b0), .A0(st_l1r), .B0(m[2]), .out(t2));
    g_tbit u_m0 (.clk(clk), .rst(rst), .ta(inc_m), .tb(t0), .set(ls), .nrst(1'b1), .q(m[0]));
    g_tbit u_m1 (.clk(clk), .rst(rst), .ta(inc_m), .tb(t1), .set(ls), .nrst(1'b1), .q(m[1]));
    g_tbit u_m2 (.clk(clk), .rst(rst), .ta(inc_m), .tb(t2), .set(ls), .nrst(1'b1), .q(m[2]));


    c2 u_iq (.D00(1'b0), .D01(1'b0), .D10(1'b0), .D11(inc_m),
             .A1(st_l1r), .B1(m[0]), .A0(m[2]), .B0(m[1]), .out(inc_q));
    g_and2 u_iq1 (.a(inc_q),  .b(q[0]), .y(inc_q1));
    g_and2 u_iq2 (.a(inc_q1), .b(q[1]), .y(inc_q2));
    g_tbit u_q0 (.clk(clk), .rst(rst), .ta(inc_q),  .tb(1'b1), .set(ls), .nrst(1'b1), .q(q[0]));
    g_tbit u_q1 (.clk(clk), .rst(rst), .ta(inc_q),  .tb(q[0]), .set(ls), .nrst(1'b1), .q(q[1]));
    g_tbit u_q2 (.clk(clk), .rst(rst), .ta(inc_q1), .tb(q[1]), .set(ls), .nrst(1'b1), .q(q[2]));
    g_tbit u_q3 (.clk(clk), .rst(rst), .ta(inc_q2), .tb(q[2]), .set(ls), .nrst(1'b1), .q(q[3]));


    g_and4 u_r0w (.a(pl4), .b(m[2]), .c(m[1]), .d(r0), .y(r0w));

    s2 u_fb (.D00(first_blk), .D01(r0w), .D10(first_blk), .D11(lo[0]),
             .A1(st_l2r), .B1(1'b0), .A0(inc), .B0(1'b1),
             .clr(rst), .clk(clk), .out(first_blk));


    g_and4 u_lt2 (.a(rl2), .b(lo[0]), .c(rb2), .d(rb0), .y(lt2));


    c1 u_acc (.A0(rl2), .A1(lt2), .SA(lo[0]), .B0(1'b1), .B1(1'b1), .SB(1'b0),
              .S0(rl1), .S1(1'b0), .f(acc_en));

    c2 u_af (.D00(1'b0), .D01(1'b0), .D10(1'b0), .D11(first_blk),
             .A1(rl1), .B1(rl2), .A0(rb2), .B0(rb0), .out(acc_first));


    c1 u_bi0 (.A0(1'b0), .A1(q[0]), .SA(rl1), .B0(lo[1]), .B1(1'b0), .SB(1'b0),
              .S0(rl2), .S1(1'b0), .f(bias_idx[0]));
    c1 u_bi1 (.A0(1'b0), .A1(q[1]), .SA(rl1), .B0(lo[2]), .B1(1'b0), .SB(1'b0),
              .S0(rl2), .S1(1'b0), .f(bias_idx[1]));
    c1 u_bi2 (.A0(1'b0), .A1(q[2]), .SA(rl1), .B0(lo[3]), .B1(1'b0), .SB(1'b0),
              .S0(rl2), .S1(1'b0), .f(bias_idx[2]));
    c1 u_bi3 (.A0(1'b0), .A1(q[3]), .SA(rl1), .B0(1'b1), .B1(1'b0), .SB(m[0]),
              .S0(rl2), .S1(1'b0), .f(bias_idx[3]));
    c2 u_bi4 (.D00(1'b0), .D01(1'b1), .D10(rl2), .D11(1'b0),
              .A1(m[1]), .B1(1'b0), .A0(m[0]), .B0(rl2), .out(bias_idx[4]));



    s2 u_hw (.D00(1'b0), .D01(1'b1), .D10(1'b0), .D11(1'b0),
             .A1(1'b0), .B1(1'b0), .A0(rl1), .B0(r0w), .clr(rst), .clk(clk), .out(hw));
    s2_reg #(.W(3)) u_hidx (.clk(clk), .rst(rst),
        .d00(3'b000), .d01(q[2:0]), .d10(3'b000), .d11(3'b000),
        .a1(1'b0), .b1(1'b0), .a0(rl1), .b0(r0w), .q(hidx));
    s2 u_ow (.D00(1'b0), .D01(1'b1), .D10(1'b0), .D11(1'b0),
             .A1(1'b0), .B1(1'b0), .A0(lt2), .B0(1'b1), .clr(rst), .clk(clk), .out(ow));
    s2_reg #(.W(4)) u_oidx (.clk(clk), .rst(rst),
        .d00(4'b0000), .d01({m[0], lo[3:1]}), .d10(4'b0000), .d11(4'b0000),
        .a1(1'b0), .b1(1'b0), .a0(lt2), .b0(1'b1), .q(oidx));

    assign hid_we     = hw;
    assign hid_wr_idx = hidx;
    assign out_we     = ow;
    assign out_wr_idx = oidx;


    c1 u_z1  (.A0(m[0]), .A1(1'b0), .SA(q[0]), .B0(1'b0), .B1(1'b0), .SB(1'b0),
              .S0(q[2]), .S1(q[1]), .f(z1));            // q[2:0]==0 & m0
    c1 u_z2  (.A0(z1), .A1(1'b0), .SA(lo[3]), .B0(1'b0), .B1(1'b0), .SB(1'b0),
              .S0(m[2]), .S1(m[1]), .f(z2));            // ... & m==1 & ~lo3
    c1 u_n10 (.A0(1'b1), .A1(1'b0), .SA(1'b0), .B0(1'b0), .B1(1'b0), .SB(1'b0),
              .S0(lo[1]), .S1(lo[0]), .f(n10));         // ~lo1 & ~lo0
    c1 u_y20 (.A0(1'b0), .A1(n10), .SA(lo[2]), .B0(pl2), .B1(1'b0), .SB(lo[2]),
              .S0(r0), .S1(1'b0), .f(y20));             // r0 ? lo==x011 : lo==x100
    c2 u_x2  (.D00(1'b0), .D01(st_l2r), .D10(1'b0), .D11(1'b0),
              .A1(rl2), .B1(ow), .A0(z2), .B0(y20), .out(x2));
endmodule
