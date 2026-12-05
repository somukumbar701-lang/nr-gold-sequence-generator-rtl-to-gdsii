#!/usr/bin/env python3
"""Plot key testbench signals around the moment 'ready' first rises (reads the VCD, no GUI needed)."""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
vcd = sys.argv[1] if len(sys.argv) > 1 else "tb_nr_gold_gen.vcd"
out = sys.argv[2] if len(sys.argv) > 2 else "images/waveform.png"
WANT = ["clk", "load", "ready", "en", "c_bits", "qpsk_i", "qpsk_q"]
ids, scope, changes, t = {}, [], {}, 0
with open(vcd) as f:
    for line in f:
        s = line.split()
        if not s: continue
        if s[0] == "$scope": scope.append(s[2])
        elif s[0] == "$upscope": scope.pop()
        elif s[0] == "$var" and scope == ["tb_nr_gold_gen"] and s[4] in WANT:
            ids[s[3]] = (s[4], int(s[2])); changes[s[4]] = []
        elif line[0] == "#": t = int(s[0][1:])
        elif line[0] in "01xz" and len(s) == 1 and s[0][1:] in ids:
            changes[ids[s[0][1:]][0]].append((t, int(s[0][0]) if s[0][0] in "01" else 0))
        elif line[0] == "b" and len(s) == 2 and s[1] in ids:
            v = s[0][1:].replace("x", "0").replace("z", "0")
            changes[ids[s[1]][0]].append((t, int(v, 2)))
rise = next(tt for tt, v in changes["ready"] if v == 1)
t0, t1 = rise - 150_000, rise + 450_000
fig, axs = plt.subplots(len(WANT), 1, figsize=(11, 7), sharex=True)
for ax, name in zip(axs, WANT):
    xs, ys, last = [t0], [0], 0
    for tt, v in changes[name]:
        if tt < t0: last = v; continue
        if tt > t1: break
        xs += [tt, tt]; ys += [last, v]; last = v
    xs.append(t1); ys.append(last)
    ax.step([x / 1000 for x in xs], ys, where="post", lw=1.5)
    ax.set_ylabel(name, rotation=0, ha="right", va="center"); ax.set_yticks([]); ax.grid(alpha=.3)
axs[-1].set_xlabel("time (ns)")
axs[0].set_title("nr_gold_gen: warm-up finished, 'ready' rises, outputs valid")
plt.tight_layout(); plt.savefig(out, dpi=150); print("saved", out)
