#!/usr/bin/env python3
"""Compare RTL output bits (results/seq_dump.txt) with py3gpp.nrPRBS (port of MATLAB nrPRBS)."""
import sys
try:
    import py3gpp
except ImportError:
    sys.exit("py3gpp not installed:  python3 -m venv ~/venv_ref && ~/venv_ref/bin/pip install py3gpp numpy")
fn = getattr(py3gpp, "nrPRBS", None)
if fn is None:
    print("py3gpp has no nrPRBS. Names containing PRBS:", [n for n in dir(py3gpp) if "prbs" in n.lower()])
    sys.exit(1)
ok_all = True
for line in open("results/seq_dump.txt"):
    if not line.strip(): continue
    seed, bits = line.split()
    ref = "".join(str(int(b)) for b in fn(int(seed), len(bits)))
    ok = (ref == bits); ok_all &= ok
    print(f"c_init={int(seed):>10d}: {'MATCH' if ok else 'DIFFERENT'} over {len(bits)} bits")
    print("   first 50 RTL bits:", bits[:50])
    if not ok: print("   first 50 ref bits:", ref[:50])
print("RESULT:", "RTL matches py3gpp nrPRBS for all seeds" if ok_all else "MISMATCH")
sys.exit(0 if ok_all else 1)
