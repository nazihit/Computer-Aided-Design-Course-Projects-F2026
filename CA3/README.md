# Finding six faults in a pipelined MIPS processor

[Computer-Aided Design of Digital Systems](../) · CA3 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

Nineteen short assembly programs test one behavior at a time. Each test specifies the expected register file and data memory, so a wrong branch or forwarded operand can be traced to a specific architectural change.

[Phase 1](Phase1/) · [Phase 2](Phase2/)

**Skills practiced** · Directed testing · MIPS assembly · Pipeline hazards · Regression testing

| RTL revision | Matching snapshots |
| --- | ---: |
| [Before debugging](Phase2/Source/Code_before_debug/) | 13 / 19 |
| [After debugging](Phase2/Source/Code_after_debug/) | 19 / 19 |

[Phase 1](Phase1/) records the observations made against the supplied opaque design. [Phase 2](Phase2/) includes readable RTL for both revisions, the [assembler](Phase2/Source/tools/Assembler.py) and the [test suite](Phase2/Source/tests/all%20tests/).

For a compact example, inspect [the load-to-zero test](Phase2/Source/tests/all%20tests/t07_load_to_zero/t07_load_to_zero.s). A load targeting register zero must not create a value that a later instruction can consume through forwarding.

## Reproduce a failure

The [regression guide](Phase2/) runs both RTL versions. For a single example, run `t07_load_to_zero` with Icarus Verilog. The original design leaves 9 in register 9. The corrected design leaves the expected 5.
