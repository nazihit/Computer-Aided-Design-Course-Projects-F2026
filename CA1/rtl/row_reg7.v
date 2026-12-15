module row_reg7 (
    input          clk,
    input          rst,
    input          load,
    input  [111:0] d,
    input  [2:0]   lane,
    output [15:0]  q
);
    // [Step ROW-01] Allocate seven 16-bit row-lane registers.
    reg [15:0] word [0:6];
    integer i;

    // [Step ROW-02] Synchronously reset or capture all seven lanes in parallel.
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 7; i = i + 1)
                word[i] <= 16'h0000;
        end else if (load) begin
            for (i = 0; i < 7; i = i + 1)
                word[i] <= d[(16*i) +: 16];
        end
    end

    // [Step ROW-03] Select the requested lane combinationally; lane 7 produces +0.
    assign q = (lane <= 3'd6) ? word[lane] : 16'h0000;
endmodule
