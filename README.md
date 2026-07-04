# APB4 Timer/PWM Peripheral

This project implements a parameterizable APB4 Timer/PWM peripheral in SystemVerilog. I built this project to get hands-on experience with RTL design and later use it as a DUT for learning SystemVerilog and UVM based verification.

The RTL is complete and I'm currently developing the UVM verification environment.

---

## Features

- APB4 slave interface
- Configurable data, address and timer widths
- Configurable wait states using `PREADY`
- Support for byte writes using `PSTRB`
- Three timer modes
  - One-shot
  - Continuous
  - PWM
- Programmable prescaler
- Interrupt generation
- Error reporting through `PSLVERR`
- Privilege and security checking using `PPROT`

---

## Register Map

| Offset | Register | Access | Description |
|---------|----------|--------|-------------|
| 0x00 | CONTROL | RW | Timer enable, mode selection and software reset |
| 0x04 | STATUS | RO | Current timer status |
| 0x08 | PERIOD | RW | Timer period |
| 0x0C | COMPARE | RW | Compare value |
| 0x10 | COUNTER | RO | Current counter value |
| 0x14 | IRQ_ENABLE | RW | Interrupt enable bits |
| 0x18 | IRQ_STATUS | W1C | Interrupt status |
| 0x1C | SCRATCH | RW | General purpose register |
| 0x20 | PRESCALER | RW | Clock divider |
| 0x24 | CFG | RW/WP | Protected configuration register |
| 0x28 | ERR_CAPTURE | RC | Stores information about the latest bus error |

---

## Directory Structure

```
rtl/
tb/
sim/
agents/
coverage/
env/
scoreboard/
sequence_item/
sequences/
tests/
```

- `rtl/` contains the APB4 peripheral.
- `tb/` contains a simple directed testbench.
- The remaining folders are for the UVM environment which is currently under development.

---

## Simple Testbench

Before starting the UVM environment, I wrote a simple SystemVerilog testbench to verify the basic functionality of the RTL.

The testbench currently checks:

- Reset behavior
- APB write transactions
- Register programming
- Random PERIOD and COMPARE values
- Invalid address access
- Basic timer operation

Simulation is done using **Icarus Verilog** and the waveforms are viewed in **GTKWave**.

---

## Waveform

![GTKWave Result](docs/gtkwave_simple.png)

The waveform above shows successful APB write transactions to the PERIOD, COMPARE and CONTROL registers. After enabling the timer, the programmed values can be seen inside the DUT, confirming that the APB interface is working as expected.

---

## Running the Simulation

Compile

```bash
iverilog -g2012 \
-o simple_sim.vvp \
rtl/apb_slave.sv \
tb/tb_simple.sv
```

Run

```bash
vvp simple_sim.vvp
```

Open waveform

```bash
gtkwave simple_waves.vcd
```

---

## Tools Used

- SystemVerilog
- Icarus Verilog
- GTKWave
- VS Code

---

## Work in Progress

I'm currently building a complete UVM testbench for this design, including:

- APB agent
- Driver
- Monitor
- Sequences
- Scoreboard
- Functional coverage
- Constrained random testing