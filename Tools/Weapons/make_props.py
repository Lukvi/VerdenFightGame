"""Gera as armas procedurais (criação original deste projeto) como props .glb: Varinha da Lena e A Virtuosa do Hethephéres.
Convenção do WeaponProp: Y = pomo -> ponta, X = eixo da guarda, origem = centro do cabo (frame.json = identidade).
Uso: PYTHONPATH=/tmp/claude-0/bpylib python3 make_props.py <pasta Assets/Weapons>
[A] Aparência = adaptação: o livro dá a varinha da Lena (roxa sob a seita, dourada depois) e a espada A Virtuosa (Runa da Fúria)
sem descrição geométrica; o desenho é original."""
import bpy, bmesh, math, sys, os, json
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else sys.argv[-1]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, col, metal=0.0, rough=0.5, emis=None, es=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emis:
        b.inputs["Emission Color"].default_value = (*emis, 1)
        b.inputs["Emission Strength"].default_value = es
    return m


def prim(kind, loc, scale, m, rot=(0, 0, 0), verts=24, name="p", r1=1.0, r2=1.0, depth=1.0):
    if kind == "cyl":
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    elif kind == "sph":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=verts, ring_count=max(8, verts // 2), radius=1.0, location=loc, rotation=rot)
    elif kind == "box":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if kind != "cyl":
        o.scale = scale
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return o


def export(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_materials="EXPORT")


def frame(d, length, scale, hold_from):
    os.makedirs(d, exist_ok=True)
    json.dump({"X": [1, 0, 0], "Y": [0, 1, 0], "Z": [0, 0, 1], "G": [0, 0, 0], "pommel": -0.3 if length < 1.5 else -0.17, "tip": 0.7 if length < 1.5 else 0.83,
               "note": "Prop procedural original: Y=pomo->ponta, X=guarda, origem=centro do cabo."}, open(d + "/frame.json", "w"), indent=1)
    h = json.load(open(hold_from))
    h["scale"] = scale
    h["pos"] = [0.0, 0.05, 0.0]
    json.dump(h, open(d + "/hold.json", "w"), indent=1)


# ---------------------------------------------------------------- Varinha (Lena)
reset()
gold = mat("Ouro", (0.93, 0.70, 0.22), 0.9, 0.28)
darkg = mat("OuroEscuro", (0.45, 0.30, 0.10), 0.8, 0.4)
wrap = mat("Cabo", (0.20, 0.10, 0.07), 0.0, 0.8)
glow = mat("PontaLuz", (1.0, 0.86, 0.45), 0.0, 0.2, (1.0, 0.78, 0.3), 2.5)
# eixo +Z em Blender (vira +Y no glTF); origem no centro do cabo
prim("cyl", (0, 0, 0.30), None, gold, r1=0.018, r2=0.0075, depth=0.80, verts=20, name="haste")          # haste afilada 0..0.70
prim("cyl", (0, 0, -0.10), None, wrap, r1=0.020, r2=0.020, depth=0.40, verts=20, name="cabo")            # cabo -0.30..0.10
for k in range(5):                                                                                        # anéis do cabo
    prim("cyl", (0, 0, -0.26 + k * 0.08), None, darkg, r1=0.0235, r2=0.0235, depth=0.014, verts=20, name="anel%d" % k)
prim("sph", (0, 0, -0.31), (0.027, 0.027, 0.027), gold, name="pomo")
prim("cyl", (0, 0, 0.115), None, gold, r1=0.028, r2=0.020, depth=0.04, verts=20, name="colar")
for k in range(3):                                                                                        # espiral de ouro na haste
    a = k * 2.094
    prim("box", (0.0135 * math.cos(a), 0.0135 * math.sin(a), 0.30), (0.006, 0.006, 0.24), darkg, name="fio%d" % k)
prim("cyl", (0, 0, 0.685), None, gold, r1=0.013, r2=0.011, depth=0.03, verts=20, name="engaste")
prim("sph", (0, 0, 0.725), (0.020, 0.020, 0.032), glow, name="gema")
export(out + "/Varinha/Varinha_game.glb")
frame(out + "/Varinha", 1.0, 0.27, out + "/Dagnus/hold.json")

# ---------------------------------------------------------------- A Virtuosa (Hethephéres)
reset()
steel = mat("Aco", (0.78, 0.80, 0.84), 1.0, 0.22)
fuller = mat("Sulco", (0.42, 0.44, 0.48), 1.0, 0.35)
gold = mat("Latao", (0.70, 0.52, 0.20), 0.9, 0.35)
leather = mat("Couro", (0.16, 0.07, 0.06), 0.0, 0.85)
rune = mat("Runa", (0.8, 0.1, 0.1), 0.0, 0.4, (1.0, 0.1, 0.1), 1.4)
# lâmina reta de dois gumes (conformada com vértices): comprimento 0.10..0.83
bm = bmesh.new()
pts = [(0.0, 0.10), (0.017, 0.10), (0.017, 0.62), (0.0, 0.83), (-0.017, 0.62), (-0.017, 0.10)]
# seção em losango alongado: x largura, y espessura
prof = lambda z, w: [(w, 0, z), (0, 0.006, z), (-w, 0, z), (0, -0.006, z)]
rings = [(0.10, 0.034), (0.62, 0.030), (0.78, 0.016), (0.83, 0.0)]
vs = []
for z, w in rings:
    if w == 0:
        vs.append([bm.verts.new((0, 0, z))])
    else:
        vs.append([bm.verts.new(p) for p in prof(z, w)])
for i in range(len(vs) - 1):
    a, b = vs[i], vs[i + 1]
    for j in range(4):
        if len(b) == 1:
            bm.faces.new((a[j], a[(j + 1) % 4], b[0]))
        else:
            bm.faces.new((a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j]))
bm.faces.new(vs[0][::-1])
me = bpy.data.meshes.new("lamina")
bm.to_mesh(me)
bm.free()
ob = bpy.data.objects.new("lamina", me)
bpy.context.collection.objects.link(ob)
me.materials.append(steel)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.shade_smooth()
prim("box", (0, 0.0075, 0.40), (0.006, 0.003, 0.50), fuller, name="sulco")                 # canal central
prim("box", (0, -0.0075, 0.40), (0.006, 0.003, 0.50), fuller, name="sulco2")
for k in range(4):                                                                         # runas finas na lâmina (Runa da Fúria)
    prim("box", (0, 0.0085, 0.22 + k * 0.10), (0.0035, 0.0012, 0.032), rune, name="runa%d" % k)
prim("box", (0, 0, 0.085), (0.19, 0.020, 0.024), gold, name="guarda")                       # guarda reta com pontas
prim("sph", (0.095, 0, 0.085), (0.020, 0.020, 0.020), gold, name="ponta_d")
prim("sph", (-0.095, 0, 0.085), (0.020, 0.020, 0.020), gold, name="ponta_e")
prim("cyl", (0, 0, 0.05), None, gold, r1=0.026, r2=0.024, depth=0.035, verts=20, name="colar")
prim("cyl", (0, 0, -0.04), None, leather, r1=0.019, r2=0.019, depth=0.20, verts=20, name="cabo")
for k in range(5):
    prim("cyl", (0, 0, -0.10 + k * 0.045), None, fuller, r1=0.0205, r2=0.0205, depth=0.008, verts=20, name="fio%d" % k)
prim("sph", (0, 0, -0.155), (0.034, 0.034, 0.034), gold, name="pomo")
export(out + "/Virtuosa/Virtuosa_game.glb")
frame(out + "/Virtuosa", 2.0, 0.78, out + "/Dagnus/hold.json")
print("props ok")
