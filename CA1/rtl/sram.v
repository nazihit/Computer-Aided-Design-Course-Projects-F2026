module sram #(
    parameter DEPTH = 919,
    parameter ADDR_W = 10,
    parameter INIT_FILE = "sram_w.mem"
) (
    input                   clk,
    input                   rst,
    input                   rd_en,
    input      [ADDR_W-1:0] rd_addr,
    output reg              rd_valid,
    output reg [111:0]      rd_data
);
    // [Step SRAM-01] Declare parameterized row memory plus valid/data pipeline registers.
    reg [111:0] mem [0:DEPTH-1];
    reg [5:0] valid_pipe;
    reg [111:0] data_pipe [0:5];
    integer i;

    /* Memory initialization is intentionally confined to this SRAM module. */
    // [Step SRAM-02] Initialize the SRAM image with readmemh; this is the sole RTL initial block.
    initial begin
        $readmemh(INIT_FILE, mem);
    end

    /* Six internal stages plus the registered output form a seven-cycle
       synchronous response path. A new request may be accepted each cycle. */
    // [Step SRAM-03] Synchronously reset and advance the request/data response pipeline.
    always @(posedge clk) begin
        if (rst) begin
            valid_pipe <= 6'b000000;
            rd_valid <= 1'b0;
            rd_data <= 112'h0;
            for (i = 0; i < 6; i = i + 1)
                data_pipe[i] <= 112'h0;
        end else begin
            valid_pipe[0] <= rd_en;
            if (rd_en)
                data_pipe[0] <= mem[rd_addr];
            else
                data_pipe[0] <= 112'h0;

            for (i = 1; i < 6; i = i + 1) begin
                valid_pipe[i] <= valid_pipe[i-1];
                data_pipe[i] <= data_pipe[i-1];
            end

            rd_valid <= valid_pipe[5];
            rd_data <= data_pipe[5];
        end
    end
endmodule
