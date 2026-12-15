`timescale 1ns/1ps

module tb_accel_top;

    reg clk;
    reg rst;
    reg start;

    wire done;
    wire [159:0] logits;
    wire [127:0] hidden_values;

    integer fd;
    integer i;
    integer cycle_count;

    integer max_index;

    real current_value;
    real max_value;

    reg counting;


    accel_top dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .done(done),
        .logits(logits)
    );

    assign hidden_values = dut.u_dp.hidden_all;


    // Convert FP16 to decimal.

    function real fp16_to_real;
        input [15:0] fp16;

        reg sign;
        reg [4:0] exponent;
        reg [9:0] fraction;

        real mantissa;
        integer exp_value;

        begin
            sign     = fp16[15];
            exponent = fp16[14:10];
            fraction = fp16[9:0];

            if (exponent == 0) begin
                fp16_to_real = 0.0;
            end
            else if (exponent == 31) begin

                if (fraction == 0) begin

                    if (sign)
                        fp16_to_real = -1.0e300;
                    else
                        fp16_to_real = 1.0e300;

                end
                else begin
                    fp16_to_real = 0.0;
                end

            end
            else begin

                mantissa = 1.0 + fraction / 1024.0;
                exp_value = exponent - 15;

                fp16_to_real = mantissa * (2.0 ** exp_value);

                if (sign)
                    fp16_to_real = -fp16_to_real;

            end
        end
    endfunction


    // Clock generation: 10 ns period.

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end


    // Reset and start sequence.

    initial begin

        rst = 1'b1;
        start = 1'b0;

        repeat (4) @(negedge clk);

        rst = 1'b0;

        @(negedge clk);
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

    end


    // Count processing clock cycles.

    always @(posedge clk) begin

        if (rst) begin
            cycle_count <= 0;
            counting <= 1'b0;
        end

        else if (start && !counting) begin
            cycle_count <= 0;
            counting <= 1'b1;
        end

        else if (counting && !done) begin
            cycle_count <= cycle_count + 1;
        end

        else if (done) begin
            counting <= 1'b0;
        end

    end


    // Read and display the results after completion.

    initial begin

        wait (done === 1'b1);
        #1;


        // Display and save the processing cycle count.

        $display("");
        $display("Process cycles (start to done): %0d", cycle_count);

        fd = $fopen("cycles_out.txt", "w");

        if (fd == 0) begin
            $display("ERROR: Could not open cycles_out.txt");
            $finish;
        end

        $fdisplay(fd, "%0d", cycle_count);
        $fclose(fd);


        // Save hidden-layer outputs.

        fd = $fopen("hidden_out.mem", "w");

        if (fd == 0) begin
            $display("ERROR: Could not open hidden_out.mem");
            $finish;
        end

        $display("");
        $display("Hidden Layer Outputs");
        $display("--------------------");

        for (i = 0; i < 8; i = i + 1) begin

            $display(
                "hidden[%0d] = %04h",
                i,
                hidden_values[16*i +: 16]
            );

            $fdisplay(
                fd,
                "%04h",
                hidden_values[16*i +: 16]
            );

        end

        $fclose(fd);


        // Save final-layer FP16 outputs.

        fd = $fopen("logits_out.mem", "w");

        if (fd == 0) begin
            $display("ERROR: Could not open logits_out.mem");
            $finish;
        end

        for (i = 0; i < 10; i = i + 1) begin

            $fdisplay(
                fd,
                "%04h",
                logits[16*i +: 16]
            );

        end

        $fclose(fd);


        // Convert final outputs to decimal and find the maximum.

        max_value = -1.0e300;
        max_index = 0;

        $display("");
        $display("================================================");
        $display("             Final FCNN Output Values");
        $display("================================================");
        $display("Index | FP16 Hex | Decimal");
        $display("------------------------------------------------");

        for (i = 0; i < 10; i = i + 1) begin

            current_value = fp16_to_real(
                logits[16*i +: 16]
            );

            $display(
                "%5d | %8h | %f",
                i,
                logits[16*i +: 16],
                current_value
            );

            if (current_value > max_value) begin
                max_value = current_value;
                max_index = i;
            end

        end


        // Display predicted digit.

        $display("------------------------------------------------");
        $display("Predicted digit index = %0d", max_index);
        $display("Maximum output value  = %f", max_value);
        $display("================================================");


        // Save predicted digit.

        fd = $fopen("prediction_out.txt", "w");

        if (fd == 0) begin
            $display("ERROR: Could not open prediction_out.txt");
            $finish;
        end

        $fdisplay(fd, "%0d", max_index);
        $fclose(fd);


        $display("");
        $display("Hidden outputs saved to hidden_out.mem");
        $display("Final FP16 outputs saved to logits_out.mem");
        $display("Cycle count saved to cycles_out.txt");
        $display("Predicted digit saved to prediction_out.txt");

        $display("");
        $display("Inference Completed Successfully.");

        $finish;

    end


    // Timeout protection.

    initial begin

        repeat (20000) @(posedge clk);

        if (done !== 1'b1) begin
            $display("ERROR: TIMEOUT: done was not asserted within 20000 cycles.");
            $finish;
        end

    end

endmodule