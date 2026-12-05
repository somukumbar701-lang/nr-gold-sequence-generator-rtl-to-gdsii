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
| Setup slack (worst corner) | +3.92 ns |
| Hold slack (worst corner) | +0.109 ns |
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
Standalone block, not a full chip (no pads, no top-level IR-drop analysis, not taped out). The 800-clock warm-up is a
latency cost compared with a jump-ahead design.
