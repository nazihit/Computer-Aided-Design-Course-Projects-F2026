# `06_1_planner.md` — Implementation Plan for the FP16 FCNN Accelerator

## Important Note on the Order of Work

This plan was reconstructed based on the three supplied files (`01_context.md`, `02_partitioning.md`, and `03_spec.md`) and an inspection of the existing RTL. Since the code had already been generated, this version is a **plan reconstructed after code generation**; it would not be accurate to claim that this document was prepared before the first line of code was written. In the `code.v_05` directory, only numbered comments have been added; the executable RTL statements and logic have not been changed.

Each `Step` identifier in the tables in this document also appears with the same identifier in the corresponding code. This makes it possible to review the plan and implementation line by line.

## 1. Purpose, Interface, and Resources

The network converts a `28×28` grayscale image into 784 FP16 values. The first layer has 8 neurons, and each neuron performs 784 sequential multiply-and-accumulate operations, followed by ReLU. The second layer has 10 neurons, with 8 multiply-and-accumulate operations per neuron. The final output consists of ten 16-bit logits; this design does not include softmax, argmax, or a `digit` output.

The `accel_top` interface follows the specification: `clk`, `rst`, `start`, `done`, and `logits[159:0]`. Output word `d` is located at `logits[16*d +: 16]`.

The architectural constraints are: exactly one `fp16_mul` and exactly one `fp16_add` in `acc_unit`; a shared accumulator for both layers; separate storage for 8 hidden values and 10 outputs; a two-bank ping-pong buffer with 7 words per bank; and explicit padding of lanes 1 through 6 in odd-numbered Layer 2 rows with FP16 `+0`.

## 2. RTL Rules and Assignment Types

- All hardware registers are reset synchronously, with an active-high reset, in `always @(posedge clk)` blocks. Sequential assignments use non-blocking assignment (`<=`) only.
- Combinational `always @(*)` blocks use blocking assignment (`=`); outputs and temporary variables must have default assignments to prevent latch inference.
- `assign` is used for continuous combinational logic. For example, `relu16.v` is implemented entirely with `assign`, while `datapath.v` and `accel_top.v` are primarily structural.
- The only `initial` block in the RTL is in `sram.v`, where it is used for `$readmemh`. `initial` blocks in the testbench are used for clock/reset/test control and output-file generation; they are not part of the synthesizable circuit.

## 3. Plan for Each Module

### 3.1 `fp16_mul.v` — Combinational FP16 Multiplier

**Parameters:** None. **Registers/temporary variables:** `sign_r`, `sig_a`, `sig_b`, `scale_a`, `scale_b`, `scale_r`, `product_u`, `msb_i`, `shift_i`, `quotient_i`, `remainder_i`, `halfway_i`, `exp_r`, `i`, and the flags `nan_a/nan_b/inf_a/inf_b/zero_a/zero_b`.

**Blocks:** One `always @(*)` block; no clocked blocks. `y` and all intermediate variables are computed in this block using blocking assignments.

| Step | Behavior | Code reference |
|---|---|---|
| MUL-01 | Compute the sign, classify operand types, and initialize temporary values | Beginning of `always @(*)` |
| MUL-02 | Apply special-case priority: NaN; zero × infinity; infinity; then signed zero | First `if/else if` chain |
| MUL-03 | Extract significands and scales for normal/subnormal operands | Finite-number branch |
| MUL-04 | Multiply integer significands, find the MSB, and estimate the exponent | `product_u`, `msb_i`, `exp_r` |
| MUL-05 | Normalize and round using nearest/ties-to-even; produce signed infinity on overflow | `exp_r >= -14` branch |
| MUL-06 | Compute and round the result in the subnormal range without flushing to zero | Small-result branch |
| MUL-07 | If rounding crosses the subnormal boundary, encode the minimum normal; otherwise encode a subnormal | `quotient_i >= 1024` test |

### 3.2 `fp16_add.v` — Combinational FP16 Adder

**Parameters:** None. **Registers/temporary variables:** `nan_a/nan_b`, `inf_a/inf_b`, `zero_a/zero_b`, `sign_r`, `mag_a/mag_b/mag_r`, `quotient_u`, `remainder_u`, `halfway_u`, `exp_a/exp_b/exp_r`, `msb_i`, `shift_i`, `i`.

**Blocks:** One `always @(*)` block; no sequential block. Finite values are converted to integer units of `2^-24`, and the result is rounded to FP16 at the end. All assignments inside this block are blocking assignments.

| Step | Behavior | Code reference |
|---|---|---|
| ADD-01 | Classify operands and initialize all temporary values | Beginning of the combinational block |
| ADD-02 | Return canonical NaN for a NaN input or for `+Inf + -Inf` | First special-case branches |
| ADD-03 | Propagate infinity, apply signed-zero rules, and pass through a nonzero operand when adding zero | Remaining special-case branches |
| ADD-04 | Convert finite magnitudes into exact integer units of `2^-24` | Construction of `mag_a` and `mag_b` |
| ADD-05 | Add magnitudes for matching signs or subtract them for differing signs; cancellation produces `+0` | Generation of `mag_r` and `sign_r` |
| ADD-06 | Encode zero/subnormal results or find the MSB for larger results | Result-conversion stage |
| ADD-07 | Round to nearest/ties-to-even and adjust the significand if a carry occurs | `quotient_u`, `remainder_u`, `halfway_u` |
| ADD-08 | Produce signed infinity on overflow or encode a normal FP16 result | Final conversion section |

### 3.3 `sram.v` — 112-Bit Memory with a Registered Response

**Parameters:** `DEPTH`, `ADDR_W`, `INIT_FILE`. The weight instance uses `919×112` storage and a 10-bit address; the pixel instance uses `112×112` storage and a 7-bit address. **Registers:** Array `mem[0:DEPTH-1]`, `valid_pipe[5:0]`, `data_pipe[0:5]`, `rd_valid`, and `rd_data`; `i` is a loop variable only.

**Blocks:** One `initial` block for `$readmemh` and one sequential `always @(posedge clk)` block using non-blocking assignments. Reset clears the response pipeline but does not clear the memory.

| Step | Behavior | Code reference |
|---|---|---|
| SRAM-01 | Define the memory and response-path registers | Array declarations |
| SRAM-02 | Load contents from `INIT_FILE` | `initial/$readmemh` |
| SRAM-03 | Apply synchronous reset and advance valid/data through the pipeline | `always @(posedge clk)` |

### 3.4 `row_reg7.v` — Registering Seven Lanes of a Row

**Parameters:** None. **Registers:** `word[0:6]`, each 16 bits wide; `i` is a loop variable.

**Blocks:** One sequential reset/capture block using `<=`; output `q` is selected combinationally using `assign`.

| Step | Behavior | Code reference |
|---|---|---|
| ROW-01 | Define seven data registers | `word` array |
| ROW-02 | Clear all seven words or capture all seven lanes in parallel on the clock edge | `always @(posedge clk)` |
| ROW-03 | Select a lane through `q`; lane 7 outputs zero | `assign q` |

### 3.5 `bias_regs.v` — Storage for 21 Bias Words

**Parameters:** None. **Registers:** `e[0:20]`, each 16 bits wide; `i` is a loop variable.

**Blocks:** One sequential reset/load block and one combinational read using `assign`. Row 0, 1, or 2 updates the seven associated entries; `load_row=3` performs no write.

| Step | Behavior | Code reference |
|---|---|---|
| BIAS-01 | Allocate 21 entries for biases and padding | `e` array |
| BIAS-02 | Reset all entries or capture seven lanes into the selected row | `always @(posedge clk)` |
| BIAS-03 | Combinational selection, returning zero for an out-of-range index | `assign q` |

### 3.6 `regfile16.v` — Parameterized Register File

**Parameters:** `N`, `IDX_W`. **Registers:** `entry[0:N-1]`; `i` is the sequential loop variable and `g` is the generate index.

**Blocks:** One sequential reset/write block using `<=`; `rd_data` is read combinationally; `all_q` is packed using `generate` and continuous assignments.

| Step | Behavior | Code reference |
|---|---|---|
| RF-01 | Allocate N 16-bit words | `entry` array |
| RF-02 | Perform synchronous reset or write to a valid index | `always @(posedge clk)` |
| RF-03 | Read an index combinationally and return zero for an invalid index | `assign rd_data` |
| RF-04 | Place entry `i` in `all_q[16*i +: 16]` | `generate` block |

Architectural instances: `u_hid` uses `N=8, IDX_W=3`, and `u_out` uses `N=10, IDX_W=4`.

### 3.7 `ping_pong_buffer.v` — Two Banks of Seven Words

**Parameters:** None. **Registers:** Two arrays, `bank0/bank1`, each containing seven words; `wr_idx`, `rd_idx`, `block_full`, `sel`, and `dout`; `i` is a loop variable. `wr_accept`, `rd_accept`, `wr_last`, and `rd_last` are generated using `assign`.

**Blocks:** One sequential block handles reset, writes, reads, and handoff; all registers are updated using non-blocking assignments. `full` and `empty` are combinational status signals.

| Step | Behavior | Code reference |
|---|---|---|
| PP-01 | Define the two banks and internal pointers | Arrays and pointers |
| PP-02 | Compute full/empty status and read/write acceptance conditions | Status assignments |
| PP-03 | Clear pointers, flags, selector, data, and `dout` | Reset branch |
| PP-04 | Write an accepted word and increment/reset the pointer after lane 6 | `if (wr_accept)` |
| PP-05 | Register `dout` from the opposite bank and increment/reset the read pointer | `if (rd_accept)` |
| PP-06 | Set/clear `block_full` when a block is completed | Flag updates |
| PP-07 | Switch the selector at a block boundary, including simultaneous final read/write | Final `sel`-switching condition |

### 3.8 `acc_unit.v` — Shared Accumulator

**Registers/wires:** `acc[15:0]`, `add_a`, `add_y`. **Instance:** Exactly one `fp16_add`, named `u_add`.

**Blocks:** One assignment selects the adder's A input; one adder instance; and one sequential reset/enable block using non-blocking assignments. When `en=0`, the accumulator holds its value. When `first=1`, it computes `bias + addend`; otherwise, it computes `acc + addend`.

| Step | Behavior | Code reference |
|---|---|---|
| ACC-01 | Define the adder wires | Wire declarations |
| ACC-02 | Select the bias for the first term or the accumulator for subsequent terms | `assign add_a` |
| ACC-03 | Instantiate the single adder | `u_add` |
| ACC-04 | Reset to zero and register the result only when `en` is asserted | `always @(posedge clk)` |

### 3.9 `relu16.v` — ReLU

**Parameters/registers/always blocks:** None. The logic is entirely combinational and uses two `assign` statements.

| Step | Behavior | Code reference |
|---|---|---|
| RELU-01 | Detect NaN; convert NaN and any negative-sign input (including `-0`) to `+0`; pass through all other inputs | `is_nan` and `y` |

### 3.10 `controller.v` — FSM and Scheduling

**States:** `S_IDLE=0`, `S_BIAS=1`, `S_L1_START=2`, `S_L1_RUN=3`, `S_L2_START=4`, `S_L2_RUN=5`, `S_DONE=6`.

**Main registers:** `state`, `next_state`; counters `bias_req_count`, `bias_recv_count`, `req_count`, `recv_count`; `x_next_addr`; producer state `mul_block_idx`, `mul_busy`, `mul_lane`; consumer state `consumer_block_idx`, `rd_req_lane`, `rd_pending`, `rd_pending_lane`, `rd_pending_block_idx`; result state `result_pending`, `result_idx`, `final_out_written`. `last_term_now` and the control outputs are generated in the combinational block.

**Blocks:** One `always @(*)` block for defaults and decoding using blocking assignments (`=`), and one `always @(posedge clk)` block for the FSM, counters, and metadata using non-blocking assignments (`<=`).

| Step | Behavior | Condition or result | Code reference |
|---|---|---|---|
| CTRL-01 | Define FSM state encodings | Reset state = `S_IDLE` | `localparam` |
| CTRL-02 | Register the current/next state | — | `state`, `next_state` |
| CTRL-03 | Define request, response, and producer counters | — | Counter declarations |
| CTRL-04 | Define consumer block/lane and pending flags | — | Metadata/result registers |
| CTRL-05 | Set defaults for all controls and `next_state=state` | Every combinational cycle | Beginning of `always @(*)` |
| CTRL-06 | Wait for `start` | `start=1` → `S_BIAS` | `S_IDLE` |
| CTRL-07 | Request bias addresses 896–898 and load the responses | Third row response → `S_L1_START` | `S_BIAS` |
| CTRL-08 | Request the first weight row and pixel row simultaneously | Transition to `S_L1_RUN` | `S_L1_START` |
| CTRL-09A | Request the next row while observing the current response | `w_rd_valid && req_count<896` | Layer 1 producer |
| CTRL-09B | Write the current lane's product when the buffer has space | `mul_busy && !pp_full` | Layer 1 producer |
| CTRL-09C | Read a valid seven-word block | `!pp_empty` | Layer 1 consumer |
| CTRL-09D | Enable the accumulator and select bias/first/last based on metadata | `rd_pending` | Layer 1 consumer |
| CTRL-09E | Write the hidden result and leave Layer 1 after the final neuron | `result_pending`, `result_idx==7` | Hidden write |
| CTRL-10 | Select Layer 2 and request address 899 | Transition to `S_L2_RUN` | `S_L2_START` |
| CTRL-11A | Select H0–H6 for even rows and H7 for odd rows | Least-significant bit of the row index | Layer 2 producer |
| CTRL-11B | Explicitly pad lanes 1–6 of odd rows with zero | Odd row and `mul_lane!=0` | Layer 2 producer |
| CTRL-11C | Accumulate all lanes of even rows and only lane 0 of odd rows | `rd_pending` | Layer 2 consumer |
| CTRL-11D | Write the neuron's result to the output register file | `result_pending` | Layer 2 output write |
| CTRL-12 | Hold `done` and allow a new run | `start` → `S_BIAS` | `S_DONE` |
| CTRL-13 | Update the FSM, counters, and metadata sequentially | Rising clock edge | Second `always` block |
| CTRL-14 | Synchronously reset all controls, counters, and pending flags | `rst=1` | Reset branch |
| CTRL-15 | Clear per-run counters | `start` in `S_IDLE` or `S_DONE` | Per-run reset condition |
| CTRL-16 | Increment bias request/response counters | `w_rd_en` and `w_rd_valid` | Sequential `S_BIAS` section |
| CTRL-17 | Initialize Layer 1 counters | Entry into `S_L1_START` | Sequential L1-start section |
| CTRL-18A | Record the received row and begin at lane 0; prioritize setup of a newly received row | `w_rd_valid` | Sequential L1-run section |
| CTRL-18B | Record an accepted read and the lane/block corresponding to registered `dout` | `pp_rd_en && !pp_empty` | Sequential L1-run section |
| CTRL-18C | Record the hidden result after the valid final term | `rd_pending && acc_en && last_term_now` | Sequential L1-run section |
| CTRL-19 | Clear counters and metadata when starting Layer 2 | Entry into `S_L2_START` | Sequential L2-start section |
| CTRL-20 | Advance Layer 2 row/lane/read metadata, record output 9, and wait for the pipeline to drain | `final_out_written && consumer_block_idx==20 && !rd_pending && !result_pending` | Sequential L2-run section and exit condition |
| CTRL-20C | Retire the pending result and set the flag indicating output 9 has been written | `result_pending && result_idx==9` | Sequential L2-run section |

### 3.11 `datapath.v` — Structural Datapath Connections

**Parameters:** `W_INIT_FILE`, `X_INIT_FILE`. This file has no `always` blocks; it contains only wires, instances, and `assign` statements.

| Step | Behavior | Code reference |
|---|---|---|
| DP-01 | Define internal data/control wires | Wire declarations |
| DP-02 | Instantiate two SRAMs with separate dimensions and initialization files | `u_sram_w`, `u_sram_x` |
| DP-03 | Register returned rows and select lanes | `u_row_w`, `u_row_x` |
| DP-04 | Store and select biases | `u_bias` |
| DP-05 | Store 8 hidden values and read a hidden index | `u_hid` |
| DP-06 | Select operand B according to the layer | `assign op_b` |
| DP-07 | Multiply using the single multiplier | `u_mul` |
| DP-08 | Override the buffer input with `+0` for padding | `assign pp_din` |
| DP-09 | Two-bank, seven-word buffer | `u_pp` |
| DP-10 | Shared accumulator and connection to `pp_dout` | `u_acc` |
| DP-11 | Apply ReLU to the hidden-layer datapath output | `u_relu` |
| DP-12 | Store 10 logits in a separate register file | `u_out` |
| DP-13 | Connect all entries directly to `logits` | `assign logits` |

### 3.12 `accel_top.v` — Top-Level Module

**Parameters:** `W_INIT_FILE`, `X_INIT_FILE`. **Always blocks:** None; this module structurally connects the controller and datapath.

| Step | Behavior | Code reference |
|---|---|---|
| TOP-01 | Define control/status interconnects | Wires |
| TOP-02 | Instantiate the controller and connect all control signals | `u_ctrl` |
| TOP-03 | Instantiate the datapath and pass through the SRAM parameters | `u_dp` |

### 3.13 `tb/tb_accel_top.v` — Testbench (Not Synthesizable RTL)

Three `initial` blocks in the testbench handle the clock, reset/start, and output recording; another block controls the timeout. `#` delays are used only in the testbench, not in synthesizable RTL.

| Step | Behavior | Code reference |
|---|---|---|
| TB-01 | Instantiate the DUT and connect the public interface | `accel_top dut` |
| TB-02 | Generate a clock with a 10 ns period | Clock block |
| TB-03 | Apply reset and a one-cycle `start` pulse | Reset/start block |
| TB-04 | After `done`, write ten hexadecimal values to `logits_out.mem` and print them | Output-file block |
| TB-05 | End simulation on a 20,000-cycle timeout | Timeout block |

## 4. FSM Diagram

```mermaid
stateDiagram-v2
    [*] --> S_IDLE
    S_IDLE --> S_BIAS: start
    S_BIAS --> S_L1_START: third bias response
    S_L1_START --> S_L1_RUN: unconditional
    S_L1_RUN --> S_L2_START: result_pending && result_idx == 7
    S_L2_START --> S_L2_RUN: unconditional
    S_L2_RUN --> S_DONE: output 9 written and 20 blocks drained
    S_DONE --> S_BIAS: start
```

## 5. Report: Was the Code Implemented According to the Plan?

**In terms of matching the documented steps to this version of the code: yes.** The identifiers appear beside the corresponding RTL sections, and the tables above describe those same responsibilities. The `comment_only_check.txt` file records the result of an automated check: after removing the newly added `[Step ...]` comment lines, the text of all 12 RTL files exactly matches the original files; the testbench was checked in the same way. Therefore, no functional changes were made in this package.

**However, this plan was reconstructed after code generation.** An academic report should not claim that the requirement “plan first, code second” was followed from the beginning. This package provides step-based documentation and a retrospective mapping to the implementation.

### Static Comparison Against the Three Specifications

| Requirement | Structural review result |
|---|---|
| Twelve separate RTL modules with matching filenames | Compliant |
| Output-only interface containing `done` and ten logits, with no argmax/digit/softmax | Compliant |
| Only one `fp16_mul` instance and one `fp16_add` instance in `acc_unit` | Structurally compliant |
| Hidden-value register file separate from the ten-output register file | Compliant |
| Fixed two-bank buffer with seven words per bank and registered output | Structurally compliant |
| Padding of odd Layer 2 rows and masking lanes 1–6 during accumulation | Implemented in the controller/datapath |
| Active-high synchronous reset for registers | Structurally compliant |
| The only `initial/$readmemh` in RTL is inside `sram.v` | Compliant |
| Sequential assignments use `<=` and combinational assignments use `=` | Consistent with the RTL convention |
| End-to-end correctness and bit-for-bit comparison against `expected_logits.mem` | Cannot be established from the plan/code inspection alone; the reference testbench must be run |
| Exact edge-based SRAM latency contract from N to N+7 | Requires comparison against the official testbench assertions; timing must be checked using precise edge definitions |

### Limits of the Correctness Claim

This report establishes structural correspondence and code-to-plan alignment; it is not formal proof that every output is correct. Full verification requires `sram_w.mem`, `sram_x.mem`, the golden model, and `expected_logits.mem` to be available, the RTL to be compiled in ModelSim, and all ten outputs to be checked bit by bit. If the user's correct result has been compared against the reference vector, the simulation transcript or comparison file should be attached to the final report.
