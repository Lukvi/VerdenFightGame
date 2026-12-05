"""Estiliza um rosto fotográfico (gráfico limpo 1024) para o estilo do elenco: pele em faixas toon, bigode/barba chapados, sobrancelhas e olhos pintados.
uso interno de face_paint.py (cfg['style']); também: face_style.py <in.png> <out.png>"""
import cv2, numpy as np

def feather(m, k):
    return cv2.GaussianBlur(m, (0, 0), k)

def stylize(chart, face, eyes, iris=(120, 140, 150), brow=(70, 52, 44), hair_thr=46, hair_color=(86, 68, 58), lips=(516, 628, 82, 20)):
    """chart RGB uint8 1024². face=(cx,cy,rx,ry) elipse da pele; eyes=[(cx,cy,hw,tilt_deg),...]"""
    img = chart.copy()
    cx, cy, rx, ry = face
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]].astype(np.float32)
    m = (((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 < 1).astype(np.float32)
    m = feather(m, 14)[..., None]
    # 1) pele chapada + pelos (bigode/barba) por máscara de escuro, sombras só em baixa frequência
    lab = cv2.cvtColor(cv2.bilateralFilter(img, 15, 45, 15), cv2.COLOR_RGB2LAB).astype(np.float32)
    Lb = cv2.GaussianBlur(lab[..., 0], (0, 0), 4)
    skinL = float(np.median(Lb[330:420, 430:620]))
    hair = np.zeros(Lb.shape, np.float32)
    hair[430:655, 250:800] = (Lb[430:655, 250:800] < skinL - hair_thr)
    hair[:, :] *= m[..., 0] > 0.5
    hair = cv2.morphologyEx(hair, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    hair = cv2.morphologyEx(hair, cv2.MORPH_CLOSE, np.ones((21, 21), np.uint8))
    hair = cv2.GaussianBlur(hair, (0, 0), 2.2)[..., None]
    skin = np.median(img[330:420, 430:620].reshape(-1, 3), axis=0)
    # sombra suave: desvio de L em baixa frequência (sem os pelos), comprimido
    Ls = cv2.GaussianBlur(np.where(hair[..., 0] > 0.3, skinL, Lb), (0, 0), 26)
    d = np.clip((Ls - skinL) * 0.55, -22, 14)
    skin_img = np.clip(skin[None, None] + d[..., None] * np.array([1.0, 0.95, 0.9])[None, None], 0, 255)
    hair_col = np.array(hair_color, np.float32)[None, None]
    stub = np.zeros(Lb.shape, np.float32); cv2.ellipse(stub, (520, 770), (230, 150), 0, 0, 360, 1, -1)
    stub = cv2.GaussianBlur(stub * (yy > 655), (0, 0), 22)[..., None] * 0.28 * m
    st = skin_img * (1 - hair) + hair_col * hair
    st = st * (1 - stub) + hair_col * stub
    # lábios: faixa rosada chapada sob o bigode
    lip = np.zeros(Lb.shape, np.uint8)
    cv2.ellipse(lip, lips[:2], (lips[2], lips[3]), 0, 0, 360, 255, -1)
    lip = (cv2.GaussianBlur(lip, (0, 0), 3)[..., None] / 255.0)
    st = st * (1 - lip) + np.array([178, 112, 108], np.float32)[None, None] * lip
    out = (img * (1 - m) + st * m).astype(np.uint8)
    # 2) apaga os olhos fotográficos: preenche com pele ao redor
    ov = np.zeros(out.shape[:2], np.float32)
    for (ex, ey, hw, tilt) in eyes:
        cv2.ellipse(ov, (ex, ey), (int(hw * 1.15), 42), tilt, 0, 360, 1, -1)
    ov = feather(ov, 6)[..., None]
    out = (out * (1 - ov) + skin[None, None] * ov).astype(np.uint8)
    # 3) sobrancelhas e olhos pintados
    pil = out.copy()
    for k, (ex, ey, hw, tilt) in enumerate(eyes):
        sgn = -1 if ex < cx else 1
        # sobrancelha: faixa grossa levemente inclinada para dentro
        p0 = (int(ex - hw * 1.05), int(ey - 62 + sgn * -6)); p1 = (int(ex + hw * 1.05), int(ey - 62 + sgn * 6))
        cv2.line(pil, p0, p1, brow, 17, cv2.LINE_AA)
        # olho: amêndoa branca-suja, íris, pupila, brilho, pálpebra superior grossa
        eye = np.zeros(out.shape[:2], np.uint8)
        cv2.ellipse(eye, (ex, ey), (int(hw * 0.78), 22), tilt, 0, 360, 255, -1)
        eye = cv2.GaussianBlur(eye, (0, 0), 1.2)[..., None] / 255.0
        pil = (pil * (1 - eye) + np.array([236, 230, 222])[None, None] * eye).astype(np.uint8)
        ir = (ex + sgn * -3, ey + 1)
        mk = np.zeros(out.shape[:2], np.uint8); cv2.circle(mk, ir, 20, 255, -1)
        mk = (cv2.GaussianBlur(mk, (0, 0), 1.0)[..., None] / 255.0) * eye
        pil = (pil * (1 - mk) + np.array(iris)[None, None] * mk).astype(np.uint8)
        cv2.circle(pil, ir, 9, (28, 26, 30), -1, cv2.LINE_AA)
        cv2.circle(pil, (ir[0] - 6, ir[1] - 7), 4, (250, 250, 250), -1, cv2.LINE_AA)
        a0 = (int(ex - hw * 0.8), int(ey + 2)); a1 = (int(ex + hw * 0.8), int(ey + 2))
        cv2.ellipse(pil, (ex, ey), (int(hw * 0.8), 23), tilt, 195, 345, (34, 26, 28), 7, cv2.LINE_AA)
        cv2.ellipse(pil, (ex, ey), (int(hw * 0.74), 21), tilt, 20, 160, (150, 110, 98), 3, cv2.LINE_AA)
    out = (out * (1 - m) + pil * m).astype(np.uint8)
    return out

if __name__ == '__main__':
    import sys
    c = cv2.cvtColor(cv2.imread(sys.argv[1]), cv2.COLOR_BGR2RGB)
    o = stylize(c, (530, 520, 330, 420), [(375, 285, 90, -5), (690, 285, 90, 5)])
    cv2.imwrite(sys.argv[2], cv2.cvtColor(o, cv2.COLOR_RGB2BGR))
