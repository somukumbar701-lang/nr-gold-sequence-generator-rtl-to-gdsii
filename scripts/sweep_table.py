import json, os
runs = [("10", "RUN_2026-12-05_16-10-01"), ("8", "clk8ns"), ("7", "clk7ns"), ("6", "clk6ns"), ("5", "clk5ns")]
rows = ["| Clock period | Frequency | Setup WNS (ns) | Hold WNS (ns) | Instances | Cell area (um2) | Power (mW) | DRC / LVS / antenna |",
        "|---|---|---|---|---|---|---|---|"]
for p, tag in runs:
    f = f"runs/{tag}/final/metrics.json"
    if not os.path.exists(f):
        rows.append(f"| {p} ns | - | run not found | | | | | |"); continue
    m = json.load(open(f))
    rows.append(f"| {p} ns | {1000/float(p):.0f} MHz | {m['timing__setup__ws']:+.2f} | {m['timing__hold__ws']:+.3f} | "
                f"{m['design__instance__count']} | {m['design__instance__area']:.0f} | {m['power__total']*1000:.2f} | "
                f"{m['magic__drc_error__count']} / {m['design__lvs_error__count']} / {m['antenna__violating__nets']} |")
open("results/clock_sweep.md", "w").write("\n".join(rows) + "\n")
print("\n".join(rows))
