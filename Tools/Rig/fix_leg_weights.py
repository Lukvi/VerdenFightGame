#!/usr/bin/env python3
"""Corrige vazamento de pesos entre as duas pernas (abaixo do joelho) editando JOINTS_0/WEIGHTS_0 direto no GLB.
Não troca malha, materiais, rig ou hierarquia. Uso: fix_leg_weights.py entrada.glb saida.glb [altura_max_m=0.45]"""
import sys, json, struct
import numpy as np
src, dst = sys.argv[1], sys.argv[2]; hmax = float(sys.argv[3]) if len(sys.argv) > 3 else 0.45
d = bytearray(open(src, 'rb').read()); l, _ = struct.unpack('<II', d[12:20]); j = json.loads(d[20:20+l]); off = 20 + l + 8
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
def view(a):
    A = j['accessors'][a]; bv = j['bufferViews'][A['bufferView']]
    nc = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[A['type']]; dt = CT[A['componentType']]
    base = off + bv.get('byteOffset', 0) + A.get('byteOffset', 0); stride = bv.get('byteStride', nc * np.dtype(dt).itemsize)
    return A, base, stride, nc, dt
def read(a):
    A, base, stride, nc, dt = view(a)
    out = np.zeros((A['count'], nc), dt)
    for i in range(A['count']):
        out[i] = np.frombuffer(d, dt, nc, base + i * stride)
    return out
def write(a, arr):
    A, base, stride, nc, dt = view(a)
    for i in range(A['count']):
        d[base + i * stride: base + i * stride + nc * np.dtype(dt).itemsize] = arr[i].astype(dt).tobytes()
nodes = j['nodes']; skin = j['skins'][0]; names = [nodes[n]['name'] for n in skin['joints']]
def side(n):
    if n.startswith('Left') and any(k in n for k in ('UpperLeg', 'LowerLeg', 'Foot', 'Toes')): return 'L'
    if n.startswith('Right') and any(k in n for k in ('UpperLeg', 'LowerLeg', 'Foot', 'Toes')): return 'R'
    return None
tot_fixed = 0
for m in j['meshes']:
    for p in m['primitives']:
        at = p['attributes']
        if 'JOINTS_0' not in at: continue
        pos = read(at['POSITION']).astype(np.float64); J = read(at['JOINTS_0']).astype(int)
        Aw = j['accessors'][at['WEIGHTS_0']]; W = read(at['WEIGHTS_0']).astype(np.float64)
        norm = Aw['componentType'] in (5121, 5123)
        if norm: W /= float(np.iinfo(CT[Aw['componentType']]).max)
        ymin = pos[:, 1].min(); h = pos[:, 1] - ymin
        sd = np.array([[side(names[k]) or '' for k in row] for row in J])
        sl = (W * (sd == 'L')).sum(1); sr = (W * (sd == 'R')).sum(1)
        mixed = (h < hmax) & (sl > 0.01) & (sr > 0.01)
        keepL = sl >= sr
        for i in np.where(mixed)[0]:
            kill = 'R' if keepL[i] else 'L'
            for c in range(4):
                if sd[i, c] == kill: W[i, c] = 0.0
            s = W[i].sum()
            W[i] = W[i] / s if s > 1e-6 else W[i]
        tot_fixed += int(mixed.sum())
        if norm: W = np.round(W * float(np.iinfo(CT[Aw['componentType']]).max))
        write(at['WEIGHTS_0'], W)
print('vértices corrigidos:', tot_fixed)
open(dst, 'wb').write(bytes(d))
