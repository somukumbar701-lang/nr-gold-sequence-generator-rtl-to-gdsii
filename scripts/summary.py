import json, sys
m = json.load(open(sys.argv[1] if len(sys.argv) > 1 else "results/metrics.json"))
keys = ["design__instance__count", "design__instance__area", "design__die__area", "design__core__area",
        "timing__setup__ws", "timing__hold__ws", "timing__setup_vio__count", "timing__hold_vio__count",
        "power__total", "magic__drc_error__count", "design__lvs_error__count", "antenna__violating__nets"]
with open("results/summary.md", "w") as f:
    f.write("| Metric | Value |\n|---|---|\n")
    for k in keys:
        if k in m: f.write(f"| {k} | {m[k]} |\n")
print(open("results/summary.md").read())
