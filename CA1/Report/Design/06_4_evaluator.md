# Neural Network Accelerator Evaluation Report

## 1. Scope and interpretation

This report evaluates the uploaded hardware outputs against the four supplied reference files. FP16 hex words are interpreted as IEEE 754 binary16 values. Array indices are zero-based; output-logit index 0 corresponds to digit 0, through index 9 corresponding to digit 9.

- Hidden layer: 8 neurons (`hidden_out.mem`)
- Output layer: 10 logits (`logits_out.mem`)
- Bias ordering references: `first` means bias added first; `last` means bias added last.
- Cycle count: read directly from `cycles_out.txt`.

## 2. Executive summary

- **Hidden layer vs. bias-first reference:** 8/8 exact matches.
- **Hidden layer vs. bias-last reference:** 6/8 exact matches.
- **Output logits vs. bias-first reference:** 10/10 exact matches.
- **Output logits vs. bias-last reference:** 6/10 exact matches.
- **Predicted digit from your logits:** **2**, the maximum logit is 8.53125.
- **Reported clock cycles:** **6456**.

Your hidden and output values match the supplied `first` references bit-for-bit. The `last` references differ in 2 of 8 hidden values and 4 of 10 output values, consistent with FP16 rounding/order sensitivity when bias addition order changes.

## 3. Hidden-layer comparison

### Your `hidden_out.mem` vs. `l1_model_output_first.mem` (bias first)

- Exact FP16 hex matches: **8/8**
- Mismatches: **0**
- All elements match bit-for-bit.

### Your `hidden_out.mem` vs. `l1_model_output_last.mem` (bias last)

- Exact FP16 hex matches: **6/8**
- Mismatches: **2**

| Index (0-based) | Your hex | Reference hex | Your decimal | Reference decimal | Absolute difference |
|---:|---:|---:|---:|---:|---:|
| 5 | `4706` | `4705` | 7.0234375 | 7.01953125 | 0.00390625 |
| 6 | `4386` | `4384` | 3.76171875 | 3.7578125 | 0.00390625 |


### Hidden-layer values from your hardware

| Neuron (0-based) | FP16 hex | Decimal |
|---:|---:|---:|
| 0 | `46BF` | 6.74609375 |
| 1 | `0000` | 0 |
| 2 | `4BB5` | 15.4140625 |
| 3 | `44D8` | 4.84375 |
| 4 | `4840` | 8.5 |
| 5 | `4706` | 7.0234375 |
| 6 | `4386` | 3.76171875 |
| 7 | `0000` | 0 |

## 4. Output-layer comparison

### Your `logits_out.mem` vs. `l2_model_output_first.mem` (bias first)

- Exact FP16 hex matches: **10/10**
- Mismatches: **0**
- All elements match bit-for-bit.

### Your `logits_out.mem` vs. `l2_model_output_last.mem` (bias last)

- Exact FP16 hex matches: **6/10**
- Mismatches: **4**

| Index (0-based) | Your hex | Reference hex | Your decimal | Reference decimal | Absolute difference |
|---:|---:|---:|---:|---:|---:|
| 0 | `411B` | `411A` | 2.55273438 | 2.55078125 | 0.001953125 |
| 5 | `43E8` | `43E7` | 3.953125 | 3.95117188 | 0.001953125 |
| 7 | `CAA1` | `CAA2` | -13.2578125 | -13.265625 | 0.0078125 |
| 8 | `3310` | `3336` | 0.220703125 | 0.225341797 | 0.00463867188 |


## 5. Your output logits converted to decimal

| Digit | FP16 hex | Logit (decimal) |
|---:|---:|---:|
| 0 | `411B` | 2.55273438 |
| 1 | `C2BB` | -3.36523438 |
| 2 | `4844` | 8.53125 |
| 3 | `43EB` | 3.95898438 |
| 4 | `CD2B` | -20.671875 |
| 5 | `43E8` | 3.953125 |
| 6 | `444E` | 4.3046875 |
| 7 | `CAA1` | -13.2578125 |
| 8 | `3310` | 0.220703125 |
| 9 | `CAD4` | -13.65625 |

The largest logit is **8.53125 at digit 2**. Therefore, the predicted digit is **2** (argmax over the 10 logits).

## 6. Softmax probabilities

Softmax was applied to the decimal values decoded from your FP16 logits, using max-subtraction for numerical stability:

\[
p_i = \frac{e^{z_i-\max(z)}}{\sum_j e^{z_j-\max(z)}}\times 100\%
\]

| Digit | Logit | Probability |
|---:|---:|---:|
| 0 | 2.55273438 | 0.24398761% |
| 1 | -3.36523438 | 0.00065648772% |
| 2 | 8.53125 | 96.339441% |
| 3 | 3.95898438 | 0.99562179% |
| 4 | -20.671875 | 2.0000833e-11% |
| 5 | 3.953125 | 0.98980513% |
| 6 | 4.3046875 | 1.4067967% |
| 7 | -13.2578125 | 3.3184442e-08% |
| 8 | 0.220703125 | 0.023690786% |
| 9 | -13.65625 | 2.227898e-08% |

- **Most probable digit:** 2
- **Probability for digit 2:** 96.339441%
- Probabilities sum to approximately 100% (minor display rounding may affect the visible sum).

## 7. Clock-cycle report

The value recorded in `cycles_out.txt` is **6456**. This report treats that file's contents as the process cycle count; it does not independently verify how the testbench defines the start and end of the measured interval.

## 8. Evaluation and conclusions

1. **Bias-first behavior matches the supplied reference exactly:** all 8 hidden-layer FP16 words and all 10 output-layer FP16 words match bit-for-bit.
2. **Bias-last behavior differs slightly:** hidden neurons 5 and 6 differ by one or more FP16 ULPs; output logits at indices 0, 5, 7, and 8 differ. The absolute differences are small in decimal terms, though the exact bit patterns are not identical.
3. **Predicted class is stable in the supplied results:** digit 2 has the largest logit and a softmax probability of 96.339441% for your hardware output.
4. **Interpretation:** based on these files, your output matches the `first` reference rather than the `last` reference. This supports the bias-first implementation for the supplied test case. It does not by itself prove correctness across other inputs or all possible rounding cases.
5. **Latency:** the cycle-count file reports 6456 cycles. For a meaningful latency comparison across designs, use the same start/end event definitions and clock configuration.

