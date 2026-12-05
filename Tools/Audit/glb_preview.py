#!/usr/bin/env python3
"""Pré-visualização e medidas de um .glb ESTÁTICO (malha única sem esqueleto), sem Blender.
Uso: glb_preview.py <entrada.glb> <pasta_saida> — grava front.png, side.png, back.png (nuvem de pontos com textura) e metrics.json
(altura, largura por faixa de altura, envergadura dos braços em T). Serve para escolher os LANDMARKS do rig_external.py."""
import io, json, struct, sys, os
import numpy as np
from PIL import Image

CT = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def load(path):
    b = open(path, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n]); off = 20 + n
    bl = struct.unpack('<I', b[off:off + 4])[0]; bin_ = b[off + 8:off + 8 + bl]
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]; nc = NC[a['type']]
        o = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        arr = np.frombuffer(bin_, dtype=CT[a['componentType']], count=a['count'] * nc, offset=o)
        return arr.reshape(a['count'], nc) if nc > 1 else arr
    prims = [p for m in j['meshes'] for p in m['primitives']]
    P = np.concatenate([acc(p['attributes']['POSITION']) for p in prims]).astype(np.float32)
    UV = np.concatenate([acc(p['attributes']['TEXCOORD_0']) for p in prims]).astype(np.float32)
    if j['nodes'] and 'rotation' in j['nodes'][0] and abs(j['nodes'][0]['rotation'][0] - 0.7071) < 0.01:   # nó com +90° em X (exportação Z-up): y = -z, z = y
        P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)
    img = None
    mat = j['materials'][prims[0].get('material', 0)]
    ti = mat.get('pbrMetallicRoughness', {}).get('baseColorTexture', {}).get('index')
    if ti is not None:
        src = j['textures'][ti]['source']; bv = j['bufferViews'][j['images'][src]['bufferView']]
        o = bv.get('byteOffset', 0)
        img = Image.open(io.BytesIO(bin_[o:o + bv['byteLength']])).convert('RGB')
        img.thumbnail((2048, 2048))
    return P, UV, img

def render(P, col, ax_h, ax_d, flip, size=900, name=None, out=None):
    h = P[:, 1]; lo, hi = h.min(), h.max()
    s = (size - 40) / (hi - lo)
    u = (P[:, ax_h] * (-1 if flip else 1)); u = (u - u.mean()) * s + size / 2
    v = size - 20 - (h - lo) * s
    d = P[:, ax_d] * (-1 if flip else 1)
    order = np.argsort(d)               # mais distante primeiro
    canvas = np.zeros((size, size, 3), np.uint8) + 24
    ui = np.clip(u[order].astype(int), 0, size - 1); vi = np.clip(v[order].astype(int), 0, size - 1)
    canvas[vi, ui] = col[order]
    for dy in (0, 1):
        for dx in (0, 1):
            canvas[np.clip(vi + dy, 0, size - 1), np.clip(ui + dx, 0, size - 1)] = col[order]
    Image.fromarray(canvas).save(out)

def main(path, outd):
    os.makedirs(outd, exist_ok=True)
    P, UV, img = load(path)
    if img is not None:
        w, h = img.size; a = np.asarray(img)
        px = np.clip((UV[:, 0] % 1.0) * (w - 1), 0, w - 1).astype(int); py = np.clip((UV[:, 1] % 1.0) * (h - 1), 0, h - 1).astype(int)
        col = a[py, px]
    else:
        col = np.full((len(P), 3), 200, np.uint8)
    render(P, col, 0, 2, False, out=os.path.join(outd, 'front.png'))
    render(P, col, 2, 0, False, out=os.path.join(outd, 'side.png'))
    render(P, col, 0, 2, True, out=os.path.join(outd, 'back.png'))
    lo, hi = float(P[:, 1].min()), float(P[:, 1].max()); H = hi - lo
    bands = []
    for f in np.arange(0.0, 1.0001, 0.05):
        m = (P[:, 1] >= lo + (f - 0.025) * H) & (P[:, 1] <= lo + (f + 0.025) * H)
        if m.sum() > 50:
            bands.append({"f": round(float(f), 2), "y": round(float(lo + f * H), 3), "x": [round(float(P[m, 0].min()), 3), round(float(P[m, 0].max()), 3)],
                          "z": [round(float(P[m, 2].min()), 3), round(float(P[m, 2].max()), 3)]})
    out = {"verts": int(len(P)), "bbox_min": [round(float(v), 3) for v in P.min(0)], "bbox_max": [round(float(v), 3) for v in P.max(0)], "height": round(H, 4), "bands": bands}
    json.dump(out, open(os.path.join(outd, 'metrics.json'), 'w'), indent=1)
    print(json.dumps({k: out[k] for k in ('verts', 'bbox_min', 'bbox_max', 'height')}))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
