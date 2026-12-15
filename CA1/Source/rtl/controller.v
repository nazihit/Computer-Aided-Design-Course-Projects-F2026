module controller (
    input          clk,
    input          rst,
    input          start,
    input          w_rd_valid,
    input          pp_full,
    input          pp_empty,
    output reg     w_rd_en,
    output reg [9:0] w_rd_addr,
    output reg     x_rd_en,
    output reg [6:0] x_rd_addr,
    output reg     bias_load,
    output reg [1:0] bias_load_row,
    output reg [4:0] bias_idx,
    output reg     sel_l2,
    output reg [2:0] mul_lane,
    output reg [2:0] hid_rd_idx,
    output reg     pp_wr_en,
    output reg     pp_wr_zero,
    output reg     pp_rd_en,
    output reg     acc_en,
    output reg     acc_first,
    output reg     hid_we,
    output reg [2:0] hid_wr_idx,
    output reg     out_we,
    output reg [3:0] out_wr_idx,
    output reg     done
);
    // [Step CTRL-01] Encode the seven FSM states; IDLE is encoded as zero.
    localparam S_IDLE     = 3'd0;
    localparam S_BIAS     = 3'd1;
    localparam S_L1_START = 3'd2;
    localparam S_L1_RUN   = 3'd3;
    localparam S_L2_START = 3'd4;
    localparam S_L2_RUN   = 3'd5;
    localparam S_DONE     = 3'd6;

    // [Step CTRL-02] Hold the current and next state.
    reg [2:0] state;
    reg [2:0] next_state;

    // [Step CTRL-03] Track bias requests/responses and producer row/lane progress.
    reg [1:0] bias_req_count;
    reg [1:0] bias_recv_count;
    reg [9:0] req_count;
    reg [6:0] x_next_addr;
    reg [9:0] recv_count;
    reg [9:0] mul_block_idx;
    reg       mul_busy;

    // [Step CTRL-04] Track consumer block/lane, registered-read metadata, and pending results.
    reg [9:0] consumer_block_idx;
    reg [2:0] rd_req_lane;
    reg       rd_pending;
    reg [2:0] rd_pending_lane;
    reg [9:0] rd_pending_block_idx;

    reg       result_pending;
    reg [3:0] result_idx;
    reg       final_out_written;
    reg       last_term_now;

    // [Step CTRL-05] Combinational FSM: use blocking assignments, complete defaults, and state decode.
    always @(*) begin
        /* Safe defaults: controls are pulses unless explicitly enabled. */
        w_rd_en = 1'b0;
        w_rd_addr = 10'd0;
        x_rd_en = 1'b0;
        x_rd_addr = 7'd0;
        bias_load = 1'b0;
        bias_load_row = 2'd0;
        bias_idx = 5'd0;
        sel_l2 = 1'b0;
        hid_rd_idx = 3'd0;
        pp_wr_en = 1'b0;
        pp_wr_zero = 1'b0;
        pp_rd_en = 1'b0;
        acc_en = 1'b0;
        acc_first = 1'b0;
        hid_we = 1'b0;
        hid_wr_idx = 3'd0;
        out_we = 1'b0;
        out_wr_idx = 4'd0;
        done = 1'b0;
        last_term_now = 1'b0;
        next_state = state;

        case (state)
            // [Step CTRL-06] IDLE waits for start and then enters bias loading.
            S_IDLE: begin
                if (start)
                    next_state = S_BIAS;
            end

            // [Step CTRL-07] Request SRAM rows 896–898 and capture each valid bias row.
            S_BIAS: begin
                if (bias_req_count < 2'd3) begin
                    w_rd_en = 1'b1;
                    w_rd_addr = 10'd896 + bias_req_count;
                end
                if (w_rd_valid) begin
                    bias_load = 1'b1;
                    bias_load_row = bias_recv_count;
                end
                if (w_rd_valid && (bias_recv_count == 2'd2))
                    next_state = S_L1_START;
            end

            // [Step CTRL-08] Issue the initial aligned weight/pixel requests and enter Layer 1 RUN.
            S_L1_START: begin
                w_rd_en = 1'b1;
                w_rd_addr = 10'd0;
                x_rd_en = 1'b1;
                x_rd_addr = 7'd0;
                next_state = S_L1_RUN;
            end

            // [Step CTRL-09] Layer 1 producer/consumer scheduling, accumulation, and hidden-result sequencing.
            S_L1_RUN: begin
                // [Step CTRL-09A] Maintain the producer cadence by requesting the next row on a returned row.
                /* Request the next row on the cycle its predecessor returns. */
                if (w_rd_valid && (req_count < 10'd896)) begin
                    w_rd_en = 1'b1;
                    w_rd_addr = req_count;
                    x_rd_en = 1'b1;
                    x_rd_addr = x_next_addr;
                end

                // [Step CTRL-09B] Write one product per lane while the selected write bank is not full.
                /* Producer: seven multiplier results per SRAM row. */
                if (mul_busy && !pp_full)
                    pp_wr_en = 1'b1;

                // [Step CTRL-09C] Request all seven valid words from each Layer 1 block.
                /* Consumer: all seven entries of every Layer-1 block are valid. */
                if (!pp_empty && (rd_req_lane <= 3'd6))
                    pp_rd_en = 1'b1;

                // [Step CTRL-09D] Use delayed read metadata to choose bias, first-term and last-term controls.
                if (rd_pending) begin
                    acc_en = 1'b1;
                    acc_first = ((rd_pending_block_idx % 10'd112) == 10'd0) &&
                                (rd_pending_lane == 3'd0);
                    bias_idx = rd_pending_block_idx / 10'd112;
                    if (((rd_pending_block_idx % 10'd112) == 10'd111) &&
                        (rd_pending_lane == 3'd6))
                        last_term_now = 1'b1;
                end

                // [Step CTRL-09E] Write the completed hidden result in the cycle after its final addition.
                if (result_pending) begin
                    hid_we = 1'b1;
                    hid_wr_idx = result_idx[2:0];
                end

                if (result_pending && (result_idx == 4'd7))
                    next_state = S_L2_START;
            end

            // [Step CTRL-10] Select Layer 2 and request the first weight row at address 899.
            S_L2_START: begin
                sel_l2 = 1'b1;
                w_rd_en = 1'b1;
                w_rd_addr = 10'd899;
                next_state = S_L2_RUN;
            end

            // [Step CTRL-11] Stream 20 Layer 2 rows, mask padding terms, and commit logits.
            S_L2_RUN: begin
                sel_l2 = 1'b1;
                if (w_rd_valid && (req_count < 10'd20)) begin
                    w_rd_en = 1'b1;
                    w_rd_addr = 10'd899 + req_count;
                end

                // [Step CTRL-11A] Select H[0..6] for an even row and H[7] for its odd partner.
                if (mul_block_idx[0])
                    hid_rd_idx = 3'd7;
                else
                    hid_rd_idx = mul_lane;

                // [Step CTRL-11B] Write products or explicit +0 padding for odd-row lanes 1–6.
                if (mul_busy && !pp_full) begin
                    pp_wr_en = 1'b1;
                    if (mul_block_idx[0] && (mul_lane != 3'd0))
                        pp_wr_zero = 1'b1;
                end

                if (!pp_empty && (rd_req_lane <= 3'd6))
                    pp_rd_en = 1'b1;

                // [Step CTRL-11C] Accumulate all even-block lanes but only lane 0 of odd padded blocks.
                if (rd_pending) begin
                    bias_idx = 5'd8 + (rd_pending_block_idx >> 1);
                    if (!rd_pending_block_idx[0]) begin
                        acc_en = 1'b1;
                        acc_first = (rd_pending_lane == 3'd0);
                    end else if (rd_pending_lane == 3'd0) begin
                        acc_en = 1'b1;
                    end

                    if (rd_pending_block_idx[0] && (rd_pending_lane == 3'd0))
                        last_term_now = 1'b1;
                end

                // [Step CTRL-11D] Write a completed output neuron to the final output bank.
                if (result_pending) begin
                    out_we = 1'b1;
                    out_wr_idx = result_idx;
                end

                if (final_out_written && (consumer_block_idx == 10'd20) &&
                    !rd_pending && !result_pending)
                    next_state = S_DONE;
            end

            // [Step CTRL-12] Hold done high in DONE; accept a new start to begin another run.
            S_DONE: begin
                done = 1'b1;
                if (start)
                    next_state = S_BIAS;
            end

            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    // [Step CTRL-13] Sequential FSM/counters/metadata use nonblocking assignments.
    always @(posedge clk) begin
        // [Step CTRL-14] Synchronously reset state, counters, read metadata, and pending flags.
        if (rst) begin
            state <= S_IDLE;
            bias_req_count <= 2'd0;
            bias_recv_count <= 2'd0;
            req_count <= 10'd0;
            x_next_addr <= 7'd0;
            recv_count <= 10'd0;
            mul_block_idx <= 10'd0;
            mul_busy <= 1'b0;
            mul_lane <= 3'd0;
            consumer_block_idx <= 10'd0;
            rd_req_lane <= 3'd0;
            rd_pending <= 1'b0;
            rd_pending_lane <= 3'd0;
            rd_pending_block_idx <= 10'd0;
            result_pending <= 1'b0;
            result_idx <= 4'd0;
            final_out_written <= 1'b0;
        end else begin
            state <= next_state;

            // [Step CTRL-15] Clear all per-run progress after start is accepted in IDLE or DONE.
            if (((state == S_IDLE) || (state == S_DONE)) && start) begin
                bias_req_count <= 2'd0;
                bias_recv_count <= 2'd0;
                req_count <= 10'd0;
                x_next_addr <= 7'd0;
                recv_count <= 10'd0;
                mul_block_idx <= 10'd0;
                mul_busy <= 1'b0;
                mul_lane <= 3'd0;
                consumer_block_idx <= 10'd0;
                rd_req_lane <= 3'd0;
                rd_pending <= 1'b0;
                rd_pending_lane <= 3'd0;
                rd_pending_block_idx <= 10'd0;
                result_pending <= 1'b0;
                result_idx <= 4'd0;
                final_out_written <= 1'b0;
            end else begin
                case (state)
                    // [Step CTRL-16] Update bias request and response counters.
                    S_BIAS: begin
                        if (w_rd_en)
                            bias_req_count <= bias_req_count + 2'd1;
                        if (w_rd_valid)
                            bias_recv_count <= bias_recv_count + 2'd1;
                    end

                    // [Step CTRL-17] Initialize Layer 1 producer/consumer counters and pipeline metadata.
                    S_L1_START: begin
                        req_count <= 10'd1;
                        x_next_addr <= 7'd1;
                        recv_count <= 10'd0;
                        mul_block_idx <= 10'd0;
                        mul_busy <= 1'b0;
                        mul_lane <= 3'd0;
                        consumer_block_idx <= 10'd0;
                        rd_req_lane <= 3'd0;
                        rd_pending <= 1'b0;
                        rd_pending_lane <= 3'd0;
                        rd_pending_block_idx <= 10'd0;
                        result_pending <= 1'b0;
                        result_idx <= 4'd0;
                        final_out_written <= 1'b0;
                    end

                    // [Step CTRL-18] Advance Layer 1 request, row/lane, consumer metadata, and result tracking.
                    S_L1_RUN: begin
                        if (w_rd_en) begin
                            req_count <= req_count + 10'd1;
                            if (x_next_addr == 7'd111)
                                x_next_addr <= 7'd0;
                            else
                                x_next_addr <= x_next_addr + 7'd1;
                        end

                        // [Step CTRL-18A] Give new-row setup priority while the current lane-6 write can still be accepted.
                        if (w_rd_valid) begin
                            mul_block_idx <= recv_count;
                            recv_count <= recv_count + 10'd1;
                            mul_busy <= 1'b1;
                            mul_lane <= 3'd0;
                        end else if (mul_busy && pp_wr_en) begin
                            if (mul_lane == 3'd6)
                                mul_busy <= 1'b0;
                            else
                                mul_lane <= mul_lane + 3'd1;
                        end

                        // [Step CTRL-18B] Delay the accepted buffer-read flag and pair it with lane/block metadata.
                        rd_pending <= pp_rd_en && !pp_empty;
                        if (pp_rd_en && !pp_empty) begin
                            rd_pending_lane <= rd_req_lane;
                            rd_pending_block_idx <= consumer_block_idx;
                            if (rd_req_lane == 3'd6) begin
                                rd_req_lane <= 3'd0;
                                consumer_block_idx <= consumer_block_idx + 10'd1;
                            end else begin
                                rd_req_lane <= rd_req_lane + 3'd1;
                            end
                        end

                        if (result_pending)
                            result_pending <= 1'b0;
                        // [Step CTRL-18C] Mark the finished hidden result for its next-cycle register write.
                        if (rd_pending && acc_en && last_term_now) begin
                            result_pending <= 1'b1;
                            result_idx <= rd_pending_block_idx / 10'd112;
                        end
                    end

                    // [Step CTRL-19] Initialize the Layer 2 request/receive, producer and consumer trackers.
                    S_L2_START: begin
                        req_count <= 10'd1;
                        recv_count <= 10'd0;
                        mul_block_idx <= 10'd0;
                        mul_busy <= 1'b0;
                        mul_lane <= 3'd0;
                        consumer_block_idx <= 10'd0;
                        rd_req_lane <= 3'd0;
                        rd_pending <= 1'b0;
                        rd_pending_lane <= 3'd0;
                        rd_pending_block_idx <= 10'd0;
                        result_pending <= 1'b0;
                        result_idx <= 4'd0;
                        final_out_written <= 1'b0;
                    end

                    // [Step CTRL-20] Advance Layer 2 progress and detect completed output/drain.
                    S_L2_RUN: begin
                        if (w_rd_en)
                            req_count <= req_count + 10'd1;

                        if (w_rd_valid) begin
                            mul_block_idx <= recv_count;
                            recv_count <= recv_count + 10'd1;
                            mul_busy <= 1'b1;
                            mul_lane <= 3'd0;
                        end else if (mul_busy && pp_wr_en) begin
                            if (mul_lane == 3'd6)
                                mul_busy <= 1'b0;
                            else
                                mul_lane <= mul_lane + 3'd1;
                        end

                        rd_pending <= pp_rd_en && !pp_empty;
                        if (pp_rd_en && !pp_empty) begin
                            rd_pending_lane <= rd_req_lane;
                            rd_pending_block_idx <= consumer_block_idx;
                            if (rd_req_lane == 3'd6) begin
                                rd_req_lane <= 3'd0;
                                consumer_block_idx <= consumer_block_idx + 10'd1;
                            end else begin
                                rd_req_lane <= rd_req_lane + 3'd1;
                            end
                        end

                        // [Step CTRL-20C] Retire the pending output write and remember that output index 9 was written.
                        if (result_pending) begin
                            result_pending <= 1'b0;
                            if (result_idx == 4'd9)
                                final_out_written <= 1'b1;
                        end
                        if (rd_pending && acc_en && last_term_now) begin
                            result_pending <= 1'b1;
                            result_idx <= rd_pending_block_idx >> 1;
                        end
                    end

                    default: begin
                        /* State-specific counters hold their values. */
                    end
                endcase
            end
        end
    end
endmodule
