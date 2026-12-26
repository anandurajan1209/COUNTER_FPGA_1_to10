# FPGA decimal counter

A 100 MHz clock drives two multiplexed seven-segment display banks and four LEDs. The right count runs from 1 through 10. Each rollover increments the left count, which also appears in binary on the LEDs.

## What you should see

| Ticks elapsed | Left display | Right display | LEDs |
| ---: | --- | --- | --- |
| 0 | Blank | 1 | `0000` |
| 9 | Blank | 10 | `0000` |
| 10 | 1 | 1 | `0001` |
| 99 | 9 | 10 | `1001` |
| 100 | Completion message across both banks | | `1010` |

The final message holds until a new press of BTN3. The reset input passes through a two-stage synchronizer and must stay stable for `DEBOUNCE_CYCLES` clocks on both press and release. Holding the button produces one reset.

## Timing

The default `TICK_CYCLES` is 33,333,333, giving approximately **3 ticks per second** at 100 MHz. Set it to 100,000,000 for one tick per second. The default debounce interval is 1,000,000 clocks (10 ms). Both parameters must be positive.

## Run the simulation

With Verilator 5 and a C++ build toolchain, run these commands from the repository root.

```sh
verilator --binary --timing --top-module tb_counter code.v tb_counter.sv
./obj_dir/Vtb_counter
```

[tb_counter.sv](tb_counter.sv) shortens both intervals for simulation. It checks a short button glitch, all 100 count transitions, the final hold, reset and a held button. A successful run prints `PASS: counter`.

## Use in Vivado

Add [code.v](code.v) as a design source and select `top`. Add [constraints.xdc](constraints.xdc) after comparing the clock, button, LED, voltage and display assignments with your board schematic. The anode and segment outputs are active low. Keep the testbench in simulation sources only.
