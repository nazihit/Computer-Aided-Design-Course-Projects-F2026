`timescale 1ns/1ps
module TopPipeline_tb;
  reg clk = 0;
  reg rst = 1;

  // Shadow memories are updated by the RTL modules and exported after the run.
  reg [31:0] shadow_imem [0:1023];
  reg [31:0] shadow_dmem [0:1023];
  reg [31:0] shadow_registerFile [0:31];

  TopPipeline dut (
    .clk(clk),
    .rst(rst)
  );

  always #5 clk = ~clk;

  initial begin
    #12 rst = 0;
    // Run 10,000 clock cycles: enough for all supplied programs to reach halt.
    #99988;
    $writememh("actual_regfile.txt", shadow_registerFile);
    $writememh("actual_dmem.txt", shadow_dmem);
    $writememh("actual_imem.txt", shadow_imem);
    $display("Phase 2 snapshots written: actual_regfile.txt, actual_dmem.txt, actual_imem.txt");
    $finish;
  end
endmodule
