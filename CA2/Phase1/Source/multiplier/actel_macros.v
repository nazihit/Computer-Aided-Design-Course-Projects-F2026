module not1(input a, output y);
    c1 u0(.A0(1'b1), .A1(1'b0), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y));
endmodule

module and2(input a, b, output y);
    c1 u0(.A0(1'b0), .A1(b), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y));
endmodule

module and3(input a, b, c, output y);
    c1 u0(.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(1'b0), .B1(c), .SB(b), .S0(a), .S1(1'b0), .f(y));
endmodule

module or2(input a, b, output y);
    c1 u0(.A0(b), .A1(1'b1), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y));
endmodule

module nor2(input a, b, output y);
    c1 u0(.A0(1'b1), .A1(1'b0), .SA(b), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(a), .S1(1'b0), .f(y));
endmodule

module andn2(input a, b, output y);
    c1 u0(.A0(1'b0), .A1(1'b1), .SA(a), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(b), .S1(1'b0), .f(y));
endmodule

module orn2(input a, b, output y);
    c1 u0(.A0(1'b1), .A1(1'b1), .SA(1'b0), .B0(1'b0), .B1(1'b1), .SB(a), .S0(b), .S1(1'b0), .f(y));
endmodule

module xor2(input a, b, output y);
    c1 u0(.A0(1'b0), .A1(1'b1), .SA(a), .B0(1'b1), .B1(1'b0), .SB(a), .S0(b), .S1(1'b0), .f(y));
endmodule

module xnor2(input a, b, output y);
    c1 u0(.A0(1'b1), .A1(1'b0), .SA(a), .B0(1'b0), .B1(1'b1), .SB(a), .S0(b), .S1(1'b0), .f(y));
endmodule

module or4(input a, b, c, d, output y);
    c1 u0(.A0(d), .A1(1'b1), .SA(c), .B0(1'b1), .B1(1'b1), .SB(1'b0), .S0(a), .S1(b), .f(y));
endmodule

module mux2(input sel, d1, d0, output y);
    c1 u0(.A0(d0), .A1(d1), .SA(sel), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(1'b0), .S1(1'b0), .f(y));
endmodule

module mux4(input s1, s0, d3, d2, d1, d0, output y);
    c1 u0(.A0(d0), .A1(d1), .SA(s0), .B0(d2), .B1(d3), .SB(s0), .S0(s1), .S1(1'b0), .f(y));
endmodule

module mux2_clr(input clr, sel, d1, d0, output y);
    c1 u0(.A0(d0), .A1(d1), .SA(sel), .B0(1'b0), .B1(1'b0), .SB(1'b0), .S0(clr), .S1(1'b0), .f(y));
endmodule

// y = (x1 | x2) & b
module and_or2(input x1, x2, b, output y);
    c1 u0(.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(1'b0), .B1(1'b1), .SB(b), .S0(x1), .S1(x2), .f(y));
endmodule

// y = (x1 | x2) & b & c
module and3_or(input x1, x2, b, c, output y);
    c1 u0(.A0(1'b0), .A1(1'b0), .SA(1'b0), .B0(1'b0), .B1(c), .SB(b), .S0(x1), .S1(x2), .f(y));
endmodule

// y = (x1 | x2) ? d1 : d0
module mux2_or(input x1, x2, d1, d0, output y);
    c1 u0(.A0(d0), .A1(d0), .SA(1'b0), .B0(d1), .B1(d1), .SB(1'b0), .S0(x1), .S1(x2), .f(y));
endmodule

// 4:1 mux whose high select is (s1a | s1b)
module mux4_or(input s1a, s1b, s0, d3, d2, d1, d0, output y);
    c1 u0(.A0(d0), .A1(d1), .SA(s0), .B0(d2), .B1(d3), .SB(s0), .S0(s1a), .S1(s1b), .f(y));
endmodule

// y = a ^ b ^ s; ns must be the complement of s.
module xor3_sel(input a, b, s, ns, output y);
    c1 u0(.A0(s), .A1(ns), .SA(b), .B0(ns), .B1(s), .SB(b), .S0(a), .S1(1'b0), .f(y));
endmodule

// y = own_valid & (~other_valid | ~bad_result)
module bypass_sel(input self_valid, other_valid, bad_result, output sel);
    c1 u0(.A0(1'b0), .A1(1'b1), .SA(self_valid), .B0(self_valid), .B1(1'b0), .SB(bad_result), .S0(other_valid), .S1(1'b0), .f(sel));
endmodule



module maj3(input a, b, c, output y);

    c1 u0 (
        .A0(1'b0),
        .A1(c),
        .SA(b),
        .B0(c),
        .B1(1'b1),
        .SB(b),
        .S0(a),
        .S1(1'b0),
        .f(y)
    );

endmodule


module or_and2(input x, a, b, output y);

    c1 u0 (
        .A0(1'b0),
        .A1(b),
        .SA(a),
        .B0(1'b1),
        .B1(1'b1),
        .SB(1'b0),
        .S0(x),
        .S1(1'b0),
        .f(y)
    );

endmodule


module mul_frac_bit
(
    input norm,
    input hi,
    input p1,
    input p0,
    input other,
    output y
);

    c1 u0 (
        .A0(other),
        .A1(other),
        .SA(1'b0),
        .B0(p0),
        .B1(p1),
        .SB(hi),
        .S0(norm),
        .S1(1'b0),
        .f(y)
    );

endmodule