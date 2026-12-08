# 5G NR Gold Sequence Generator: RTL to GDSII (SKY130A, OpenLane 2)

Open-source RTL-to-GDSII implementation of the 3GPP TS 38.211 section 5.2.1 Gold sequence (Nc = 1600), used for
scrambling and for DM-RS, CSI-RS, PT-RS and SRS reference signal generation.

## Architecture
- Two 31-bit LFSRs (x1, x2), unrolled to 2 sequence bits per clock (one QPSK symbol per clock)
- 800-clock warm-up after `load` (1600 positions), then `ready` goes high
- QPSK sign outputs `qpsk_i` / `qpsk_q`; DM-RS `c_init` helper module (simulation / SoC use)

## Verification
Self-checking testbench against an independent bit-serial reference model: 6 corner-case seeds, random stalls,
reload during warm-up, 300 DM-RS c_init values. A Python model (`model/gold_model.py`) also checks the RTL
algorithm against the spec for 202 seeds.

Result: `PASS: 3072 output pairs and 300 DM-RS c_init values checked, 0 errors`

![waveform](images/waveform.png)

## Physical design results (OpenLane 2.3.10, SKY130A, 10 ns clock)
| Metric | Result |
|---|---|
| Instances | 584 |
| Instance area | 5,021 um2 |
| Die area | 15,813 um2 |
| Setup slack (worst corner: max_ss_100C_1v60, slow) | +3.92 ns |
| Hold slack (worst corner: min_ff_n40C_1v95, fast) | +0.109 ns |
| Total power | about 0.84 mW |
| DRC / LVS / antenna | 0 / 0 / 0 |

Flow: Yosys synthesis, floorplan, placement, CTS, global and detailed routing, fill, STA, Magic and KLayout DRC, Netgen LVS, antenna check.

![layout](images/layout.png)

## Architecture trade-offs (calculated from the design equations, not measured)
| | Bit-serial | This design | 8 bits/clk | Jump-ahead |
|---|---|---|---|---|
| Bits per clock | 1 | 2 | 8 | 2 to 32 |
| Warm-up | 1600 clk | 800 clk | 200 clk | 1 clk |
| Feedback XORs | 4 | 8 | 32 | 360 extra for the jump |

## Repository layout
- `src/nr_gold_gen.v`: top module (goes to GDSII)
- `src/nr_dmrs_cinit.v`: DM-RS c_init helper
- `tb/tb_nr_gold_gen.v`: self-checking testbench
- `model/gold_model.py`: Python golden model
- `config.json`: OpenLane 2 configuration
- `results/`: GDSII, metrics.json, summary.md, synthesis report, netlist, simulation log
- `scripts/`: waveform plot, layout render, summary
- `run_sim.sh`, `run_flow.sh`: one-command simulation and RTL-to-GDSII

## Reproduce
```bash
./run_sim.sh
# inside the OpenLane nix shell:
./run_flow.sh
klayout results/nr_gold_gen.gds
```

## Limits
Standalone block, not a full chip (no pads, block-level IR drop only, no pad or package model, not taped out). The 800-clock warm-up is a
latency cost compared with a jump-ahead design.

## Timing across corners (10 ns run)
| Corner | Type | Setup slack (ns) | Hold slack (ns) |
|---|---|---|---|
| max_ff_n40C_1v95 | fast | +6.573 | +0.112 |
| max_ss_100C_1v60 | slow | +3.918 | +0.839 |
| max_tt_025C_1v80 | typical | +5.888 | +0.315 |
| min_ff_n40C_1v95 | fast | +6.621 | +0.109 |
| min_ss_100C_1v60 | slow | +4.048 | +0.840 |
| min_tt_025C_1v80 | typical | +5.959 | +0.309 |
| nom_ff_n40C_1v95 | fast | +6.598 | +0.111 |
| nom_ss_100C_1v60 | slow | +3.983 | +0.835 |
| nom_tt_025C_1v80 | typical | +5.923 | +0.313 |

All corners positive: yes. Tightest setup: max_ss_100C_1v60 (+3.918 ns). Tightest hold: min_ff_n40C_1v95 (+0.109 ns).

## Clock sweep (same design, tighter clock targets, full flow each time)
| Clock period | Frequency | Setup WNS (ns) | Hold WNS (ns) | Instances | Cell area (um2) | Power (mW) | DRC / LVS / antenna |
|---|---|---|---|---|---|---|---|
| 10 ns | 100 MHz | +3.92 | +0.109 | 584 | 5021 | 0.84 | 0 / 0 / 0 |
| 8 ns | 125 MHz | +3.01 | +0.107 | 585 | 5047 | 1.10 | 0 / 0 / 0 |
| 7 ns | 143 MHz | +2.05 | +0.109 | 582 | 5017 | 1.26 | 0 / 0 / 0 |
| 6 ns | 167 MHz | +1.03 | +0.108 | 583 | 5027 | 1.47 | 0 / 0 / 0 |
| 5 ns | 200 MHz | +0.01 | +0.104 | 579 | 4987 | 1.76 | 0 / 0 / 0 |

Closes at 5 ns (200 MHz) in sign-off STA with +0.01 ns of slack; 6 ns (167 MHz) gives about 1 ns of margin.
These are slow-corner STA results of this flow, not silicon measurements.

## Verification and sign-off details
**Functional verification**
- RTL simulation: self-checking testbench against a bit-serial reference model (`tb/tb_nr_gold_gen.v`), 0 errors.
- Gate-level simulation: the final netlist of the OpenLane run (`results/nr_gold_gen.nl.v`) with the SKY130 cell models
  (functional models, 0.1 ns unit delay) runs the same testbench: `PASS: 3072 output pairs and 300 DM-RS c_init values checked, 0 errors`
  (log: `results/gls.log`).
- Independent check: the first 64 output bits for c_init = 1, 12345 and 0x2AAAAAAA match `py3gpp.nrPRBS`
  (a Python port of the MATLAB 5G Toolbox function) (`scripts/ref_check.py`).
- Lint: `verilator --lint-only -Wall` (Verilator 5.018) reports no warnings.

**Physical sign-off (OpenLane 2.3.10, SKY130A)**
- DRC 0, LVS 0, antenna 0, KLayout vs Magic XOR: 0 differences. Setup and hold are positive in all corners (table below).
- Power: 0.844 mW total (internal 0.639 mW, switching 0.205 mW, leakage 6.6 nW) from OpenROAD's power report with its default
  switching activity. It was not computed from a simulation activity file.
- IR drop (typical corner `nom_tt_025C_1v80`, default supply points, no pad or package model): worst case 0.83 mV on VPWR and
  0.905 mV on VGND, 0.05 % of 1.8 V. This is a block-level result, not a chip-level one.

**Tool versions**
OpenLane v2.3.10, Yosys 0.46, OpenROAD commit edf00dff99f6c40d67a30c0e22a8191c5d2ed9d6, Magic (as pinned by OpenLane 2.3.10),
KLayout 0.29.4, Icarus Verilog 12.0, Verilator 5.018, SKY130A PDK commit 0fe599b2afb6708d281543108caf8310912f54af.
