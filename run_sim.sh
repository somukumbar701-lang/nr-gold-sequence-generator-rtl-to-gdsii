#!/usr/bin/env bash
set -e
python3 model/gold_model.py
iverilog -g2012 -o sim.out src/nr_gold_gen.v src/nr_dmrs_cinit.v tb/tb_nr_gold_gen.v
vvp sim.out | tee results/sim.log
