# 5G NR Gold Sequence Generator: RTL to GDSII (SKY130A, OpenLane 2)

Implementation of the 3GPP TS 38.211 section 5.2.1 Gold sequence (Nc = 1600) used for scrambling and
DM-RS / CSI-RS / PT-RS / SRS reference signal generation. Two 31-bit LFSRs, 2 bits per clock (one QPSK
symbol per clock), 800-clock warm-up, plus a DM-RS c_init helper.

## Results (OpenLane 2.3.10, SKY130A, 10 ns clock)
- Setup slack: +3.92 ns (worst corner), hold slack: +0.109 ns (worst corner)
- Total power: about 0.84 mW
- DRC, LVS, antenna: all 0 errors
- Details: `results/metrics.json`, `results/sim.log`, layout: `results/nr_gold_gen.gds`

## Files
- `src/nr_gold_gen.v`: top module (goes to GDSII)
- `src/nr_dmrs_cinit.v`: DM-RS c_init helper (simulation / SoC use)
- `tb/tb_nr_gold_gen.v`: self-checking testbench with a bit-serial reference model
- `config.json`: OpenLane 2 configuration

## Run
```bash
iverilog -g2012 -o sim.out src/nr_gold_gen.v src/nr_dmrs_cinit.v tb/tb_nr_gold_gen.v && vvp sim.out
# inside the OpenLane nix shell:
openlane config.json
klayout results/nr_gold_gen.gds
```
