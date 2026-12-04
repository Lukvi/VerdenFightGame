"""Trinity — modelo provisório v1 (Etapa 2). Referência: Assets/Characters/trinity/Concept/trinity-concept.jpg
Canônico: espada Lumina, cabelo longo, tenente/capitã de Jord. ADAPTAÇÃO: calça/botas escuras (não visíveis no conceito).
"""
import sys, math, os
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Vector
import common as C
import skeleton as SK
import bodygraph as BG

H = 1.70
OUT = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "/tmp/claude-0/trinity.glb"
PREVIEW = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None


def P(x, y, z):
    return (x * H, y * H, z * H)


def spline(pts, n=14):
    """Catmull-Rom simples."""
    pts = [Vector(p) for p in pts]
    out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(0, i - 1)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(len(pts) - 1, i + 2)]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


C.reset()
# ---------------------------------------------------------------- materiais (paleta do conceito)
M = {
    "skin": C.mat("skin", (0.96, 0.78, 0.70), 0.7),
    "hair": C.mat("hair", (0.50, 0.29, 0.26), 0.6),
    "eye_white": C.mat("nooutline_eye_white", (0.98, 0.96, 0.95), 0.5),
    "iris": C.mat("nooutline_iris", (0.46, 0.20, 0.15), 0.4),
    "pupil": C.mat("nooutline_pupil", (0.07, 0.03, 0.03), 0.4),
    "glint": C.mat("nooutline_glint", (1, 1, 1), 0.3, emit=(1, 1, 1)),
    "brow": C.mat("brow", (0.32, 0.18, 0.16), 0.6),
    "mouth": C.mat("nooutline_mouth", (0.72, 0.30, 0.32), 0.5),
    "red": C.mat("cloth_red", (0.72, 0.09, 0.14), 0.8),
    "khaki": C.mat("cloth_khaki", (0.60, 0.48, 0.30), 0.85),
    "cream": C.mat("cloth_cream", (0.86, 0.79, 0.67), 0.85),
    "leather": C.mat("leather_brown", (0.30, 0.17, 0.11), 0.7),
    "glove": C.mat("leather_dark", (0.20, 0.11, 0.09), 0.7),
    "pants": C.mat("cloth_dark", (0.19, 0.16, 0.15), 0.9),
    "boot": C.mat("boot", (0.13, 0.085, 0.07), 0.6),
    "silver": C.mat("metal_silver", (0.80, 0.82, 0.86), 0.3, metal=0.8),
    "gold": C.mat("metal_gold", (0.88, 0.68, 0.30), 0.35, metal=0.8),
    "gem": C.mat("gem_red", (0.85, 0.05, 0.10), 0.2, emit=(0.6, 0.0, 0.05)),
}

# ---------------------------------------------------------------- esqueleto (Etapa 1) + extras
extras = {}
for i, (a, b) in enumerate([((0, .075, .80), (0, .095, .66)), ((0, .095, .66), (0, .115, .52)), ((0, .115, .52), (0, .135, .40)), ((0, .135, .40), (0, .15, .30))]):
    extras[f"Cape_{i+1}"] = ("Chest" if i == 0 else f"Cape_{i}", a, b)
for i, (a, b) in enumerate([((0, .05, .95), (0, .068, .86)), ((0, .068, .86), (0, .07, .77)), ((0, .07, .77), (0, .066, .68))]):
    extras[f"Hair_back_{i+1}"] = ("Head" if i == 0 else f"Hair_back_{i}", a, b)
brd = [(-.066, -.040, .905), (-.074, -.072, .830), (-.072, -.088, .760), (-.070, -.092, .690), (-.068, -.092, .620), (-.066, -.088, .560)]
for i in range(5):
    extras[f"Braid_{i+1}"] = ("Head" if i == 0 else f"Braid_{i}", brd[i], brd[i + 1])
extras["Weapon_R"] = ("RightHand", (-.258, -.006, .467), (-.258, -.060, .467))
arm_ob, spec = SK.build_armature(H, extras, "TrinityArmature")

parts_std = []   # peças deformadas pelo esqueleto padrão
parts_rigid = {}  # nome_osso -> [objs]
parts_custom = []  # (obj, allowed)

# ---------------------------------------------------------------- corpo (pele)
R = {  # (rx, ry) fração de H — feminino atlético
    "pel": (.100, .072), "waist": (.066, .054), "chest": (.090, .066), "shl": (.088, .056), "neck": (.030, .031), "hem": (.104, .074),
    "sho": (.036, .036), "uam": (.032, .032), "elb": (.027, .027), "fam": (.027, .027), "wri": (.019, .019), "pal": (.024, .015), "fin": (.020, .012), "thu": (.009, .009),
    "hip": (.060, .066), "thi": (.057, .060), "kne": (.040, .042), "cal": (.040, .044), "ank": (.027, .030), "bal": (.028, .026), "toe": (.026, .018), "boot": (.04, .044),
}
ALL_T = {"pel", "waist", "chest", "shl", "neck"}
ALL_A = {"sho", "uam", "elb", "fam", "wri", "pal", "fin", "thu"}
ALL_L = {"hip", "thi", "kne", "cal", "ank", "bal", "toe"}
# corpo: só o que fica visível (pescoço, peito, braços/mãos); pernas e pelve ficam sob a roupa
body = BG.build("body", H, R, {"waist", "chest", "shl", "neck"} | ALL_A, [("waist", "chest"), ("chest", "shl"), ("shl", "neck")] + BG.EDGES_ARM, M["skin"], root="waist",
                over={k: (R[k][0] * .86, R[k][1] * .86) for k in ("pel", "waist", "chest", "shl", "hip", "thi", "kne", "cal", "ank", "bal", "toe")})
C.delete_faces(body, lambda c, n: c.z < 0.69 * H and abs(c.x) < 0.11 * H)
parts_std.append(body)

# ---------------------------------------------------------------- cabeça e rosto
hc = (0, 0.004 * H, 0.918 * H)
hr = (0.060 * H, 0.064 * H, 0.076 * H)


def Hp(x, y, z):
    """coordenadas de cabelo: escala a partir do centro da cabeça"""
    return (x * 1.15 * H, (y - 0.004) * 1.15 * H + hc[1], hc[2] + (z - 0.928) * 1.10 * H)

head = C.ellipsoid("head", hc, hr, M["skin"], seg=32, rings=20)
C.shape_head(head, hc, hr, chin=0.20)
parts_rigid.setdefault("Head", []).append(head)


def face_y(x, z):
    dx = x / hr[0]; dz = (z - hc[2]) / hr[2]
    s = 1 - dx * dx - dz * dz
    return hc[1] - hr[1] * math.sqrt(max(0.02, s))


for sgn in (1, -1):
    ex, ez = sgn * 0.0300 * H, hc[2] + 0.004 * H
    ey = face_y(ex, ez) - 0.0006
    yaw = sgn * 0.35
    nrm = (math.sin(yaw), -1, 0)
    e1 = C.disc("eye_w", (ex, ey, ez), 0.0165 * H, 0.0178 * H, M["eye_white"], nrm)
    e2 = C.disc("iris", (ex, ey - 0.0006, ez - 0.0008 * H), 0.0118 * H, 0.0152 * H, M["iris"], nrm)
    e3 = C.disc("pupil", (ex, ey - 0.0012, ez - 0.0008 * H), 0.0056 * H, 0.0084 * H, M["pupil"], nrm)
    e4 = C.disc("glint", (ex + sgn * -0.003 * H, ey - 0.0018, ez + 0.005 * H), 0.0036 * H, 0.0040 * H, M["glint"], nrm)
    lash = C.tube("lash", [(ex - sgn * 0.0170 * H, ey - 0.0005, ez + 0.010 * H), (ex, ey - 0.0005, ez + 0.0185 * H), (ex + sgn * 0.0170 * H, ey - 0.0005, ez + 0.007 * H)], 0.0016 * H, 0.0016 * H, M["pupil"], seg=5)
    bz = ez + 0.031 * H
    brow = C.tube("brow", [(ex - sgn * 0.013 * H, face_y(ex, bz) - 0.001, bz - 0.001 * H), (ex, face_y(ex, bz + .002 * H) - 0.001, bz + 0.003 * H), (ex + sgn * 0.016 * H, face_y(ex, bz) - 0.001, bz + 0.001 * H)], 0.0015 * H, 0.0012 * H, M["brow"], seg=5)
    ear = C.ellipsoid("ear", (sgn * hr[0] * 0.98, hc[1] + 0.004 * H, hc[2] - 0.004 * H), (0.007 * H, 0.012 * H, 0.019 * H), M["skin"], seg=10, rings=8)
    for o in (e1, e2, e3, e4, lash, brow, ear):
        parts_rigid.setdefault("Head", []).append(o)
nz = hc[2] - 0.016 * H
nose = C.ellipsoid("nose", (0, face_y(0, nz) - 0.002 * H, nz), (0.0045 * H, 0.0055 * H, 0.0075 * H), M["skin"], seg=10, rings=8)
mz = hc[2] - 0.042 * H
mouth = C.tube("mouth", [(-0.011 * H, face_y(0.011 * H, mz) - 0.0008, mz + 0.0006 * H), (0, face_y(0, mz) - 0.001, mz - 0.0006 * H), (0.011 * H, face_y(0.011 * H, mz) - 0.0008, mz + 0.0006 * H)], 0.0011 * H, 0.0009 * H, M["mouth"], seg=5)
parts_rigid["Head"] += [nose, mouth]

# ---------------------------------------------------------------- cabelo
import bmesh
cap = C.ellipsoid("hair_cap", (0, hc[1] + 0.004 * H, hc[2] + 0.004 * H), (hr[0] * 1.07, hr[1] * 1.08, hr[2] * 1.06), M["hair"], seg=32, rings=20)
bm = bmesh.new(); bm.from_mesh(cap.data)
kill = [f for f in bm.faces if f.calc_center_median().y < hc[1] - 0.25 * hr[1] and f.calc_center_median().z < hc[2] + 0.50 * hr[2] and abs(f.calc_center_median().x) < 0.80 * hr[0]]
kill += [f for f in bm.faces if f.calc_center_median().z < hc[2] - 0.30 * hr[2]]
bmesh.ops.delete(bm, geom=list(set(kill)), context="FACES")
bm.to_mesh(cap.data); bm.free()
parts_rigid["Head"].append(cap)

locks = []
for i, x0 in enumerate([-.046, -.032, -.018, -.005, .010, .024, .038, .050]):
    sweep = -0.010 if x0 < 0.004 else 0.008
    pts = spline([Hp(x0 * .7, -.040, 1.002), Hp(x0 * .95 + sweep * .4, -.060, .985), Hp(x0 * 1.04 + sweep * .9, -.063, .968), Hp(x0 * 1.10 + sweep * 1.4, -.059, .951)], 6)
    n = len(pts)
    locks.append(C.tube(f"bang{i}", pts, [(.017 - .013 * (k / n) ** 1.2) * H for k in range(n)], [(.008 - .005 * (k / n)) * H for k in range(n)], M["hair"], seg=8, up=(0, 1, 0)))
for sgn in (1, -1):
    pts = spline([Hp(sgn * .052, -.026, .960), Hp(sgn * .060, -.046, .900), Hp(sgn * .070, -.056, .830), Hp(sgn * .078, -.060, .745)], 8)
    n = len(pts)
    locks.append(C.tube("side", pts, [(.020 - .014 * (k / n) ** 1.3) * H for k in range(n)], [(.012 - .008 * (k / n)) * H for k in range(n)], M["hair"], seg=8))
back_locks = []
for i, th in enumerate(range(-84, 90, 14)):
    a = math.radians(th)
    sx, sy = math.sin(a) * .054, math.cos(a) * .054
    ln = .33 - .05 * abs(math.sin(a)) + (0.02 if i % 2 else 0)
    pts = spline([Hp(sx, sy, .968), Hp(sx * 1.22, sy * 1.15 + .010, .905), Hp(sx * 1.32, sy * 1.10 + .018, .830), Hp(sx * 1.2, sy * 1.02 + .016, .760), Hp(sx * 1.1, .056 + .006 * math.cos(a), .985 - ln)], 7)
    n = len(pts)
    back_locks.append(C.tube("back", pts, [(.026 - .019 * (k / n) ** 1.5) * H for k in range(n)], [(.016 - .011 * (k / n)) * H for k in range(n)], M["hair"], seg=8))
brd = [(-.066, -.040, .905), (-.074, -.072, .830), (-.072, -.088, .760), (-.070, -.092, .690), (-.068, -.092, .620), (-.066, -.088, .560)]
path = spline([P(*p) for p in brd], 10)
braid_objs = []
for k in range(0, len(path) - 1, 3):
    p = path[k]
    side = Vector((1, 0, 0)) * (0.0042 * H if (k // 3) % 2 == 0 else -0.0042 * H)
    taper = 1.0 - 0.5 * (k / len(path)) ** 2
    braid_objs.append(C.ellipsoid("braid", tuple(p + side), (0.0125 * H * taper, 0.0120 * H * taper, 0.0150 * H * taper), M["hair"], seg=10, rings=8))
tie = C.cylinder("braid_tie", tuple(path[-4]), 0.0105 * H, 0.012 * H, M["red"], "Z", seg=12)
braid_objs.append(tie)

# ---------------------------------------------------------------- roupas
def loft(name, prof, material, seg=22, dens=6, y0=0.0):
    """Peça de roupa por seções elípticas: prof = [(z, rx, ry)] em fração de H."""
    dense = spline([Vector((rx, ry, z)) for z, rx, ry in prof], dens)
    pts = [(0, y0 * H, d.z * H) for d in dense]
    return C.tube(name, pts, [d.x * H for d in dense], [d.y * H for d in dense], material, seg=seg, up=(0, 1, 0))


tunic = loft("tunic", [(.452, .108, .082), (.500, .106, .081), (.548, .092, .072), (.600, .082, .064), (.650, .086, .067), (.700, .096, .073), (.750, .102, .075), (.790, .100, .068), (.822, .060, .046)], M["khaki"])
parts_std.append(tunic)
for sgn in (1, -1):
    parts_std.append(C.ellipsoid("shoulder_cap", P(sgn * .105, 0, .790), (.040 * H, .042 * H, .040 * H), M["khaki"], seg=14, rings=10))
collar = C.torus_ring("collar", (0, -.003 * H, .834 * H), .037 * H, .0105 * H, M["red"], "Z", squash=(1.0, 0.92))
collar_trim = C.torus_ring("collar_trim", (0, -.003 * H, .8445 * H), .036 * H, .0034 * H, M["gold"], "Z", squash=(1.0, 0.92))
sleeves = BG.build("sleeves", H, R, {"sho", "uam", "elb", "fam", "wri"}, [("sho", "uam"), ("uam", "elb"), ("elb", "fam"), ("fam", "wri")], M["cream"], grow=.004, root="sho")
parts_std += [collar, collar_trim, sleeves]
gloves = BG.build("gloves", H, R, {"fam", "wri", "pal", "fin", "thu"}, [("fam", "wri"), ("wri", "pal"), ("pal", "fin"), ("pal", "thu")], M["glove"], grow=.004, root="wri")
parts_std.append(gloves)
trousers = BG.build("trousers", H, R, {"hip", "thi", "kne", "cal", "ank"}, [("hip", "hip"), ("hip", "thi"), ("thi", "kne"), ("kne", "cal"), ("cal", "ank")], M["pants"], grow=.007, root="hip", over={"pel": (.060, .050), "hip": (.050, .056), "thi": (.052, .056)})
parts_std.append(trousers)
parts_std.append(C.ellipsoid("pelvis_fill", P(0, 0, .500), (.098 * H, .070 * H, .062 * H), M["pants"], seg=20, rings=12))
boots = BG.build("boots", H, R, {"kne", "boot", "cal", "ank", "bal", "toe"}, [("boot", "cal"), ("cal", "ank"), ("ank", "bal"), ("bal", "toe")], M["boot"], grow=.010, root="boot")
parts_std.append(boots)
for sgn in (1, -1):
    parts_std.append(C.torus_ring("boot_cuff", (sgn * .0605 * H, -.004 * H, .225 * H), .045 * H, .0075 * H, M["leather"], "Z", squash=(1, 1.05)))

# capelete vermelho + galão dourado
for sgn in (1, -1):
    pts = spline([P(sgn * .040, -.004, .840), P(sgn * .085, -.002, .828), P(sgn * .130, 0, .795), P(sgn * .158, 0, .752), P(sgn * .168, 0, .712)], 6)
    n = len(pts)
    rr = [(.031 + .009 * math.sin(math.pi * k / n)) * H for k in range(n)]
    cape_sh = C.tube("capelet", pts, rr, [(.037 + .009 * math.sin(math.pi * k / n)) * H for k in range(n)], M["red"], seg=14, up=(0, 1, 0))
    parts_std.append(cape_sh)
    trim = C.torus_ring("capelet_trim", tuple(pts[-1]), .0335 * H, .0036 * H, M["gold"], "Z", squash=(1.0, 1.15))
    parts_std.append(trim)
# brasão no ombro direito (-X) — conceito
badge = C.disc("badge", P(-.2025, -.012, .735), .016 * H, .016 * H, M["silver"], (-0.92, -0.38, 0), seg=24, thick=.004)
badge_ring = C.torus_ring("badge_ring", P(-.2025, -.012, .735), .0165 * H, .0028 * H, M["gold"], "X", seg=24, tseg=6)
badge_core = C.ellipsoid("badge_core", P(-.2085, -.015, .735), (.004 * H, .006 * H, .006 * H), M["red"], seg=8, rings=6)
parts_std += [badge, badge_core, badge_ring]

# capa longa (folha com espessura) — referências de gameplay
rows, cols = 9, 9
bmc = bmesh.new()
grid = []
for r in range(rows):
    t = r / (rows - 1)
    z = (.828 - t * .50) * H
    halfw = (.080 + .085 * t ** 1.2) * H
    y = (.072 + .070 * t ** 1.1) * H
    row = []
    for c in range(cols):
        u = c / (cols - 1) * 2 - 1
        row.append(bmc.verts.new((u * halfw, y + 0.025 * H * abs(u) ** 2 * t * -1 + 0.012 * H * u * u, z + 0.03 * H * (u * u) * t)))
    grid.append(row)
for r in range(rows - 1):
    for c in range(cols - 1):
        bmc.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
hem_pts = [(grid[-1][c].co.x, grid[-1][c].co.y + .002 * H, grid[-1][c].co.z) for c in range(cols)]
bmesh.ops.recalc_face_normals(bmc, faces=bmc.faces)
cm = bpy.data.meshes.new("cape"); bmc.to_mesh(cm); bmc.free()
cape = bpy.data.objects.new("cape", cm); bpy.context.scene.collection.objects.link(cape)
cape.data.materials.append(M["red"])
sol = cape.modifiers.new("sol", "SOLIDIFY"); sol.thickness = .007 * H; sol.offset = 0
sub = cape.modifiers.new("sub", "SUBSURF"); sub.levels = 1; sub.render_levels = 1
bpy.context.view_layer.objects.active = cape
bpy.ops.object.modifier_apply(modifier="sol"); bpy.ops.object.modifier_apply(modifier="sub")
for p in cape.data.polygons:
    p.use_smooth = True
cape_hem = C.tube("cape_hem", spline(hem_pts, 4), .0042 * H, .0042 * H, M["gold"], seg=6)

# cinto, tira, fivela, corrente
belt = C.torus_ring("belt", (0, 0, .572 * H), .093 * H, .0085 * H, M["leather"], "Z", squash=(1.0, .78))
buckle = C.box("buckle", P(0, -.073, .572), (.020 * H, .007 * H, .018 * H), M["silver"], bevel=.0008)
strap = C.tube("strap", spline([P(-.078, -.050, .800), P(-.050, -.070, .750), P(-.010, -.078, .700), P(.040, -.076, .640), P(.078, -.062, .585)], 7), .0075 * H, .0042 * H, M["leather"], seg=8)
clasp = C.cylinder("clasp", P(-.012, -.083, .700), .0105 * H, .006 * H, M["silver"], "Y", seg=14)
clasp2 = C.cylinder("clasp_gem", P(-.012, -.087, .700), .0042 * H, .004 * H, M["gem"], "Y", seg=10)
chain = C.tube("chain", spline([P(-.012, -.086, .692), P(-.030, -.088, .668), P(-.056, -.088, .652), P(-.076, -.087, .648)], 6), .0022 * H, .0022 * H, M["silver"], seg=5)
tag = C.box("tag", P(-.078, -.086, .630), (.008 * H, .004 * H, .020 * H), M["red"], bevel=.0006)
parts_std += [belt, buckle, strap, clasp, clasp2, chain, tag]

# ---------------------------------------------------------------- espada Lumina (canônica: nome; aparência segue conceito)
wx, wz = -.258 * H, .467 * H
grip = C.tube("grip", [(wx, .040 * H, wz), (wx, -.058 * H, wz)], .0115 * H, .0115 * H, M["leather"], seg=12, up=(0, 0, 1))
rings = [C.torus_ring("grip_wire", (wx, y * H, wz), .0118 * H, .0016 * H, M["silver"], "Y", seg=16, tseg=5) for y in (-.040, -.008, .024)]
pommel = C.ellipsoid("pommel", (wx, .052 * H, wz), (.0145 * H, .0115 * H, .0145 * H), M["silver"], seg=14, rings=10)
gem = C.ellipsoid("pommel_gem", (wx, .0605 * H, wz), (.006 * H, .004 * H, .006 * H), M["gem"], seg=10, rings=8)
guard = C.tube("guard", spline([(wx, -.060 * H, wz + .066 * H), (wx, -.070 * H, wz + .030 * H), (wx, -.072 * H, wz), (wx, -.070 * H, wz - .030 * H), (wx, -.060 * H, wz - .066 * H)], 5), .0062 * H, .0105 * H, M["silver"], seg=8, up=(1, 0, 0))
caps = [C.ellipsoid("guard_cap", (wx, -.060 * H, wz + s * .068 * H), (.0095 * H, .0095 * H, .0095 * H), M["silver"], seg=10, rings=8) for s in (1, -1)]
bl = [(wx, -.074 * H, wz), (wx, -.20 * H, wz), (wx, -.38 * H, wz), (wx, -.52 * H, wz), (wx, -.575 * H, wz)]
blade = C.tube("blade", bl, [.0135 * H, .0135 * H, .0118 * H, .0072 * H, .0006 * H], [.0034 * H, .0034 * H, .0030 * H, .0020 * H, .0004 * H], M["silver"], seg=8, up=(1, 0, 0))
weapon = [grip, pommel, gem, guard, blade] + rings + caps
for o in weapon:
    parts_rigid.setdefault("Weapon_R", []).append(o)

# ---------------------------------------------------------------- pesos, vínculo, junção, exportação
for o in parts_std + [cape_hem]:
    pass
std_bones = SK.STANDARD_NAMES
for o in parts_std:
    _arm_only = o.name in ("body", "sleeves") or o.name.startswith(("glove", "cuff"))
    C.weight_mesh(o, spec, H, allowed=[n for n in std_bones if not (_arm_only and any(k in n for k in ("Leg", "Foot", "Toe", "Hips")))])
for bone, lst in parts_rigid.items():
    for o in lst:
        C.weight_rigid(o, bone)
for o in [cape]:
    C.weight_mesh(o, spec, H, allowed=["Chest"] + [f"Cape_{i}" for i in range(1, 5)])
C.weight_mesh(cape_hem, spec, H, allowed=["Chest"] + [f"Cape_{i}" for i in range(1, 5)])
for o in locks:
    C.weight_rigid(o, "Head")
for o in back_locks:
    C.weight_mesh(o, spec, H, allowed=["Head"] + [f"Hair_back_{i}" for i in range(1, 4)])
for o in braid_objs:
    C.weight_mesh(o, spec, H, allowed=["Head"] + [f"Braid_{i}" for i in range(1, 6)])

every = parts_std + [cape, cape_hem] + locks + back_locks + braid_objs + [o for l in parts_rigid.values() for o in l]
for o in every:
    C.bind(o, arm_ob)

# junta por material (menos draw calls, malhas de troca simples)
groups = {}
for o in every:
    groups.setdefault(o.data.materials[0].name, []).append(o)
final = []
for mname, objs in groups.items():
    # remove outros slots duplicados
    final.append(C.join(objs, f"trinity_{mname}") if len(objs) > 1 else objs[0])
for o in final:
    o.name = "trinity_" + o.data.materials[0].name
arm_ob.name = "Armature"

if PREVIEW:
    C.render_views(PREVIEW, H, views=("front", "three", "side", "back", "face", "face3"))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
C.export_glb(OUT)
print("EXPORTADO", OUT, "meshes:", len(final))
