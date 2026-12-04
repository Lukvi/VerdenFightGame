"""Reduz Assets/Animations/Ext/<id>.json aos clipes realmente usados em KinemIQ.gd (MAP/uso direto) + os listados em
Tools/Retarget/keep_extra.txt. O conjunto completo fica em Assets-extras (ZIP separado) para não inflar o pacote do jogo.
Uso: python3 trim_ext.py [id ...]"""
import json, re, os, sys
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
used = set(re.findall(r'"([KMX]_[A-Za-z0-9_]+)"', open(os.path.join(ROOT, "Game/Characters/KinemIQ.gd")).read()))
ex = os.path.join(os.path.dirname(__file__), "keep_extra.txt")
if os.path.exists(ex):
    used |= {l.strip() for l in open(ex) if l.strip() and not l.startswith("#")}
os.makedirs("/tmp/claude-0/ext_full", exist_ok=True)
for cid in sys.argv[1:] or ["trinity", "dan"]:
    p = os.path.join(ROOT, f"Assets/Animations/Ext/{cid}.json")
    d = json.load(open(p))
    full = f"/tmp/claude-0/ext_full/{cid}.json"
    if not os.path.exists(full):
        json.dump(d, open(full, "w"), separators=(",", ":"))
    d["clips"] = {k: v for k, v in d["clips"].items() if k in used}
    json.dump(d, open(p, "w"), separators=(",", ":"))
    print(cid, len(d["clips"]), os.path.getsize(p) // 1024, "KB")
