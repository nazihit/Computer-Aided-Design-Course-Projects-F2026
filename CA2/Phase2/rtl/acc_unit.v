module acc_unit (
    input clk,
    input rst,
    input en,
    input first,
    input [15:0] bias,
    input [15:0] addend,
    output [15:0] acc
);

    wire [15:0] add_a;
    wire [15:0] add_y;


    actel_mux_bus #(.W(16)) u_add_input (
        .sel(first),
        .d1(bias),
        .d0(acc),
        .y(add_a)
    );


    fp16_add u_add (
        .a(add_a),
        .b(addend),
        .y(add_y)
    );


    actel_s2_sync_en #(.W(16)) u_acc_register (
        .clk(clk),
        .rst(rst),
        .en_a(en),
        .en_b(1'b1),
        .d(add_y),
        .q(acc)
    );

endmodule