# FP16 arithmetic and a double buffer

[Computer-Aided Design of Digital Systems](../../) · CA2 · Phase 1 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The [adder](Source/adder/) orders operands, aligns significands, adds or subtracts and normalizes the result. The [multiplier](Source/multiplier/) constructs partial products. The [buffer](Source/buffer/) alternates two register banks so a producer and consumer can access different banks.

[Source](Source/) · [Assignment](Description/CA2-Phase1-Assignment.pdf) · [Results](Report/Results/)

**Skills practiced** · Significand alignment · Partial products · Ping-pong buffering

Run each testbench from its own directory to isolate its primitive definitions. The following command uses Icarus Verilog.

Start in `CA2/Phase1/` in the repository.

```sh
cd Source/adder
iverilog -g2012 -s tb_fp16_add -o unit.vvp *.v
vvp unit.vvp
```

The adder passes 11 supplied cases. In `Source/multiplier/`, use `tb_fp16_mul` for 23 cases. In `Source/buffer/`, use `tb_ping_pong_buffer` to inspect bank selection and read/write timing. The buffer bench supplies stimulus and finishes without a numerical pass count.

The [cell counters](Description/CellCounters/) are the original instrumentation supplied for the lab. They are separate from the portable simulation. The [recorded counts](Report/Results/CellCounts/) cover all three blocks.
