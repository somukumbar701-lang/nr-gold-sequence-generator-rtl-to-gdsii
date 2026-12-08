#!/usr/bin/env bash
# Run INSIDE the OpenLane nix shell, from ~/Projects/nr_gold_gen.   usage: scripts/final_checks.sh [run_folder]
RUN=${1:-runs/RUN_2026-12-05_16-10-01}
OUT=results/final_checks.txt; mkdir -p results; : > $OUT
say() { echo "$@" | tee -a $OUT; }

say "=== 1. GATE-LEVEL SIMULATION (post-synthesis/PnR netlist, SKY130 cell models) ==="
NL=$(ls $RUN/final/nl/*.nl.v 2>/dev/null | head -1)
PRIM=$(find ~/.volare ~/.ciel ${PDK_ROOT:-/nonexistent} -path "*sky130_fd_sc_hd/verilog/primitives.v" 2>/dev/null | head -1)
if [ -z "$NL" ] || [ -z "$PRIM" ]; then
  say "SKIPPED: netlist='$NL' cell models='$PRIM' (not found)"
else
  CELLS=$(dirname $PRIM); cp $NL results/nr_gold_gen.nl.v
  sed '/\$dump/d' tb/tb_nr_gold_gen.v > /tmp/tb_gls.v
  iverilog -g2012 -DFUNCTIONAL "-DUNIT_DELAY=#0.1" -o gls.out $CELLS/primitives.v $CELLS/sky130_fd_sc_hd.v $NL src/nr_dmrs_cinit.v /tmp/tb_gls.v \
    && vvp gls.out | tee results/gls.log | grep -E "PASS|FAIL|MISMATCH|TIMEOUT" | head -5 | tee -a $OUT
fi

say; say "=== 2. INDEPENDENT SEQUENCE CHECK (RTL vs py3gpp nrPRBS) ==="
iverilog -g2012 -o seq.out src/nr_gold_gen.v tb/tb_seq_dump.v && vvp seq.out > /dev/null
if [ -x ~/venv_ref/bin/python ]; then ~/venv_ref/bin/python scripts/ref_check.py 2>&1 | tee -a $OUT
else say "SKIPPED: ~/venv_ref not set up"; fi

say; say "=== 3/4. TIMING CORNERS ==="
python3 scripts/timing_table.py $RUN/final/metrics.json | tee -a $OUT

say; say "=== 5. LINT ==="
verilator --lint-only -Wall -Wno-DECLFILENAME src/nr_gold_gen.v 2>&1 | tee -a $OUT
say "(verilator exit code: ${PIPESTATUS[0]}; no output above means no warnings)"

say; say "=== 6. POWER ==="
python3 - $RUN/final/metrics.json <<'PY' | tee -a $OUT
import json, sys
m = json.load(open(sys.argv[1]))
for k, v in m.items():
    if k.startswith("power__"): print(f"{k:60s} {v}")
PY
say "activity-file settings found in OpenLane's OpenROAD scripts (none = default activity):"
grep -rn "read_power_activity\|set_power_activity\|read_saif\|read_vcd" ~/Opensource_tools/OpenLane2/openlane/scripts/openroad 2>/dev/null | head -5 | tee -a $OUT

say; say "=== 7. VERSIONS ==="
say "openlane : $(openlane --version 2>&1 | head -1)"
say "yosys    : $(yosys -V 2>&1 | head -1)"
say "openroad : $(openroad -version 2>&1 | head -1)"
say "magic    : $(echo 'puts [version]; exit' | timeout 20 magic -dnull -noconsole 2>&1 | tail -1)"
say "klayout  : $(klayout -v 2>&1 | head -1)"
say "iverilog : $(iverilog -V 2>&1 | head -1)"
say "verilator: $(verilator --version 2>&1 | head -1)"
say "PDK      : $(grep -hE '"PDK"|"PDK_ROOT"' $RUN/resolved.json 2>/dev/null | head -2 | tr -d '\n ')"
say "PDK dirs : $(ls ~/.volare/volare/sky130/versions ~/.ciel/ciel/sky130/versions 2>/dev/null | tr '\n' ' ')"

say; say "=== 8. XOR (KLayout vs Magic) ==="
python3 - $RUN/final/metrics.json <<'PY' | tee -a $OUT
import json, sys
m = json.load(open(sys.argv[1])); hits = {k: v for k, v in m.items() if "xor" in k.lower()}
print(hits if hits else "no XOR metric in metrics.json")
PY
find $RUN -maxdepth 1 -iname "*xor*" | tee -a $OUT

say; say "=== 10. IR DROP ==="
IR=$(find $RUN -iname "*irdrop*" -type f 2>/dev/null | head -1)
if [ -n "$IR" ]; then say "report: $IR"; head -40 "$IR" | tee -a $OUT; else say "no IR-drop report found"; fi
echo; echo "Saved to $OUT"
