module fp16_add (
    input  [15:0] a,
    input  [15:0] b,
    output reg [15:0] y
);
    reg nan_a;
    reg nan_b;
    reg inf_a;
    reg inf_b;
    reg zero_a;
    reg zero_b;
    reg sign_r;
    reg [40:0] mag_a;
    reg [40:0] mag_b;
    reg [40:0] mag_r;
    reg [40:0] quotient_u;
    reg [40:0] remainder_u;
    reg [40:0] halfway_u;
    integer exp_a;
    integer exp_b;
    integer msb_i;
    integer shift_i;
    integer exp_r;
    integer i;

    // [Step ADD-01] Classify both operands and initialize every temporary; this block is combinational.
    always @(*) begin
        nan_a = (a[14:10] == 5'h1f) && (a[9:0] != 10'h000);
        nan_b = (b[14:10] == 5'h1f) && (b[9:0] != 10'h000);
        inf_a = (a[14:10] == 5'h1f) && (a[9:0] == 10'h000);
        inf_b = (b[14:10] == 5'h1f) && (b[9:0] == 10'h000);
        zero_a = (a[14:0] == 15'h0000);
        zero_b = (b[14:0] == 15'h0000);

        sign_r = 1'b0;
        mag_a = 41'd0;
        mag_b = 41'd0;
        mag_r = 41'd0;
        quotient_u = 41'd0;
        remainder_u = 41'd0;
        halfway_u = 41'd0;
        exp_a = 0;
        exp_b = 0;
        msb_i = 0;
        shift_i = 0;
        exp_r = 0;
        y = 16'h0000;

        // [Step ADD-02] Give NaN and opposite-signed infinity priority over finite arithmetic.
        if (nan_a || nan_b) begin
            y = 16'h7e00;
        end else if (inf_a && inf_b && (a[15] != b[15])) begin
            y = 16'h7e00;
        // [Step ADD-03] Handle remaining infinities, signed-zero combinations, and zero passthrough.
        end else if (inf_a) begin
            y = {a[15], 5'h1f, 10'h000};
        end else if (inf_b) begin
            y = {b[15], 5'h1f, 10'h000};
        end else if (zero_a && zero_b) begin
            y = {a[15] & b[15], 15'h0000};
        end else if (zero_a) begin
            y = b;
        end else if (zero_b) begin
            y = a;
        end else begin
            // [Step ADD-04] Represent finite values as exact integer magnitudes in units of 2^-24.
            /* Every finite binary16 value is an integer multiple of 2^-24.
               Convert both magnitudes to those exact units before adding. */
            exp_a = a[14:10];
            exp_b = b[14:10];
            if (exp_a == 0)
                mag_a = {31'd0, a[9:0]};
            else
                mag_a = (41'd1024 + a[9:0]) << (exp_a - 1);

            if (exp_b == 0)
                mag_b = {31'd0, b[9:0]};
            else
                mag_b = (41'd1024 + b[9:0]) << (exp_b - 1);

            // [Step ADD-05] Add same-sign magnitudes or subtract opposite-sign magnitudes; exact cancellation is +0.
            if (a[15] == b[15]) begin
                mag_r = mag_a + mag_b;
                sign_r = a[15];
            end else if (mag_a > mag_b) begin
                mag_r = mag_a - mag_b;
                sign_r = a[15];
            end else if (mag_b > mag_a) begin
                mag_r = mag_b - mag_a;
                sign_r = b[15];
            end else begin
                mag_r = 41'd0;
                sign_r = 1'b0;
            end

            // [Step ADD-06] Encode exact zero/subnormal results or locate the leading bit for normalization.
            if (mag_r == 41'd0) begin
                y = 16'h0000;
            end else if (mag_r < 41'd1024) begin
                y[15]    = sign_r;
                y[14:10] = 5'h00;
                y[9:0]   = mag_r[9:0];
            end else begin
                msb_i = 0;
                for (i = 0; i < 41; i = i + 1) begin
                    if (mag_r >= (41'd1 << i))
                        msb_i = i;
                end
                exp_r = msb_i - 24;
                shift_i = msb_i - 10;

                // [Step ADD-07] Apply round-to-nearest/ties-to-even to the retained significand.
                if (shift_i > 0) begin
                    quotient_u = mag_r >> shift_i;
                    remainder_u = mag_r - (quotient_u << shift_i);
                    halfway_u = 41'd1 << (shift_i - 1);
                    if ((remainder_u > halfway_u) ||
                        ((remainder_u == halfway_u) && quotient_u[0]))
                        quotient_u = quotient_u + 41'd1;
                end else begin
                    quotient_u = mag_r << (-shift_i);
                end

                if (quotient_u >= 41'd2048) begin
                    quotient_u = quotient_u >> 1;
                    exp_r = exp_r + 1;
                end

                // [Step ADD-08] Encode overflow as signed infinity or pack the normal FP16 result.
                if (exp_r > 15) begin
                    y = {sign_r, 5'h1f, 10'h000};
                end else begin
                    y[15]    = sign_r;
                    y[14:10] = exp_r + 15;
                    y[9:0]   = quotient_u[9:0];
                end
            end
        end
    end
endmodule
