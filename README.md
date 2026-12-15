# Computer-Aided Design of Digital Systems

**University of Tehran** · Fall 2026 (پاییز ۱۴۰۵) · Team projects · Verilog and Python

We built two versions of a neural network accelerator and used directed assembly tests to debug a pipelined MIPS processor.

## From pixels to digit predictions

![Three 28 by 28 test images alongside their ten class scores. The largest scores predict 1, 2 and 4.](CA2/Phase2/Report/digit-predictions.png)

The [structural accelerator](CA2/Phase2/) classified all three supplied digits correctly in **6,456 cycles per image**. The images come from the [packed FP16 inputs](CA2/Phase2/Source/tests/). Each chart shows the [ten recorded scores](CA2/Phase2/Report/Results/tests/) on a shared scale. Green marks the predicted class.

## Pipeline verification

The [MIPS test suite](CA3/Phase2/) compares registers and data memory against expected values after each assembly program. The original pipeline passed **13 of 19** tests. After six fixes, **all 19 passed**.

[One test](CA3/Phase2/Source/tests/all%20tests/t07_load_to_zero/t07_load_to_zero.s) loads into register zero. The next instruction adds that register to 5. The original pipeline produced 9, while the corrected pipeline produced the expected 5. [Run this case](CA3/Phase2/#inspect-a-single-case-with-icarus-verilog) · [Compare the snapshots](CA3/Phase2/Report/Snapshots/)

## Computer assignments

| Assignment | Focus | Materials |
| --- | --- | --- |
| [CA1 · FP16 inference accelerator](CA1/) | Share one adder and one multiplier across two layers of a handwritten digit classifier. | [Assignment](CA1/Description/CA1-Assignment.pdf) · [Specification](CA1/Description/CA1-Specification.pdf) · [Design notes](CA1/Report/Design/) |
| [CA2 · Structural arithmetic and buffers](CA2/) | Build arithmetic units from logic cells, then integrate them into a digit classifier. | [Phase 1](CA2/Phase1/) · [Phase 2](CA2/Phase2/) |
| [CA3 · MIPS pipeline verification](CA3/) | Use 19 assembly programs to locate six faults and check the corrected processor. | [Phase 1](CA3/Phase1/) · [Phase 2](CA3/Phase2/) |

## Run an example

Start with the [first accelerator](CA1/) using Python 3 and Icarus Verilog. The [second design](CA2/Phase2/) uses structural arithmetic and the same trained weights for all three examples. The [pipeline guide](CA3/Phase2/) includes an Icarus example and the ModelSim or Questa regression runner.

Each phase keeps code and inputs in `Source`, briefs and starter files in `Description`, and analysis and results in `Report`.
