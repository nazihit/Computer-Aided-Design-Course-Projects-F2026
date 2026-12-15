module fp16_mul
(
    input  [15:0] a,
    input  [15:0] b,
    output [15:0] y
);

    wire fa_nz;
    wire fb_nz;
    wire ua;
    wire ub;
    wire valid_a;
    wire both_valid;

    wire xa;
    wire ya;
    wire nan_a;
    wire xb;
    wire yb;
    wire nan;

    mul_or_reduce #(.W(10)) u_fa_nz (
        .x(a[9:0]),
        .y(fa_nz)
    );

    mul_or_reduce #(.W(10)) u_fb_nz (
        .x(b[9:0]),
        .y(fb_nz)
    );

    or4 u_ua (
        .a(a[10]),
        .b(a[11]),
        .c(a[12]),
        .d(a[13]),
        .y(ua)
    );

    or4 u_ub (
        .a(b[10]),
        .b(b[11]),
        .c(b[12]),
        .d(b[13]),
        .y(ub)
    );

    and_or2 u_valid_a (
        .x1(ua),
        .x2(a[14]),
        .b(fa_nz),
        .y(valid_a)
    );

    and3_or u_both (
        .x1(ub),
        .x2(b[14]),
        .b(fb_nz),
        .c(valid_a),
        .y(both_valid)
    );

    and3 u_xa (
        .a(a[10]),
        .b(a[11]),
        .c(a[12]),
        .y(xa)
    );

    and3 u_ya (
        .a(a[13]),
        .b(a[14]),
        .c(xa),
        .y(ya)
    );

    and2 u_nan_a (
        .a(ya),
        .b(fa_nz),
        .y(nan_a)
    );

    and3 u_xb (
        .a(b[10]),
        .b(b[11]),
        .c(b[12]),
        .y(xb)
    );

    and3 u_yb (
        .a(b[13]),
        .b(b[14]),
        .c(xb),
        .y(yb)
    );

    or_and2 u_nan (
        .x(nan_a),
        .a(yb),
        .b(fb_nz),
        .y(nan)
    );


    wire [11:0] hp;

    mul_sig_array u_sig (
        .fa(a[9:0]),
        .fb(b[9:0]),
        .hp(hp)
    );


    wire [4:0] t;
    wire t5;

    mul_ripple_adder #(.W(5)) u_exp_sum (
        .a(a[14:10]),
        .b(b[14:10]),
        .cin(hp[11]),
        .sum(t),
        .cout(t5)
    );


    wire ol;
    wire v;
    wire vo;
    wire f0;
    wire g;
    wire normal;
    wire c1w;

    and3 u_ol (
        .a(t[3]),
        .b(t[2]),
        .c(t[1]),
        .y(ol)
    );

    and_or2 u_v (
        .x1(t5),
        .x2(t[4]),
        .b(both_valid),
        .y(v)
    );

    and3_or u_vo (
        .x1(t[4]),
        .x2(ol),
        .b(t5),
        .c(v),
        .y(vo)
    );

    or2 u_f0 (
        .a(nan),
        .b(vo),
        .y(f0)
    );

    or2 u_g (
        .a(nan),
        .b(v),
        .y(g)
    );

    andn2 u_norm (
        .a(v),
        .b(f0),
        .y(normal)
    );


    and2 u_c1 (
        .a(t[1]),
        .b(t[0]),
        .y(c1w)
    );

    mux2 u_e0 (
        .sel(t[0]),
        .d1(f0),
        .d0(g),
        .y(y[10])
    );

    c2 u_e1 (
        .D00(f0),
        .D01(g),
        .D10(g),
        .D11(f0),
        .A1(t[1]),
        .B1(1'b0),
        .A0(t[0]),
        .B0(1'b1),
        .out(y[11])
    );

    c2 u_e2 (
        .D00(f0),
        .D01(g),
        .D10(g),
        .D11(f0),
        .A1(t[2]),
        .B1(1'b0),
        .A0(t[1]),
        .B0(t[0]),
        .out(y[12])
    );

    c2 u_e3 (
        .D00(f0),
        .D01(g),
        .D10(g),
        .D11(f0),
        .A1(t[3]),
        .B1(1'b0),
        .A0(t[2]),
        .B0(c1w),
        .out(y[13])
    );

    c2 u_e4 (
        .D00(g),
        .D01(f0),
        .D10(f0),
        .D11(g),
        .A1(t[4]),
        .B1(1'b0),
        .A0(ol),
        .B0(t[0]),
        .out(y[14])
    );


    wire sraw;

    xor2 u_sraw (
        .a(a[15]),
        .b(b[15]),
        .y(sraw)
    );

    andn2 u_sign (
        .a(sraw),
        .b(nan),
        .y(y[15])
    );


    genvar i;

    generate
        for (i = 0; i < 9; i = i + 1) begin : g_frac
            mul_frac_bit u_f (
                .norm(normal),
                .hi(hp[11]),
                .p1(hp[i+1]),
                .p0(hp[i]),
                .other(1'b0),
                .y(y[i])
            );
        end
    endgenerate

    mul_frac_bit u_f9 (
        .norm(normal),
        .hi(hp[11]),
        .p1(hp[10]),
        .p0(hp[9]),
        .other(nan),
        .y(y[9])
    );

endmodule