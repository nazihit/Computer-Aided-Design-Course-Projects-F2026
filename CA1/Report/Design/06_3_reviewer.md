# Verilog RTL Review Report

## 1. Scope and review method

Reviewed `code.zip` against the supplied `05_plan.md`. The archive contains 12 RTL modules and `tb/tb_accel_top.v` at the archive root as `code/tb_accel_top.v`, plus five memory files. The review covered module structure, interfaces, reset/assignment conventions, controller sequencing, arithmetic structure, memory initialization assumptions, and whether the supplied testbench establishes functional correctness.

This was a static review. Neither `iverilog`, `verilator`, nor `yosys` is available in the execution environment, so compilation, simulation, lint, and synthesis were not run. No bit-accurate output comparison was performed.

## 2. Executive summary

**Conclusion: the RTL structure broadly matches the documented module plan, but the package is not yet demonstrably end-to-end correct.** Most `[Step ...]` comments correspond to the expected blocks in `05_plan.md`, and the architectural elements (one multiplier, one shared adder in `acc_unit`, separate hidden/output register files, 7-word ping-pong banks, and a controller FSM) are present.

There are, however, important verification/package gaps:

1. **High — default SRAM initialization files are missing.** `accel_top.v` and `datapath.v` default to `sram_w.mem` and `sram_x.mem`, but neither file exists in the ZIP.
2. **High — supplied memory files do not match the SRAM row format.** `sram.v` reads each line into a 112-bit memory word, while the provided `fc1_weights.mem`, `fc1_bias.mem`, `fc2_weights.mem`, `fc2_bias.mem`, and `test_image.mem` contain one 16-bit value per line. The required packed 112-bit row images are not provided, and no image-packing script is included.
3. **High — the testbench does not verify logits against a golden reference.** It writes and prints the ten logits, then finishes. It does not read `expected_logits.mem`, compare outputs, or fail on a mismatch.
4. **Medium — full RTL correctness remains unverified.** There is no compile/simulation transcript or reference-vector comparison in the package. Static correspondence to the plan is not proof of arithmetic or cycle-level correctness.

## 3. Plan-to-code alignment

| Plan area | Observed implementation | Assessment |
|---|---|---|
| `fp16_mul.v` (MUL-01…07) | One combinational `always @(*)`; operand classification, integer significands, normalization, ties-to-even rounding, subnormal path, overflow handling | Structurally aligned; requires exhaustive/random arithmetic testing |
| `fp16_add.v` (ADD-01…08) | One combinational block; special cases, exact integer-magnitude arithmetic in units of `2^-24`, rounding and overflow encoding | Structurally aligned; requires exhaustive/random arithmetic testing |
| `sram.v` (SRAM-01…03) | Parameterized 112-bit memory, `$readmemh`, six internal data/valid stages plus registered output | RTL matches the described pipeline structure; latency should still be confirmed with edge-based assertions |
| `row_reg7.v`, `bias_regs.v`, `regfile16.v` | Seven-lane row capture, 21 bias entries, parameterized hidden/output register files, synchronous reset and nonblocking writes | Aligned with plan |
| `ping_pong_buffer.v` | Two 7-word banks, registered `dout`, full/empty state, bank handoff logic | Structure aligns; boundary and simultaneous read/write cases need simulation |
| `acc_unit.v` | Exactly one `fp16_add` instance (`u_add`), shared accumulator, bias/accumulator selection | Aligned with plan |
| `relu16.v` | Combinational NaN/negative-sign handling and pass-through otherwise | Aligned with plan |
| `controller.v` | Seven states and planned producer/consumer counters, pending metadata, L1/L2 scheduling and final drain tracking | Broadly aligned structurally; timing and corner cases are not verified dynamically |
| `datapath.v` | One `fp16_mul` instance (`u_mul`), one shared `acc_unit`, separate hidden/output register files, explicit `+0` padding override | Aligned with plan at structural level |
| `accel_top.v` | Structural controller/datapath top with `clk`, `rst`, `start`, `done`, and 160-bit logits | Aligned with plan |
| `tb_accel_top.v` | Clock/reset/start, waits for `done`, writes ten output words, 20,000-cycle timeout | Partially aligned: output recording and timeout exist, but golden-result checking is absent |

## 4. Findings and recommended actions

### F-01 — Missing default SRAM image files

**Severity: High**

`accel_top.v` and `datapath.v` default their initialization parameters to `sram_w.mem` and `sram_x.mem`. Those files are absent from the supplied archive. Consequently, running the testbench without overriding parameters will cause `$readmemh` to fail to load the intended contents (simulator behavior after that may vary).

**Recommended action:** Provide the exact generated `sram_w.mem` and `sram_x.mem` files, or update the testbench/top-level parameters to point to generated images that are actually present. Document the expected working directory.

### F-02 — Memory initialization data format/layout is incompatible unless transformed

**Severity: High**

The SRAM declaration is `reg [111:0] mem [0:DEPTH-1]`, so each SRAM address represents one 112-bit row (seven 16-bit lanes). The provided memory files have one 16-bit hexadecimal word per line; for example, `fc1_weights.mem` contains 6,272 lines (896 × 7 words), and `test_image.mem` contains 784 lines (28 × 28 pixels). These are flattened word streams, not the 112-bit row images consumed by `sram.v`. There is no packing/generation script in the archive to combine the sources into the expected images and place biases/Layer 2 weights at the controller's expected addresses.

**Recommended action:** Add a deterministic image-generation script and document the row mapping. It should pack each group of seven 16-bit values into one 112-bit line in the exact lane order expected by `d[(16*i) +: 16]`, and create the 919-row weight/bias image and 112-row pixel image. Add checks for row counts, word counts, and address regions (weights 0–895, bias rows 896–898, Layer 2 rows 899–918, pixels 0–111).

### F-03 — Testbench records output but does not assert correctness

**Severity: High**

`tb_accel_top.v` waits for `done`, writes ten logits to `logits_out.mem`, and prints them. It does not load a golden output file or compare each `logits[16*i +: 16]` against an expected value. Thus the testbench can report `DONE` even when the result is numerically wrong.

**Recommended action:** Add a golden-vector comparison that checks all ten 16-bit words, prints expected/actual values on failure, increments an error count, and exits with a nonzero/failing simulation status when any mismatch occurs. Keep the timeout as a separate failure condition.

### F-04 — No compilation, simulation, or synthesis evidence

**Severity: Medium**

The current package provides no transcript showing that the RTL compiles, that `done` is reached, or that outputs match a reference. A local simulator/linter was unavailable during this review, so this report cannot claim successful compile or execution.

**Recommended action:** Run the project with the intended simulator (the plan mentions ModelSim), preserve compile/simulation logs, and run the golden-vector test. Add CI or a reproducible script that performs compile, test, timeout detection, and output comparison.

### F-05 — Verify the SRAM latency contract explicitly

**Severity: Medium**

The `sram.v` pipeline has six internal stages plus the registered output. Its stated N-to-N+7 response contract is plausible from the RTL, but no testbench assertions verify request-to-`rd_valid` alignment or data alignment. Controller correctness depends on this exact timing.

**Recommended action:** Add a small standalone SRAM test that issues back-to-back and isolated reads, then asserts exact `rd_valid` and `rd_data` timing relative to the accepted request edge. Use the official specification's edge convention to define N and N+7 precisely.

### F-06 — Exercise controller and ping-pong boundary conditions

**Severity: Medium**

The controller relies on delayed `rd_pending` metadata, seven-lane block boundaries, simultaneous producer/consumer activity, and a final pipeline-drain condition. The ping-pong buffer includes explicit simultaneous final-read/final-write handoff logic. Static inspection confirms these structures exist, but does not establish their cycle-level correctness.

**Recommended action:** Add directed tests/assertions for: full and empty transitions; simultaneous final write/read; no overwrite of a full bank; no read from an empty bank; all 896 Layer 1 rows and 20 Layer 2 rows consumed exactly once; odd Layer 2 rows padded with `16'h0000`; ten output writes; and `done` only after output 9 is committed and pending reads/results are drained.

## 5. Positive structural observations

- The public top-level interface matches the plan: `clk`, active-high `rst`, `start`, `done`, and `logits[159:0]`; no `digit`, argmax, or softmax interface is present.
- `datapath.v` contains one `fp16_mul` instance (`u_mul`).
- `acc_unit.v` contains one `fp16_add` instance (`u_add`), shared for both layers.
- Hidden values (`N=8`) and output logits (`N=10`) use separate `regfile16` instances.
- The ping-pong storage is implemented as two banks of seven 16-bit words, with registered output data.
- Odd Layer 2 rows explicitly replace lanes 1–6 with FP16 positive zero through `pp_wr_zero` and `pp_din`.
- The RTL follows the plan's synchronous active-high reset and nonblocking sequential assignment style in the inspected clocked blocks. The SRAM's `$readmemh` initialization is confined to `sram.v`.

## 6. Final verdict

**Plan correspondence: broadly yes at the structural/documentation level. Functional implementation: not yet proven, and the supplied package has a blocking memory-image integration gap.** Before accepting the implementation, generate/provide the correctly packed SRAM images, add golden-output assertions, and run compile plus end-to-end simulation against the reference logits. Until those steps pass, it would be inaccurate to label the accelerator fully verified or to claim bit-for-bit correctness.
