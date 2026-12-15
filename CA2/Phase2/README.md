# Structural digit classifier

[Computer-Aided Design of Digital Systems](../../) · CA2 · Phase 2 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The [controller](rtl/controller.v) schedules reads from two SRAMs, coordinates the buffer banks and sequences the two fully connected layers. The [top-level bench](rtl/tb_accel_top.v) writes the hidden values, logits, cycle count and predicted digit.

[Assignment](Assignment.pdf) · [Cell analysis](report.md) · [Results](results/)

**Skills practiced**  
SRAM scheduling · Structural RTL · End-to-end inference testing

## Run the label-1 example

```sh
cd rtl
cp ../tests/sram_w.mem .
cp ../tests/label1/sram_x.mem .
iverilog -g2012 -s tb_accel_top -o classifier.vvp *.v */*.v
vvp classifier.vvp
cat prediction_out.txt
```

Replace the input file with `../tests/label2/sram_x.mem` or `../tests/label4/sram_x.mem` and rerun `vvp classifier.vvp`. The weights stay fixed. Each of the three supplied examples produced its expected label in 6,456 cycles. These are directed checks on individual images.

The [reference scripts](reference/) show the data layout. See the [datapath](Datapath.jpg), [state diagram](Controller.png) and [cell usage report](report.md) for implementation details.
