#!/usr/bin/env python3
"""Mede distorção de skinning: simula a pose do jogo (PoseUtil) com skinning linear em numpy e reporta o alongamento de arestas.
Uso: stretch_report.py <modelo.glb> <clips.json> <clipe> <fracao> [clipes.json extra...]  (ou 'all' no clipe para o pior caso de todos os clipes)"""
import sys, json, struct
import numpy as np
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)) + '/../Retarget')
from bake_kinemiq import qmat
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
class Glb:
    def __init__(s, p):
        d = open(p, 'rb').read(); l, _ = struct.unpack('<II', d[12:20]); s.j = json.loads(d[20:20+l]); s.d = d; s.off = 20 + l + 8
        j = s.j; s.N = j['nodes']; s.par = {}
        for i, n in enumerate(s.N):
            for c in n.get('children', []): s.par[c] = i
        sk = j['skins'][0]; s.joints = sk['joints']; s.names = [s.N[n]['name'] for n in s.joints]
        s.ibm = s.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        p = j['meshes'][0]['primitives'][0]; at = p['attributes']
        s.pos = s.acc(at['POSITION']).astype(float); s.J = s.acc(at['JOINTS_0']).astype(int); W = s.acc(at['WEIGHTS_0']).astype(float)
        A = j['accessors'][at['WEIGHTS_0']]
        if A['componentType'] in (5121, 5123): W /= np.iinfo(CT[A['componentType']]).max
        s.W = W / W.sum(1, keepdims=True); s.idx = s.acc(p['indices']).astype(int).ravel()
    def acc(s, a):
        A = s.j['accessors'][a]; bv = s.j['bufferViews'][A['bufferView']]; nc = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[A['type']]; dt = CT[A['componentType']]
        base = s.off + bv.get('byteOffset', 0) + A.get('byteOffset', 0); st = bv.get('byteStride', nc * np.dtype(dt).itemsize)
        if st == nc * np.dtype(dt).itemsize: return np.frombuffer(s.d, dt, A['count'] * nc, base).reshape(A['count'], nc)
        return np.array([np.frombuffer(s.d, dt, nc, base + i * st) for i in range(A['count'])])
    def local(s, i):
        n = s.N[i]; T = np.eye(4); q = n.get('rotation', [0, 0, 0, 1]); T[:3, :3] = qmat(q) * np.array(n.get('scale', [1, 1, 1])); T[:3, 3] = n.get('translation', [0, 0, 0]); return T
    def gl(s, i):
        return (s.gl(s.par[i]) if i in s.par else np.eye(4)) @ s.local(i)
def pose_mats(g, bones, deltas, hips_off):
    """replica do PoseUtil.apply: devolve matrizes globais de pose por junta"""
    idx = {n: k for k, n in enumerate(g.joints)}; out = {}
    def rec(ni):
        if ni in out: return out[ni]
        parent = g.par.get(ni)
        PG = rec(parent) if (parent is not None and parent in idx.keys() | set(g.joints)) else (g.gl(parent) if parent is not None else np.eye(4))
        L = g.local(ni); nm = g.N[ni]['name']
        if parent is not None and parent not in g.joints: PG = g.gl(parent)
        loc = L.copy(); loc[:3, :3] = L[:3, :3] / np.linalg.norm(L[:3, :3], axis=0)
        if nm in deltas:
            RG = g.gl(ni)[:3, :3]; RG = RG / np.linalg.norm(RG, axis=0)
            desired = deltas[nm] @ RG
            loc[:3, :3] = np.linalg.inv(PG[:3, :3] / np.linalg.norm(PG[:3, :3], axis=0)) @ desired
        if nm == 'Hips':
            loc[:3, 3] = loc[:3, 3] + np.linalg.inv(PG[:3, :3] / np.linalg.norm(PG[:3, :3], axis=0)) @ hips_off
        out[ni] = PG @ loc; return out[ni]
    for ni in g.joints: rec(ni)
    return out
def skin(g, M):
    S = np.stack([M[n] @ g.ibm[k] for k, n in enumerate(g.joints)])
    P = np.concatenate([g.pos, np.ones((len(g.pos), 1))], 1); out = np.zeros((len(g.pos), 3))
    for c in range(4):
        out += g.W[:, c:c+1] * np.einsum('nij,nj->ni', S[g.J[:, c]], P)[:, :3]
    return out
def report(g, clips, cname, frac, top=0):
    c = clips['clips'][cname]; f = int(round(frac * (c['n'] - 1))); q = c['q'][f]
    deltas = {b: qmat(q[i]) for i, b in enumerate(clips['bones'])}
    M = pose_mats(g, clips['bones'], deltas, np.array(c['hips'][f]))
    X = skin(g, M); tri = g.idx.reshape(-1, 3); e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    r0 = np.linalg.norm(g.pos[e[:, 0]] - g.pos[e[:, 1]], axis=1); r1 = np.linalg.norm(X[e[:, 0]] - X[e[:, 1]], axis=1)
    m = r0 > 2e-4; ratio = np.where(m, r1 / np.maximum(r0, 1e-9), 1.0)
    bad = (ratio > 2.5) & (r1 > 0.04)
    vb = np.unique(e[bad].ravel()); dom = g.J[np.arange(len(g.pos)), np.argmax(g.W, 1)]
    from collections import Counter
    cnt = Counter(g.names[g.joints.index(g.joints[k])] for k in dom[vb]) if len(vb) else {}
    return float(np.percentile(ratio[m], 99.9)), int(bad.sum()), dict(Counter(cnt).most_common(6)), vb
if __name__ == '__main__':
    g = Glb(sys.argv[1]); clips = json.load(open(sys.argv[2])); cn = sys.argv[3]
    names = list(clips['clips']) if cn == 'all' else [cn]
    for n in names:
        fr = [0.2, 0.4, 0.6, 0.8] if cn == 'all' else [float(sys.argv[4])]
        worst = max((report(g, clips, n, f) for f in fr), key=lambda r: r[1])
        print(f'{n:34s} p99.9={worst[0]:.2f} arestas>2.5x={worst[1]:5d} {worst[2]}')
