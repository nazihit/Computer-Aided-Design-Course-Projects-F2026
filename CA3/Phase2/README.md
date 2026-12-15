# MIPS pipeline regression suite

[Computer-Aided Design of Digital Systems](../../) · CA3 · Phase 2 · Team project · University of Tehran · Fall 2026 (پاییز ۱۴۰۵)

The [runner](Source/tools/run_tests.py) assembles the 19 programs, stages the same initial data memory for each run, simulates both RTL versions and compares their final state with the expected snapshots. It expects six failures in the first version and none in the revised version.

[Source](Source/) · [Assignment](Description/CA3-Phase2-Assignment.pdf) · [Report](Report/CA3-Phase2-Report.pdf) · [Results](Report/Results/)

**Skills practiced** · Python test automation · RTL simulation · Regression analysis

## Run the full suite

With Python 3.10+ and ModelSim or Questa's `vsim` on your path, run `python3 tools/run_tests.py` from [Source](Source/). The runner also accepts `--vsim` followed by the path to the simulator executable.

## Inspect a single case with Icarus Verilog

Start in `CA3/Phase2/` in the repository.

```sh
cd Source
iverilog -g2012 -s TopPipeline_tb -o pipeline.vvp Code_after_debug/*.v
cd "tests/all tests/t07_load_to_zero"
cp ../data50.mem .
vvp ../../../pipeline.vvp
```

Short-memory warnings are expected for these small programs. Inspect `actual_regfile.txt` and `actual_dmem.txt` against the corresponding `expected_*.txt` files. Compare hex words, ignoring simulator address comments. Register 9 should contain 5. With `Code_before_debug` it contains 9.

The [submitted snapshots](Report/Snapshots/) preserve the memory and register dumps for all 19 cases. The six failing cases cover shifts, a load into register zero, branches, control flushing, a load followed by `jr`, and the link written by `jalr`. Both RTL sets were also checked with Icarus Verilog against all 19 expected register and memory snapshots.
