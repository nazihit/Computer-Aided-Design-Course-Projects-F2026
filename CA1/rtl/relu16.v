module relu16 (
    input  [15:0] x,
    output [15:0] y
);
    // [Step RELU-01] Detect NaN; map NaN and every negative-sign input to positive zero.
    wire is_nan;
    assign is_nan = (x[14:10] == 5'h1f) && (x[9:0] != 10'h000);
    assign y = (is_nan || x[15]) ? 16'h0000 : x;
endmodule
