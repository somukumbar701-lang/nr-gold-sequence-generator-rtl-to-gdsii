#!/usr/bin/env python3
"""Per-corner setup/hold table from metrics.json (writes results/timing_corners.md)."""
import json, sys
m = json.load(open(sys.argv[1] if len(sys.argv) > 1 else "results/metrics.json"))
corners = sorted({k.split("corner:")[1] for k in m if "__ws__corner:" in k})
def kind(c): return "slow" if "ss" in c else ("fast" if "ff" in c else "typical")
rows, allpos = [], True
for c in corners:
    s, h = m.get(f"timing__setup__ws__corner:{c}"), m.get(f"timing__hold__ws__corner:{c}")
    rows.append((c, kind(c), s, h)); allpos &= (s is not None and h is not None and s > 0 and h > 0)
ws = min(rows, key=lambda r: r[2]); wh = min(rows, key=lambda r: r[3])
lines = ["| Corner | Type | Setup slack (ns) | Hold slack (ns) |", "|---|---|---|---|"]
for c, k, s, h in rows: lines.append(f"| {c} | {k} | {s:+.3f} | {h:+.3f} |")
lines.append("")
lines.append(f"All corners positive: {'yes' if allpos else 'NO'}. Tightest setup: {ws[0]} ({ws[2]:+.3f} ns). Tightest hold: {wh[0]} ({wh[3]:+.3f} ns).")
open("results/timing_corners.md", "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
