#!/usr/bin/env python3
"""Auditoria de malha/UV/pesos de um .glb de personagem (sem Blender). Uso: glb_audit.py <arquivo.glb> [saida.json]"""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

def load(path):
    b = open(path, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20+n])
    off = 20 + n
    bl = struct.unpack('<I', b[off:off+4])[0]
    bin_ = b[off+8:off+8+bl]
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
        ct = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a['componentType']]
        nc = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        o = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        arr = np.frombuffer(bin_, dtype=ct, count=a['count'] * nc, offset=o)
        return arr.reshape(a['count'], nc) if nc > 1 else arr
    return j, acc

def comps(nv, tris):
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    g = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(nv, nv))
    return connected_components(g, directed=False)

def main(path, out=None):
    j, acc = load(path)
    p = j['meshes'][0]['primitives'][0]; at = p['attributes']
    P = acc(at['POSITION']).astype(np.float64); N = acc(at['NORMAL']); UV = acc(at['TEXCOORD_0']).astype(np.float64)
    J = acc(at['JOINTS_0']).astype(int); W = acc(at['WEIGHTS_0']); T = acc(p['indices']).reshape(-1, 3).astype(int)
    names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
    R = {'file': path, 'verts': int(len(P)), 'tris': int(len(T)), 'joints': len(names)}
    R['bbox_min'] = P.min(0).round(3).tolist(); R['bbox_max'] = P.max(0).round(3).tolist()
    # partes soltas (por posição soldada: vértices duplicados por UV/normal são unidos)
    key = np.round(P / 1e-4).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel()
    nc, lab = comps(inv.max() + 1, inv[T])
    sizes = np.bincount(lab[inv[T[:, 0]]], minlength=nc)
    R['partes_soltas'] = int((sizes > 0).sum()); R['maiores_partes_tris'] = sorted(sizes.tolist(), reverse=True)[:8]
    R['partes_minusculas(<50 tris)'] = int(((sizes > 0) & (sizes < 50)).sum())
    R['verts_unicos_por_posicao'] = int(inv.max() + 1)
    # UV: ilhas = componentes por índice de vértice com UV (malha como está) e uso do atlas
    nci, labi = comps(len(P), T)
    R['ilhas_UV_aprox'] = int(nci)
    uvq = np.clip((UV * 2048).astype(int), 0, 2047)
    used = np.zeros((2048, 2048), bool)
    # cobertura aproximada: rasteriza centróides + vértices
    for tri in T[::1]:
        pts = UV[tri] * 2048
        mn = np.floor(pts.min(0)).astype(int); mx = np.ceil(pts.max(0)).astype(int)
        used[np.clip(mn[1], 0, 2047):np.clip(mx[1], 0, 2047) + 1, np.clip(mn[0], 0, 2047):np.clip(mx[0], 0, 2047) + 1] = True
    R['uv_cobertura_bbox_%'] = round(float(used.mean()) * 100, 1)
    a_=UV[T[:, 1]] - UV[T[:, 0]]; b_=UV[T[:, 2]] - UV[T[:, 0]]
    ua = 0.5 * np.abs(a_[:,0]*b_[:,1]-a_[:,1]*b_[:,0])
    R['uv_area_total_%'] = round(float(ua.sum()) * 100, 1)
    R['uv_fora_0_1_%'] = round(float(((UV < 0) | (UV > 1)).any(1).mean()) * 100, 2)
    el = np.linalg.norm(P[T[:, 1]] - P[T[:, 0]], axis=1)
    R['aresta_media_mm'] = round(float(np.median(el)) * 1000, 2)
    # triângulos degenerados / flip de normal
    tn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); ar = np.linalg.norm(tn, axis=1)
    R['tris_degenerados'] = int((ar < 1e-10).sum())
    vn = N[T].mean(1); dot = (tn / np.maximum(ar[:, None], 1e-12) * vn).sum(1)
    R['tris_normal_invertida_%'] = round(float((dot < 0).mean()) * 100, 1)
    # pesos
    R['pesos_soma_fora_de_1'] = int((np.abs(W.sum(1) - 1) > 0.02).sum())
    infl = np.zeros(len(names))
    for k in range(4):
        np.add.at(infl, J[:, k], (W[:, k] > 0.01).astype(float))
    R['vertices_por_osso'] = {names[i]: int(infl[i]) for i in np.argsort(-infl) if infl[i] > 0}
    R['ossos_sem_vertices'] = [names[i] for i in range(len(names)) if infl[i] == 0]
    # cabeça: vértices dominados por Head/Neck
    hi = names.index('Head') if 'Head' in names else -1
    dom = J[np.arange(len(P)), W.argmax(1)]
    hv = P[dom == hi]
    if len(hv):
        R['cabeca_verts'] = int(len(hv)); R['cabeca_bbox_min'] = hv.min(0).round(3).tolist(); R['cabeca_bbox_max'] = hv.max(0).round(3).tolist()
        hs = hv.max(0) - hv.min(0); R['cabeca_dim_m'] = hs.round(3).tolist()
    # simetria X (em torno do centro do bbox) por distância ao espelho mais próximo
    from scipy.spatial import cKDTree
    c = (P.min(0) + P.max(0)) / 2; M = P.copy(); M[:, 0] = 2 * c[0] - M[:, 0]
    d, _ = cKDTree(P).query(M[::5]); R['simetria_X_dist_media_mm'] = round(float(d.mean()) * 1000, 1)
    R['materiais'] = [m.get('name') for m in j['materials']]
    R['texturas'] = [i.get('uri', 'embutida') for i in j.get('images', [])]
    s = json.dumps(R, indent=1, ensure_ascii=False)
    print(s)
    if out: open(out, 'w').write(s)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
