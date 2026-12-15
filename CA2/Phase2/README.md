# Structural digit classifier

[Computer-Aided Design of Digital Systems](../../) · CA2 · Phase 2 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The [controller](Source/rtl/controller.v) schedules reads from two SRAMs, coordinates the buffer banks and sequences the two fully connected layers. The [top-level bench](Source/rtl/tb_accel_top.v) writes the hidden values, logits, cycle count and predicted digit.

[Source](Source/) · [Assignment](Description/CA2-Phase2-Assignment.pdf) · [Cell analysis](Report/CA2-Phase2-Cell-Analysis.md) · [Results](Report/Results/)

**Skills practiced** · SRAM scheduling · Structural RTL · End-to-end inference testing

## Run the label-1 example

Start in `CA2/Phase2/` in the repository.

```sh
cd Source/rtl
cp ../tests/sram_w.mem .
cp ../tests/label1/sram_x.mem .
iverilog -g2012 -s tb_accel_top -o classifier.vvp *.v */*.v
vvp classifier.vvp
cat prediction_out.txt
```

Replace the input file with `../tests/label2/sram_x.mem` or `../tests/label4/sram_x.mem` and rerun `vvp classifier.vvp`. The weights stay fixed. All three supplied images produced their expected labels in 6,456 cycles each.

The [reference scripts](Source/reference/) show the data layout. See the [datapath](Report/Datapath.jpg), [state diagram](Report/Controller.png) and [cell usage report](Report/CA2-Phase2-Cell-Analysis.md) for implementation details.

The [starter bench](Description/Starter/TB.v) is provided for comparison. See the [recorded cell counts](Report/Results/CellCounts/) and [reference traces](Report/Results/DebugTraces/) for the integrated design.
