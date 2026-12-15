# Primitive Cell Usage Report

This report describes the functional role of each primitive cell (`c1`, `c2`, `s1`, and `s2`) in the main modules of the NN accelerator.

## 1. Multiplier (`fp16_mul`)

- **c1:** Used for partial-product generation, significand multiplication, exponent-related logic, special-value detection (NaN/Inf), normalization selection, and output-bit selection.
- **c2:** Used in exponent-result logic to select the appropriate exponent bits based on carry and normalization conditions.
- **s1 / s2:** Not used.

**Rounding:** In the first phase, rounding logic was included. In the current implementation, rounding has been removed and the product is truncated instead. This simplifies the design and reduces the required hardware modules.

## 2. Accumulator (`acc_unit` / `fp16_add`)

- **c1:** Used throughout the floating-point addition datapath, including exponent comparison, significand addition/subtraction, normalization, exponent adjustment, result selection, and special-value handling.
- **c2:** Used indirectly wherever the arithmetic implementation requires multi-condition selection.
- **s2:** Used for the accumulator register to store the intermediate accumulation result.
- **s1:** Not used.

**Rounding:** Similar to the multiplier, rounding was implemented in the first phase. The current implementation uses truncation instead of rounding to reduce hardware complexity and the number of required modules.

## 3. Register Files (`regfile16`, `row_reg7`, `bias_regs`)

- **c1:** Used for address decoding, write-enable logic, and read-data multiplexers.
- **c2:** Used where multi-condition selection is required by the control or selection logic.
- **s2:** Used for storing register entries, implementing write-enable behavior, and retaining register values across clock cycles.
- **s1:** Not used.

The register files use `s2` for sequential storage and `c1`-based logic for selecting the appropriate register and routing data.

## 4. Controller (`controller`)

- **c1:** Used for combinational control logic, including Boolean operations, multiplexers, enable generation, and control-signal generation.
- **c2:** Used for multi-condition logic and selection of control signals.
- **s2:** Used for FSM state registers, counters, flags, and other sequential control information.
- **s1:** Not used.

In particular, `s2` stores the controller states and counter-related information, while `c1` and `c2` implement the combinational logic that generates control signals.

## 5. ReLU (`relu16`)

- **c1:** Used for sign checking, exponent and fraction analysis, NaN detection, and output masking.
- **c2:** Not used.
- **s1 / s2:** Not used.

The ReLU implementation is entirely combinational and uses `c1`-based logic to determine whether the output should be zero or the original input.

## 6. Ping-Pong Buffer (`ping_pong_buffer`)

- **c1:** Used for Boolean operations, address-counter increment logic, bank selection, read/write enable generation, and bank-switching conditions.
- **c2:** Not used.
- **s2:** Used for storing data in both banks, maintaining read/write indices, storing the output register, and retaining the bank-selection and full-status flags.
- **s1:** Not used.

The buffer relies on `s2` for sequential storage and `c1` for its combinational control and selection logic.

---

## 7. Summary

| Module | c1 | c2 | s1 | s2 |
|---|---|---|---|---|
| Multiplier | Datapath and selection logic | Exponent selection | — | — |
| Accumulator | Floating-point addition logic | Conditional selection (where applicable) | — | Accumulator register |
| Register Files | Decoding and multiplexing | Conditional selection (where applicable) | — | Data storage |
| Controller | Combinational control logic | Multi-condition logic | — | States, counters, flags |
| ReLU | Detection and output masking | — | — | — |
| Ping-Pong Buffer | Counters and control logic | — | — | Banks, indices, status registers |

**Design note:** `c1` is primarily used for combinational logic and multiplexing, `c2` for multi-condition selection, and `s2` for sequential storage. `s1` is not used in the current implementations.