#!/usr/bin/env python3
"""Calcula elipse do rosto (coords da malha) a partir de regions.json + passes de posição (face_capture.gd).
uso: face_geo.py <id> <dir_passes>"""
import sys, json, numpy as np, os
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from glb_io import Glb
cid, d = sys.argv[1], sys.argv[2]
R = json.load(open('Tools/Face/regions.json'))[cid]
g = Glb(f'Assets/Characters/{cid}/Model/{cid}.glb' + ('.orig' if os.path.exists(f'Assets/Characters/{cid}/Model/{cid}.glb.orig') else ''))
ibm = g.acc(g.j['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4)       # column-major
hi = g.names.index('Head')
M = np.linalg.inv(ibm[hi].T)       # matriz do osso Head no espaço da malha
pp = [np.array(Image.open(f'{d}/{cid}_p{i}.png').convert('RGB')).astype(int) for i in range(3)]
def loc(px, py):
    x, y = int(px * 2), int(py * 2)
    v = []
    for i in range(3):
        p = pp[i][y - 2:y + 3, x - 2:x + 3].reshape(-1, 3).mean(0)
        v.append((p[0] * 256 + p[1]) / 65535.0 - 0.5)
    return np.array(v)
def mesh(l): return (M @ np.append(l, 1.0))[:3]
pts = {}
for k in ('eye_l', 'eye_r', 'mouth'):
    if k in R: pts[k] = mesh(loc(R[k][0], R[k][1]))
for k, v in pts.items(): print(k, np.round(v, 4))
mo = pts['mouth']
if 'eye_l' in pts:
    el, er = pts['eye_l'], pts['eye_r']
    sep = abs(er[0] - el[0]); ey = (el[1] + er[1]) / 2; cx = (el[0] + er[0]) / 2
    cy = ey - 0.6 * (ey - mo[1]); rx = max(1.1 * sep, 0.05); ry = 1.4 * (ey - mo[1])
else:
    cx, cy, rx, ry = mo[0], mo[1] + 0.03, 0.06, 0.08
print(json.dumps({'ell': [round(float(x), 4) for x in (cx, cy, rx, ry)], 'eyes': {k: [round(float(x), 4) for x in pts[k]] for k in ('eye_l', 'eye_r') if k in pts}, 'mouth': [round(float(x), 4) for x in mo]}))
