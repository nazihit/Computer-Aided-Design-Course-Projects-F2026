module fp16_add(
    input  [15:0] a,
    input  [15:0] b,
    output [15:0] y
);
    wire a_valid, b_valid;

    fp16_nonzero u_valid_a(
        .x(a), .nz(a_valid)
    );

    fp16_nonzero u_valid_b(
        .x(b), .nz(b_valid)
    );


    wire a_ge_b;
    wire sign_big;

    wire [4:0] exp_big, exp_small;
    wire [9:0] frac_big, frac_small;

    fp16_order u_order(
        .a(a),
        .b(b),
        .a_ge_b(a_ge_b),
        .sign_big(sign_big),
        .exp_big(exp_big),
        .exp_small(exp_small),
        .frac_big(frac_big),
        .frac_small(frac_small)
    );


    wire sub, nsub;

    xor2 u_sub(
        .a(a[15]), .b(b[15]), .y(sub)
    );

    xnor2 u_nsub(
        .a(a[15]), .b(b[15]), .y(nsub)
    );


    wire [4:0] exp_diff;

    ripple_subtractor_cin1 #(.W(5)) u_exp_diff(
        .a(exp_big),
        .b(exp_small),
        .sum(exp_diff)
    );


    wire [10:0] small_aligned;

    align_shifter #(.W(11)) u_align(
        .x({1'b1, frac_small}),
        .amount(exp_diff),
        .y(small_aligned)
    );


    wire [10:0] significand_sum;
    wire adder_cout, carry;

    significand_addsub u_significand_add(
        .big({1'b1, frac_big}),
        .small_sig(small_aligned),
        .sub(sub),
        .nsub(nsub),
        .sum(significand_sum),
        .cout(adder_cout)
    );

    andn2 u_real_carry(
        .a(adder_cout), .b(sub), .y(carry)
    );


    wire [9:0] normalized;
    wire ns3, ns2, ns1_a, ns1_b, ns0, low3_nonzero;

    lz_normalizer u_normalize(
        .x(significand_sum),
        .y(normalized),
        .no_shift3(ns3),
        .no_shift2(ns2),
        .no_shift1_a(ns1_a),
        .no_shift1_b(ns1_b),
        .no_shift0(ns0),
        .low3_nonzero(low3_nonzero)
    );


    wire ncarry;

    not1 u_ncarry(
        .a(carry), .y(ncarry)
    );


    wire [4:0] exp_adjust_b;

    assign exp_adjust_b[4] = ncarry;

    andn2 u_mask0(
        .a(ns0), .b(carry), .y(exp_adjust_b[0])
    );

    and_or2 u_mask1(
        .x1(ns1_a), .x2(ns1_b),
        .b(ncarry), .y(exp_adjust_b[1])
    );

    andn2 u_mask2(
        .a(ns2), .b(carry), .y(exp_adjust_b[2])
    );

    andn2 u_mask3(
        .a(ns3), .b(carry), .y(exp_adjust_b[3])
    );


    wire [4:0] exp_result;
    wire exp_cout;

    ripple_adder_cin1 #(.W(5)) u_exp_update(
        .a(exp_big),
        .b(exp_adjust_b),
        .sum(exp_result),
        .cout(exp_cout)
    );


    wire exp_nonzero, exp_and_norm_nonzero;
    wire bad_result, overflow;

    or_reduce #(.W(5)) u_exp_result_nonzero(
        .x(exp_result), .y(exp_nonzero)
    );

    and3_or u_valid_calculation(
        .x1(ns3),
        .x2(low3_nonzero),
        .b(exp_nonzero),
        .c(exp_cout),
        .y(exp_and_norm_nonzero)
    );

    andn2 u_bad_result(
        .a(ncarry), .b(exp_and_norm_nonzero), .y(bad_result)
    );

    and2 u_overflow(
        .a(carry), .b(exp_cout), .y(overflow)
    );


    wire [15:0] calculated;

    assign calculated[15] = sign_big;

    genvar j;
    generate
        for (j = 0; j < 5; j = j + 1) begin : g_result_exponent
            or2 u_exponent_bit(
                .a(exp_result[j]),
                .b(overflow),
                .y(calculated[10+j])
            );
        end

        for (j = 0; j < 10; j = j + 1) begin : g_result_fraction
            mux2_clr u_fraction_bit(
                .clr(overflow),
                .sel(carry),
                .d1(significand_sum[j+1]),
                .d0(normalized[j]),
                .y(calculated[j])
            );
        end
    endgenerate


    wire select_a, select_b;

    bypass_sel u_select_a(
        .self_valid(a_valid),
        .other_valid(b_valid),
        .bad_result(bad_result),
        .sel(select_a)
    );

    bypass_sel u_select_b(
        .self_valid(b_valid),
        .other_valid(a_valid),
        .bad_result(bad_result),
        .sel(select_b)
    );

    genvar k;
    generate
        for (k = 0; k < 16; k = k + 1) begin : g_output
            mux4 u_output_bit(
                .s1(select_a),
                .s0(select_b),
                .d3(calculated[k]),
                .d2(a[k]),
                .d1(b[k]),
                .d0(1'b0),
                .y(y[k])
            );
        end
    endgenerate

endmodule