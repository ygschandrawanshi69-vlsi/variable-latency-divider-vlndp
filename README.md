# Variable Latency Non-Performing Divider (VLNPD)

**Author:** Yogesh Chandrawanshi  
**Program:** M.Tech. in VLSI System, National Institute of Technology (NIT) Tiruchirappalli  
**Timeline:** Oct 2025 – Jan 2026  
**GitHub:** [`ygschandrawanshi69-vlsi/variable-latency-divider-vlndp`](https://github.com/ygschandrawanshi69-vlsi/variable-latency-divider-vlndp)

---

## Overview

This repository implements a parameterized **32-bit Variable Latency Non-Performing Divider (`VLNPD_Std`)** in Verilog RTL with a shared **Leading Zero Detector (`CountLeadingZeros`)** and single-cycle edge-case bypass logic.

Conventional fixed-latency radix-2 non-performing dividers always consume `WIDTH` (`32`) clock cycles per unsigned division, wasting cycles scanning through strings of leading zeros in the partial remainder. By dynamically computing the optimal multi-bit skip shift **`S = L_R - L_D`** in hardware each cycle, `VLNPD_Std` skips redundant zero steps and achieves substantial average-case latency speedup while keeping hardware overhead compact.

---

## Architecture & Algorithm

![VLNPD_Std Hardware Architecture](docs/figures/vlndp_architecture.png)

### Key Design Features ([`rtl/VLNPD_Std.v`](rtl/VLNPD_Std.v) & [`rtl/CountLeadingZeros.v`](rtl/CountLeadingZeros.v))

1. **Shared 64-bit Leading Zero Detector (`CountLeadingZeros`)**  
   Time-multiplexed combinational MSB-to-LSB priority scan module:
   - During setup (`count == 0`): computes divisor leading zeros **`L_D`** on `{Divisor, {WIDTH{1'b0}}}`.
   - During iteration (`count > 0`): computes current partial-remainder register leading zeros **`L_R`** on `R[(2*WIDTH)-1:0]`.
2. **Dynamic Shift Calculation & Boundary Clamping**  
   Computes `shift_diff = L_R - L_D`, clamps minimum step to `1` (`actual_shift = (shift_diff <= 0) ? 1 : shift_diff`), and enforces loop bounds (`if ((count + actual_shift) > (WIDTH + 1)) actual_shift = (WIDTH + 1) - count`).
3. **Non-Performing Shifter & Subtractor**  
   Shifts `R_shifted = R << actual_shift` and evaluates `temp_sub = {1'b0, R_shifted[2*WIDTH-1:WIDTH]} - {1'b0, Divisor}`; updates the upper remainder slice only when non-negative (`!temp_sub[WIDTH]`).
4. **Single-Cycle Pre-Check Bypass Logic (`Cycles_Used = 1`)**  
   Resolves trivial/exceptional operands in a single cycle without entering the iterative loop:
   - `Divisor == 0` -> asserts `Division_Invalid = 1`, `Quotient = 0`, `Remainder = 0`
   - `Divisor == 1` -> `Quotient = Dividend`, `Remainder = 0`
   - `Divisor > Dividend` -> `Quotient = 0`, `Remainder = Dividend`
   - `Divisor == Dividend` -> `Quotient = 1`, `Remainder = 0`

---

## Repository Structure

```text
variable-latency-divider-vlndp/
├── rtl/
│   ├── VLNPD_Std.v                # Parameterized Variable Latency Non-Performing Divider
│   └── CountLeadingZeros.v        # Parameterized combinational Leading Zero Detector (CLZ)
├── tb/
│   └── NPD_Ultra_Smart_TB.v       # Self-checking testbench with behavioral golden model & cycle logger
├── scripts/
│   └── run_sim.sh                 # Automated Icarus Verilog simulation script
├── docs/
│   └── figures/                   # Architecture diagram, Vivado waveforms, cycle & utilization charts
├── .gitignore
└── README.md
```

---

## Verification & Latency Speedup

The self-checking testbench [`tb/NPD_Ultra_Smart_TB.v`](tb/NPD_Ultra_Smart_TB.v) validates small, large, and corner-case operands against Verilog golden `/` and `%` arithmetic.

### Run Simulation (Icarus Verilog)

```bash
chmod +x scripts/run_sim.sh
./scripts/run_sim.sh
```

### Verified Simulation Output (`iverilog 12.0`)

```text
------------------------------------------------------------
 Starting Variable Latency Divider (VLNPD) Verification
------------------------------------------------------------
PASS: 10 / 2          | Q=5          R=0 | Invalid=0 | Cycles: 3
PASS: 100 / 3         | Q=33         R=1 | Invalid=0 | Cycles: 4
PASS: 500 / 15        | Q=33         R=5 | Invalid=0 | Cycles: 4
PASS: 1147483648 / 2  | Q=573741824  R=0 | Invalid=0 | Cycles: 12
PASS: 2000000000 / 500| Q=4000000    R=0 | Invalid=0 | Cycles: 12
PASS: 2147483649 / 2  | Q=1073741824 R=1 | Invalid=0 | Cycles: 3
PASS: 1073741824 / 2  | Q=536870912  R=0 | Invalid=0 | Cycles: 3
PASS: 100 / 100       | Q=1          R=0 | Invalid=0 | Cycles: 1
PASS: 5 / 10          | Q=0          R=5 | Invalid=0 | Cycles: 1
PASS: 0 / 50          | Q=0          R=0 | Invalid=0 | Cycles: 1
PASS: 100 / 0         | Q=0          R=0 | Invalid=1 | Cycles: 1
PASS: 100 / 1         | Q=100        R=0 | Invalid=0 | Cycles: 1
------------------------------------------------------------
 Summary: PASS=12, FAIL=0
------------------------------------------------------------
```

![Execution Latency Comparison](docs/figures/vlndp_cycle_speedup.png)

### Simulation Waveform & Vivado Utilization Comparison

![VLNPD Vivado Waveform](docs/figures/sim_vlndp_waveform.png)

| Architecture | Slice / CLB LUTs | Flip-Flop Registers | Carry Chains | Typical 32-bit Latency |
| :--- | :---: | :---: | :---: | :---: |
| Standard Fixed-Latency Divider (`NPD_Std`) | `91` | `135` | — | Fixed `32` cycles |
| Proposed Variable-Latency Divider (`VLNPD_Std`) | `510` | `149` | `9` (`CARRY8`) | `1–12` cycles across tested cases |

**Fixed-Latency Baseline Utilization (`NPD_Std`)**
![Fixed Latency Utilization](docs/figures/vivado_util_fixed.png)

**Proposed VLNPD Utilization (`VLNPD_Std`)**
![VLNPD Utilization](docs/figures/vivado_util_vlndp.png)
