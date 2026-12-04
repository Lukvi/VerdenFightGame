"""Utilidades para riggar as formas animais do Caesar (Pantera e Ave Dourada).
Roda dentro do módulo bpy (Blender 5.x headless). Reorienta a malha para a cabeça apontar para +X (Blender)."""
import bpy, numpy as np, math

FACING = {"ave": -90.0}   # graus (mundo Blender): para onde a águia olha (a malha é um perfil quase puro para -Y)

def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"Assets/Characters/caesar/Forms/{name}.glb")
    o = bpy.data.objects[0]
    M = o.matrix_world
    V = np.array([(M @ v.co)[:] for v in o.data.vertices])
    c = V.mean(0)[:2]
    u, s, vt = np.linalg.svd(V[:, :2] - c, full_matrices=False)
    ax = vt[0]
    # o eixo longo aponta para a cabeça? (a cabeça é o ponto mais alto)
    top = V[V[:, 2] > V[:, 2].max() - 0.05].mean(0)[:2] - c
    if np.dot(top, ax) < 0:
        ax = -ax
    if name in FACING:
        ax = np.array([math.cos(math.radians(FACING[name])), math.sin(math.radians(FACING[name]))])
    th = -math.atan2(ax[1], ax[0])           # rotação que leva ax -> +X
    ct, st = math.cos(th), math.sin(th)
    R = np.array([[ct, -st], [st, ct]])
    P = (V[:, :2] - c) @ R.T
    W = np.column_stack([P, V[:, 2]])        # (a, b, z): a = para a cabeça, b = lateral, z = altura
    return o, W, c, th
