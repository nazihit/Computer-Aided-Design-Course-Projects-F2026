module full_adder(input a, b, cin, output sum, cout);
    wire p;

    xor2 u_p(.a(a), .b(b), .y(p));
    xor2 u_sum(.a(p), .b(cin), .y(sum));

    mux2 u_carry(
        .sel(p), .d1(cin), .d0(a), .y(cout)
    );
endmodule


module full_subtractor(input a, b, cin, output sum, cout);
    wire p;

    xnor2 u_p(.a(a), .b(b), .y(p));
    xor2 u_sum(.a(p), .b(cin), .y(sum));

    mux2 u_carry(
        .sel(p), .d1(cin), .d0(a), .y(cout)
    );
endmodule