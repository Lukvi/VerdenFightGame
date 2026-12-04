#!/usr/bin/env python3
"""Mede os eixos de uma arma (GLB de malha única) por PCA: Y = pomo->ponta, X = eixo da guarda (largura), G = centro do cabo.
Uso: make_frame.py <arma.glb> <saida frame.json> [fração_do_comprimento_do_cabo_a_partir_do_pomo=0.22]"""
import sys, json, struct, numpy as np
p, out = sys.argv[1], sys.argv[2]
grip_frac = float(sys.argv[3]) if len(sys.argv) > 3 else 0.22
b = open(p, 'rb').read()
jl, = struct.unpack('<I', b[12:16]); j = json.loads(b[20:20 + jl]); off = 20 + jl + 8
buf = b[off:]
A = j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['POSITION']]; bv = j['bufferViews'][A['bufferView']]
P = np.frombuffer(buf, np.float32, A['count'] * 3, bv.get('byteOffset', 0) + A.get('byteOffset', 0)).reshape(-1, 3).astype(float)
n0 = j['nodes'][0]   # rotação do nó (o conversor do Blender grava +90° em X): o frame é medido no espaço da CENA
if 'rotation' in n0:
    qx, qy, qz, qw = n0['rotation']
    R = np.array([[1 - 2*(qy*qy + qz*qz), 2*(qx*qy - qz*qw), 2*(qx*qz + qy*qw)], [2*(qx*qy + qz*qw), 1 - 2*(qx*qx + qz*qz), 2*(qy*qz - qx*qw)], [2*(qx*qz - qy*qw), 2*(qy*qz + qx*qw), 1 - 2*(qx*qx + qy*qy)]])
    P = P @ R.T
c = P.mean(0); U, S, Vt = np.linalg.svd(P - c, full_matrices=False)
Y = Vt[0]; X = Vt[1]
t = (P - c) @ Y; L = t.max() - t.min()
def width(sel):
    q = (P[sel] - c); q = q - np.outer(q @ Y, Y); return float(np.linalg.norm(q, axis=1).mean()) if sel.any() else 0.0
w_hi = width(t > t.max() - 0.12 * L); w_lo = width(t < t.min() + 0.12 * L)
if w_lo < w_hi: Y = -Y   # a ponta (lâmina) é a extremidade mais fina; Y aponta pomo -> ponta
t = (P - c) @ Y
X = X - Y * (X @ Y); X /= np.linalg.norm(X)
pommel, tip = float(t.min()), float(t.max())
Gc = c + Y * (pommel + grip_frac * (tip - pommel) - 0.0 - (t.mean() - 0.0) * 0.0 - ((P - c) @ Y).mean() * 0 )
Z = np.cross(X, Y)
json.dump({"X": X.tolist(), "Y": Y.tolist(), "Z": Z.tolist(), "G": (c + Y * (pommel + grip_frac * (tip - pommel))).tolist(), "pommel": pommel, "tip": tip,
           "note": "Eixos no espaço do mesh (PCA). Y=pomo->ponta, X=eixo da guarda, G=centro do cabo."}, open(out, 'w'), indent=1)
print("L", tip - pommel, "w_hi", w_hi, "w_lo", w_lo)
