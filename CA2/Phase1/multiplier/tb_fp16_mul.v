module tb_fp16_mul;

    reg  [15:0] a;
    reg  [15:0] b;
    wire [15:0] y;

    integer tests;
    integer errors;

    fp16_mul dut (
        .a(a),
        .b(b),
        .y(y)
    );


    task check_result;
        input [15:0] test_a;
        input [15:0] test_b;
        input [15:0] expected;

        begin
            a = test_a;
            b = test_b;

            #10;

            tests = tests + 1;

            if (y !== expected) begin
                errors = errors + 1;

                $display(
                    "FAIL | A=%h B=%h | Expected=%h Actual=%h",
                    test_a, test_b, expected, y
                );
            end
            else begin
                $display(
                    "PASS | A=%h B=%h | Y=%h",
                    test_a, test_b, y
                );
            end
        end
    endtask


    initial begin

        tests  = 0;
        errors = 0;

        $display("--------------------------------------------");
        $display("          FP16 MULTIPLIER TEST");
        $display("--------------------------------------------");


        // Normal multiplication

        check_result(16'h3C01, 16'h3C01, 16'h3C02);
        check_result(16'h3C01, 16'h3C02, 16'h3C03);
        check_result(16'hBC01, 16'h3C01, 16'hBC02);
        check_result(16'h4001, 16'h3C01, 16'h4002);


        // Normalization

        check_result(16'h3FFF, 16'h3FFF, 16'h43FE);


        // Truncation

        check_result(16'h3C1E, 16'h3C1E, 16'h3C3C);


        // Underflow boundary

        check_result(16'h1C01, 16'h2001, 16'h0000);
        check_result(16'h2001, 16'h2001, 16'h0402);
        check_result(16'h0401, 16'h0401, 16'h0000);
        check_result(16'h9C01, 16'h2001, 16'h8000);


        // Zero and subnormal inputs

        check_result(16'h0001, 16'h3C01, 16'h0000);
        check_result(16'h8001, 16'h3C01, 16'h8000);
        check_result(16'h3C00, 16'h3C01, 16'h0000);
        check_result(16'h3C01, 16'hBC00, 16'h8000);


        // Infinity encodings: fraction = 0 is treated as zero
        // according to Project 2.

        check_result(16'h7C00, 16'h3C01, 16'h0000);
        check_result(16'hFC00, 16'h3C01, 16'h8000);


        // Overflow boundary

        check_result(16'h5C01, 16'h5801, 16'h7802);
        check_result(16'h5FFF, 16'h5BFF, 16'h7C00);
        check_result(16'hDFFF, 16'h5BFF, 16'hFC00);


        // NaN cases

        check_result(16'h7C01, 16'h3C01, 16'h7E00);
        check_result(16'h3C01, 16'h7E01, 16'h7E00);
        check_result(16'h7C01, 16'h3C00, 16'h7E00);


        // Signed zero

        check_result(16'h8000, 16'h3C01, 16'h8000);


        $display("--------------------------------------------");
        $display("Tests  : %0d", tests);
        $display("Errors : %0d", errors);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $display("--------------------------------------------");

        $finish;

    end

endmodule