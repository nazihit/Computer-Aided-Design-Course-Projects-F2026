# FP16 neural network accelerator

[Computer-Aided Design of Digital Systems](../) · CA1 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

This Verilog design computes ten scores for a 28×28 grayscale digit. A fully connected layer maps 784 inputs to eight hidden activations, ReLU clips the negative values, and a second layer produces ten logits. Both layers share a multiplier and adder. The controller overlaps data movement and computation through two alternating buffer banks.

[Source](Source/) · [Assignment](Description/CA1-Assignment.pdf) · [Specification](Description/CA1-Specification.pdf) · [Results](Report/Results/) · [Design notes](Report/Design/)

**Skills practiced** · FP16 inference · RTL scheduling · SRAM packing · Double buffering

![Accelerator datapath and memory connections](Report/Design/Datapath.jpg)

## Simulate one inference

Start in `CA1/` in the repository.

```sh
cd Source/rtl
python3 pack_mem.py
iverilog -g2012 -s tb_accel_top -o inference.vvp *.v
vvp inference.vvp
```

[The packer](Source/rtl/pack_mem.py) groups seven FP16 words into each SRAM row. The [testbench](Source/rtl/tb_accel_top.v) writes hidden activations, logits and a cycle count. On the supplied image the run takes **6,456 cycles**. The largest logit corresponds to digit **2**. The hardware returns the scores, and the class is determined by comparing them.

Use [test.py](Source/rtl/test.py) with NumPy and Matplotlib for a software reference. The [design notes](Report/Design/) include the specification, controller diagram, intermediate AI-assisted planning and review notes, and [numeric evaluation](Report/Design/06_4_evaluator.md).

The [original model](Description/Model/) accompanies the text memories in `Source/rtl`. The [debug traces](Report/Results/DebugTraces/) record intermediate values in both layers.
