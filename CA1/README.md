# FP16 neural network accelerator

[Computer-Aided Design of Digital Systems](../) · CA1 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

This Verilog design computes ten scores for a 28×28 grayscale digit. A fully connected layer maps 784 inputs to eight hidden activations, ReLU clips the negative values, and a second layer produces ten logits. Both layers share a multiplier and adder. The controller overlaps data movement and computation through two alternating buffer banks.

[Assignment](Assignment.pdf) · [Specification](Specification.pdf) · [Results](results/) · [Design notes](design/)

**Skills practiced**  
FP16 inference · RTL scheduling · SRAM packing · Double buffering

![Accelerator datapath and memory connections](design/Datapath.jpg)

## Simulate one inference

```sh
cd rtl
python3 pack_mem.py
iverilog -g2012 -s tb_accel_top -o inference.vvp *.v
vvp inference.vvp
```

[The packer](rtl/pack_mem.py) groups seven FP16 words into each SRAM row. The [testbench](rtl/tb_accel_top.v) writes hidden activations, logits and a cycle count. On the supplied image the run takes **6,456 cycles**. The largest logit corresponds to digit **2**. The hardware returns the scores, and the class is determined by comparing them.

Use [test.py](rtl/test.py) with NumPy and Matplotlib for a software reference. The [design notes](design/) include the specification, controller diagram, intermediate AI-assisted planning and review notes, and [numeric evaluation](design/06_4_evaluator.md).
