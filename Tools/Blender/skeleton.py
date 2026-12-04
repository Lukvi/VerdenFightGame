"""Esqueleto humanoide PADRÃO do projeto (Etapa 1).

Todos os personagens usam exatamente estes ossos e hierarquia, escalados pela altura.
Nomes seguem o perfil humanoide do Godot (Hips, Spine, Chest, Neck, Head, LeftShoulder...),
o que permite reutilizar clipes de animação entre personagens e retargetar modelos externos.

Convenções (ver Documentation/Contrato-Modelo.md):
  - Blender: Z para cima, personagem olha para -Y, lado ESQUERDO do personagem = +X.
  - Pose de descanso: A-pose (braços ~25 graus afastados do corpo).
  - Posições abaixo são frações da altura total H.
  - Ossos extras opcionais (cabelo, capa, asa, arma) ficam sob ossos padrão e começam com
    prefixos conhecidos: Hair_, Cape_, Wing_, Weapon_.
"""
import math

# nome: (pai, cabeça(x,y,z), cauda(x,y,z)) em fração de H, lado esquerdo (+X) quando aplicável
def _arm(side, sx):
    s = f"{side}"
    sgn = 1 if side == "Left" else -1
    a = math.radians(25)
    sh = (sgn * 0.105, 0.0, 0.795)
    up_t = (sh[0] + sgn * 0.17 * math.sin(a), 0.0, sh[2] - 0.17 * math.cos(a))
    lo_t = (up_t[0] + sgn * 0.15 * math.sin(a * 0.9), -0.004, up_t[2] - 0.15 * math.cos(a * 0.9))
    ha_t = (lo_t[0] + sgn * 0.085 * math.sin(a * 0.9), -0.004, lo_t[2] - 0.085 * math.cos(a * 0.9))
    return {
        f"{s}Shoulder": ("Chest", (0.0, 0.0, 0.79), sh),
        f"{s}UpperArm": (f"{s}Shoulder", sh, up_t),
        f"{s}LowerArm": (f"{s}UpperArm", up_t, lo_t),
        f"{s}Hand": (f"{s}LowerArm", lo_t, ha_t),
    }


def _leg(side):
    sgn = 1 if side == "Left" else -1
    x = sgn * 0.055
    return {
        f"{side}UpperLeg": ("Hips", (x, 0.0, 0.52), (x * 1.08, -0.006, 0.275)),
        f"{side}LowerLeg": (f"{side}UpperLeg", (x * 1.08, -0.006, 0.275), (x * 1.1, 0.0, 0.048)),
        f"{side}Foot": (f"{side}LowerLeg", (x * 1.1, 0.0, 0.048), (x * 1.1, -0.080, 0.018)),
        f"{side}Toes": (f"{side}Foot", (x * 1.1, -0.080, 0.018), (x * 1.1, -0.125, 0.014)),
    }


def standard_bones():
    b = {
        "Hips": (None, (0, 0, 0.52), (0, 0, 0.58)),
        "Spine": ("Hips", (0, 0, 0.58), (0, 0, 0.67)),
        "Chest": ("Spine", (0, 0, 0.67), (0, 0, 0.80)),
        "Neck": ("Chest", (0, 0, 0.80), (0, 0, 0.87)),
        "Head": ("Neck", (0, 0, 0.87), (0, 0, 0.99)),
    }
    b.update(_arm("Left", 1))
    b.update(_arm("Right", -1))
    b.update(_leg("Left"))
    b.update(_leg("Right"))
    return b


STANDARD_NAMES = list(standard_bones().keys())  # 21 ossos obrigatórios


def build_armature(H, extras=None, name="Armature"):
    """Cria a armadura no Blender. extras: {nome: (pai, cabeça, cauda)} em fração de H."""
    import bpy
    from mathutils import Vector
    arm = bpy.data.armatures.new(name)
    ob = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    spec = dict(standard_bones())
    if extras:
        spec.update(extras)
    eb = {}
    for n, (parent, h, t) in spec.items():
        e = arm.edit_bones.new(n)
        e.head = Vector(h) * H
        e.tail = Vector(t) * H
        e.roll = 0.0
        eb[n] = e
    for n, (parent, h, t) in spec.items():
        if parent:
            eb[n].parent = eb[parent]
            if (eb[parent].tail - eb[n].head).length < 1e-4:
                eb[n].use_connect = True
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob, spec
