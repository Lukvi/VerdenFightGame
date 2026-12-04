#!/usr/bin/env python3
"""Suaviza pesos de skinning da capa (vértices com influência Cape_*) sobre a malha (vizinhança por posição, ignora costuras de UV).
Reduz o 'rasgo em tiras' em poses dinâmicas. Não altera malha/rig/materiais. Uso: smooth_cape_weights.py in.glb out.glb [iter=12] [lambda=0.6]"""
import sys, json, struct
import numpy as np
src, dst = sys.argv[1], sys.argv[2]; IT = int(sys.argv[3]) if len(sys.argv) > 3 else 12; LAM = float(sys.argv[4]) if len(sys.argv) > 4 else 0.6
d = bytearray(open(src, 'rb').read()); l, _ = struct.unpack('<II', d[12:20]); j = json.loads(d[20:20+l]); off = 20 + l + 8
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
def view(a):
    A = j['accessors'][a]; bv = j['bufferViews'][A['bufferView']]
    nc = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[A['type']]; dt = CT[A['componentType']]
    return A, off + bv.get('byteOffset', 0) + A.get('byteOffset', 0), bv.get('byteStride', nc * np.dtype(dt).itemsize), nc, dt
def read(a):
    A, base, st, nc, dt = view(a); o = np.zeros((A['count'], nc), dt)
    for i in range(A['count']): o[i] = np.frombuffer(d, dt, nc, base + i * st)
    return o
def write(a, arr):
    A, base, st, nc, dt = view(a)
    for i in range(A['count']): d[base + i * st: base + i * st + nc * np.dtype(dt).itemsize] = arr[i].astype(dt).tobytes()
names = [j['nodes'][n]['name'] for n in j['skins'][0]['joints']]; NJ = len(names)
cape = [i for i, n in enumerate(names) if n.startswith('Cape')]
p = j['meshes'][0]['primitives'][0]; at = p['attributes']
pos = read(at['POSITION']).astype(np.float64); J = read(at['JOINTS_0']).astype(int); Aw = j['accessors'][at['WEIGHTS_0']]
W = read(at['WEIGHTS_0']).astype(np.float64); mx = float(np.iinfo(CT[Aw['componentType']]).max) if Aw['componentType'] in (5121, 5123) else 1.0
W /= mx
idx = read(p['indices']).astype(int).ravel()
N = len(pos); full = np.zeros((N, NJ))
for c in range(4): np.add.at(full, (np.arange(N), J[:, c]), W[:, c])
# soldar vértices por posição
key = np.round(pos * 1e4).astype(np.int64); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); M = inv.max() + 1
tri = idx.reshape(-1, 3); e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]); ea, eb = inv[e[:, 0]], inv[e[:, 1]]
msk = ea != eb; ea, eb = ea[msk], eb[msk]
def noise(F):
    G = np.zeros((M, NJ)); cnt = np.zeros(M); np.add.at(G, inv, F); np.add.at(cnt, inv, 1); G /= cnt[:, None]
    return np.abs(G[ea] - G[eb]).sum(1)
cw = full[:, cape].sum(1); region = np.zeros(M, bool); np.maximum.at(region, inv, cw > 0.05)
G = np.zeros((M, NJ)); cnt = np.zeros(M); np.add.at(G, inv, full); np.add.at(cnt, inv, 1); G /= cnt[:, None]
reg_e = region[ea] & region[eb]
print('ruído médio na capa antes:', round(float(np.abs(G[ea] - G[eb]).sum(1)[reg_e].mean()), 4), 'vértices-capa:', int(region.sum()))
nb = [[] for _ in range(M)]
for a, b in zip(ea, eb):
    nb[a].append(b); nb[b].append(a)
for _ in range(IT):
    H = G.copy()
    for v in np.where(region)[0]:
        if nb[v]: H[v] = (1 - LAM) * G[v] + LAM * G[nb[v]].mean(0)
    G = H
print('ruído médio na capa depois:', round(float(np.abs(G[ea] - G[eb]).sum(1)[reg_e].mean()), 4))
newfull = G[inv]
# vértices fora da região mantêm os pesos originais
outside = ~region[inv]; newfull[outside] = full[outside]
for v in range(N):
    if outside[v]: continue
    top = np.argsort(-newfull[v])[:4]; w = newfull[v][top]; w = w / w.sum() if w.sum() > 1e-9 else np.array([1, 0, 0, 0.])
    J[v] = top; W[v] = w
W = np.round(W * mx) if mx > 1 else W
write(at['JOINTS_0'], J); write(at['WEIGHTS_0'], W)
open(dst, 'wb').write(bytes(d)); print('ok')
