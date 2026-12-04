#!/usr/bin/env python3
"""Agrega a saída de Tests/balance_all.gd: python3 Tools/balance_report.py saida.txt"""
import sys, collections
w = collections.defaultdict(lambda: [0, 0, 0]); ult = {}
for l in open(sys.argv[1]):
    p = l.split()
    if p[0] == "PAIR":
        a, b, wa, wb, d = p[1], p[2], *map(int, p[3:6])
        w[a][0] += wa; w[a][1] += wb; w[a][2] += d
        w[b][0] += wb; w[b][1] += wa; w[b][2] += d
        print(f"  {a:12s} x {b:12s}  {wa:3d} - {wb:3d}  (empates {d})")
    elif p[0] == "ULT":
        ult[p[1]] = tuple(map(int, p[2:5]))
print("\nTAXA DE VITÓRIA")
for c, (v, d, e) in sorted(w.items(), key=lambda x: -x[1][0] / max(1, x[1][0] + x[1][1])):
    print(f"  {c:12s} {100*v/max(1,v+d+e):5.1f}%  ({v}-{d}-{e})")
print("\nULTIMATES (usos, dano médio/uso, canceladas)")
for u, (n, dm, c) in sorted(ult.items(), key=lambda x: -(x[1][1] / max(1, x[1][0]))):
    print(f"  {u:14s} usos {n:4d}  dano/uso {dm/max(1,n):6.1f}  cancel {c}")
