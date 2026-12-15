`timescale 1ns/1ps
module tb_ping_pong_buffer;
    reg clk, rst, wr_en, rd_en;
    reg [15:0] din;
    wire [15:0] dout;
    wire full, empty, sel;
    integer i;
    reg [15:0] expected;

    ping_pong_buffer dut(.clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
                         .din(din), .dout(dout), .full(full), .empty(empty), .sel(sel));

    always #5 clk = ~clk;

    task write_word(input [15:0] value);
        begin
            @(negedge clk); wr_en = 1; din = value; rd_en = 1;
            @(posedge clk); #1;
        end
    endtask

    task read_word(input [15:0] value);
        begin
            @(negedge clk); wr_en = 0; rd_en = 1;
            @(posedge clk); #1;
        end
    endtask

    initial begin
        clk = 0; rst = 1; wr_en = 0; rd_en = 0; din = 0;
        repeat (2) @(negedge clk);
        rst = 0;

        for (i = 1; i <= 7; i = i + 1) write_word(16'h0100 + i);
        wr_en = 0;

        for (i = 1; i <= 7; i = i + 1) write_word(16'h0200 + i);
        wr_en = 0;
        
        for (i = 1; i <= 7; i = i + 1) read_word(16'h0200 + i);
        rd_en = 1;

        $finish;
    end
endmodule
