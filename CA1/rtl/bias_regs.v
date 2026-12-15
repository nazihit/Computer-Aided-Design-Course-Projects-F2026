module bias_regs (
    input          clk,
    input          rst,
    input          load,
    input  [1:0]   load_row,
    input  [111:0] d,
    input  [4:0]   sel,
    output [15:0]  q
);
    // [Step BIAS-01] Allocate the 21 bias/padding entries.
    reg [15:0] e [0:20];
    integer i;

    // [Step BIAS-02] Synchronous reset or capture a selected seven-word row; use nonblocking assignments.
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 21; i = i + 1)
                e[i] <= 16'h0000;
        end else if (load && (load_row != 2'd3)) begin
            for (i = 0; i < 7; i = i + 1)
                e[(7 * load_row) + i] <= d[(16*i) +: 16];
        end
    end

    // [Step BIAS-03] Combinational, range-checked read of the selected bias.
    assign q = (sel < 5'd21) ? e[sel] : 16'h0000;
endmodule
