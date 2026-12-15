# 02_partitioning

## Overview

The design is split into a controller and a datapath. The controller
handles sequencing and control signals, while the datapath contains the
memories, arithmetic units, buffer, and registers.

The top-level module is `accel_top`. It connects `controller` and
`datapath`. The controller sends control signals to the datapath and
receives memory and buffer status. The top-level outputs are `done` and
the ten FP16 output values, available in parallel as `logits`.

The network has one hidden layer with 8 values and an output layer with
10 values. The design uses one FP16 multiplier and one FP16 adder,
shared across both layers. There is no softmax or predicted-digit
output.

## Module connections

-   `accel_top` instantiates `controller` and `datapath`.
-   `datapath` instantiates both SRAMs, the row registers, bias
    registers, multiplier, ping-pong buffer, accumulator, ReLU unit, and
    the hidden/output register files.
-   The weight SRAM feeds the weight row register and bias registers.
    The input SRAM feeds the input row register.
-   The weight value goes to one multiplier input. The other input comes
    from the image data in Layer 1 or the hidden register file in Layer
    2.
-   The multiplier result goes to the ping-pong buffer. For padding
    entries in Layer 2, the buffer receives zero instead.
-   The ping-pong buffer output and selected bias feed the shared
    accumulator.
-   In Layer 1, the accumulator result passes through ReLU and is stored
    in the hidden register file. In Layer 2, the result is stored
    directly in the output register file.
-   The output register file drives `logits`.
-   The datapath returns `w_rd_valid`, `pp_full`, and `pp_empty` to the
    controller.
-   The controller controls memory requests, layer selection, buffer
    reads and writes, accumulation, and register-file writes.

## Verilog module headers

Each module should be saved in a `.v` file with the same name as the
module. Use Verilog-2005 syntax.

### `fp16_mul.v`

``` verilog
module fp16_mul (
    input  [15:0] a,
    input  [15:0] b,
    output [15:0] y
);
endmodule
```

### `fp16_add.v`

``` verilog
module fp16_add (
    input  [15:0] a,
    input  [15:0] b,
    output [15:0] y
);
endmodule
```

### `sram.v`

``` verilog
module sram #(
    parameter DEPTH = 919,
    parameter ADDR_W = 10,
    parameter INIT_FILE = "sram_w.mem"
) (
    input                   clk,
    input                   rst,
    input                   rd_en,
    input      [ADDR_W-1:0] rd_addr,
    output reg              rd_valid,
    output reg [111:0]      rd_data
);
endmodule
```

The weight and input SRAMs use different depth and address-width
parameters, and each is initialized from its own memory file.

### `row_reg7.v`

``` verilog
module row_reg7 (
    input          clk,
    input          rst,
    input          load,
    input  [111:0] d,
    input  [2:0]   lane,
    output [15:0]  q
);
endmodule
```

Two instances are used: one for weight rows and one for input rows.

### `bias_regs.v`

``` verilog
module bias_regs (
    input          clk,
    input          rst,
    input          load,
    input  [1:0]   load_row,
    input  [111:0] d,
    input  [4:0]   sel,
    output [15:0]  q
);
endmodule
```

### `regfile16.v`

``` verilog
module regfile16 #(
    parameter N = 8,
    parameter IDX_W = 3
) (
    input                  clk,
    input                  rst,
    input                  we,
    input      [IDX_W-1:0] wr_idx,
    input      [15:0]      wr_data,
    input      [IDX_W-1:0] rd_idx,
    output     [15:0]      rd_data,
    output     [16*N-1:0]  all_q
);
endmodule
```

Use one instance for the 8 hidden values and another for the 10 output
values. The output register file connects to `logits`.

### `ping_pong_buffer.v`

``` verilog
module ping_pong_buffer (
    input          clk,
    input          rst,
    input          wr_en,
    input          rd_en,
    input  [15:0]  din,
    output reg [15:0] dout,
    output wire    full,
    output wire    empty,
    output reg     sel
);
endmodule
```

The buffer has two banks of seven 16-bit words. Its read and write
pointers are internal. The controller uses the status outputs to
coordinate transfers.

### `acc_unit.v`

``` verilog
module acc_unit (
    input           clk,
    input           rst,
    input           en,
    input           first,
    input  [15:0]   bias,
    input  [15:0]   addend,
    output reg [15:0] acc
);
endmodule
```

This module contains the shared accumulator and the only `fp16_add`
instance.

### `relu16.v`

``` verilog
module relu16 (
    input  [15:0] x,
    output [15:0] y
);
endmodule
```

### `controller.v`

``` verilog
module controller (
    input           clk,
    input           rst,
    input           start,
    input           w_rd_valid,
    input           pp_full,
    input           pp_empty,
    output reg      w_rd_en,
    output reg [9:0] w_rd_addr,
    output reg      x_rd_en,
    output reg [6:0] x_rd_addr,
    output reg      bias_load,
    output reg [1:0] bias_load_row,
    output reg [4:0] bias_idx,
    output reg      sel_l2,
    output reg [2:0] mul_lane,
    output reg [2:0] hid_rd_idx,
    output reg      pp_wr_en,
    output reg      pp_wr_zero,
    output reg      pp_rd_en,
    output reg      acc_en,
    output reg      acc_first,
    output reg      hid_we,
    output reg [2:0] hid_wr_idx,
    output reg      out_we,
    output reg [3:0] out_wr_idx,
    output reg      done
);
endmodule
```

### `datapath.v`

``` verilog
module datapath #(
    parameter W_INIT_FILE = "sram_w.mem",
    parameter X_INIT_FILE = "sram_x.mem"
) (
    input           clk,
    input           rst,
    input           w_rd_en,
    input  [9:0]    w_rd_addr,
    input           x_rd_en,
    input  [6:0]    x_rd_addr,
    input           bias_load,
    input  [1:0]    bias_load_row,
    input  [4:0]    bias_idx,
    input           sel_l2,
    input  [2:0]    mul_lane,
    input  [2:0]    hid_rd_idx,
    input           pp_wr_en,
    input           pp_wr_zero,
    input           pp_rd_en,
    input           acc_en,
    input           acc_first,
    input           hid_we,
    input  [2:0]    hid_wr_idx,
    input           out_we,
    input  [3:0]    out_wr_idx,
    output          w_rd_valid,
    output          pp_full,
    output          pp_empty,
    output [159:0]  logits
);
endmodule
```

### `accel_top.v`

``` verilog
module accel_top #(
    parameter W_INIT_FILE = "sram_w.mem",
    parameter X_INIT_FILE = "sram_x.mem"
) (
    input           clk,
    input           rst,
    input           start,
    output          done,
    output [159:0]  logits
);
endmodule
```

## Build notes

-   Use one `fp16_mul` and one `fp16_add` in the full design.
-   Keep the hidden values and final outputs in separate register files.
-   Keep the ping-pong buffer interface fixed at seven words per block.
-   The detailed timing and controller state transitions are defined
    separately in `03_spec.md`.
