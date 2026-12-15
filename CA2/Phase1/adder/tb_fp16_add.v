`timescale 1ns/1ps

module tb_fp16_add;

    reg  [15:0] a;
    reg  [15:0] b;
    wire [15:0] y;

    integer tests_passed;
    integer tests_failed;

    fp16_add dut(
        .a(a),
        .b(b),
        .y(y)
    );

    task check;
        input [15:0] operand_a;
        input [15:0] operand_b;
        input [15:0] expected;

        begin
            a = operand_a;
            b = operand_b;

            #10;

            if (y === expected) begin
                tests_passed = tests_passed + 1;
                $display(
                    "PASS a=%h b=%h y=%h",
                    a, b, y
                );
            end
            else begin
                tests_failed = tests_failed + 1;
                $display(
                    "FAIL a=%h b=%h expected=%h actual=%h",
                    a, b, expected, y
                );
            end
        end
    endtask


    initial begin
        tests_passed = 0;
        tests_failed = 0;

        a = 16'h0000;
        b = 16'h0000;

        #1;

        // 1. Subnormal input is treated as zero.
        check(16'h0001, 16'h3C01, 16'h3C01);

        // 2. Zero fraction makes the first operand zero under the Phase-2 rule.
        check(16'h3C00, 16'h3C01, 16'h3C01);

        // 3. Both inputs are subnormal/zero under the Phase-2 rule.
        check(16'h0001, 16'h8001, 16'h0000);

        // 4. Both inputs have zero fraction.
        check(16'h3C00, 16'hBC00, 16'h0000);

        // 5. Same-sign addition causes significand carry.
        check(16'h3C01, 16'h3C01, 16'h4001);

        // 6. Normal addition without carry after alignment/truncation.
        check(16'h3E00, 16'h3401, 16'h3F00);

        // 7. Opposite-sign subtraction requires normalization.
        check(16'h3C02, 16'hBC01, 16'h1400);

        // 8. Small difference underflows after normalization.
        check(16'h0401, 16'h8402, 16'h0000);

        // 9. Invalid second operand is bypassed.
        check(16'h3C01, 16'hBC00, 16'h3C01);

        // 10. Exact cancellation.
        check(16'h3C01, 16'hBC01, 16'h0000);

        // 11. Normal addition with different exponents and truncation.
        check(16'h4001, 16'h3801, 16'h4101);


        $display("");
        $display("Passed: %0d", tests_passed);
        $display("Failed: %0d", tests_failed);

        if (tests_failed == 0)
            $display("PASS fp16_add: all tests passed");
        else
            $display("FAIL fp16_add: check the failing vectors");

        $finish;
    end

endmodule