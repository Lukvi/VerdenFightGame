"""Utilitários de construção de personagens no Blender (bpy). Ver README em Tools/Blender."""
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

REACH = {  # alcance de influência de cada osso, fração de H
    "Hips": .12, "Spine": .10, "Chest": .12, "Neck": .06, "Head": .10,
    "Shoulder": .055, "UpperArm": .065, "LowerArm": .055, "Hand": .05,
    "UpperLeg": .09, "LowerLeg": .075, "Foot": .06, "Toes": .04,
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough=0.85, metal=0.0, emit=None):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1.0)
        b.inputs["Emission Strength"].default_value = 1.0
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    return m


def _link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _from_bm(name, bm, material, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    ob = _link(bpy.data.objects.new(name, me))
    if material:
        ob.data.materials.append(material)
    return ob


def skin_mesh(name, nodes, edges, material, subsurf=2, branch=0.6, root=0):
    """Corpo orgânico: grafo de nós (pos, (rx, ry)) + arestas -> Skin + Subdivisão."""
    bm = bmesh.new()
    lay = bm.verts.layers.skin.verify()
    vs = [bm.verts.new(Vector(p)) for p, _ in nodes]
    for a, b in edges:
        bm.edges.new((vs[a], vs[b]))
    for i, (_, r) in enumerate(nodes):
        vs[i][lay].radius = (r[0], r[1])
    # um root por componente conexo (o Skin modifier ignora componentes sem root)
    parent = list(range(len(vs)))
    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for a, b in edges:
        parent[find(a)] = find(b)
    seen = set()
    for i in range(len(vs)):
        rt = find(i)
        if rt not in seen:
            seen.add(rt)
            vs[i][lay].use_root = True
    vs[root][lay].use_root = True
    me = bpy.data.meshes.new(name + "_src")
    bm.to_mesh(me)
    bm.free()
    src = _link(bpy.data.objects.new(name + "_src", me))
    m = src.modifiers.new("skin", "SKIN")
    m.use_smooth_shade = True
    m.branch_smoothing = branch
    s = src.modifiers.new("sub", "SUBSURF")
    s.levels = subsurf
    s.render_levels = subsurf
    dg = bpy.context.evaluated_depsgraph_get()
    new = bpy.data.meshes.new_from_object(src.evaluated_get(dg))
    bpy.data.objects.remove(src)
    new.name = name
    ob = _link(bpy.data.objects.new(name, new))
    for p in new.polygons:
        p.use_smooth = True
    ob.data.materials.append(material)
    return ob


def tube(name, pts, rx, ry=None, material=None, seg=10, cap=True, up=(0, 1, 0)):
    """Tubo de seção elíptica ao longo de uma polilinha (cabelo, braços de arma, correntes...)."""
    n = len(pts)
    rx = rx if isinstance(rx, (list, tuple)) else [rx] * n
    ry = (ry if ry is not None else rx)
    ry = ry if isinstance(ry, (list, tuple)) else [ry] * n
    pts = [Vector(p) for p in pts]
    bm = bmesh.new()
    rings = []
    prev_u = None
    for i, p in enumerate(pts):
        if i == 0:
            t = (pts[1] - pts[0])
        elif i == n - 1:
            t = (pts[-1] - pts[-2])
        else:
            t = (pts[i + 1] - pts[i - 1])
        t.normalize()
        if prev_u is None:
            ref = Vector(up)
            if abs(t.dot(ref)) > 0.95:
                ref = Vector((1, 0, 0))
            u = t.cross(ref).normalized()
        else:
            u = (prev_u - t * prev_u.dot(t)).normalized()
        v = t.cross(u).normalized()
        prev_u = u
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            ring.append(bm.verts.new(p + u * (math.cos(a) * rx[i]) + v * (math.sin(a) * ry[i])))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(seg):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]))
    if cap:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _from_bm(name, bm, material)


def ellipsoid(name, c, r, material, seg=20, rings=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])) + Vector(c)
    return _from_bm(name, bm, material)


def box(name, c, size, material, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector(c)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES")
    return _from_bm(name, bm, material, smooth=bevel > 0)


def cylinder(name, c, r, depth, material, axis="Z", seg=16, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=(r if r2 is None else r2), depth=depth)
    rot = {"Z": Matrix.Identity(3), "X": Matrix.Rotation(math.pi / 2, 3, "Y"), "Y": Matrix.Rotation(math.pi / 2, 3, "X")}[axis]
    for v in bm.verts:
        v.co = rot @ v.co + Vector(c)
    return _from_bm(name, bm, material)


def torus_ring(name, c, R, r, material, axis="Z", seg=32, tseg=8, squash=(1.0, 1.0)):
    bm = bmesh.new()
    verts = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        ring = []
        for j in range(tseg):
            b = 2 * math.pi * j / tseg
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new(Vector((rr * math.cos(a) * squash[0], rr * math.sin(a) * squash[1], r * math.sin(b)))))
        verts.append(ring)
    for i in range(seg):
        for j in range(tseg):
            bm.faces.new((verts[i][j], verts[i][(j + 1) % tseg], verts[(i + 1) % seg][(j + 1) % tseg], verts[(i + 1) % seg][j]))
    rot = {"Z": Matrix.Identity(3), "X": Matrix.Rotation(math.pi / 2, 3, "Y"), "Y": Matrix.Rotation(math.pi / 2, 3, "X")}[axis]
    for v in bm.verts:
        v.co = rot @ v.co + Vector(c)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _from_bm(name, bm, material)


def disc(name, c, rx, rz, material, normal=(0, -1, 0), seg=24, thick=0.0006, rot=0.0):
    """Elipse plana (olhos, brasões, lentes). normal = direção para onde a face aponta."""
    bm = bmesh.new()
    top = [bm.verts.new((rx * math.cos(2 * math.pi * i / seg), 0, rz * math.sin(2 * math.pi * i / seg))) for i in range(seg)]
    bot = [bm.verts.new((rx * math.cos(2 * math.pi * i / seg), thick, rz * math.sin(2 * math.pi * i / seg))) for i in range(seg)]
    bm.faces.new(top)
    bm.faces.new(bot[::-1])
    for i in range(seg):
        bm.faces.new((top[i], bot[i], bot[(i + 1) % seg], top[(i + 1) % seg]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    n = Vector(normal).normalized()
    # a face "top" aponta para -Y por construção; alinhar -Y -> normal
    q = Vector((0, -1, 0)).rotation_difference(n)
    R = q.to_matrix()
    Rz = Matrix.Rotation(rot, 3, "Y")
    for v in bm.verts:
        v.co = R @ (Rz @ v.co) + Vector(c)
    return _from_bm(name, bm, material, smooth=False)


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(1e-9, ab.dot(ab))))
    return (p - (a + ab * t)).length


def _reach_of(bone, H):
    for k, r in REACH.items():
        if bone.endswith(k):
            return r * H
    return 0.06 * H


def weight_mesh(ob, spec, H, allowed=None, boost=None):
    """Pesos por distância ao segmento de cada osso (suave nas juntas). allowed: lista de ossos."""
    names = [n for n in spec if (allowed is None or n in allowed)]
    segs = {n: (Vector(spec[n][1]) * H, Vector(spec[n][2]) * H) for n in names}
    groups = {n: ob.vertex_groups.new(name=n) for n in names}
    for v in ob.data.vertices:
        p = v.co
        ws = []
        for n in names:
            d = seg_dist(p, *segs[n])
            R = _reach_of(n, H)
            w = max(0.0, 1.0 - d / R) ** 2
            if boost and n in boost:
                w *= boost[n]
            ws.append((w, n))
        ws.sort(reverse=True)
        top = [(w, n) for w, n in ws[:4] if w > 1e-4]
        if not top:
            n0 = min(names, key=lambda n: seg_dist(p, *segs[n]))
            top = [(1.0, n0)]
        s = sum(w for w, _ in top)
        for w, n in top:
            groups[n].add([v.index], w / s, "REPLACE")


def weight_rigid(ob, bone):
    g = ob.vertex_groups.new(name=bone)
    g.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")


def bind(ob, arm_ob):
    ob.parent = arm_ob
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = arm_ob


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    objs[0].data.name = name
    return objs[0]


def shape_head(ob, c, r, chin=0.38):
    """Afina o queixo de uma esfera de cabeça (estilo anime): reduz x e y abaixo da linha dos olhos."""
    for v in ob.data.vertices:
        z = (v.co.z - c[2]) / r[2]
        if z < -0.1:
            t = min(1.0, (-z - 0.1) / 0.9)
            t = t * t * (3 - 2 * t)
            v.co.x = c[0] + (v.co.x - c[0]) * (1 - chin * t)
            v.co.y = c[1] + (v.co.y - c[1]) * (1 - 0.15 * t) - 0.012 * t * r[1]


# ------------------------------------------------------------------ render de verificação
def render_views(out_prefix, H, views=("front", "side", "back", "three"), res=(640, 900), mode="SOLID"):
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_WORKBENCH"
    scn.render.resolution_x, scn.render.resolution_y = res
    scn.render.film_transparent = False
    scn.display.shading.light = "STUDIO"
    scn.display.shading.color_type = "MATERIAL"
    scn.display.shading.show_cavity = False
    scn.display.shading.show_object_outline = True
    scn.world = bpy.data.worlds.new("w") if not scn.world else scn.world
    scn.world.color = (0.35, 0.36, 0.42)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = H * 1.25
    angles = {"front": 0, "side": 90, "back": 180, "three": 35, "face": 0, "face3": 30}
    for v in views:
        cam.data.ortho_scale = H * (0.30 if v.startswith("face") else 1.25)
        zc = 0.915 if v.startswith("face") else 0.5
        a = math.radians(angles[v])
        d = 6.0
        cam.location = Vector((math.sin(a) * d * -1 if v != "front" else 0, -math.cos(a) * d, H * zc))
        if v == "side":
            cam.location = Vector((d, 0, H * 0.5))
        if v == "back":
            cam.location = Vector((0, d, H * 0.5))
        if v in ("three", "face3"):
            cam.location = Vector((math.sin(a) * d, -math.cos(a) * d, H * (zc + 0.05)))
        if v == "face":
            cam.location = Vector((0, -d, H * zc))
        tgt = Vector((0, 0, H * zc))
        dirv = tgt - cam.location
        cam.rotation_euler = dirv.to_track_quat("-Z", "Y").to_euler()
        scn.render.filepath = f"{out_prefix}_{v}.png"
        bpy.ops.render.render(write_still=True)


def export_glb(path):
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_apply=False, export_skins=True,
        export_animations=False, export_yup=True, export_materials="EXPORT",
        use_selection=False)


def spline(pts, n=14):
    """Catmull-Rom. pts: lista de Vector/tuplas 3D."""
    pts = [Vector(p) for p in pts]
    out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(0, i - 1)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(len(pts) - 1, i + 2)]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


def loft(name, prof, material, H, seg=22, dens=6, y0=0.0):
    """Peça de roupa por seções elípticas: prof = [(z, rx, ry)] em fração de H."""
    dense = spline([Vector((rx, ry, z)) for z, rx, ry in prof], dens)
    pts = [(0, y0 * H, d.z * H) for d in dense]
    return tube(name, pts, [d.x * H for d in dense], [d.y * H for d in dense], material, seg=seg, up=(0, 1, 0))


def plate_from_faces(src, predicate, offset, material, name):
    """Duplica faces de src que satisfazem predicate(center, normal) e as afasta ao longo da normal."""
    bm = bmesh.new()
    bm.from_mesh(src.data)
    keep = [f for f in bm.faces if predicate(f.calc_center_median(), f.normal)]
    nb = bmesh.new()
    mp = {}
    for f in keep:
        vs = []
        for v in f.verts:
            if v.index not in mp:
                mp[v.index] = nb.verts.new(v.co + v.normal * offset)
            vs.append(mp[v.index])
        try:
            nb.faces.new(vs)
        except ValueError:
            pass
    bm.free()
    return _from_bm(name, nb, material)


def delete_faces(ob, predicate):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    kill = [f for f in bm.faces if predicate(f.calc_center_median(), f.normal)]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
