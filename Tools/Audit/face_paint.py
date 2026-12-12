#!/usr/bin/env python3
"""Pinta as variantes de olho/boca do rosto (região limpa criada por face_chart.py) e grava no atlas + rig.json.
uso: face_paint.py <id> <dir_com_atlas_e_chart>   (lê <id>_albedo.png, config em CFG)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sys, json, os
import numpy as np, cv2

CH = 1024
# Configuração por personagem, em pixels da região de rosto (1024x1024).
# eye: (cx, cy, rx, ry, ângulo°)  mouth: (cx, cy_linha_labios, largura_labios)
CFG = {
 'dan': {
  'eyes': [(300, 315, 6, 95, -30, 26, 26), (650, 318, -6, 95, -30, 26, 26)],
  'mouth': (496, 642, 250),
  'lash': (50, 36, 38), 'inner': (70, 28, 40), 'teeth': (235, 228, 220),
 },
 'trinity': {
  'eyes': [(207, 275, 14, 100, -42, 40, 32), (597, 268, -12, 100, -42, 40, 32)],
  'mouth': (408, 590, 190),
  'lash': (58, 36, 38), 'inner': (78, 28, 40), 'teeth': (235, 228, 220),
 },
}

def feather(m, k):
    k = k | 1
    return cv2.GaussianBlur(m.astype(np.float32), (k, k), 0)

def ellipse_mask(shape, cx, cy, rx, ry, ang):
    m = np.zeros(shape[:2], np.uint8)
    cv2.ellipse(m, (int(cx), int(cy)), (int(rx), int(ry)), ang, 0, 360, 255, -1)
    return m.astype(np.float32) / 255.0

def skin_below(img, cx, cy, rx, ry):
    y = int(min(CH - 20, cy + ry * 1.25)); x = int(cx)
    patch = img[y:y + 14, x - 25:x + 25].reshape(-1, 3)
    return np.median(patch, axis=0)

def eye_variant(base, eye, cfg, state):
    """Fecha o olho DEFORMANDO a própria textura (a pálpebra superior desce sobre o olho), sem pintar por cima.
    eye = (cx, cy, ang, hw, top, bot, pad): top/bot = distância (px, no quadro girado) do centro até os cílios superiores / pálpebra inferior."""
    f = {'closed': 1.0, 'half': 0.5}[state]
    cx, cy, ang, hw, top, bot, pad = eye
    S = int(hw * 2 + 90); h = S // 2
    # recorte quadrado girado para o olho ficar horizontal
    M = cv2.getRotationMatrix2D((cx, cy), ang, 1.0); M[0, 2] += h - cx; M[1, 2] += h - cy
    patch = cv2.warpAffine(base, M, (S, S), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    t0, b0 = h + top, h + bot            # linhas do olho no recorte
    pad2 = 18
    yc = t0 + f * (b0 - t0) * 0.85
    ye = max(yc + 2.0, yc + (1 - f) * (b0 - t0))
    xp = [t0 - pad, yc, ye, b0 + pad2]
    fp = [t0 - pad, t0, b0, b0 + pad2]
    ys = np.arange(S, dtype=np.float32)
    src_y = np.interp(ys, xp, fp).astype(np.float32)
    map_y = np.repeat(src_y[:, None], S, 1)
    map_x = np.repeat(np.arange(S, dtype=np.float32)[None, :], S, 0)
    warped = cv2.remap(patch, map_x, map_y, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    if state == 'closed':   # linha de cílios sobre o fecho da pálpebra (fina nas pontas)
        lay = np.zeros((S, S), np.float32)
        xs = np.linspace(-0.88, 0.88, 60)
        for i in range(len(xs) - 1):
            th = max(1, int(6 * (1.0 - abs(xs[i]) ** 2) + 1))
            p0 = (int(h + xs[i] * hw), int(yc + 4 + 10 * xs[i] ** 2)); p1 = (int(h + xs[i + 1] * hw), int(yc + 4 + 10 * xs[i + 1] ** 2))
            cv2.line(lay, p0, p1, 1.0, th, cv2.LINE_AA)
        lay = feather(lay, 5)[..., None] * 0.8
        warped = warped * (1 - lay) + np.array(cfg['lash'], np.float32) * lay
    # máscara suave (elipse) e volta ao quadro original
    mk = np.zeros((S, S), np.uint8)
    cv2.ellipse(mk, (h, h + int((top + bot) / 2)), (int(hw * 1.02), int((bot - top) / 2 + pad * 0.9)), 0, 0, 360, 255, -1)
    mk = feather(mk.astype(np.float32) / 255.0, 25)[..., None]
    mix = warped * mk + patch * (1 - mk)
    Mi = cv2.invertAffineTransform(M)
    back = cv2.warpAffine(mix.astype(np.float32), Mi, (base.shape[1], base.shape[0]), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    mkb = cv2.warpAffine(mk[..., 0], Mi, (base.shape[1], base.shape[0]), flags=cv2.INTER_LINEAR)[..., None]
    out = back * mkb + base.astype(np.float32) * (1 - mkb)
    return np.clip(out, 0, 255).astype(np.uint8)

def mouth_variant(base, mouth, cfg, state):
    cx, cy, w = mouth
    out = base.astype(np.float32).copy()
    spec = {'A': (0.46, 12, 16), 'B': (0.60, 22, 40), 'O': (0.24, 30, 30)}[state]
    k = w / 300.0
    rw, up, dn = spec[0] * w / 2, spec[1] * k, spec[2] * k
    h = (up + dn) / 2
    c0 = cy + (dn - up) / 2
    m = np.zeros(base.shape[:2], np.uint8)
    cv2.ellipse(m, (int(cx), int(c0)), (int(rw), int(h)), 0, 0, 360, 255, -1, cv2.LINE_AA)
    m = feather(m.astype(np.float32) / 255.0, 5)[..., None]
    inner = np.zeros_like(out) + np.array(cfg['inner'], np.float32)
    # dentes superiores (só em B/A larga)
    if state in ('A', 'B'):
        th = np.zeros(base.shape[:2], np.uint8)
        cv2.ellipse(th, (int(cx), int(c0 - h * 0.35)), (int(rw * 0.82), int(max(3, h * 0.38))), 0, 180, 360, 255, -1, cv2.LINE_AA)
        th = feather(th.astype(np.float32) / 255.0, 3)[..., None]
        inner = inner * (1 - th) + np.array(cfg['teeth'], np.float32) * th * 0.9
    # língua rosada embaixo
    tg = np.zeros(base.shape[:2], np.uint8)
    cv2.ellipse(tg, (int(cx), int(c0 + h * 0.55)), (int(rw * 0.55), int(max(3, h * 0.38))), 0, 0, 180, 255, -1, cv2.LINE_AA)
    tg = feather(tg.astype(np.float32) / 255.0, 5)[..., None]
    inner = inner * (1 - tg) + np.array((150, 70, 82), np.float32) * tg * 0.9
    out = out * (1 - m) + inner * m
    # lábio inferior desce: borda rosada logo abaixo da abertura
    rim = np.zeros(base.shape[:2], np.uint8)
    cv2.ellipse(rim, (int(cx), int(c0 + 1)), (int(rw + 5), int(h + 4)), 0, 0, 360, 255, 3, cv2.LINE_AA)
    rim = feather(rim.astype(np.float32) / 255.0, 5)[..., None] * 0.55
    lipc = np.median(base[int(cy + 10):int(cy + 28), int(cx - 30):int(cx + 30)].reshape(-1, 3), axis=0).astype(np.float32) * 0.82
    out = out * (1 - rim * (1 - m)) + lipc * rim * (1 - m)
    return np.clip(out, 0, 255).astype(np.uint8)

# estilização de rosto fotográfico: (elipse da pele, olhos [(cx,cy,hw,tilt)])
STYLE = {'hethepheres': ((530, 520, 330, 420), [(375, 285, 90, -5), (690, 285, 90, 5)])}

# faixa escura da malha sob o nariz (emenda das duas camadas do gráfico): caixa (x0, x1, y0, y1) no gráfico de rosto
CLEAN = {'varhen': (230, 800, 515, 575)}

TONE = {'marie': ((510, 600, 340, 330, 390), (0.84, 0.78, 0.76))}

def clean_band(chart, box):
    """Troca a faixa escura da malha (sobre a boca) por pele: cor da face acima, suavizada, com leve degradê."""
    x0, x1, y0, y1 = box
    g = chart.astype(np.float32)
    lum = g.max(2)
    m = np.zeros(lum.shape, np.uint8)
    m[y0:y1, x0:x1] = (lum[y0:y1, x0:x1] < 120)
    m = cv2.dilate(m, np.ones((9, 9), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8))
    top = np.median(g[y0 - 40:y0 - 15, x0:x1], axis=1)  # (40..,3) por linha; reduz depois
    top = np.median(g[y0 - 40:y0 - 15, :, :], axis=0)   # cor por coluna
    top = cv2.GaussianBlur(top[None], (0, 0), 25)[0]
    chin = np.median(g[y1 + 5:y1 + 25, 450:550].reshape(-1, 3), axis=0)
    ys = np.arange(chart.shape[0], dtype=np.float32)[:, None, None]
    t = np.clip((ys - y0) / max(1, y1 - y0), 0, 1) * 0.5
    fill = top[None] * (1 - t) + chin[None, None] * t
    mk = feather(m.astype(np.float32), 21)[..., None]
    return np.clip(g * (1 - mk) + fill * mk, 0, 255).astype(np.uint8)

def main(cid, d):
    if cid in CFG: cfg = CFG[cid]
    else:   # proposta automática (face_auto.py), revisada nas capturas
        pr = json.load(open(f'{d}/proposal.json'))
        cfg = {'eyes': [tuple(e) for e in pr.get('eyes', [])], 'mouth': tuple(pr['mouth']), 'lash': (50, 36, 38), 'inner': (70, 28, 40), 'teeth': (235, 228, 220)}
        if cid in CLEAN: cfg['clean'] = CLEAN[cid]
        if not cfg['eyes']: cfg['eyes'] = [(CH // 2, 200, 0, 60, -20, 20, 20)]   # sem olhos: banda inofensiva, nunca selecionada pelo FaceAnim
    atlas = cv2.cvtColor(cv2.imread(f'{d}/{cid}_albedo.png'), cv2.COLOR_BGR2RGB)
    H, W = atlas.shape[:2]
    chart = atlas[2048:2048 + CH, :CH].copy()
    if cid in TONE:   # pele estourada: ganho por canal na parte baixa do rosto (acima dos olhos não mexe)
        (tcx, tcy, trx, try_, y0), gain = TONE[cid]
        yy, xx = np.mgrid[0:CH, 0:CH].astype(np.float32)
        mm = (((xx - tcx) / trx) ** 2 + ((yy - tcy) / try_) ** 2 < 1).astype(np.float32) * (yy > y0)
        mm = cv2.GaussianBlur(mm, (0, 0), 22)[..., None]
        chart = np.clip(chart * (1 - mm) + chart * np.array(gain, np.float32)[None, None] * mm, 0, 255).astype(np.uint8)
        atlas[2048:2048 + CH, :CH] = chart
    if cid in STYLE:
        import face_style
        chart = face_style.stylize(chart, *STYLE[cid]); atlas[2048:2048 + CH, :CH] = chart
    if 'clean' in cfg:
        chart = clean_band(chart, cfg['clean'])
        atlas[2048:2048 + CH, :CH] = chart
    # bandas
    eyes = cfg['eyes']
    ey0 = int(min(e[1] - 110 for e in eyes)); ey1 = int(max(e[1] + 110 for e in eyes))
    cx, cy, w = cfg['mouth']
    my0 = int(cy - 60); my1 = int(cy + 90)
    ev = ['half', 'closed']; mv = ['A', 'B', 'O']
    M = 16   # margem repetida do rosto base acima/abaixo de cada faixa: evita linha na emenda (filtro bilinear/mipmap)
    eh, mh = ey1 - ey0, my1 - my0
    need = 2048 + max(CH, len(ev) * (eh + 2 * M) + len(mv) * (mh + 2 * M))
    assert need <= H, 'atlas pequeno: aumente ATLAS_H em face_chart.py (%d > %d)' % (need, H)
    row = 2048
    rig = {'atlas': [W, H], 'chart_origin': [0, 2048], 'chart': CH, 'variant_x': CH, 'eye_band': [ey0, ey1], 'mouth_band': [my0, my1], 'eye_states': {}, 'mouth_states': {}}
    for s in ev:
        img = chart.copy()
        for e in eyes: img = eye_variant(img, e, cfg, s)
        atlas[row:row + eh + 2 * M, CH:CH + CH] = img[ey0 - M:ey1 + M]
        rig['eye_states'][s] = row + M - 2048; row += eh + 2 * M
    for s in mv:
        img = mouth_variant(chart, cfg['mouth'], cfg, s)
        atlas[row:row + mh + 2 * M, CH:CH + CH] = img[my0 - M:my1 + M]
        rig['mouth_states'][s] = row + M - 2048; row += mh + 2 * M
    cv2.imwrite(f'{d}/{cid}_albedo.png', cv2.cvtColor(atlas, cv2.COLOR_RGB2BGR))
    json.dump(rig, open(f'{d}/rig.json', 'w'), indent=1)
    # folha de prova
    sheet = np.concatenate([np.concatenate([eye_variant(chart, *[None] * 0, ) if False else chart[ey0:ey1]] + [atlas[2048 + rig['eye_states'][s]:2048 + rig['eye_states'][s] + eh, CH:CH * 2] for s in ev], 0)], 0)
    cv2.imwrite(f'{d}/eyes_proof.png', cv2.cvtColor(sheet, cv2.COLOR_RGB2BGR))
    msheet = np.concatenate([chart[my0:my1]] + [atlas[2048 + rig['mouth_states'][s]:2048 + rig['mouth_states'][s] + mh, CH:CH * 2] for s in mv], 0)
    cv2.imwrite(f'{d}/mouth_proof.png', cv2.cvtColor(msheet, cv2.COLOR_RGB2BGR))
    print('ok', rig)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
