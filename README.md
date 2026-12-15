# Computer-Aided Design of Digital Systems

**University of Tehran** · Fall 2026 (پاییز ۱۴۰۵)

Three team projects explore how to implement and test digital systems. The first two build successive versions of a neural network accelerator. The third uses assembly programs and architectural snapshots to isolate faults in a pipelined processor.

## Computer assignments

| Assignment | Focus | Materials |
| --- | --- | --- |
| [CA1 · FP16 inference accelerator](CA1/) | Share one adder and one multiplier across two layers of a handwritten digit classifier. | [Assignment](CA1/Description/CA1-Assignment.pdf) · [Specification](CA1/Description/CA1-Specification.pdf) · [Design notes](CA1/Report/Design/) |
| [CA2 · Structural arithmetic and buffers](CA2/) | Build arithmetic units from logic cells, then integrate them into a digit classifier. | [Phase 1](CA2/Phase1/) · [Phase 2](CA2/Phase2/) |
| [CA3 · MIPS pipeline verification](CA3/) | Use 19 assembly programs to locate six faults and check the corrected processor. | [Phase 1](CA3/Phase1/) · [Phase 2](CA3/Phase2/) |

## Reading the projects

Open each phase separately. `Source` contains the runnable design and its test inputs. `Description` contains the brief and any starter files. `Report` collects the analysis and recorded outputs.

## Where to start

The [first accelerator](CA1/) produces ten scores in **6,456 cycles** for the supplied image. The largest score corresponds to digit 2. The [structural design](CA2/) shows how changing the arithmetic building blocks affects the implementation.

## Running the examples

Use Python 3 and Icarus Verilog for the first accelerator. The [pipeline regression suite](CA3/Phase2/) includes the original ModelSim and Questa automation.
