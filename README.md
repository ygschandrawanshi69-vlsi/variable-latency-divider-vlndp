# Variable Latency Non-Performing Divider (VLNPD)

[![RTL Simulation & Lint CI](https://github.com/ygschandrawanshi69-vlsi/variable-latency-divider-vlndp/actions/workflows/ci.yml/badge.svg)](https://github.com/ygschandrawanshi69-vlsi/variable-latency-divider-vlndp/actions/workflows/ci.yml)

**Author:** Yogesh Chandrawanshi  
**Program:** M.Tech. in VLSI System, National Institute of Technology (NIT) Tiruchirappalli  
**Timeline:** Oct 2025 – Jan 2026  
**Repository:** [`ygschandrawanshi69-vlsi/variable-latency-divider-vlndp`](https://github.com/ygschandrawanshi69-vlsi/variable-latency-divider-vlndp)

---

## Overview

A parameterized, synthesizable **32-bit Variable Latency Non-Performing Divider (`VLNPD_Std`)** in Verilog RTL with a shared **Leading Zero Detector (`CountLeadingZeros`)**, single-cycle trivial-operand bypass logic, and a head-to-head **fixed-latency baseline (`NPD_Std_Baseline`)** benchmark suite.

While a standard 32-bit radix-2 non-performing divider consumes a fixed `33` cycles regardless of operand values, `VLNPD_Std` skips strings of leading zeros in the partial remainder using dynamic shift computation **`S = L_R - L_D`**, achieving a **4.95x average speedup** across 112 verified directed and randomized 32-bit test vectors with **0 Verilator `-Wall` warnings**.

---

## Architecture & Algorithm

![VLNPD_Std Hardware Architecture](docs/figures/vlndp_architecture.png)

### Key Modules

| Module | File | Description |
| :--- | :--- | :--- |
| `VLNPD_Std` | [`rtl/VLNPD_Std.v`](rtl/VLNPD_Std.v) | Variable-latency divider with separate combinational datapath (`S = L_R - L_D`, barrel shift, non-performing subtract) and sequential control + 4 single-cycle pre-checks |
| `CountLeadingZeros` | [`rtl/CountLeadingZeros.v`](rtl/CountLeadingZeros.v) | Parameterized `2*WIDTH`-bit combinational priority-scan CLZ block time-shared between `L_D` (setup) and `L_R` (iterations) |
| `NPD_Std_Baseline` | [`rtl/NPD_Std_Baseline.v`](rtl/NPD_Std_Baseline.v) | Fixed `WIDTH+1`-cycle baseline divider included for direct cycle-count comparison |
| `NPD_Ultra_Smart_TB` | [`tb/NPD_Ultra_Smart_TB.v`](tb/NPD_Ultra_Smart_TB.v) | Self-checking co-simulation testbench validating both dividers against golden `/` & `%` arithmetic |

### Single-Cycle Pre-Check Optimizations (`Cycles_Used = 1`)
- `Divisor == 0` -> flags `Division_Invalid = 1`, `Quotient = 0`, `Remainder = 0`
- `Divisor == 1` -> returns `Quotient = Dividend`, `Remainder = 0`
- `Divisor > Dividend` -> returns `Quotient = 0`, `Remainder = Dividend`
- `Divisor == Dividend` -> returns `Quotient = 1`, `Remainder = 0`

---

## Verification & Measured Cycle Speedup

### Run Simulation & Lint Locally

```bash
chmod +x scripts/run_sim.sh
./scripts/run_sim.sh

# Or via Makefile:
make sim
make lint
```

### Verified Output (`112` Directed + Randomized 32-bit Vectors)

```text
PASS: 10 / 2          | Q=5          R=0 | VLNPD=3  cyc vs Fixed=33 cyc
PASS: 100 / 3         | Q=33         R=1 | VLNPD=4  cyc vs Fixed=33 cyc
PASS: 500 / 15        | Q=33         R=5 | VLNPD=4  cyc vs Fixed=33 cyc
PASS: 1147483648 / 2  | Q=573741824  R=0 | VLNPD=12 cyc vs Fixed=33 cyc
PASS: 2000000000 / 500| Q=4000000    R=0 | VLNPD=12 cyc vs Fixed=33 cyc
PASS: 2147483649 / 2  | Q=1073741824 R=1 | VLNPD=3  cyc vs Fixed=33 cyc
PASS: 1073741824 / 2  | Q=536870912  R=0 | VLNPD=3  cyc vs Fixed=33 cyc
PASS: 100 / 100       | Q=1          R=0 | VLNPD=1  cyc vs Fixed=33 cyc
PASS: 5 / 10          | Q=0          R=5 | VLNPD=1  cyc vs Fixed=33 cyc
PASS: 0 / 50          | Q=0          R=0 | VLNPD=1  cyc vs Fixed=33 cyc
PASS: 100 / 0         | Q=0          R=0 | VLNPD=1  cyc vs Fixed=33 cyc
PASS: 100 / 1         | Q=100        R=0 | VLNPD=1  cyc vs Fixed=33 cyc
=================================================================
 Verification Summary: PASS=112, FAIL=0
 Cycles Stats (All 112 tests):
   Fixed Baseline Avg : 33.00 cycles
   VLNPD_Std Avg      : 6.66 cycles (min=1, max=16)
   Measured Speedup   : 4.95x
=================================================================
```

![VLNPD_Std vs Fixed Baseline Benchmark](docs/figures/vlndp_cycle_speedup.png)

### Vivado Waveform & FPGA Resource Comparison

![VLNPD Vivado Waveform](docs/figures/sim_vlndp_waveform.png)

| Architecture | Slice / CLB LUTs | Flip-Flop Registers | Carry Chains | Avg 32-bit Latency (112 Vectors) |
| :--- | :---: | :---: | :---: | :---: |
| Fixed-Latency Baseline (`NPD_Std_Baseline`) | `91` | `135` | — | `33.00` cycles |
| Proposed Variable-Latency (`VLNPD_Std`) | `510` | `149` | `9` (`CARRY8`) | `6.66` cycles (**4.95x faster**) |

<details>
<summary>Vivado Synthesis Utilization Reports</summary>

![Fixed Utilization](docs/figures/vivado_util_fixed.png)
![VLNPD Utilization](docs/figures/vivado_util_vlndp.png)

</details>
