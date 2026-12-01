# Traffic Signal Controller and Pedestrian Safety

A Verilog-based FPGA traffic-light controller for the **Digilent Basys 3 (Artix-7)** board, targeting **Xilinx Vivado 2025.2**.

## Features

- Finite-state-machine (FSM) control for a two-road intersection.
- North/South and East/West red, yellow, and green outputs.
- Pedestrian push-button request with two-flop synchronization and debounce.
- Pedestrian request is latched and served at a safe point in the traffic cycle.
- All-red transition intervals before changing right-of-way.
- WALK / DON'T WALK indicators, including a flashing WALK phase.
- Four-digit seven-segment display showing the remaining seconds.
- Basys 3 XDC pin constraints.
- Simulation testbench.

## Hardware

- Board: Digilent Basys 3
- FPGA: XC7A35T-1CPG236C (Artix-7)
- Clock: 100 MHz onboard oscillator
- Reset: Center button (`btnC`), active-high
- Pedestrian request: Up button (`btnU`), active-high

## LED mapping

| Basys 3 LED | Meaning |
|---|---|
| LED0 | North/South Red |
| LED1 | North/South Yellow |
| LED2 | North/South Green |
| LED3 | East/West Red |
| LED4 | East/West Yellow |
| LED5 | East/West Green |
| LED6 | Pedestrian DON'T WALK |
| LED7 | Pedestrian WALK |
| LED8–LED15 | Reserved |

The seven-segment display shows the seconds remaining in the current state. The two leftmost digits are zero.

## Traffic sequence

1. North/South Green — 10 seconds
2. North/South Yellow — 3 seconds
3. All Red — 1 second
4. East/West Green — 10 seconds
5. East/West Yellow — 3 seconds
6. If a pedestrian request is pending: All Red is maintained for 1 second, then the pedestrian WALK phase runs for 7 seconds, followed by a 3-second flashing WALK phase.
7. All Red — 1 second, then return to North/South Green.

A request received during a vehicle phase is stored and served at the next safe pedestrian service point. Vehicle directions are never intentionally given green simultaneously.

## Repository structure

```text
traffic-signal-controller-pedestrian-safety/
├── src/
│   ├── traffic_signal_controller.v
│   ├── button_debounce.v
│   └── seven_segment_countdown.v
├── sim/
│   └── tb_traffic_signal_controller.v
├── constraints/
│   └── basys3.xdc
├── scripts/
│   └── create_project.tcl
└── README.md
```

## Open in Vivado 2025.2

### Option A — GUI

1. Open Vivado 2025.2.
2. Select **Create Project**.
3. Choose RTL Project and add the three Verilog files from `src/`.
4. Select the Basys 3 board, or the part `xc7a35tcpg236-1`.
5. Add `constraints/basys3.xdc` as a constraints file.
6. Set `traffic_signal_controller` as the design top.
7. Run **Run Synthesis**, then **Run Implementation**, then **Generate Bitstream**.
8. Connect the Basys 3 board over USB, open Hardware Manager, and program the FPGA.

### Option B — Tcl script

From the repository root, run:

```bash
vivado -mode batch -source scripts/create_project.tcl
```

If the Basys 3 board files are not installed, remove the `set_property board_part ...` line from the Tcl script; the FPGA part is already specified in `create_project`.

## Simulation

In Vivado:

1. Add `sim/tb_traffic_signal_controller.v` to the Simulation Sources.
2. Set `tb_traffic_signal_controller` as the simulation top.
3. Run **Run Behavioral Simulation**.
4. Inspect the `state`, `seconds_left`, `pedestrian_pending`, and LED signals in the waveform.

The testbench uses a reduced clock-frequency parameter to accelerate the one-second timer. For a hardware build, the default 100 MHz parameter is used.

## Important implementation note

This is an educational FPGA demonstration. It is not a certified road-traffic controller and must not be connected to real traffic infrastructure. Verify pin assignments against the exact Basys 3 board revision and run synthesis, implementation, timing checks, and on-board tests before demonstrating it.

## License

MIT License — see `LICENSE`.
