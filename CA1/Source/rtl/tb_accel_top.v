`timescale 1ns/1ps

module tb_accel_top;
    reg clk;
    reg rst;
    reg start;
    wire done;
    wire [159:0] logits;

    integer fd;
    integer i;
    integer cycle_count;
    reg counting;
    wire [127:0] hidden_values = dut.u_dp.hidden_all;

    accel_top dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .done(done),
        .logits(logits)
    );

    /* Testbench clock: 100 MHz (10 ns period). */
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    /* Synchronous reset, followed by a one-cycle start pulse. */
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

    /* Count elapsed clock periods from the edge accepting start to done.
       The start edge is cycle zero; reset/idle cycles are excluded. */
    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 0;
            counting <= 1'b0;
        end else if (start && !counting) begin
            cycle_count <= 0;
            counting <= 1'b1;
        end else if (counting && !done) begin
            cycle_count <= cycle_count + 1;
        end else if (done) begin
            counting <= 1'b0;
        end
    end

    /* Sample after nonblocking updates, then print and save results. */
    initial begin
        wait (done === 1'b1);
        #1;
        $display("Process cycles (start to done): %0d", cycle_count);
        fd = $fopen("cycles_out.txt", "w");
        if (fd == 0) begin
            $display("ERROR: Could not open cycles_out.txt for writing.");
            $finish;
        end
        $fdisplay(fd, "%0d", cycle_count);
        $fclose(fd);

        fd = $fopen("hidden_out.mem", "w");
        if (fd == 0) begin
            $display("ERROR: Could not open hidden_out.mem for writing.");
            $finish;
        end
        for (i = 0; i < 8; i = i + 1) begin
            $display("hidden[%0d] = %04h (FP16)", i, hidden_values[16*i +: 16]);
            $fdisplay(fd, "%04h", hidden_values[16*i +: 16]);
        end
        $fclose(fd);
        $display("Eight FP16 hidden activations written to hidden_out.mem");
        $display("Process cycle count written to cycles_out.txt");

        fd = $fopen("logits_out.mem", "w");
        if (fd == 0) begin
            $display("ERROR: Could not open logits_out.mem for writing.");
            $finish;
        end
        for (i = 0; i < 10; i = i + 1) begin
            $fdisplay(fd, "%04h", logits[16*i +: 16]);
        end
        $fclose(fd);

        $display("DONE: ten FP16 logits were written to logits_out.mem");
        for (i = 0; i < 10; i = i + 1) begin
            $display("logits[%0d] = %04h", i, logits[16*i +: 16]);
        end
        $finish;
    end

    /* Prevent an endless simulation if a control or memory problem stalls it. */
    initial begin
        repeat (20000) @(posedge clk);
        if (done !== 1'b1) begin
            $display("ERROR: TIMEOUT: done was not asserted within 20000 cycles.");
            $finish;
        end
    end
endmodule
