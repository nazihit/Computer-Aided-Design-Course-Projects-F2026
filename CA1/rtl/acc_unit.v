module acc_unit (
    input          clk,
    input          rst,
    input          en,
    input          first,
    input  [15:0]  bias,
    input  [15:0]  addend,
    output reg [15:0] acc
);
    // [Step ACC-01] Declare the adder-input selector and adder-result wires.
    wire [15:0] add_a;
    wire [15:0] add_y;

    // [Step ACC-02] Select bias for the first product, otherwise the current accumulator.
    assign add_a = first ? bias : acc;

    // [Step ACC-03] Instantiate the design’s single shared FP16 adder.
    fp16_add u_add (
        .a(add_a),
        .b(addend),
        .y(add_y)
    );

    // [Step ACC-04] Synchronous reset/enable register; nonblocking assignment retains the rounded sum.
    always @(posedge clk) begin
        if (rst)
            acc <= 16'h0000;
        else if (en)
            acc <= add_y;
    end
endmodule
