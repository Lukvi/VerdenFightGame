"""Dan — modelo provisório v1 (Etapa 2). Referência: Assets/Characters/dan/Concept/dan-concept.jpg
Canônico: príncipe de Mubarak. Asa mecânica, uniforme preto-dourado e corrente: vêm do CONCEITO do projeto
(não confirmados no livro). Sem arma (poderes/arma ainda não confirmados).
"""
import sys, math, os
sys.path.insert(0, os.path.dirname(__file__))
import bpy, bmesh
from mathutils import Vector
import common as C
import skeleton as SK
import bodygraph as BG
from common import spline, loft

H = 1.80
OUT = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "/tmp/claude-0/dan.glb"
PREVIEW = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None


def P(x, y, z):
    return (x * H, y * H, z * H)


C.reset()
M = {
    "skin": C.mat("skin", (0.95, 0.79, 0.71), 0.7),
    "hair": C.mat("hair", (0.93, 0.95, 1.0), 0.55),
    "eye_white": C.mat("nooutline_eye_white", (0.98, 0.98, 1.0), 0.5),
    "iris": C.mat("nooutline_iris", (0.40, 0.72, 0.95), 0.4),
    "pupil": C.mat("nooutline_pupil", (0.04, 0.06, 0.10), 0.4),
    "glint": C.mat("nooutline_glint", (1, 1, 1), 0.3, emit=(1, 1, 1)),
    "brow": C.mat("brow", (0.62, 0.66, 0.74), 0.6),
    "mouth": C.mat("nooutline_mouth", (0.70, 0.36, 0.36), 0.5),
    "black": C.mat("cloth_black", (0.06, 0.06, 0.08), 0.7),
    "red": C.mat("trim_red", (0.62, 0.06, 0.14), 0.7),
    "gold": C.mat("metal_gold", (0.86, 0.66, 0.24), 0.35, metal=0.8),
    "boot": C.mat("boot", (0.045, 0.045, 0.06), 0.5),
    "metal": C.mat("metal_grey", (0.55, 0.58, 0.64), 0.35, metal=0.8),
    "dark_metal": C.mat("metal_dark", (0.13, 0.14, 0.17), 0.4, metal=0.7),
    "lens": C.mat("lens_glow", (0.65, 0.85, 0.98), 0.2, emit=(0.4, 0.7, 0.95)),
    "feather": C.mat("feather_grey", (0.66, 0.69, 0.75), 0.6),
    "feather_dark": C.mat("feather_dark", (0.30, 0.33, 0.39), 0.6),
}

extras = {}
chain = [((.09, .075, .79), (.13, .11, .88)), ((.13, .11, .88), (.18, .14, .97)), ((.18, .14, .97), (.22, .16, 1.05))]
for i, (a, b) in enumerate(chain):
    extras[f"Wing_{i+1}"] = ("Chest" if i == 0 else f"Wing_{i}", a, b)
arm_ob, spec = SK.build_armature(H, extras, "DanArmature")

parts_std, parts_rigid = [], {}
R = {
    "pel": (.092, .068), "waist": (.074, .058), "chest": (.108, .076), "shl": (.108, .064), "neck": (.034, .034), "hem": (.100, .074),
    "sho": (.042, .042), "uam": (.037, .037), "elb": (.031, .031), "fam": (.031, .031), "wri": (.022, .022), "pal": (.027, .017), "fin": (.022, .013), "thu": (.010, .010),
    "hip": (.060, .066), "thi": (.058, .060), "kne": (.042, .044), "cal": (.042, .046), "ank": (.029, .032), "bal": (.030, .028), "toe": (.028, .019), "boot": (.042, .046),
}
ALL_T = {"pel", "waist", "chest", "shl", "neck"}
ALL_A = {"sho", "uam", "elb", "fam", "wri", "pal", "fin", "thu"}
ALL_L = {"hip", "thi", "kne", "cal", "ank", "bal", "toe"}
# corpo: só o que fica visível (pescoço, peito, braços/mãos); pernas e pelve ficam sob a roupa
body = BG.build("body", H, R, {"waist", "chest", "shl", "neck"} | ALL_A, [("waist", "chest"), ("chest", "shl"), ("shl", "neck")] + BG.EDGES_ARM, M["skin"], root="waist",
                over={k: (R[k][0] * .86, R[k][1] * .86) for k in ("pel", "waist", "chest", "shl", "hip", "thi", "kne", "cal", "ank", "bal", "toe")})
C.delete_faces(body, lambda c, n: c.z < 0.69 * H and abs(c.x) < 0.11 * H)
parts_std.append(body)

# ------------------------------------------------------------- cabeça
hc = (0, 0.004 * H, 0.920 * H)
hr = (0.056 * H, 0.061 * H, 0.074 * H)
head = C.ellipsoid("head", hc, hr, M["skin"], seg=32, rings=20)
C.shape_head(head, hc, hr, chin=0.14)
parts_rigid.setdefault("Head", []).append(head)


def face_y(x, z):
    dx = x / hr[0]; dz = (z - hc[2]) / hr[2]
    return hc[1] - hr[1] * math.sqrt(max(0.02, 1 - dx * dx - dz * dz))


for sgn in (1, -1):
    ex, ez = sgn * 0.0290 * H, hc[2] + 0.004 * H
    ey = face_y(ex, ez) - 0.0006
    nrm = (math.sin(sgn * 0.35), -1, 0)
    parts_rigid["Head"] += [
        C.disc("eye_w", (ex, ey, ez), 0.0162 * H, 0.0140 * H, M["eye_white"], nrm),
        C.disc("iris", (ex, ey - 0.0006, ez - 0.0006 * H), 0.0116 * H, 0.0126 * H, M["iris"], nrm),
        C.disc("pupil", (ex, ey - 0.0012, ez - 0.0006 * H), 0.0052 * H, 0.0070 * H, M["pupil"], nrm),
        C.disc("glint", (ex - sgn * 0.003 * H, ey - 0.0018, ez + 0.004 * H), 0.0032 * H, 0.0036 * H, M["glint"], nrm),
        C.tube("lash", [(ex - sgn * 0.0170 * H, ey - 0.0005, ez + 0.006 * H), (ex, ey - 0.0005, ez + 0.0150 * H), (ex + sgn * 0.0175 * H, ey - 0.0005, ez + 0.003 * H)], 0.0016 * H, 0.0016 * H, M["pupil"], seg=5),
        # sobrancelha séria: desce em direção ao centro
        C.tube("brow", [(ex - sgn * 0.016 * H, face_y(ex, ez + .028 * H) - 0.001, ez + 0.0235 * H), (ex, face_y(ex, ez + .026 * H) - 0.001, ez + 0.0275 * H), (ex + sgn * 0.0185 * H, face_y(ex, ez + .030 * H) - 0.001, ez + 0.0330 * H)], 0.0016 * H, 0.0013 * H, M["brow"], seg=5),
        C.ellipsoid("ear", (sgn * hr[0] * 0.98, hc[1] + 0.004 * H, hc[2] - 0.004 * H), (0.006 * H, 0.011 * H, 0.017 * H), M["skin"], seg=10, rings=8),
    ]
nz = hc[2] - 0.016 * H
parts_rigid["Head"].append(C.ellipsoid("nose", (0, face_y(0, nz) - 0.002 * H, nz), (0.0042 * H, 0.0055 * H, 0.0078 * H), M["skin"], seg=10, rings=8))
mz = hc[2] - 0.044 * H
parts_rigid["Head"].append(C.tube("mouth", [(-0.011 * H, face_y(0.011 * H, mz) - 0.0008, mz + 0.0002 * H), (0, face_y(0, mz) - 0.001, mz - 0.0004 * H), (0.011 * H, face_y(0.011 * H, mz) - 0.0008, mz + 0.0002 * H)], 0.0011 * H, 0.0009 * H, M["mouth"], seg=5))

# ------------------------------------------------------------- cabelo curto espetado (branco)
cap = C.ellipsoid("hair_cap", (0, hc[1] + 0.003 * H, hc[2] + 0.003 * H), (hr[0] * 1.06, hr[1] * 1.07, hr[2] * 1.05), M["hair"], seg=32, rings=20)
C.delete_faces(cap, lambda c, n: (c.y < hc[1] - 0.20 * hr[1] and c.z < hc[2] + 0.62 * hr[2] and abs(c.x) < 0.84 * hr[0]) or c.z < hc[2] - 0.10 * hr[2])
parts_rigid["Head"].append(cap)
spikes = []


def head_pt(az, el, k=1.04):
    """ponto na cabeça: az=0 frente, 90 = lado esquerdo(+X); el 0 horizonte, 90 topo"""
    a, e = math.radians(az), math.radians(el)
    return Vector((math.sin(a) * math.cos(e) * hr[0] * k, hc[1] - math.cos(a) * math.cos(e) * hr[1] * k, hc[2] + math.sin(e) * hr[2] * k))


def spike(base, direction, length, width, bend=Vector((0, 0, 0))):
    d = direction.normalized()
    pts = [base - d * 0.010 * H, base + d * length * 0.45 + bend * 0.3, base + d * length * 0.8 + bend * 0.7, base + d * length + bend]
    sp = spline(pts, 4)
    n = len(sp)
    return C.tube("spike", sp, [width * (1 - 0.93 * (k / n) ** 1.1) for k in range(n)], [width * 0.55 * (1 - 0.9 * (k / n)) for k in range(n)], M["hair"], seg=6, up=(1, 0, 0))


# topete espetado para cima/trás
for i, (az, el, ln) in enumerate([(-60, 55, .060), (-35, 68, .075), (-10, 74, .082), (15, 76, .082), (40, 68, .072), (62, 52, .060),
                                  (-80, 30, .052), (80, 30, .052), (-150, 52, .070), (-120, 62, .074), (-175, 60, .076), (150, 52, .070), (120, 62, .074), (-95, 48, .062), (95, 48, .062)]):
    b = head_pt(az, el)
    up = Vector((0, 0.55, 1)) if abs(az) < 110 else Vector((0, 0.75, 0.6))
    out = Vector((math.sin(math.radians(az)) * 0.35, -math.cos(math.radians(az)) * 0.15, 0.0))
    spikes.append(spike(b, up + out, ln * H, 0.0140 * H, Vector((0, 0.012 * H, 0.0))))
# franja caindo sobre a testa
for i, az in enumerate([-48, -30, -12, 6, 24, 42]):
    b = head_pt(az, 62)
    spikes.append(spike(b, Vector((math.sin(math.radians(az)) * 0.5, -0.65, -0.55)), (.052 - .004 * abs(i - 2.5)) * H, 0.0135 * H, Vector((0, -0.004 * H, -0.006 * H))))
for sgn in (1, -1):
    for el, ln in [(8, .040), (22, .046)]:
        b = head_pt(sgn * 82, el)
        spikes.append(spike(b, Vector((sgn * 0.45, -0.30, -0.80)), ln * H, 0.0130 * H))

# ------------------------------------------------------------- roupa
jacket = loft("jacket", [(.452, .104, .080), (.500, .104, .079), (.548, .090, .070), (.600, .080, .063), (.650, .092, .069), (.700, .108, .078), (.750, .114, .078), (.790, .110, .069), (.822, .062, .048)], M["black"], H)
C.delete_faces(jacket, lambda c, n: c.y < -0.030 * H and c.z > 0.690 * H and abs(c.x) < (c.z - 0.690 * H) * 0.42 + 0.004 * H)  # decote em V
parts_std.append(jacket)
for sgn in (1, -1):
    parts_std.append(C.ellipsoid("shoulder_cap", P(sgn * .108, 0, .788), (.046 * H, .046 * H, .044 * H), M["black"], seg=14, rings=10))
gold_side = C.plate_from_faces(jacket, lambda c, n: abs(c.x) > 0.082 * H and abs(c.y) < 0.040 * H and 0.60 * H < c.z < 0.76 * H and abs(n.x) > 0.5, 0.0035 * H, M["gold"], "gold_side")
gold_waist = C.plate_from_faces(jacket, lambda c, n: 0.560 * H < c.z < 0.585 * H, 0.0030 * H, M["gold"], "gold_waist")
parts_std += [gold_side, gold_waist]
for sgn in (1, -1):
    parts_std.append(C.shape_tube if False else C.tube("chevron", spline([P(sgn * .066, -.060, .776), P(sgn * .052, -.078, .742), P(sgn * .028, -.088, .712)], 6), .0045 * H, .0032 * H, M["gold"], seg=6))
    parts_std.append(C.tube("v_trim", spline([P(sgn * .052, -.064, .822), P(sgn * .028, -.080, .762), P(sgn * 0.004, -.088, .694)], 6), .0042 * H, .0042 * H, M["red"], seg=6))
parts_std.append(C.torus_ring("collar", (0, -.003 * H, .836 * H), .040 * H, .0085 * H, M["black"], "Z", squash=(1.0, 0.92)))
parts_std.append(C.torus_ring("collar_trim", (0, -.003 * H, .8475 * H), .039 * H, .0032 * H, M["red"], "Z", squash=(1.0, 0.92)))
sleeves = BG.build("sleeves", H, R, {"sho", "uam", "elb", "fam", "wri"}, [("sho", "uam"), ("uam", "elb"), ("elb", "fam"), ("fam", "wri")], M["black"], grow=.009, root="sho")
parts_std.append(sleeves)
for sgn in (1, -1):
    parts_std.append(C.torus_ring("cuff", P(sgn * .2400, -.004, .505), .0245 * H, .0050 * H, M["gold"], "Z"))
trousers = BG.build("trousers", H, R, {"hip", "thi", "kne", "cal", "ank"}, [("hip", "hip"), ("hip", "thi"), ("thi", "kne"), ("kne", "cal"), ("cal", "ank")], M["black"], grow=.008, root="hip", over={"pel": (.060, .050), "hip": (.052, .058), "thi": (.054, .058)})
parts_std.append(trousers)
parts_std.append(C.ellipsoid("pelvis_fill", P(0, 0, .500), (.098 * H, .070 * H, .062 * H), M["black"], seg=20, rings=12))
boots = BG.build("boots", H, R, {"boot", "cal", "ank", "bal", "toe"}, [("boot", "cal"), ("cal", "ank"), ("ank", "bal"), ("bal", "toe")], M["boot"], grow=.010, root="boot")
parts_std.append(boots)
for sgn in (1, -1):
    parts_std.append(C.torus_ring("boot_trim", (sgn * .0605 * H, -.004 * H, .224 * H), .0455 * H, .0042 * H, M["gold"], "Z", squash=(1, 1.05)))
parts_std.append(C.torus_ring("belt", (0, 0, .575 * H), .088 * H, .0075 * H, M["gold"], "Z", squash=(1.0, .76)))
parts_std.append(C.box("buckle", P(0, -.067, .575), (.022 * H, .007 * H, .020 * H), M["dark_metal"], bevel=.0008))

# corrente e pingente dourados (conceito)
parts_std.append(C.tube("necklace", spline([P(.040, -.040, .840), P(.032, -.074, .790), P(.014, -.088, .752), P(0, -.090, .736), P(-.014, -.088, .752), P(-.032, -.074, .790), P(-.040, -.040, .840)], 6), .0022 * H, .0022 * H, M["gold"], seg=5))
parts_std.append(C.box("pend_v", P(0, -.092, .720), (.0065 * H, .0035 * H, .034 * H), M["gold"], bevel=.0008))
parts_std.append(C.box("pend_h", P(0, -.092, .728), (.022 * H, .0035 * H, .0065 * H), M["gold"], bevel=.0008))
parts_std.append(C.torus_ring("pend_loop", P(0, -.092, .742), .0045 * H, .0013 * H, M["gold"], "Y", seg=12, tseg=5))

# ------------------------------------------------------------- ombro mecânico + asa (lado esquerdo = +X)
mech = []
mech.append(C.ellipsoid("pauld_base", P(.118, 0, .808), (.056 * H, .056 * H, .036 * H), M["metal"], seg=16, rings=10))
mech.append(C.ellipsoid("pauld_plate2", P(.150, 0, .775), (.036 * H, .054 * H, .040 * H), M["dark_metal"], seg=14, rings=10))
mech.append(C.torus_ring("pauld_ring", P(.176, 0, .790), .030 * H, .0070 * H, M["metal"], "X", seg=28, tseg=8))
mech.append(C.cylinder("pauld_disc", P(.178, 0, .790), .0265 * H, .010 * H, M["dark_metal"], "X", seg=24))
mech.append(C.cylinder("pauld_lens", P(.185, 0, .790), .0150 * H, .006 * H, M["lens"], "X", seg=20))
for i in range(3):
    mech.append(C.tube("pauld_blade", spline([P(.130 + i * .006, .040, .835 - i * .012), P(.150, .060, .865 - i * .02), P(.172, .070, .880 - i * .03)], 4), [.012 * H, .008 * H, .002 * H, .001 * H, .001 * H][:0] or .010 * H - i * .002 * H, .0035 * H, M["metal"], seg=4, up=(0, 1, 0)))
for o in mech:
    parts_std.append(o)

wing = []
root = Vector(P(.080, .074, .790))
for i in range(6):
    a = math.radians(6 + i * 13)
    d = Vector((math.sin(a) * 0.75, 0.62, math.cos(a) * 0.80)).normalized()
    L = (.27 - .012 * abs(i - 2)) * H
    pts = spline([root, root + d * L * .35 + Vector((0, 0, 0.01 * H)), root + d * L * .7 + Vector((0.012 * H, 0.02 * H, 0)), root + d * L], 4)
    n = len(pts)
    wing.append(C.tube("feather", pts, [(.026 * (1 - 0.85 * (k / n) ** 1.3) + .001) * H for k in range(n)], [.0055 * H] * n, M["feather"], seg=4, up=(0, 1, 0)))
for i in range(5):
    a = math.radians(4 + i * 15)
    d = Vector((math.sin(a) * 0.75, 0.55, math.cos(a) * 0.80)).normalized()
    L = (.15 - .008 * i) * H
    pts = spline([root + Vector((0, .006 * H, -.004 * H)), root + d * L * .5, root + d * L], 4)
    n = len(pts)
    wing.append(C.tube("covert", pts, [(.019 * (1 - 0.8 * (k / n) ** 1.3) + .001) * H for k in range(n)], [.0055 * H] * n, M["feather_dark"], seg=4, up=(0, 1, 0)))

# ------------------------------------------------------------- pesos / junção / exportação
std = SK.STANDARD_NAMES
for o in parts_std:
    _arm_only = o.name in ("body", "sleeves") or o.name.startswith(("glove", "cuff"))
    C.weight_mesh(o, spec, H, allowed=[n for n in std if not (_arm_only and any(k in n for k in ("Leg", "Foot", "Toe", "Hips")))])
for bone, lst in parts_rigid.items():
    for o in lst:
        C.weight_rigid(o, bone)
for o in spikes:
    C.weight_rigid(o, "Head")
for o in wing:
    C.weight_mesh(o, spec, H, allowed=["Chest", "Wing_1", "Wing_2", "Wing_3"])
every = parts_std + [o for l in parts_rigid.values() for o in l] + spikes + wing
for o in every:
    C.bind(o, arm_ob)
groups = {}
for o in every:
    groups.setdefault(o.data.materials[0].name, []).append(o)
final = []
for mname, objs in groups.items():
    j = C.join(objs, f"dan_{mname}") if len(objs) > 1 else objs[0]
    j.name = "dan_" + mname
    final.append(j)
arm_ob.name = "Armature"
if PREVIEW:
    C.render_views(PREVIEW, H, views=("front", "three", "side", "back", "face", "face3"))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
C.export_glb(OUT)
print("EXPORTADO", OUT, "meshes:", len(final))
