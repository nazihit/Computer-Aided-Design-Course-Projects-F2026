# 04_prompt_before_after

In this task we compare the Verilog implementation code for the Ping-Pong Buffer with two different prompts. One simple prompt and one structred and detailed prompt. 

We generate the exact code we want with a more powerful model and detailed prompt to use it as target code.
The we generate two codes with a less powerful model with two different prompts.

## Simple Prompt

#### Prompt:
Write synthesizable Verilog code for a synchronous ping-pong buffer with two banks, each containing seven 16-bit registers. The module should have a 16-bit input and registered 16-bit output, along with clock, reset, read enable, write enable, full, empty, and bank-selection signals.

#### code:
```verilog
module ping_pong_buffer (
    input  wire        clk,
    input  wire        rst_n,          // Active-low synchronous reset
    input  wire        wr_en,          // Write enable
    input  wire        rd_en,          // Read enable
    input  wire        bank_sel,       // Bank selection: 0 = bank A, 1 = bank B
    input  wire [15:0] data_in,        // 16-bit data input
    output reg  [15:0] data_out,       // Registered 16-bit output
    output reg         full,           // Selected bank full
    output reg         empty           // Selected bank empty
);

    // ------------------------------------------------------------------
    // Parameters
    // ------------------------------------------------------------------
    localparam DEPTH      = 7;
    localparam ADDR_WIDTH = 3;  // 2^3 = 8 >= 7

    // ------------------------------------------------------------------
    // Storage: two banks of DEPTH x 16-bit
    // ------------------------------------------------------------------
    reg [15:0] bank_a [0:DEPTH-1];
    reg [15:0] bank_b [0:DEPTH-1];

    // ------------------------------------------------------------------
    // Write / read pointers for each bank
    // ------------------------------------------------------------------
    reg [ADDR_WIDTH-1:0] wr_ptr_a, wr_ptr_b;
    reg [ADDR_WIDTH-1:0] rd_ptr_a, rd_ptr_b;
    reg [3:0]            count_a, count_b;   // 0..7

    // ------------------------------------------------------------------
    // Selected bank signals (combinational multiplex)
    // ------------------------------------------------------------------
    wire [ADDR_WIDTH-1:0] sel_wr_ptr = bank_sel ? wr_ptr_b : wr_ptr_a;
    wire [ADDR_WIDTH-1:0] sel_rd_ptr = bank_sel ? rd_ptr_b : rd_ptr_a;
    wire [3:0]            sel_count  = bank_sel ? count_b  : count_a;

    wire sel_full  = (sel_count == DEPTH);
    wire sel_empty = (sel_count == 4'd0);

    // ------------------------------------------------------------------
    // Write logic (synchronous)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            wr_ptr_a <= {ADDR_WIDTH{1'b0}};
            wr_ptr_b <= {ADDR_WIDTH{1'b0}};
            count_a  <= 4'd0;
            count_b  <= 4'd0;
        end else if (wr_en) begin
            if (bank_sel == 1'b0) begin
                if (count_a < DEPTH) begin
                    bank_a[wr_ptr_a] <= data_in;
                    wr_ptr_a         <= (wr_ptr_a == DEPTH-1) ? {ADDR_WIDTH{1'b0}} : wr_ptr_a + 1'b1;
                    count_a          <= count_a + 1'b1;
                end
            end else begin
                if (count_b < DEPTH) begin
                    bank_b[wr_ptr_b] <= data_in;
                    wr_ptr_b         <= (wr_ptr_b == DEPTH-1) ? {ADDR_WIDTH{1'b0}} : wr_ptr_b + 1'b1;
                    count_b          <= count_b + 1'b1;
                end
            end
        end
    end

    // ------------------------------------------------------------------
    // Read logic (synchronous, registered output)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            rd_ptr_a <= {ADDR_WIDTH{1'b0}};
            rd_ptr_b <= {ADDR_WIDTH{1'b0}};
            data_out <= 16'h0000;
        end else if (rd_en) begin
            if (bank_sel == 1'b0) begin
                if (count_a > 0) begin
                    data_out <= bank_a[rd_ptr_a];
                    rd_ptr_a <= (rd_ptr_a == DEPTH-1) ? {ADDR_WIDTH{1'b0}} : rd_ptr_a + 1'b1;
                    count_a  <= count_a - 1'b1;
                end
            end else begin
                if (count_b > 0) begin
                    data_out <= bank_b[rd_ptr_b];
                    rd_ptr_b <= (rd_ptr_b == DEPTH-1) ? {ADDR_WIDTH{1'b0}} : rd_ptr_b + 1'b1;
                    count_b  <= count_b - 1'b1;
                end
            end
        end
    end

    // ------------------------------------------------------------------
    // Status flags (registered, reflecting selected bank after update)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n) begin
            full  <= 1'b0;
            empty <= 1'b1;
        end else begin
            full  <= sel_full;
            empty <= sel_empty;
        end
    end

endmodule
```


## Structured Prompt

#### Prompt:
You are an expert digital hardware designer specializing in RTL design and Verilog HDL. You write synthesizable, reliable, and well-structured Verilog code.

Design a synchronous ping-pong buffer consisting of two independent banks, each containing seven 16-bit registers. One bank accepts write operations while the other provides read operations. A selection signal controls the active write and read banks, and the banks switch roles when the appropriate transfer conditions are met.

Constraints:
- Use Verilog HDL and ensure the code is synthesizable.
- Use positive-edge-triggered sequential logic.
- Implement a synchronous, active-high reset.
- Each bank must contain exactly seven 16-bit registers.
- Use separate read and write pointers, each capable of addressing all seven registers.
- Prevent writes to a full bank and reads from an empty bank.
- Update pointers only when the corresponding operation is accepted.
- Assert the full status of the current write bank and the empty status of the current read bank.
- Switch bank roles only under valid completion and availability conditions.
- Handle simultaneous final-write and final-read operations correctly, avoiding lost or duplicated bank handoffs.
- Reset the pointers, bank status flags, selection signal, output register, and stored data.
- Do not introduce unnecessary modules, interfaces, or additional functionality.

# Input Specification
Implement the module with the following interface:

| Signal | Direction | Width | Description |
|--------|-----------|-------|-------------|
| `clk` | Input | 1 bit | Clock signal |
| `rst` | Input | 1 bit | Synchronous, active-high reset |
| `wr_en` | Input | 1 bit | Write request |
| `rd_en` | Input | 1 bit | Read request |
| `din` | Input | 16 bits | Input data |
| `dout` | Output | 16 bits | Registered read data |
| `full` | Output | 1 bit | Indicates that the current write bank is full |
| `empty` | Output | 1 bit | Indicates that the current read bank is empty |
| `sel` | Output | 1 bit | Selects the current write bank; the opposite bank is used for reading |

Each bank stores seven words, indexed from 0 through 6. A completed write fills the selected write bank, while a completed read releases the opposite bank for reuse.

Output Format:
1. Provide the complete Verilog module, including the module declaration and all signal declarations.
2. Use the module name `ping_pong_buffer` and preserve the specified port names and widths.
3. Return code in a single Verilog code block.
4. Do not include explanations, comments outside the code, testbenches, or additional modules.
5. Before finalizing, verify that the implementation handles reset, pointer wrapping, full/empty protection, bank switching, and simultaneous completion events.

#### code:
```verilog
module ping_pong_buffer (
    input  wire        clk,
    input  wire        rst,
    input  wire        wr_en,
    input  wire        rd_en,
    input  wire [15:0] din,
    output reg  [15:0] dout,
    output reg         full,
    output reg         empty,
    output reg         sel
);

    reg [15:0] bank0 [0:6];
    reg [15:0] bank1 [0:6];

    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    reg wr_bank_full;
    reg rd_bank_empty;

    wire wr_accepted;
    wire rd_accepted;

    assign wr_accepted = wr_en && !wr_bank_full;
    assign rd_accepted = rd_en && !rd_bank_empty;

    wire final_write;
    wire final_read;

    assign final_write = wr_accepted && (wr_ptr == 3'd6);
    assign final_read  = rd_accepted && (rd_ptr == 3'd6);

    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 7; i = i + 1) begin
                bank0[i] <= 16'd0;
                bank1[i] <= 16'd0;
            end
            wr_ptr       <= 3'd0;
            rd_ptr       <= 3'd0;
            wr_bank_full <= 1'b0;
            rd_bank_empty<= 1'b1;
            sel          <= 1'b0;
            dout         <= 16'd0;
            full         <= 1'b0;
            empty        <= 1'b1;
        end else begin
            if (wr_accepted) begin
                if (!sel)
                    bank0[wr_ptr] <= din;
                else
                    bank1[wr_ptr] <= din;

                if (wr_ptr == 3'd6)
                    wr_ptr <= 3'd0;
                else
                    wr_ptr <= wr_ptr + 3'd1;
            end

            if (rd_accepted) begin
                if (!sel)
                    dout <= bank1[rd_ptr];
                else
                    dout <= bank0[rd_ptr];

                if (rd_ptr == 3'd6)
                    rd_ptr <= 3'd0;
                else
                    rd_ptr <= rd_ptr + 3'd1;
            end

            if (final_write)
                wr_bank_full <= 1'b1;

            if (final_read)
                rd_bank_empty <= 1'b1;

            if (final_write && rd_bank_empty) begin
                sel           <= ~sel;
                wr_ptr        <= 3'd0;
                rd_ptr        <= 3'd0;
                wr_bank_full  <= 1'b0;
                rd_bank_empty <= 1'b0;
            end else if (final_write && final_read) begin
                sel           <= ~sel;
                wr_ptr        <= 3'd0;
                rd_ptr        <= 3'd0;
                wr_bank_full  <= 1'b0;
                rd_bank_empty <= 1'b0;
            end

            full  <= (final_write) ? 1'b1 : wr_bank_full;
            empty <= (final_read)  ? 1'b1 : rd_bank_empty;
        end
    end

endmodule
```


## Target code:

```verilog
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

    assign full      = block_full[sel];
    assign empty     = ~block_full[~sel];
    assign wr_accept = wr_en && !full;
    assign rd_accept = rd_en && !empty;
    assign wr_last   = (wr_idx == 3'd6);
    assign rd_last   = (rd_idx == 3'd6);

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

            /* The accepted writer and reader always target opposite banks. */
            if (wr_accept && wr_last)
                block_full[sel] <= 1'b1;
            if (rd_accept && rd_last)
                block_full[~sel] <= 1'b0;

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
```

## Comparison


| Criterion                          | First code: simple prompt                | Second code: detailed prompt                      | Target                    |
| ---------------------------------- | ---------------------------------------- | ------------------------------------------------- | ------------------------- |
| Interface compatibility            | Poor                                     | Exact                                             | Reference                 |
| Two banks of seven 16-bit words    | Yes                                      | Yes                                               | Yes                       |
| Separate read/write pointers       | Yes, per bank                            | Yes, shared across alternating banks              | Yes, shared               |
| Synchronous active-high reset      | No — active-low `rst_n`                  | Yes                                               | Yes                       |
| Correct bank selection             | Selects the same bank for read and write | Reads opposite bank                               | Reads opposite bank       |
| Full/empty protection              | Partial, with a counter bug              | Partial, with stale-state issues                  | Uses per-bank status bits |
| Bank switching                     | Missing                                  | Implemented, but incomplete                       | Implemented               |
| Simultaneous completion handling   | Not implemented                          | Explicitly attempted, but incorrect in some cases | Explicitly handled        |
| Reset of stored data               | No                                       | Yes                                               | Yes                       |
| Exact target port names and widths | No                                       | Yes                                               | Reference                 |

Verdict: The second code wins on architectural similarity and specification compliance. Neither generated implementation should be considered equivalent to the target or fully verified without correction.


