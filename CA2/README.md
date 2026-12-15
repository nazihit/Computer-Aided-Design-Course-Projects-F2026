# From arithmetic cells to digit inference

[Computer-Aided Design of Digital Systems](../) · CA2 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The second accelerator project rebuilds the FP16 datapath from a small set of combinational and sequential cells. It separates block verification from the larger control and memory problem.

[Phase 1](Phase1/) · [Phase 2](Phase2/)

**Skills practiced** · Structural Verilog · Floating-point arithmetic · Cell counting · Integration testing

1. [Phase 1](Phase1/) tests the adder, multiplier and ping-pong buffer independently.
2. [Phase 2](Phase2/) integrates the blocks and compares three digit predictions. The [cell report](Phase2/Report/CA2-Phase2-Cell-Analysis.md) explains where cells are used and why the integrated arithmetic truncates results.

The portable simulation sources omit the original per-cell calls to Windows counting executables. The logic and the recorded cell analysis are retained. Compile each phase separately because the two versions reuse module names.
