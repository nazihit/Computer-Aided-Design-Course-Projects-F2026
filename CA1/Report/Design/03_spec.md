# 03_spec

## General rules

- The design uses Verilog-2005, a rising-edge clock, and synchronous active-high reset.
- Unless stated otherwise, registers reset to zero. Reset does not clear the SRAM contents; the memories are initialized from `sram_w.mem` and `sram_x.mem`.
- FP16 values are 16-bit IEEE-754 binary16 values.
- The design has one `fp16_mul` and one `fp16_add`. The adder is inside `acc_unit`.
- The top-level signals are `clk`, `rst`, `start`, `done`, and `logits[159:0]`. There is no softmax or predicted-digit output.
- Signals sampled at a rising edge use their values before that edge. Registered outputs updated on an edge are available after that edge.

## `fp16_mul` — FP16 multiplier

Inputs are `a[15:0]` and `b[15:0]`; output is `y[15:0]`. It is combinational and has no clock or reset.

It returns the binary16 product, rounded to nearest with ties to even. It must handle normal numbers, subnormals, signed zeros, infinities, and NaNs. Subnormal values must not be flushed to zero. A NaN input produces the canonical NaN `16'h7E00`. Infinity multiplied by zero also produces that NaN. Other infinite results use the XOR of the input signs. A zero result also uses the XOR of the input signs. Finite overflow produces signed infinity. There are no exception-flag outputs.

## `fp16_add` — FP16 adder

Inputs are `a[15:0]` and `b[15:0]`; output is `y[15:0]`. It is combinational and has no clock or reset.

It returns the correctly rounded binary16 sum and supports subnormals, signed zeros, infinities, and NaNs. A NaN input, or adding positive infinity to negative infinity, produces `16'h7E00`. If only one operand is zero, the other operand is returned unchanged. Adding two negative zeros returns negative zero; other zero-only combinations return positive zero. Exact cancellation of nonzero opposite-sign values returns positive zero. Finite overflow produces signed infinity. There are no exception-flag outputs.

## `sram` — row memories

Each SRAM stores 112-bit rows and has `clk`, `rst`, `rd_en`, `rd_addr`, `rd_valid`, and `rd_data[111:0]` signals. `DEPTH`, `ADDR_W`, and `INIT_FILE` are parameters. Memory contents are loaded using `$readmemh` inside the SRAM module.

- `u_sram_w` has 919 rows and uses `W_INIT_FILE` (default `sram_w.mem`).
- `u_sram_x` has 112 rows and uses `X_INIT_FILE` (default `sram_x.mem`).

A request is accepted on a rising edge when `rd_en=1`; the address is sampled at that edge. Exactly seven cycles later, `rd_valid` pulses and `rd_data` carries the requested row. The SRAM can accept a request every cycle, including back-to-back requests. Every accepted request must produce one matching `rd_valid` pulse. Reset clears the read pipeline and its valid signals, but leaves memory contents unchanged. `rd_data` should only be used when `rd_valid=1`.

## `row_reg7` — capture a row and select a word

Inputs are `clk`, `rst`, `load`, `d[111:0]`, and `lane[2:0]`; output is `q[15:0]`.

On a rising edge with `load=1`, the module stores all seven 16-bit words from `d` in parallel. Reset clears all seven registers. The `lane` signal selects which stored word appears on `q`; lanes 0 through 6 select a word, and lane 7 returns zero. The output selection is combinational, so changing `lane` changes `q` without another load. The design has separate instances for the weight rows (`u_row_w`) and input rows (`u_row_x`).

## `bias_regs` — bias storage

Inputs are `clk`, `rst`, `load`, `load_row[1:0]`, `d[111:0]`, and `sel[4:0]`; output is `q[15:0]`.

The bank contains 21 16-bit registers and resets them to zero. When `load=1` on a rising edge, `load_row` selects which group of seven values is written: row 0 fills entries 0–6, row 1 fills entries 7–13, and row 2 fills entries 14–20. Row 3 causes no write. The `sel` signal chooses a stored entry for `q`; an invalid selection returns zero. The entries hold the eight hidden-layer biases, ten output-layer biases, and three padding values. The controller loads all three rows at the start of each run.

## `regfile16` — result register banks

Parameters are `N` and `IDX_W`. Inputs are `clk`, `rst`, `we`, `wr_idx`, `wr_data[15:0]`, and `rd_idx`; outputs are `rd_data[15:0]` and `all_q[16*N-1:0]`.

The register bank contains `N` 16-bit values. Reset clears every entry. On a rising edge, `we=1` writes `wr_data` to `wr_idx` when the index is in range. The read output is combinational and returns zero for an invalid index. A write is visible after the write edge; there is no write-through bypass. Each entry is also continuously available in its corresponding slice of `all_q`.

There are two instances:
- `u_hid` has eight entries for the hidden-layer values `H[0..7]`. It is read during the output layer and written with post-ReLU hidden results.
- `u_out` has ten entries for the final outputs `O[0..9]`. Its packed `all_q` output connects to `logits[159:0]`, with each output occupying one 16-bit slice.

## `ping_pong_buffer` — two-bank data buffer

Inputs are `clk`, `rst`, `wr_en`, `rd_en`, and `din[15:0]`. Outputs are registered `dout[15:0]`, status signals `full` and `empty`, and bank selector `sel`.

The buffer has two banks, each holding seven 16-bit words. It uses internal write and read pointers. `sel` identifies the write bank; the read bank is `~sel`. `full` reports whether the current write bank already contains seven words. `empty` reports whether the other bank has a complete block available to read.

A write is accepted only when `wr_en=1` and `full=0`. Each accepted write stores one word and advances the write pointer. The seventh write marks that bank full and resets the write pointer. A read is accepted only when `rd_en=1` and `empty=0`. The read data appears on registered `dout` one cycle after the accepted read. After the seventh word has been read, the bank is marked empty, the read pointer resets, and `sel` switches so the banks exchange read/write roles.

Reset clears both pointers, `sel`, both full flags, `dout`, and all 14 stored words. The controller must not write to a full bank or read from an empty bank. The final block can include padding words, and those words still need to be read to finish draining the buffer. The design must support a final read and a new write on the same edge when both operations are legal.

## `acc_unit` — running sum with bias

Inputs are `clk`, `rst`, `en`, `first`, `bias[15:0]`, and `addend[15:0]`; output is the registered accumulated value `acc[15:0]`.

The unit contains the single `fp16_add` instance and a 16-bit accumulator register. When `en=0`, the accumulator holds its value. When `en=1` and `first=1`, it starts a new sum using `bias` and `addend`. When `en=1` and `first=0`, it adds `addend` to the current accumulator. Reset clears the accumulator. The controller uses `first` to include the appropriate bias exactly once at the beginning of each neuron sum.

## `relu16` — ReLU activation

Input is `x[15:0]`; output is `y[15:0]`. This module is combinational.

Nonnegative values pass through unchanged. Negative values become positive zero. NaN also becomes positive zero. It is used for hidden-layer results only; final output logits bypass ReLU.

## `controller` — control and timing

The controller takes `clk`, `rst`, `start`, SRAM response status `w_rd_valid`, and buffer status `pp_full` and `pp_empty`. It generates the memory request signals, row/bias loads, multiplier lane selection, buffer read/write enables, accumulator controls, register-file write controls, and `done`.

When idle, the controller waits for `start`. A new run loads the three bias rows, then runs the hidden layer, then the output layer, and finally enters the done state. `done` is high only in the done state. It rises after the edge that enters that state and stays high until a new run is accepted; it then deasserts.

The controller tracks requests and responses separately because SRAM reads take seven cycles. It also tracks the current row, multiplier lane, buffer block, read lane, neuron, and pending result. The design cannot pause an SRAM response once a request has been issued, so the controller must schedule writes such that `pp_full` is low whenever a product or padding word is due.

### Bias loading

At the start of each run, the controller requests the three weight-memory rows containing the biases. It uses `bias_load` and `bias_load_row` to store each returned row in `bias_regs`. Processing starts after the bias rows have been loaded.

### Hidden layer

The hidden layer processes 896 weight rows and the matching input rows. Weight and input memory requests are issued together and their seven-cycle response pipelines stay aligned. Each returned row contains seven lanes. For each lane, the multiplier uses the selected weight lane and input lane, and its product is written into the ping-pong buffer.

The consumer reads each completed seven-word block and sends the valid products to `acc_unit`. The first term of each hidden neuron uses its bias; later terms add to the running sum. After the final term for a neuron has been accumulated, the controller schedules a hidden-register write. The stored value is the accumulator result after ReLU. There are eight hidden neurons, and their results remain in `u_hid` for the output layer.

When the eighth hidden result is written, the controller resets the output-layer counters and starts the output layer.

### Output layer

The output layer processes 20 weight rows, two rows for each of the ten output neurons. The input operand to the multiplier comes from `u_hid`, not from the input SRAM. In each pair, the first row contributes seven hidden values. The second row contributes only the eighth hidden value in lane 0; lanes 1–6 are written as zero padding. The controller must still read all seven words of each block, but it must not accumulate the padding lanes.

The first valid term of each output neuron uses that neuron's bias. The remaining valid terms are added to the running sum. After the last valid term in a pair, the result is written directly to `u_out` without ReLU.

The controller asserts `done` only after output 9 has been written, all seven words of all 20 buffer blocks have been requested by the consumer, and the delayed buffer read has completed. This avoids leaving padding data or pending reads in the buffer when the next run starts.

### Producer/consumer timing

The producer side handles SRAM responses, row capture, lane selection, multiplication, and buffer writes. The consumer side reads complete blocks from the buffer and performs accumulation. They operate concurrently.

When `w_rd_valid` arrives, the corresponding row is captured and its lane sequence starts. The current row's lane 6 write must not be lost if the next row response arrives on the same edge; the old final write and new row setup both need to be handled. For every accepted buffer read, the controller records the lane and block index because `dout` is delayed by one cycle. Accumulation controls must use this pending-read information, not the current `pp_rd_en`.

In the hidden layer, all seven lanes in every block are valid. The first term is lane 0 of the first row for a neuron, and the last term is lane 6 of its 112th row. In the output layer, all lanes of the first row in a pair are valid, but only lane 0 of the second row is valid. The last valid term for an output neuron is lane 0 of that second row.

After the last valid term is added, the controller records which neuron has finished and schedules its register write one cycle later. Hidden results are written through ReLU; output results are written directly. The final output write and the final buffer drain are tracked separately.

## `datapath` — module connections

The datapath contains both SRAMs, the row registers, bias registers, multiplier, ping-pong buffer, accumulator, ReLU, and the two register banks. It does not contain an FSM; the controller supplies its control signals.

- `w_rd_en` and `w_rd_addr` drive `u_sram_w`; its `w_rd_valid` and `w_rd_data` go back to the controller and datapath.
- `x_rd_en` and `x_rd_addr` drive `u_sram_x`. The X-memory response is used with the weight response in the hidden layer; it is not used in the output layer.
- `w_rd_valid` loads `u_row_w`; `w_rd_data` supplies the row, and `mul_lane` selects `w_lane`.
- `x_rd_valid` loads `u_row_x`; `x_rd_data` supplies the row, and `mul_lane` selects `x_lane`.
- `bias_load`, `bias_load_row`, and `w_rd_data` load `u_bias`; `bias_idx` selects `bias_val`.
- `sel_l2` chooses the multiplier's second operand: `x_lane` for the hidden layer or `hid_rd_data` from `u_hid` for the output layer. `w_lane` is always the first operand.
- `prod` is the multiplier result. The buffer input mux writes either `prod` or zero, depending on `pp_wr_zero`.
- `pp_wr_en` and `pp_rd_en` control buffer writes and reads. The buffer's `pp_full` and `pp_empty` status return to the controller; `pp_dout` feeds `acc_unit`.
- `acc_en`, `acc_first`, `bias_val`, and `pp_dout` control accumulation. `acc_val` feeds ReLU and the output register bank.
- `hid_we`, `hid_wr_idx`, and `relu_y` write the hidden bank. `hid_rd_idx` selects a hidden value for output-layer multiplication.
- `out_we`, `out_wr_idx`, and `acc_val` write the output bank. The bank's packed output becomes `logits`.

During the hidden layer, W and X requests run in parallel and their responses remain aligned. During the output layer, the X memory is unused. ReLU is applied only to hidden-register writes.

## `accel_top` — top-level module

The top-level ports are `clk`, `rst`, `start`, `done`, and `logits[159:0]`. The module instantiates `u_ctrl` and `u_dp`. It passes the weight and input memory initialization-file parameters to the datapath and connects the controller's control outputs to the datapath. Status signals including `w_rd_valid`, `pp_full`, and `pp_empty` return from the datapath to the controller. `done` comes from the controller, and `logits` comes from the output register bank.

## Verification

The main check is bit-exact comparison of all ten `logits` values against `expected_logits.mem`, along with correct `done` timing. If the testbench can access the hidden bank, its eight post-ReLU values can be checked against `expected_hidden.mem`. The source specification lists `expected_fc1.mem` but does not clearly define its comparison point, so that check needs clarification before adding an assertion.
