"""Corpo/roupas por grafo Skin: nós nomeados com posição e raio em fração de H."""
import common as C

POS = {
    "pel": (0, 0, .535), "waist": (0, 0, .625), "chest": (0, 0, .715), "shl": (0, 0, .785), "neck": (0, 0, .835),
    "hem": (0, 0, .47),
}
ARM = {  # lado esquerdo (+X); direito espelha x
    "sho": (.105, 0, .795), "uam": (.141, 0, .718), "elb": (.177, 0, .641), "fam": (.2085, -.002, .573),
    "wri": (.240, -.004, .505), "pal": (.258, -.006, .467), "fin": (.274, -.010, .432), "thu": (.250, -.030, .478),
}
LEG = {
    "hip": (.055, 0, .515), "thi": (.0575, -.003, .3975), "kne": (.06, -.006, .275), "cal": (.06, -.003, .16),
    "ank": (.06, 0, .048), "bal": (.06, -.075, .024), "toe": (.06, -.116, .017), "boot": (.06, -.004, .21),
}
EDGES_TORSO = [("pel", "waist"), ("waist", "chest"), ("chest", "shl"), ("shl", "neck")]
EDGES_ARM = [("shl", "sho"), ("sho", "uam"), ("uam", "elb"), ("elb", "fam"), ("fam", "wri"), ("wri", "pal"), ("pal", "fin"), ("pal", "thu")]
EDGES_LEG = [("pel", "hip"), ("hip", "thi"), ("thi", "kne"), ("kne", "cal"), ("cal", "ank"), ("ank", "bal"), ("bal", "toe")]


def node_pos(key, H):
    s = 1
    k = key
    if key.endswith("_R"):
        s, k = -1, key[:-2]
    elif key.endswith("_L"):
        k = key[:-2]
    p = POS.get(k) or ARM.get(k) or LEG.get(k)
    return (p[0] * s * H, p[1] * H, p[2] * H)


def build(name, H, R, nodes, edges, material, grow=0.0, sides=("L", "R"), subsurf=2, root=None, scale=1.0, over=None):
    """nodes: chaves base (sem lado); edges: pares base. R[key] = (rx, ry) em fração de H."""
    keys, idx = [], {}
    N, E = [], []

    def add(k, side):
        full = k if k in POS else f"{k}_{side}"
        if full in idx:
            return idx[full]
        rx, ry = (over or {}).get(k, R[k])
        N.append((node_pos(full, H), ((rx * scale + grow) * H, (ry * scale + grow) * H)))
        idx[full] = len(N) - 1
        return idx[full]

    for a, b in edges:
        if a == b:  # liga o mesmo nó dos dois lados (ex.: quadril esq. <-> dir.)
            E.append((add(a, "L"), add(a, "R")))
            continue
        for side in sides:
            if (a in POS and b in POS) and side != sides[0]:
                continue
            if a in nodes and b in nodes:
                E.append((add(a, side), add(b, side)))
    r0 = 0 if root is None else idx.get(root, 0)
    return C.skin_mesh(name, N, E, material, subsurf=subsurf, root=r0)
