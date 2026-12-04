"""Cria Assets/Characters/caesar/Forms/{pantera,ave}_rig.glb: a malha original + esqueleto + pesos por distância.
Uso: python3 Tools/Forms/rig_forms.py [pantera|ave|ambos]   (precisa do módulo bpy)
Convenção do esqueleto (eixos de Blender, cabeça para +X): a = frente, b = lateral, z = altura.
Godot converte (x,y,z)_blender -> (x,z,-y): a cabeça fica em +X do Godot, sem FORM_YAW."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
import bpy, numpy as np
from mathutils import Vector, Matrix
from common import load

def P(a, b, z): return (a, b, z)

def pantera_bones(W):
    B = []   # (nome, pai, cabeça, cauda, sigma)
    B += [("root", None, P(0, 0, 0), P(0, 0, 0.10), 0.02),
          ("pelvis", "root", P(-0.40, 0.0, 0.60), P(-0.05, -0.02, 0.60), 0.16),
          ("spine", "pelvis", P(-0.05, -0.02, 0.60), P(0.25, -0.03, 0.66), 0.14),
          ("chest", "spine", P(0.25, -0.03, 0.66), P(0.42, 0.04, 0.74), 0.13),
          ("neck", "chest", P(0.42, 0.04, 0.74), P(0.52, 0.05, 0.76), 0.09),
          ("head", "neck", P(0.52, 0.05, 0.76), P(0.70, 0.04, 0.66), 0.13),
          ("tail1", "pelvis", P(-0.50, 0.05, 0.58), P(-0.62, 0.10, 0.40), 0.06),
          ("tail2", "tail1", P(-0.62, 0.10, 0.40), P(-0.72, 0.13, 0.30), 0.06),
          ("tail3", "tail2", P(-0.72, 0.13, 0.30), P(-0.80, 0.24, 0.28), 0.06),
          ("tail4", "tail3", P(-0.80, 0.24, 0.28), P(-0.88, 0.31, 0.27), 0.06)]
    # patas: posições reais das 4 patas (cluster dos vértices baixos)
    from scipy.cluster.vq import kmeans2
    Pw = W[W[:, 2] < 0.07]
    cen, _ = kmeans2(Pw[:, :2], 4, seed=1, minit='++')
    cen = sorted(cen.tolist(), key=lambda p: p[0])      # 2 traseiras (a<0), 2 dianteiras
    names = ["hind_a", "hind_b", "fore_a", "fore_b"]
    for nm, (pa, pb) in zip(names, cen):
        hind = nm.startswith("hind")
        par = "pelvis" if hind else "chest"
        top = 0.60 if hind else 0.64
        hip = P(pa + (0.04 if hind else 0.0), pb * 0.8, top)
        knee = P(pa - (0.06 if hind else 0.0), pb, 0.30)
        paw = P(pa, pb, 0.02)
        B.append(("%s_up" % nm, par, hip, knee, 0.075))
        B.append(("%s_lo" % nm, "%s_up" % nm, knee, paw, 0.07))
    return B

def ave_bones(W):
    """Águia (frame alinhado ao olhar: a = para onde olha). A pose é 3/4: corpo inclinado e levemente torcido; pontos medidos na malha."""
    from scipy.cluster.vq import kmeans2
    B = [("root", None, P(0, 0, 0), P(0, 0, 0.10), 0.02),
         ("pelvis", "root", P(-0.30, 0.22, 0.20), P(-0.12, 0.12, 0.45), 0.15),
         ("spine", "pelvis", P(-0.12, 0.12, 0.45), P(0.05, 0.0, 0.72), 0.15),
         ("chest", "spine", P(0.05, 0.0, 0.72), P(0.22, -0.10, 0.95), 0.13),
         ("neck", "chest", P(0.22, -0.10, 0.95), P(0.33, -0.18, 1.07), 0.08),
         ("head", "neck", P(0.33, -0.18, 1.07), P(0.52, -0.21, 1.05), 0.11),
         ("tail1", "pelvis", P(-0.45, 0.10, 0.20), P(-0.58, 0.06, 0.13), 0.08),
         ("tail2", "tail1", P(-0.58, 0.06, 0.13), P(-0.72, 0.05, 0.08), 0.08)]
    Pw = W[W[:, 2] < 0.07]
    cen, _ = kmeans2(Pw[:, :2], 2, seed=1, minit='++')
    for nm, (pa, pb) in zip(("foot_a", "foot_b"), sorted(cen.tolist(), key=lambda p: p[1])):
        B.append(("%s_up" % nm, "pelvis", P(pa, pb, 0.28), P(pa, pb, 0.10), 0.07))
        B.append(("%s_lo" % nm, "%s_up" % nm, P(pa, pb, 0.10), P(pa, pb, 0.02), 0.06))
    # asa a: lado +b (pendurada, aparece grande); asa b: lado -b
    B += [("wing_a_1", "chest", P(0.15, 0.28, 0.58), P(-0.05, 0.45, 0.35), 0.13),
          ("wing_a_2", "wing_a_1", P(-0.05, 0.45, 0.35), P(-0.25, 0.55, 0.18), 0.12),
          ("wing_a_3", "wing_a_2", P(-0.25, 0.55, 0.18), P(-0.42, 0.62, 0.05), 0.12),
          ("wing_b_1", "chest", P(0.20, -0.25, 0.80), P(0.12, -0.38, 0.55), 0.13),
          ("wing_b_2", "wing_b_1", P(0.12, -0.38, 0.55), P(0.05, -0.38, 0.30), 0.12),
          ("wing_b_3", "wing_b_2", P(0.05, -0.38, 0.30), P(-0.05, -0.30, 0.08), 0.12)]
    return B

def seg_dist(Pts, a, b):
    a = np.array(a); b = np.array(b); ab = b - a
    t = np.clip(((Pts - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(Pts - (a + t[:, None] * ab), axis=1)

def build(name):
    o, W, c, th = load(name)
    # alinha a malha: cabeça -> +X, centro em 0 (aplica a transformação, rodando também as normais)
    M0 = o.matrix_world.copy()
    T = Matrix.Rotation(th, 4, 'Z') @ Matrix.Translation((-c[0], -c[1], 0))
    o.parent = None
    o.matrix_world = T @ M0
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = o.data
    V = np.array([v.co[:] for v in me.vertices])
    assert np.abs(V - W).max() < 1e-3, np.abs(V - W).max()
    bones = pantera_bones(V) if name == "pantera" else ave_bones(V)
    # armadura
    arm_data = bpy.data.armatures.new("Armature"); arm = bpy.data.objects.new("Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb = {}
    for nm, par, h, t, sg in bones:
        e = arm_data.edit_bones.new(nm); e.head = Vector(h); e.tail = Vector(t)
        if (e.tail - e.head).length < 0.02: e.tail = e.head + Vector((0, 0, 0.08))
        eb[nm] = e
    for nm, par, h, t, sg in bones:
        if par: eb[nm].parent = eb[par]
    bpy.ops.object.mode_set(mode='OBJECT')
    # pesos
    D = np.column_stack([seg_dist(V, h, t) for nm, par, h, t, sg in bones])
    S = np.array([b[4] for b in bones])
    Wt = np.exp(-(D / S) ** 2)
    Wt[:, 0] = 0                                  # root nunca pesa
    sp = [i for i, b in enumerate(bones) if b[0] in ("pelvis", "spine", "chest")]
    nearest = np.array(sp)[np.argmin(D[:, sp], axis=1)]
    Wt[np.arange(len(V)), nearest] += 0.02       # nunca fica sem peso
    Wt = Wt / Wt.sum(axis=1, keepdims=True)
    # suaviza os pesos na topologia (vértices na mesma posição compartilham peso): transições graduais, sem "folhas" esticadas
    key = {}
    uid = np.empty(len(V), dtype=np.int64)
    for i, v in enumerate(V):
        uid[i] = key.setdefault((round(v[0], 4), round(v[1], 4), round(v[2], 4)), len(key))
    nu = len(key)
    U = np.zeros((nu, Wt.shape[1])); cnt = np.zeros(nu)
    np.add.at(U, uid, Wt); np.add.at(cnt, uid, 1); U /= cnt[:, None]
    ea, eb2 = [], []
    for poly in me.polygons:
        vs = [uid[i] for i in poly.vertices]
        for j in range(len(vs)):
            ea.append(vs[j]); eb2.append(vs[(j + 1) % len(vs)])
    ea = np.array(ea); eb2 = np.array(eb2)
    deg = np.bincount(ea, minlength=nu) + np.bincount(eb2, minlength=nu)
    for _ in range(int(os.environ.get("SMOOTH", "25"))):
        N = np.zeros_like(U)
        np.add.at(N, ea, U[eb2]); np.add.at(N, eb2, U[ea])
        U = 0.5 * U + 0.5 * N / np.maximum(deg, 1)[:, None]
    Wt = U[uid]
    Wt[:, 0] = 0
    # só os 4 maiores
    idx = np.argsort(-Wt, axis=1)[:, :4]
    for nm, *_ in bones: o.vertex_groups.new(name=nm)
    for vi in range(len(V)):
        w = Wt[vi, idx[vi]]; w = w / w.sum()
        for k in range(4):
            if w[k] > 0.01: o.vertex_groups[bones[idx[vi, k]][0]].add([vi], float(w[k]), 'REPLACE')
    mod = o.modifiers.new("Armature", 'ARMATURE'); mod.object = arm
    o.parent = arm
    return o, arm, bones

def export(name, o, arm):
    out = f"Assets/Characters/caesar/Forms/{name}_rig.glb"
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True); arm.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True,
                              export_skins=True, export_animations=False, export_yup=True,
                              export_image_format='JPEG')
    print("exportado", out, os.path.getsize(out))

if __name__ == "__main__":
    which = sys.argv[-1]
    for n in (("pantera", "ave") if which not in ("pantera", "ave") else (which,)):
        o, arm, bones = build(n)
        if os.environ.get("POSE_TEST"):
            exec(open(os.environ["POSE_TEST"]).read())
        else:
            export(n, o, arm)
