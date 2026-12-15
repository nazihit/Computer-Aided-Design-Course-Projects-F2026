# Computer-Aided Design of Digital Systems

**University of Tehran** · Fall 2026 (پاییز ۱۴۰۵)

Three team projects explore how to implement and test digital systems. The first two build successive versions of a neural network accelerator. The third uses assembly programs and architectural snapshots to isolate faults in a pipelined processor.

## Projects

| Project | What it does | Key skills |
| --- | --- | --- |
| [CA1 · FP16 inference accelerator](CA1/) | Share one adder and one multiplier across two layers of a handwritten digit classifier. | FP16 inference, RTL scheduling |
| [CA2 · Structural arithmetic and buffers](CA2/) | Build arithmetic units from logic cells, then integrate them into a digit classifier. | Structural Verilog, Floating-point arithmetic |
| [CA3 · MIPS pipeline verification](https://github.com/nazihit/MIPS-Pipeline-Verification) | Use 19 assembly programs to locate six faults and check the corrected processor. | Directed testing, MIPS assembly |

## Where to start

The [first accelerator](CA1/) produces ten scores in **6,456 cycles** for the supplied image. The largest score corresponds to digit 2. The [structural design](CA2/) shows how changing the arithmetic building blocks affects the implementation.

## Running the examples

Use Python 3 and Icarus Verilog for the first accelerator. The [pipeline regression suite](https://github.com/nazihit/MIPS-Pipeline-Verification/tree/main/Phase2) includes the original ModelSim and Questa automation.
