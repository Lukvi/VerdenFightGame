#!/usr/bin/env python3
"""Cria uma região de rosto limpa (projeção planar frontal) no atlas de um personagem.
uso: face_chart.py <id> <out_dir> [--box x0,x1,y0,y1]   (caixa do rosto em coordenadas da malha)
Saída: <out_dir>/<id>.glb, <id>_albedo.png (atlas 2048x3072), chart_debug.png, chart.json (mapa p/ pintura)."""
import sys, json, os
import numpy as np, cv2
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(__file__))
from glb_io import Glb

MIN_WIN = 4          # pixels mínimos que o triângulo precisa "ganhar" no z-buffer para entrar no rosto
CH = 1024            # tamanho da região de rosto (pixels)
ATLAS_W, ATLAS_H = 2048, 3200

def build(cid, out, box, skin_rule, rear=False, front_from=None):
    # skin_rule(col, cen) -> máscara booleana (cor e posição do centroide)
    base = f'Assets/Characters/{cid}/Model/'
    gp = base + cid + '.glb'; ap = base + cid + '_albedo.png'
    if os.path.exists(gp + '.orig'): gp += '.orig'     # sempre parte do modelo original
    if os.path.exists(ap + '.orig'): ap += '.orig'
    g = Glb(gp)
    old = cv2.cvtColor(cv2.imread(ap), cv2.COLOR_BGR2RGB)
    oh, ow = old.shape[:2]
    P, T, UV = g.P, g.T, g.UV
    hi = g.names.index('Head')
    dom = g.J[np.arange(len(P)), g.W.argmax(1)]
    tn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]).astype(np.float64)
    tn /= np.maximum(np.linalg.norm(tn, axis=1)[:, None], 1e-12)
    cen = P[T].mean(1)
    x0, x1, y0, y1 = box
    cand = (dom[T] == hi).all(1) & (tn[:, 2] > 0.2) & (cen[:, 0] > x0) & (cen[:, 0] < x1) & (cen[:, 1] > y0) & (cen[:, 1] < y1)
    # cor média do triângulo no atlas antigo
    uvc = UV[T].mean(1)
    px = np.clip((uvc * [ow, oh]).astype(int), 0, [ow - 1, oh - 1])
    col = old[px[:, 1], px[:, 0]].astype(int)
    skin = skin_rule(col, cen) & cand
    # fecha buracos (olhos): planta no plano xy e preenche
    s = 2000.0
    ox, oy = x0, y0
    def to_pix(p):
        return np.stack([(p[..., 0] - ox) * s, (y1 - p[..., 1]) * s], -1)
    mask = np.zeros((int((y1 - y0) * s) + 2, int((x1 - x0) * s) + 2), np.uint8)
    for t in T[skin]:
        cv2.fillConvexPoly(mask, to_pix(P[t]).astype(np.int32), 1)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    filled = ndi.binary_fill_holes(mask).astype(np.uint8)
    # maior componente = rosto
    nl, lab = cv2.connectedComponents(filled)
    if nl > 2:
        sizes = [(lab == k).sum() for k in range(1, nl)]
        filled = (lab == 1 + int(np.argmax(sizes))).astype(np.uint8)
    cp = to_pix(cen).astype(int)
    inside = (cp[:, 0] >= 0) & (cp[:, 0] < filled.shape[1]) & (cp[:, 1] >= 0) & (cp[:, 1] < filled.shape[0])
    sel = np.zeros(len(T), bool)
    sel[inside] = filled[cp[inside, 1], cp[inside, 0]] > 0
    sel &= cand
    print('triângulos do rosto:', sel.sum(), 'de', cand.sum(), 'candidatos')
    # limites planares do rosto
    vsel = np.unique(T[sel])
    mn = P[vsel][:, :2].min(0); mx = P[vsel][:, :2].max(0)
    ext = (mx - mn); sc = (CH - 32) / max(ext[0], ext[1])
    def chart_xy(p):
        return np.stack([(p[:, 0] - mn[0]) * sc + 16, (mx[1] - p[:, 1]) * sc + 16], -1)
    # raster com z-buffer: guarda UV antigo interpolado
    idbuf = np.full((CH, CH), -1, np.int64)
    uvmap = np.zeros((CH, CH, 2), np.float32); zb = np.full((CH, CH), 1e9 if rear else -1e9, np.float32)
    if rear and front_from: zb[front_from:] = -1e9   # abaixo desta linha: camada da frente (boca/queixo); acima: a de trás (olhos sob a franja)
    cov = np.zeros((CH, CH), bool)
    for ti in np.where(sel)[0]:
        t = T[ti]; q = chart_xy(P[t]); z = P[t][:, 2]
        bx0, by0 = np.floor(q.min(0)).astype(int); bx1, by1 = np.ceil(q.max(0)).astype(int)
        bx0 = max(bx0, 0); by0 = max(by0, 0); bx1 = min(bx1, CH - 1); by1 = min(by1, CH - 1)
        if bx1 < bx0 or by1 < by0: continue
        xs, ys = np.meshgrid(np.arange(bx0, bx1 + 1) + 0.5, np.arange(by0, by1 + 1) + 0.5)
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9: continue
        l0 = ((q[1, 1] - q[2, 1]) * (xs - q[2, 0]) + (q[2, 0] - q[1, 0]) * (ys - q[2, 1])) / d
        l1 = ((q[2, 1] - q[0, 1]) * (xs - q[2, 0]) + (q[0, 0] - q[2, 0]) * (ys - q[2, 1])) / d
        l2 = 1 - l0 - l1
        m = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
        zz = l0 * z[0] + l1 * z[1] + l2 * z[2]
        sub = zb[by0:by1 + 1, bx0:bx1 + 1]
        if rear and front_from:
            fr = np.zeros(sub.shape, bool); r0 = max(front_from - by0, 0); fr[r0:] = True
            upd = m & np.where(fr, zz > sub, zz < sub)
        else:
            upd = m & ((zz < sub) if rear else (zz > sub))
        if not upd.any(): continue
        uv_i = l0[..., None] * UV[t[0]] + l1[..., None] * UV[t[1]] + l2[..., None] * UV[t[2]]
        sub[upd] = zz[upd]
        idbuf[by0:by1 + 1, bx0:bx1 + 1][upd] = ti
        uvmap[by0:by1 + 1, bx0:bx1 + 1][upd] = uv_i[upd]
        cov[by0:by1 + 1, bx0:bx1 + 1] |= upd
    win = np.bincount(idbuf[idbuf >= 0], minlength=len(T))
    keep = win >= MIN_WIN
    print('triângulos que aparecem na região (camada visível):', int((sel & keep).sum()), 'de', int(sel.sum()))
    sel = sel & keep
    mapx = (uvmap[..., 0] * (ow - 1)).astype(np.float32); mapy = (uvmap[..., 1] * (oh - 1)).astype(np.float32)
    chart = cv2.remap(old, mapx, mapy, cv2.INTER_LINEAR)
    # preenche o que não cobre com o vizinho coberto mais próximo (sem costura nem sangramento)
    idx = ndi.distance_transform_edt(~cov, return_distances=False, return_indices=True)
    chart = chart[idx[0], idx[1]]
    # atlas novo
    atlas = np.zeros((ATLAS_H, ATLAS_W, 3), np.uint8); atlas[:oh, :ow] = cv2.resize(old, (ATLAS_W, 2048)) if (ow, oh) != (2048, 2048) else old
    atlas[2048:2048 + CH, :CH] = chart
    # geometria: vértices novos para o rosto
    nv0 = len(P)
    vmap = {int(v): nv0 + k for k, v in enumerate(vsel)}
    P2 = np.concatenate([P, P[vsel]]); N2 = np.concatenate([g.N, g.N[vsel]]); J2 = np.concatenate([g.J, g.J[vsel]]); W2 = np.concatenate([g.W, g.W[vsel]])
    UV2 = UV.copy(); UV2[:, 1] *= 2048.0 / ATLAS_H
    nuv = chart_xy(P[vsel]); nuv = np.stack([nuv[:, 0] / ATLAS_W, (2048 + nuv[:, 1]) / ATLAS_H], -1).astype(np.float32)
    UV2 = np.concatenate([UV2, nuv])
    C2 = np.zeros((len(P2), 4), np.float32); C2[:, 3] = 1.0; C2[nv0:, 0] = 1.0   # COLOR_0.r = 1 marca o rosto (o shader troca olhos/boca só aqui)
    g.C = C2
    T2 = T.copy()
    for ti in np.where(sel)[0]:
        T2[ti] = [vmap[int(v)] for v in T[ti]]
    g.P, g.N, g.J, g.W, g.UV, g.T = P2, N2, J2, W2, UV2, T2
    # remove normal/metal-rough do material (UV antigos): o toon do jogo não os usa
    m = g.j['materials'][0]; m.pop('normalTexture', None); m['pbrMetallicRoughness'].pop('metallicRoughnessTexture', None)
    os.makedirs(out, exist_ok=True)
    png = cv2.imencode('.png', cv2.cvtColor(atlas, cv2.COLOR_RGB2BGR))[1].tobytes()
    g.save(f'{out}/{cid}.glb', albedo_png=png)
    open(f'{out}/{cid}_albedo.png', 'wb').write(png)
    cv2.imwrite(f'{out}/chart_debug.png', cv2.cvtColor(chart, cv2.COLOR_RGB2BGR))
    info = {'chart_px': CH, 'atlas': [ATLAS_W, ATLAS_H], 'chart_origin_px': [0, 2048], 'mn': mn.tolist(), 'mx': mx.tolist(), 'scale': float(sc), 'margin': 16}
    json.dump(info, open(f'{out}/chart.json', 'w'))
    print('ok', out)

if __name__ == '__main__':
    cid = sys.argv[1]; out = sys.argv[2]
    REAR = '--rear' in sys.argv
    def trinity_rule(c, p):
        ell = (((p[:, 0] + 0.019) / 0.068) ** 2 + ((p[:, 1] - 1.52) / 0.085) ** 2) < 1
        eyes = ((np.abs(p[:, 0] + 0.0538) < 0.03) | (np.abs(p[:, 0] - 0.0102) < 0.03)) & (np.abs(p[:, 1] - 1.556) < 0.02)
        mouth = (np.abs(p[:, 0] + 0.018) < 0.03) & (np.abs(p[:, 1] - 1.495) < 0.014)
        return ell & ((c[:, 2] > 165) | eyes | mouth)
    def trinity_geo(c, p):
        return (((p[:, 0] + 0.019) / 0.068) ** 2 + ((p[:, 1] - 1.52) / 0.085) ** 2) < 1
    rules = {'trinity': ((-0.21, 0.14, 1.38, 1.68), trinity_rule if '--rear' not in sys.argv else trinity_geo)}
    if cid not in rules:
        e = json.load(open('Tools/Face/geo.json'))[cid]['ell']
        def geo_rule(c, p, e=e):
            return (((p[:, 0] - e[0]) / e[2]) ** 2 + ((p[:, 1] - e[1]) / e[3]) ** 2) < 1
        rules[cid] = ((e[0] - e[2] * 1.5, e[0] + e[2] * 1.5, e[1] - e[3] * 1.5, e[1] + e[3] * 1.5), geo_rule)
        REAR = True
    box, rule = rules[cid]
    ff = [int(a.split('=')[1]) for a in sys.argv if a.startswith('--front-from=')]
    build(cid, out, box, rule, REAR, ff[0] if ff else None)
