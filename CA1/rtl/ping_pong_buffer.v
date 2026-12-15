module ping_pong_buffer (
    input          clk,
    input          rst,
    input          wr_en,
    input          rd_en,
    input  [15:0]  din,
    output reg [15:0] dout,
    output wire    full,
    output wire    empty,
    output reg     sel
);
    // [Step PP-01] Allocate two seven-word banks and internal read/write pointers.
    reg [15:0] bank0 [0:6];
    reg [15:0] bank1 [0:6];
    reg [2:0] wr_idx;
    reg [2:0] rd_idx;
    reg [1:0] block_full;
    integer i;

    wire wr_accept;
    wire rd_accept;
    wire wr_last;
    wire rd_last;

    // [Step PP-02] Derive full/empty and accepted transfers from the selected/opposite banks.
    assign full      = block_full[sel];
    assign empty     = ~block_full[~sel];
    assign wr_accept = wr_en && !full;
    assign rd_accept = rd_en && !empty;
    assign wr_last   = (wr_idx == 3'd6);
    assign rd_last   = (rd_idx == 3'd6);

    // [Step PP-03] Synchronous reset, word transfers, flags and bank hand-off.
    always @(posedge clk) begin
        if (rst) begin
            wr_idx <= 3'd0;
            rd_idx <= 3'd0;
            sel <= 1'b0;
            block_full <= 2'b00;
            dout <= 16'h0000;
            for (i = 0; i < 7; i = i + 1) begin
                bank0[i] <= 16'h0000;
                bank1[i] <= 16'h0000;
            end
        end else begin
            // [Step PP-04] Accept a legal write, store one word, then advance or reset the write pointer.
            if (wr_accept) begin
                if (sel == 1'b0)
                    bank0[wr_idx] <= din;
                else
                    bank1[wr_idx] <= din;

                if (wr_last)
                    wr_idx <= 3'd0;
                else
                    wr_idx <= wr_idx + 3'd1;
            end

            // [Step PP-05] Accept a legal read, register dout, then advance or reset the read pointer.
            if (rd_accept) begin
                if (sel == 1'b0)
                    dout <= bank1[rd_idx];
                else
                    dout <= bank0[rd_idx];

                if (rd_last)
                    rd_idx <= 3'd0;
                else
                    rd_idx <= rd_idx + 3'd1;
            end

            // [Step PP-06] Set/clear the full flag when a seven-word block is completed/read out.
            /* The accepted writer and reader always target opposite banks. */
            if (wr_accept && wr_last)
                block_full[sel] <= 1'b1;
            if (rd_accept && rd_last)
                block_full[~sel] <= 1'b0;

            // [Step PP-07] Switch banks at safe block boundaries, including simultaneous final read/write.
            /* Switch after a completed write if the other bank is empty,
               or when a full write bank is released by the final read. The
               explicit simultaneous case prevents a lost hand-off. */
            if ((wr_accept && wr_last &&
                 (!block_full[~sel] || (rd_accept && rd_last))) ||
                (rd_accept && rd_last && block_full[sel])) begin
                sel <= ~sel;
            end
        end
    end
endmodule
