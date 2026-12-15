# 01_context

## Project goal

Design a synthesizable Verilog hardware accelerator that runs a small,
fixed neural network on one grayscale image and produces ten output
scores.

The network has two fully connected layers: - A hidden layer with 8
neurons, followed by ReLU activation. - An output layer with 10
neurons. - The hardware returns the ten output scores in parallel. It
does not need to choose a predicted class or calculate softmax.

## Hardware architecture

-   Reuse one FP16 multiplier and one FP16 adder for the entire network.
    Both units are combinational, with results stored by sequential
    logic.
-   Use the same arithmetic datapath for both layers.
-   Store the 8 hidden-layer results until the output layer has
    finished.
-   Store the 10 final scores in a separate register bank so they are
    available in parallel.
-   Use SRAMs for the network weights, biases, and input image. Their
    contents are loaded from memory files at initialization.
-   The SRAM data is organized into rows containing seven 16-bit values.
-   Use a two-bank ping-pong buffer to move data between memory and the
    processing logic. Each bank holds seven 16-bit words.
-   Every buffer block must contain seven words. For the final
    output-layer block, unused lanes are filled with zero and must not
    affect the accumulated result.

## Data processing and control

-   Process the first layer one neuron at a time, accumulating its
    weighted input values and then applying ReLU.
-   After all eight hidden values are ready, process the ten output
    neurons and store their results.
-   Preserve the order of the input data and arithmetic operations so
    the results match the provided reference model.
-   The controller must account for SRAM read latency and the registered
    output of the ping-pong buffer.
-   The buffer must support reading from one bank while writing to the
    other, including when a read and write finish at the same time.
-   A new run begins when the controller accepts a start request. It
    finishes after all ten output scores have been stored.
-   Biases are loaded again for each run.

## Verilog requirements

-   Use Verilog-2005, compatible with ModelSim Intel FPGA Starter
    Edition 20.1.
-   Use one rising-edge clock and a synchronous, active-high reset.
-   Use nonblocking assignments for sequential logic and blocking
    assignments for combinational logic.
-   Avoid inferred latches, simulation delays, and non-synthesizable
    debug statements in the RTL.
-   Put each module in its own `.v` file, using matching module and file
    names.
-   Memory initialization from files is allowed in the SRAM modules.
-   All control and data registers reset to zero. SRAM contents are
    initialized from their memory files and are not cleared by reset.

## Verification

-   Compare all ten final output values against the provided expected
    results, bit for bit.
-   Check that completion is asserted only after the output values have
    been stored and remains valid until the next run starts.
-   Intermediate reference files may be used for debugging.
-   Keep the implementation efficient; the expected run time is roughly
    6,450 clock cycles per image.

## Out of scope

The project does not include training, softmax, predicted-class
selection, a digit output, runtime image loading, a bus interface, clock
gating, or floating-point exception flags.
