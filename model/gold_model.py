#!/usr/bin/env python3
"""Spec-exact Gold sequence model (TS 38.211 5.2.1) vs bit-accurate model of the 2-bit/clock RTL."""
import random
NC = 1600
def gold_ref(ci, n):
    tot = NC + n + 40
    x1 = [0] * (tot + 31); x2 = [0] * (tot + 31); x1[0] = 1
    for i in range(31): x2[i] = (ci >> i) & 1
    for k in range(tot):
        x1[k+31] = (x1[k+3] + x1[k]) & 1
        x2[k+31] = (x2[k+3] + x2[k+2] + x2[k+1] + x2[k]) & 1
    return [(x1[k+NC] + x2[k+NC]) & 1 for k in range(n)]
def gold_rtl(ci, pairs):
    M = (1 << 31) - 1; x1, x2 = 1, ci & M
    b = lambda v, i: (v >> i) & 1
    def step(x1, x2):
        n1 = ((b(x1,4)^b(x1,1)) << 30) | ((b(x1,3)^b(x1,0)) << 29) | (x1 >> 2)
        n2 = ((b(x2,4)^b(x2,3)^b(x2,2)^b(x2,1)) << 30) | ((b(x2,3)^b(x2,2)^b(x2,1)^b(x2,0)) << 29) | (x2 >> 2)
        return n1 & M, n2 & M
    for _ in range(NC // 2): x1, x2 = step(x1, x2)
    out = []
    for _ in range(pairs):
        out.append((x1 ^ x2) & 3); x1, x2 = step(x1, x2)
    return out
if __name__ == "__main__":
    random.seed(5)
    for ci in [1, 0x7FFFFFFF] + [random.getrandbits(31) for _ in range(200)]:
        r = gold_ref(ci, 512)
        assert [r[2*m] | (r[2*m+1] << 1) for m in range(256)] == gold_rtl(ci, 256), hex(ci)
    print("RTL model == spec model for 202 c_init values: OK")
