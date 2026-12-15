# Black-box pipeline tests

[Computer-Aided Design of Digital Systems](../../) · CA3 · Phase 1 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The first phase tests a processor through its instruction stream, register file and memory. The [observations](observations/) preserve the register and data-memory snapshots from the original simulation. Match each directory name to the [test sources and expected state](../Phase2/tests/all%20tests/).

[Assignment](Assignment.pdf) · [Report](Report.pdf) · [Results](results/) · [Observations](observations/)

**Skills practiced**  
Black-box testing · Assembly test design · Architectural state comparison

To assemble the example program with Python 3, run `python3 Assembler.py prog.s example.mem`. Each output line encodes one 32-bit instruction in hexadecimal.

The original course processor was distributed as protected ModelSim modules. This folder includes the [testbench](TopPipeline_tb.v) and recorded observations. For a runnable comparison, use the readable RTL in [Phase 2](../Phase2/).
