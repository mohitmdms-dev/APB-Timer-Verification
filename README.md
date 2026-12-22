# APB4 Timer/PWM Peripheral

This project implements a parameterizable APB4 Timer/PWM peripheral in SystemVerilog. I built this project to get hands-on experience with RTL design and later use it as a DUT for learning SystemVerilog and UVM based verification.

The design is verified with a self-checking directed testbench and a UVM environment (6 tests, scoreboard, functional coverage).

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
| 0x28 | ERR_CAPTURE | RC | Stores information about the first bus error (cleared on read) |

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
- The remaining folders hold the UVM environment. `tb/apb_pkg.sv` includes every class in compile order.

---

## Simple Testbench

`tb/tb_simple.sv` is a self-checking directed testbench (Icarus Verilog). It checks:

- Reset values and register write/read-back
- PWM duty cycle for several PERIOD/COMPARE values
- Unaligned write is ignored and logged in ERR_CAPTURE
- CFG lock bit is sticky

It prints PASS/FAIL per check and a final summary.

---

## Waveform

![GTKWave Result](docs/gtkwave_simple.png)

---

## UVM Environment

| Component | Role |
|---|---|
| `apb_seq_item` | One APB transfer, with constraints (aligned, mostly valid addresses, privileged+secure by default) |
| `apb_driver` | Drives SETUP/ACCESS phases through a clocking block, waits on PREADY |
| `apb_monitor` | Publishes every completed transfer (PSEL & PENABLE & PREADY) |
| `apb_scoreboard` | Predicts PSLVERR for every transfer and checks read-back of software-owned registers against a shadow copy |
| `apb_coverage` | Direction, address, PPROT, error, and direction x error cross |

| Test | What it checks |
|---|---|
| `register_test` | Reset values, write/read, PSTRB, PERIOD clamp, read-only COUNTER |
| `timer_test` | One-shot auto-disable, continuous counting, PWM mode |
| `reset_test` | SOFT_RST restarts the counter and self-clears |
| `error_test` | Unaligned, out-of-range, privilege and security errors; ERR_CAPTURE; CFG lock |
| `irq_test` | Interrupt flags, STATUS.irq, W1C clear |
| `random_test` | 50-200 constrained-random transfers checked by the scoreboard |

---

## Running the Simulation

```bash
cd sim
make simple                 # directed testbench on Icarus Verilog
make TEST=error_test        # one UVM test (Questa)
make regress                # all UVM tests (Questa)
```

Open waveform: `gtkwave simple_waves.vcd`

---

## Results

`tb_simple` (Icarus Verilog):

```
PASS: PERIOD reset value
PASS: SCRATCH write/read
PASS: PWM P=9 C=3  duty 3/10
PASS: PWM P=9 C=7  duty 7/10
PASS: PWM P=19 C=10  duty 10/20
PASS: Unaligned write ignored
PASS: ERR_CAPTURE = unaligned 0x1D
PASS: CFG lock is sticky

*** ALL CHECKS PASSED ***
```

UVM regression (Verilator 5.054, UVM 2017):

| Test | Transfers checked | Mismatches | Coverage | Result |
|---|---|---|---|---|
| register_test | 13 | 0 | 53.3% | PASS |
| timer_test | 11 | 0 | 53.3% | PASS |
| reset_test | 7 | 0 | 50.0% | PASS |
| error_test | 14 | 0 | 78.3% | PASS |
| irq_test | 16 | 0 | 55.0% | PASS |
| random_test | 170 | 0 | 85.0% | PASS |

---

## Future Work

- Cycle-accurate timer model in the scoreboard (counter, PWM and interrupt pins)
- Coverage closure to 100%

---

## Tools Used

- SystemVerilog, UVM
- Icarus Verilog, GTKWave
- Verilator (UVM simulation)
