"""Rigging automático de modelos externos SEM esqueleto (malha única, pose em T) para o esqueleto padrão do jogo.
Uso: python3 rig_external.py -- <id: trinity|dan> <entrada.glb> <saida.glb> [triangulos]
Etapas: (1) decima a malha, (2) normaliza escala/posição (pés em z=0, olhando para -Y), (3) pesos por distância a cápsulas
de osso com máscaras (capa, asas), (4) rebaixa os braços de T para A (o contrato de animação assume pose A),
(5) cria a armadura padrão + ossos extras (Cape_, Wing_), (6) exporta GLB com pele.
Marcos anatômicos (em unidades do modelo original, y para cima, +z para frente) foram medidos nos cortes da malha;
veja LANDMARKS. Resultado: Documentation/Contrato-Modelo.md."""
import os, sys, math, time
import numpy as np
import bpy
from mathutils import Vector

# ---- marcos (modelo original: x lateral, y para cima, z para frente). L = lado esquerdo do personagem (+x)
LANDMARKS = {
    "trinity": {
        "Hb": 1.181, "H": 1.70, "x0": 0.010, "z0": 0.012,
        "hips": (0.52), "spine": 0.62, "chest": 0.74, "neck": 0.90, "head": 0.97, "top": 1.181,
        "sh": (0.075, 0.82), "elbow": (0.225, 0.80), "wrist": (0.335, 0.77), "tip": (0.405, 0.74),
        "leg_x": 0.055, "knee": 0.29, "ankle": 0.055, "toe_z": 0.085, "heel_z": -0.045,
    },
    # Marie (modelo enviado, T-pose, Hb=1.0986): marcos estimados do perfil de corte + renders; ver Documentation/Novos-Personagens/
    "marie": {
        "Hb": 1.0986, "H": 1.58, "x0": 0.0, "z0": 0.105,
        "hips": 0.515, "spine": 0.605, "chest": 0.725, "neck": 0.875, "head": 0.955, "top": 1.0986,
        "sh": (0.072, 0.80), "elbow": (0.205, 0.795), "wrist": (0.305, 0.785), "tip": (0.372, 0.78),
        "leg_x": 0.050, "knee": 0.27, "ankle": 0.060, "toe_z": 0.090, "heel_z": -0.040,
    },
    # lena: marcos derivados do perfil de corte (T-pose) por proporção com a Marie; conferir com Tests/rig_check.gd
    "lena": {
        "Hb": 1.1515, "H": 1.58, "x0": 0.0, "z0": 0.046,
        "hips": 0.54, "spine": 0.634, "chest": 0.76, "neck": 0.917, "head": 1.001, "top": 1.1515,
        "sh": (0.075, 0.839), "elbow": (0.215, 0.833), "wrist": (0.32, 0.823), "tip": (0.405, 0.818),
        "leg_x": 0.052, "knee": 0.283, "ankle": 0.063, "toe_z": 0.090, "heel_z": -0.040,
    },
    # hethepheres: marcos derivados do perfil de corte (T-pose) por proporção com a Marie; conferir com Tests/rig_check.gd
    "hethepheres": {
        "Hb": 1.1591, "H": 1.58, "x0": 0.0, "z0": 0.06,
        "hips": 0.543, "spine": 0.638, "chest": 0.765, "neck": 0.923, "head": 1.008, "top": 1.1591,
        "sh": (0.076, 0.872), "elbow": (0.216, 0.866), "wrist": (0.322, 0.855), "tip": (0.385, 0.846),
        "leg_x": 0.053, "knee": 0.285, "ankle": 0.063, "toe_z": 0.090, "heel_z": -0.040,
    },
    # caesar/razor/penelope: marcos medidos em silhuetas de frente/perfil dos GLBs do Verden3D (T-pose, 1 malha)
    "caesar": {
        "Hb": 1.1595, "H": 1.58, "x0": 0.0, "z0": 0.0,
        "hips": 0.57, "spine": 0.66, "chest": 0.77, "neck": 0.93, "head": 1.00, "top": 1.1595,
        "sh": (0.105, 0.87), "elbow": (0.24, 0.85), "wrist": (0.325, 0.825), "tip": (0.40, 0.81),
        "leg_x": 0.105, "knee": 0.35, "ankle": 0.09, "toe_z": 0.095, "heel_z": -0.045,
    },
    "razor": {
        "Hb": 1.1193, "H": 1.70, "x0": 0.0, "z0": 0.0,
        "hips": 0.56, "spine": 0.65, "chest": 0.76, "neck": 0.915, "head": 0.97, "top": 1.1193,
        "sh": (0.115, 0.87), "elbow": (0.25, 0.855), "wrist": (0.32, 0.83), "tip": (0.397, 0.80),
        "leg_x": 0.09, "knee": 0.33, "ankle": 0.107, "toe_z": 0.095, "heel_z": -0.045,
    },
    "penelope": {
        "Hb": 1.1685, "H": 1.56, "x0": 0.0, "z0": 0.0,
        "hips": 0.57, "spine": 0.67, "chest": 0.78, "neck": 0.945, "head": 1.03, "top": 1.1685,
        "sh": (0.085, 0.88), "elbow": (0.23, 0.86), "wrist": (0.33, 0.84), "tip": (0.40, 0.82),
        "leg_x": 0.052, "knee": 0.27, "ankle": 0.107, "toe_z": 0.09, "heel_z": -0.04,
    },
    "varhen": {   # [A] marcos medidos nas vistas de Tools/Audit/glb_preview.py; braços já à frente em T (arm_z = z de cotovelo, pulso, ponta)
        "Hb": 1.1503, "H": 1.76, "x0": 0.008, "z0": 0.0,
        "hips": 0.585, "spine": 0.67, "chest": 0.78, "neck": 0.945, "head": 1.005, "top": 1.1503,
        "sh": (0.13, 0.89), "elbow": (0.235, 0.885), "wrist": (0.325, 0.865), "tip": (0.385, 0.83), "arm_z": (0.11, 0.17, 0.27),
        "leg_x": 0.085, "knee": 0.32, "ankle": 0.095, "toe_z": 0.09, "heel_z": -0.04,
    },
    "dan": {
        "Hb": 0.80, "H": 1.80, "x0": 0.0, "z0": 0.085,
        "hips": 0.40, "spine": 0.46, "chest": 0.54, "neck": 0.65, "head": 0.71, "top": 0.80,
        "sh": (0.085, 0.625), "elbow": (0.170, 0.615), "wrist": (0.245, 0.605), "tip": (0.300, 0.600),
        "leg_x": 0.050, "knee": 0.20, "ankle": 0.045, "toe_z": 0.075, "heel_z": -0.050,
    },
}
REACH = {"Hips": .10, "Spine": .09, "Chest": .13, "Neck": .05, "Head": .10, "Shoulder": .055, "UpperArm": .05, "LowerArm": .045,
         "Hand": .04, "UpperLeg": .075, "LowerLeg": .06, "Foot": .05, "Toes": .035}


def bones_tpose(L):
    """Ossos padrão em espaço normalizado (unidades do modelo, ainda em T): nome -> (pai, cabeça, cauda) (x, up, fwd)."""
    f = lambda y, x=0.0, z=0.0: (x, y, z)
    b = {
        "Hips": (None, f(L["hips"]), f(L["spine"])),
        "Spine": ("Hips", f(L["spine"]), f(L["chest"])),
        "Chest": ("Spine", f(L["chest"]), f(L["neck"])),
        "Neck": ("Chest", f(L["neck"]), f(L["head"])),
        "Head": ("Neck", f(L["head"]), f(L["top"])),
    }
    for side, sg in (("Left", 1), ("Right", -1)):
        sh = (sg * L["sh"][0], L["sh"][1], 0.0)
        az = L.get("arm_z", (0.0, 0.0, 0.0))
        el = (sg * L["elbow"][0], L["elbow"][1], az[0])
        wr = (sg * L["wrist"][0], L["wrist"][1], az[1])
        tp = (sg * L["tip"][0], L["tip"][1], az[2])
        b[side + "Shoulder"] = ("Chest", (0.0, L["neck"] - 0.06, 0.0), sh)
        b[side + "UpperArm"] = (side + "Shoulder", sh, el)
        b[side + "LowerArm"] = (side + "UpperArm", el, wr)
        b[side + "Hand"] = (side + "LowerArm", wr, tp)
        lx = sg * L["leg_x"]
        hip = (lx, L["hips"] - 0.02, 0.0)
        kn = (lx * 1.05, L["knee"], 0.0)
        an = (lx * 1.05, L["ankle"], 0.0)
        b[side + "UpperLeg"] = ("Hips", hip, kn)
        b[side + "LowerLeg"] = (side + "UpperLeg", kn, an)
        b[side + "Foot"] = (side + "LowerLeg", an, (lx * 1.05, 0.012, L["toe_z"] * 0.8))
        b[side + "Toes"] = (side + "Foot", (lx * 1.05, 0.012, L["toe_z"] * 0.8), (lx * 1.05, 0.010, L["toe_z"] + 0.03))
    return b


def seg_dist_np(P, a, b):
    a = np.asarray(a, np.float32); b = np.asarray(b, np.float32)
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(1e-9, float(ab @ ab)), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


def rot_about_z(P, pivot, ang):
    """Rotação em torno do eixo 'fwd' (z do modelo): braço desce no plano frontal (x,y)."""
    c, s = math.cos(ang), math.sin(ang)
    d = P - pivot
    x = d[:, 0] * c - d[:, 1] * s
    y = d[:, 0] * s + d[:, 1] * c
    return np.stack([x + pivot[0], y + pivot[1], d[:, 2] + pivot[2]], axis=1)


def _mat(name, rgb, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    return m


def _prism(name, pts_front, z0, z1, mat, taper_tip=None):
    """Prisma extrudado ao longo de -Y (frente do personagem) a partir de um perfil no plano (x, z)."""
    me = bpy.data.meshes.new(name)
    verts, faces = [], []
    n = len(pts_front)
    for (x, z) in pts_front:
        verts.append((x, z0, z))
    for (x, z) in pts_front:
        verts.append((x, z1, z))
    tip = None
    if taper_tip is not None:
        verts.append(taper_tip); tip = len(verts) - 1
    for i in range(n):
        j = (i + 1) % n
        if tip is None:
            faces.append((i, j, n + j, n + i))
        else:
            faces.append((i, j, n + j, n + i))
            faces.append((n + i, n + j, tip))
    faces.append(tuple(range(n))[::-1])
    if tip is None:
        faces.append(tuple(range(n, 2 * n)))
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(mat)
    return ob


def make_sword(aob, hc, Hn):
    """Lumina: lâmina dourada (canônico: espada de lâmina dourada); formas ADAPTAÇÃO do conceito."""
    cx, cy, cz = float(hc[0]), float(-hc[2]), float(hc[1])  # Blender
    gold = _mat("metal_lumina_blade", (0.98, 0.80, 0.36), 0.8)
    guardm = _mat("metal_lumina_guard", (0.80, 0.62, 0.28), 0.8)
    grip = _mat("lumina_grip", (0.20, 0.10, 0.08))
    parts = []
    # perfis em (x, z); extrusão em Y negativo (frente)
    parts.append(_prism("grip", [(-.011, -.011), (.011, -.011), (.011, .011), (-.011, .011)], cy + 0.09, cy - 0.10, grip))
    parts.append(_prism("pommel", [(-.018, -.016), (.018, -.016), (.018, .016), (-.018, .016)], cy + 0.115, cy + 0.09, guardm))
    parts.append(_prism("guard", [(-.085, -.010), (.085, -.010), (.085, .010), (-.085, .010)], cy - 0.10, cy - 0.125, guardm))
    parts.append(_prism("blade", [(-.020, -.0035), (.020, -.0035), (.020, .0035), (-.020, .0035)], cy - 0.125, cy - 0.60, gold, taper_tip=(0.0, cy - 0.68, 0.0)))
    for p in parts:
        p.location = (cx, 0, cz)
        p.parent = aob
        g = p.vertex_groups.new(name="Weapon_R")
        g.add(list(range(len(p.data.vertices))), 1.0, "REPLACE")
        m = p.modifiers.new("Armature", "ARMATURE"); m.object = aob


def main():
    cid, src, dst = sys.argv[sys.argv.index("--") + 1:][:3]
    tris = int(sys.argv[sys.argv.index("--") + 4]) if len(sys.argv) > sys.argv.index("--") + 4 else 45000
    L = LANDMARKS[cid]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    ob.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = ob.data
    print("polys antes:", len(me.polygons))
    if len(me.polygons) > tris * 1.15:
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=1e-6); bpy.ops.object.mode_set(mode="OBJECT")
        m = ob.modifiers.new("dec", "DECIMATE"); m.ratio = tris / len(ob.data.polygons)
        bpy.ops.object.modifier_apply(modifier="dec")
        me = ob.data
    n = len(me.vertices)
    V = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3)
    # Blender (X, Y=-fwd, Z=up) -> espaço do modelo (x, up, fwd)
    P = np.stack([V[:, 0], V[:, 2], -V[:, 1]], axis=1)
    print("bbox", P.min(0), P.max(0))
    # cor por vértice (amostra da textura) para máscaras de capa/asa
    col = None
    try:
        img = [i for i in bpy.data.images if i.size[0] > 0][0]
        px = np.empty(img.size[0] * img.size[1] * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(img.size[1], img.size[0], 4)
        uvl = me.uv_layers.active.data
        loopuv = np.empty(len(uvl) * 2, np.float32); uvl.foreach_get("uv", loopuv); loopuv = loopuv.reshape(-1, 2)
        lv = np.empty(len(uvl), np.int32); me.loops.foreach_get("vertex_index", lv)
        vuv = np.zeros((n, 2), np.float32); vuv[lv] = loopuv
        xi = np.clip((vuv[:, 0] * (img.size[0] - 1)).astype(int), 0, img.size[0] - 1)
        yi = np.clip((vuv[:, 1] * (img.size[1] - 1)).astype(int), 0, img.size[1] - 1)
        col = px[yi, xi, :3]
        print("cor amostrada da textura")
        # reduz textura para 2048
        if img.size[0] > 2048:
            img.scale(2048, 2048)
    except Exception as e:
        print("sem cor:", e)
    # normaliza: centro (x0,z0), pés em y=0 (já), escala H/Hb
    s = L["H"] / L["Hb"]
    Pn = P.copy(); Pn[:, 0] -= L["x0"]; Pn[:, 2] -= L["z0"]; Pn *= s
    Ls = {k: (v * s if isinstance(v, float) else tuple(c * s for c in v)) for k, v in L.items() if k not in ("Hb", "H", "x0", "z0")}
    Hn = L["H"]
    B = bones_tpose(Ls)
    names = list(B.keys())
    seg = {k: (np.array(B[k][1], np.float32), np.array(B[k][2], np.float32)) for k in names}
    # ---------------- pesos
    D = np.stack([seg_dist_np(Pn, *seg[k]) for k in names], axis=1)
    R = np.array([[r for suf, r in REACH.items() if k.endswith(suf)][0] * Hn for k in names], np.float32)
    W = np.exp(-((D / R) ** 2) * 1.6)
    # quem pode influenciar o quê (evita braço puxando perna etc.)
    x = Pn[:, 0]; y = Pn[:, 1]; z = Pn[:, 2]
    for i, k in enumerate(names):
        if "Leg" in k or k.endswith(("Foot", "Toes")):
            W[:, i] *= (y < Ls["hips"] + 0.10 * Hn)
            side = 1 if k.startswith("Left") else -1
            W[:, i] *= np.where(x * side > -0.02 * Hn, 1.0, 0.15)
        if "Arm" in k or k.endswith("Hand") or k.endswith("Shoulder"):
            side = 1 if k.startswith("Left") else -1
            W[:, i] *= np.where(x * side > 0.0, 1.0, 0.1)
            W[:, i] *= (y > Ls["chest"] - 0.05 * Hn)
        if k in ("Head", "Neck"):
            W[:, i] *= (y > Ls["neck"] - 0.06 * Hn)
    extras = {}
    # ---------------- máscaras
    mask_cape = np.zeros(n, bool); mask_wing = np.zeros(n, bool)
    CAPE_STEP = 0.17 * s
    if cid in ("marie", "lena", "hethepheres", "varhen") and col is not None:
        CAPE_STEP = 0.135 * s
        # capa por GEOMETRIA (forro escuro incluso): camada mais externa atrás do corpo + abas laterais abaixo da altura dos braços
        mask_cape = (y > 0.25 * Hn) & (y < Ls["neck"] + 0.02) & ((z < -0.089 * Hn) | ((np.abs(x) > 0.17 * Hn) & (y < 0.66 * Hn)))
        for i in range(1, 5):
            extras[f"Cape_{i}"] = ("Chest" if i == 1 else f"Cape_{i-1}", (0, Ls["neck"] - 0.05 - (i - 1) * CAPE_STEP, -0.07 * s), (0, Ls["neck"] - 0.05 - i * CAPE_STEP, -0.085 * s))
    if cid == "trinity" and col is not None:
        red = (col[:, 0] > 0.30) & (col[:, 0] > col[:, 1] * 1.8) & (col[:, 0] > col[:, 2] * 1.8)
        mask_cape = red & (y > 0.34 * Hn / 1.0) & (y < Ls["neck"] + 0.02) & ((z < -0.02 * Hn) | (np.abs(x) > 0.12 * Hn) | (y < Ls["chest"]))
        for i in range(1, 5):
            extras[f"Cape_{i}"] = ("Chest" if i == 1 else f"Cape_{i-1}", (0, Ls["neck"] - 0.05 - (i - 1) * 0.17 * s, -0.07 * s), (0, Ls["neck"] - 0.05 - i * 0.17 * s, -0.085 * s))
    if cid == "dan":
        mask_wing = (z < -0.05 * Hn) & (y > 0.42 * Hn / 1.0 * 0.9) & (np.abs(x) > 0.045 * Hn)
        for side, sg, nm in (("Left", 1, "Wing_1"), ("Right", -1, "Wing_2")):
            extras[nm] = ("Chest", (sg * 0.07 * s, Ls["chest"] + 0.04 * s, -0.07 * s), (sg * 0.50 * s, Ls["chest"] + 0.55 * s, -0.40 * s))
    # pesos de máscaras
    for nm, (par, h, t) in extras.items():
        names.append(nm); seg[nm] = (np.array(h, np.float32), np.array(t, np.float32))
        W = np.concatenate([W, np.zeros((n, 1), np.float32)], axis=1)
    idx = {k: i for i, k in enumerate(names)}
    if mask_cape.any():
        # topo -> Chest/Spine; resto distribui pelos Cape_i conforme a altura
        top_y = Ls["neck"] - 0.05 * s; step = CAPE_STEP
        for vi in np.where(mask_cape)[0]:
            row = np.zeros(len(names), np.float32)
            t = np.clip((top_y - y[vi]) / (4 * step), 0, 1) * 4
            for i in range(1, 5):
                row[idx[f"Cape_{i}"]] = max(0.0, 1.0 - abs(t - (i - 0.5)) / 1.0)
            row[idx["Chest"]] = max(0.0, 1.3 - t) * 1.0 + 0.2
            row[idx["Spine"]] = 0.12 * (y[vi] < Ls["chest"])
            W[vi] = row
    if mask_wing.any():
        for vi in np.where(mask_wing)[0]:
            sg = 1 if x[vi] > 0 else -1
            nm = "Wing_1" if sg > 0 else "Wing_2"
            root = seg[nm][0]
            t = float(np.clip(np.linalg.norm(Pn[vi] - root) / (0.5 * s), 0, 1))
            row = np.zeros(len(names), np.float32)
            row[idx[nm]] = t
            row[idx["Chest"]] = 1.0 - t * 0.9
            W[vi] = row
    # top 4 + normaliza
    keep = np.argsort(-W, axis=1)[:, :4]
    Wt = np.zeros_like(W)
    rows = np.arange(n)[:, None]
    Wt[rows, keep] = W[rows, keep]
    ssum = Wt.sum(1, keepdims=True)
    bad = ssum[:, 0] < 1e-6
    if bad.any():
        near = np.argmin(D[bad], axis=1)
        Wt[np.where(bad)[0], near] = 1.0
        ssum = Wt.sum(1, keepdims=True)
    Wt /= ssum
    # ---------------- T -> A (rebaixa 65 graus os braços, modelo e juntas)
    ang_down = math.radians(65)
    Pa = Pn.copy()
    for side, sg in (("Left", 1), ("Right", -1)):
        pivot = np.array([sg * Ls["sh"][0], Ls["sh"][1], 0.0], np.float32)
        a = -sg * ang_down  # +x (esquerda) gira no sentido horário no plano (x,y) para descer
        wchain = np.zeros(n, np.float32)
        for k, alpha in ((side + "UpperArm", 1.0), (side + "LowerArm", 1.0), (side + "Hand", 1.0), (side + "Shoulder", 0.5)):
            wchain += Wt[:, idx[k]] * alpha
        rp = rot_about_z(Pn, pivot, a)
        Pa = Pa + (rp - Pn) * wchain[:, None]
    # juntas A-pose
    BA = {}
    for k, (par, h, t) in B.items():
        BA[k] = [np.array(h, np.float32), np.array(t, np.float32)]
    for side, sg in (("Left", 1), ("Right", -1)):
        pivot = np.array([sg * Ls["sh"][0], Ls["sh"][1], 0.0], np.float32)
        a = -sg * ang_down
        for k in ("UpperArm", "LowerArm", "Hand"):
            for j in (0, 1):
                BA[side + k][j] = rot_about_z(BA[side + k][j][None, :], pivot, a)[0]
    # ---------------- escreve vértices (modelo -> Blender) e cria armadura
    Vb = np.stack([Pa[:, 0] + 0.0, -Pa[:, 2], Pa[:, 1]], axis=1).astype(np.float32)
    me.vertices.foreach_set("co", Vb.reshape(-1)); me.update()
    for g in list(ob.vertex_groups):
        ob.vertex_groups.remove(g)
    arm = bpy.data.armatures.new("Armature")
    aob = bpy.data.objects.new("Armature", arm)
    bpy.context.scene.collection.objects.link(aob)
    bpy.context.view_layer.objects.active = aob
    bpy.ops.object.mode_set(mode="EDIT")
    tobl = lambda p: Vector((float(p[0]), float(-p[2]), float(p[1])))
    spec = {k: (B[k][0], BA[k][0], BA[k][1]) for k in B}
    for nm, (par, h, t) in extras.items():
        spec[nm] = (par, np.array(h), np.array(t))
    hand_c = (BA["RightHand"][0] + BA["RightHand"][1]) * 0.5
    if cid == "trinity":   # espada Lumina: osso próprio, aponta para frente (+fwd do modelo), como no v1
        spec["Weapon_R"] = ("RightHand", hand_c, hand_c + np.array([0, 0, 0.06], np.float32))
    eb = {}
    for k, (par, h, t) in spec.items():
        e = arm.edit_bones.new(k)
        e.head = tobl(h); e.tail = tobl(t); e.roll = 0.0
        eb[k] = e
    for k, (par, h, t) in spec.items():
        if par:
            eb[k].parent = eb[par]
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {k: ob.vertex_groups.new(name=k) for k in names}
    for k in names:
        i = idx[k]
        col_w = Wt[:, i]
        nz = np.where(col_w > 1e-4)[0]
        # agrupa por peso para reduzir chamadas
        for vi in nz:
            groups[k].add([int(vi)], float(col_w[vi]), "REPLACE")
    ob.parent = aob
    mod = ob.modifiers.new("Armature", "ARMATURE"); mod.object = aob
    # A espada Lumina NÃO é mais criada aqui: o modelo real (Verden3D/Lumina.glb) é preso ao osso RightHand no Godot.
    if cid == "trinity" and os.environ.get("PROC_SWORD") == "1":
        make_sword(aob, hand_c, Hn)
    for o in bpy.data.objects:
        o.select_set(True)
    ob.name = cid + "_body"
    bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_skins=True, export_animations=False,
                              export_yup=True, export_materials="EXPORT", export_image_format="JPEG", export_jpeg_quality=88)
    print("OK", dst, "verts", n, "bones", len(spec))


main()
