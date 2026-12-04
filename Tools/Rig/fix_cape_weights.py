#!/usr/bin/env python3
"""A capa da Trinity tinha vértices do 'pano' ligados também aos ossos das coxas/quadril (pesos automáticos). Ao mover as pernas, a barra da capa
era arrastada e rasgava em tiras. Esta ferramenta liga TODA a lâmina da capa (região atrás do corpo + vértices já ponderados em Cape_*) ao Chest
(e Cape_* já presos rigidamente ao Chest). Edita só JOINTS_0/WEIGHTS_0 do GLB. Uso: fix_cape_weights.py in.glb out.glb"""
import sys
import numpy as np
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import stretch_report as S
src, dst = sys.argv[1], sys.argv[2]
g = S.Glb(src)
names = g.names; N = len(g.pos); chest = names.index('Chest')
cape = [i for i, n in enumerate(names) if n.startswith('Cape')]
body = [i for i, n in enumerate(names) if n in ('Chest', 'Spine', 'Hips') or 'UpperLeg' in n or n.startswith('Cape')]
full = np.zeros((N, len(names)))
for k in range(4): np.add.at(full, (np.arange(N), g.J[:, k]), g.W[:, k])
dom = np.argmax(full, 1)
sel = (full[:, cape].sum(1) > 0.05) | ((g.pos[:, 2] < -0.121) & (g.pos[:, 1] > 0.55) & (g.pos[:, 1] < 0.85) & np.isin(dom, body))
print('vértices da capa:', int(sel.sum()), 'de', N)
# escreve no GLB
d = bytearray(g.d); at = g.j['meshes'][0]['primitives'][0]['attributes']
def write(a, arr):
    A = g.j['accessors'][a]; bv = g.j['bufferViews'][A['bufferView']]; nc = {'VEC4': 4}[A['type']]; dt = S.CT[A['componentType']]
    base = g.off + bv.get('byteOffset', 0) + A.get('byteOffset', 0); st = bv.get('byteStride', nc * np.dtype(dt).itemsize)
    for i in range(A['count']): d[base + i * st: base + i * st + nc * np.dtype(dt).itemsize] = arr[i].astype(dt).tobytes()
J = g.J.copy(); W = g.W.copy()
# saias/tassets abaixo do quadril não devem ser movidas pelo tronco (Chest/Spine/Cape/braços): tiram tronco, ficam com Hips/pernas
upper = np.array([not (n in ('Hips',) or 'Leg' in n or 'Foot' in n or 'Toes' in n) for n in names])
low = (~sel) & (g.pos[:, 1] < 0.54)
hips = names.index('Hips'); nlow = 0
for v in np.where(low)[0]:
    bad = upper[J[v]] & (W[v] > 0)
    if bad.any():
        W[v][bad] = 0; s = W[v].sum()
        if s > 1e-6: W[v] /= s
        else: J[v] = 0; J[v, 0] = hips; W[v] = 0; W[v, 0] = 1.0
        nlow += 1
print('vértices da saia/quadril limpos:', nlow)
J[sel] = 0; W[sel] = 0; J[sel, 0] = chest; W[sel, 0] = 1.0
A = g.j['accessors'][at['WEIGHTS_0']]
mx = float(np.iinfo(S.CT[A['componentType']]).max) if A['componentType'] in (5121, 5123) else 1.0
write(at['JOINTS_0'], J); write(at['WEIGHTS_0'], np.round(W * mx) if mx > 1 else W)
open(dst, 'wb').write(bytes(d))
