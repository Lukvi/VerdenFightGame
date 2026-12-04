#!/usr/bin/env python3
"""Mede a velocidade de solo (gs) de clipes de locomoção NO ESQUELETO DE DESTINO e o deslizamento residual a uma velocidade de jogo.
Pé de apoio = o mais baixo em cada quadro; gs = recuo médio desse pé em relação ao quadril (cinemática direta do rig do jogo).
Uso: foot_slip.py <modelo.glb> <clips.json> [--write] [--speed 2.52] clip1 clip2 ... (sem clipes: todos com 'gs' > 0)"""
import sys, json
import numpy as np
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import stretch_report as S
def measure(g, cl, cn):
    c = cl['clips'][cn]; n = c['n']; fps = c['fps']; bones = cl['bones']
    ids = {g.N[j]['name']: j for j in g.joints}; zs = []
    for f in range(n):
        deltas = {b: S.qmat(c['q'][f][i]) for i, b in enumerate(bones)}
        M = S.pose_mats(g, None, deltas, np.array(c['hips'][f]))
        hp = M[ids['Hips']][:3, 3]; L = M[ids['LeftFoot']][:3, 3]; R = M[ids['RightFoot']][:3, 3]
        zs.append([L[2] - hp[2], R[2] - hp[2], L[1], R[1]])
    Z = np.array(zs); v = []; wrap = np.vstack([Z, Z[1:2]])
    ymin = min(Z[:, 2].min(), Z[:, 3].min())
    for i in range(1, len(wrap)):
        k = 0 if wrap[i, 2] < wrap[i, 3] else 1
        if wrap[i, 2 + k] > ymin + 0.045 or wrap[i - 1, 2 + k] > ymin + 0.045:
            continue   # só quadros com o pé de apoio em contato (exclui fase aérea da corrida)
        v.append(max(0.0, -(wrap[i, k] - wrap[i - 1, k]) * fps))
    return float(np.mean(v)) if v else 0.0
if __name__ == '__main__':
    a = sys.argv[1:]; write = '--write' in a; a = [x for x in a if x != '--write']
    sp = 2.52
    if '--speed' in a: i = a.index('--speed'); sp = float(a[i + 1]); del a[i:i + 2]
    g = S.Glb(a[0]); cl = json.load(open(a[1])); names = a[2:] or [k for k, v in cl['clips'].items() if v.get('gs', 0) > 0]
    for cn in names:
        gs = measure(g, cl, cn); old = cl['clips'][cn].get('gs', 0)
        rate = sp / gs if gs > 0 else 0
        print(f'{cn:24s} gs_medido={gs:5.2f} (antigo {old:5.2f})  taxa p/ {sp} u/s = {rate:4.2f}x')
        if write: cl['clips'][cn]['gs'] = round(gs, 3)
    if write: json.dump(cl, open(a[1], 'w'), separators=(',', ':'))
