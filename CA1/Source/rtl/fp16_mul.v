module fp16_mul (
    input  [15:0] a,
    input  [15:0] b,
    output reg [15:0] y
);
    reg sign_r;
    reg [10:0] sig_a;
    reg [10:0] sig_b;
    integer scale_a;
    integer scale_b;
    integer scale_r;
    reg [21:0] product_u;
    integer msb_i;
    integer shift_i;
    integer quotient_i;
    integer remainder_i;
    integer halfway_i;
    integer exp_r;
    integer i;
    reg nan_a;
    reg nan_b;
    reg inf_a;
    reg inf_b;
    reg zero_a;
    reg zero_b;

    // [Step MUL-01] Classify operands and initialize all temporary values in the combinational block.
    always @(*) begin
        sign_r = a[15] ^ b[15];
        nan_a  = (a[14:10] == 5'h1f) && (a[9:0] != 10'h000);
        nan_b  = (b[14:10] == 5'h1f) && (b[9:0] != 10'h000);
        inf_a  = (a[14:10] == 5'h1f) && (a[9:0] == 10'h000);
        inf_b  = (b[14:10] == 5'h1f) && (b[9:0] == 10'h000);
        zero_a = (a[14:0] == 15'h0000);
        zero_b = (b[14:0] == 15'h0000);

        sig_a = 0;
        sig_b = 0;
        scale_a = 0;
        scale_b = 0;
        scale_r = 0;
        product_u = 22'd0;
        msb_i = 0;
        shift_i = 0;
        quotient_i = 0;
        remainder_i = 0;
        halfway_i = 0;
        exp_r = 0;
        y = {sign_r, 15'h0000};

        // [Step MUL-02] Apply special-case priority: NaN, infinity-times-zero, infinity, and signed zero.
        if (nan_a || nan_b) begin
            y = 16'h7e00;
        end else if ((inf_a && zero_b) || (inf_b && zero_a)) begin
            y = 16'h7e00;
        end else if (inf_a || inf_b) begin
            y = {sign_r, 5'h1f, 10'h000};
        end else if (zero_a || zero_b) begin
            y = {sign_r, 15'h0000};
        end else begin
            // [Step MUL-03] Build exact significands/scales for normal and subnormal finite operands.
            if (a[14:10] == 5'd0) begin
                sig_a = {1'b0, a[9:0]};
                scale_a = -24;
            end else begin
                sig_a = 11'd1024 + {1'b0, a[9:0]};
                scale_a = a[14:10] - 25;
            end

            if (b[14:10] == 5'd0) begin
                sig_b = {1'b0, b[9:0]};
                scale_b = -24;
            end else begin
                sig_b = 11'd1024 + {1'b0, b[9:0]};
                scale_b = b[14:10] - 25;
            end

            // [Step MUL-04] Form the exact integer significand product and find its most significant one bit.
            product_u = sig_a * sig_b;
            scale_r = scale_a + scale_b;
            msb_i = 0;
            for (i = 0; i < 22; i = i + 1) begin
                if (product_u >= (22'd1 << i))
                    msb_i = i;
            end
            exp_r = msb_i + scale_r;

            // [Step MUL-05] Normalize normal-range results and round to nearest, ties to even.
            if (exp_r >= -14) begin
                shift_i = msb_i - 10;
                if (shift_i > 0) begin
                    quotient_i = product_u >> shift_i;
                    remainder_i = product_u - (quotient_i << shift_i);
                    halfway_i = 1 << (shift_i - 1);
                    if ((remainder_i > halfway_i) ||
                        ((remainder_i == halfway_i) && (quotient_i % 2 != 0)))
                        quotient_i = quotient_i + 1;
                end else begin
                    quotient_i = product_u << (-shift_i);
                end

                if (quotient_i >= 2048) begin
                    quotient_i = quotient_i >> 1;
                    exp_r = exp_r + 1;
                end

                if (exp_r > 15) begin
                    y = {sign_r, 5'h1f, 10'h000};
                end else begin
                    y[15]    = sign_r;
                    y[14:10] = exp_r + 15;
                    y[9:0]   = quotient_i - 1024;
                end
            // [Step MUL-06] Handle subnormal output without flush-to-zero.
            end else begin
                /* Subnormal result: express the exact value in units of 2^-24. */
                shift_i = -(scale_r + 24);
                if (shift_i > 0) begin
                    quotient_i = product_u >> shift_i;
                    remainder_i = product_u - (quotient_i << shift_i);
                    halfway_i = 1 << (shift_i - 1);
                    if ((remainder_i > halfway_i) ||
                        ((remainder_i == halfway_i) && (quotient_i % 2 != 0)))
                        quotient_i = quotient_i + 1;
                end else begin
                    quotient_i = product_u << (-shift_i);
                end

                // [Step MUL-07] Handle rounding across the subnormal/minimum-normal boundary and pack the result.
                if (quotient_i >= 1024) begin
                    /* Rounding at the subnormal boundary produces min-normal. */
                    y = {sign_r, 5'h01, 10'h000};
                end else begin
                    y[15]    = sign_r;
                    y[14:10] = 5'h00;
                    y[9:0]   = quotient_i[9:0];
                end
            end
        end
    end
endmodule
