module pp_index_counter (
    input clk,
    input rst,
    input inc,
    output [2:0] q,
    output last
);
    wire [2:0] q_next;
    wire carry1;
    wire q2_and_q1;

    c1_not  u_inc0  (.a(q[0]), .y(q_next[0]));
    c1_xor2 u_inc1  (.a(q[0]), .b(q[1]), .y(q_next[1]));
    c1_and2 u_cy1   (.a(q[0]), .s(q[1]), .y(carry1));
    c1_xor2 u_inc2  (.a(carry1), .b(q[2]), .y(q_next[2]));
    c1_and2 u_hi    (.a(q[1]), .s(q[2]), .y(q2_and_q1));
    c1_and2 u_last  (.a(q_next[0]), .s(q2_and_q1), .y(last));

    s2_reg #(.W(3)) u_idx (
        .clk(clk), .rst(rst),
        .d00(q), .d01(q), .d10(q_next), .d11(3'b000),
        .a1(inc), .b1(1'b0), .a0(last), .b0(1'b1),
        .q(q)
    );
endmodule