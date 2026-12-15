module regfile16 #(
    parameter N = 8,
    parameter IDX_W = 3
) (
    input                  clk,
    input                  rst,
    input                  we,
    input      [IDX_W-1:0] wr_idx,
    input      [15:0]      wr_data,
    input      [IDX_W-1:0] rd_idx,
    output     [15:0]      rd_data,
    output     [16*N-1:0]  all_q
);
    // [Step RF-01] Allocate N 16-bit register entries.
    reg [15:0] entry [0:N-1];
    integer i;
    genvar g;

    // [Step RF-02] Synchronously reset all entries or write an in-range entry using nonblocking assignment.
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < N; i = i + 1)
                entry[i] <= 16'h0000;
        end else if (we && (wr_idx < N)) begin
            entry[wr_idx] <= wr_data;
        end
    end

    // [Step RF-03] Combinational indexed read with zero for an invalid index.
    assign rd_data = (rd_idx < N) ? entry[rd_idx] : 16'h0000;

    // [Step RF-04] Pack entry i into all_q[16*i +: 16] using generated continuous assignments.
    generate
        for (g = 0; g < N; g = g + 1) begin : pack_words
            assign all_q[(16*g) +: 16] = entry[g];
        end
    endgenerate
endmodule
