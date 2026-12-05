#!/usr/bin/env python3
"""Contrato de personagem: confere se um lutador (ou todos) tem tudo o que o jogo espera.
Uso: python3 Tools/Roster/check_character.py [id ...]     (sem args = todos do Roster.json)
Saída: BLOCKER (o jogo quebra/lutador injogável), WARN (joga, mas sem acabamento), OK. Código de saída 1 se houver BLOCKER."""
import json, os, sys
R = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
D = lambda *p: os.path.join(R, *p)
def J(p):
    try: return json.load(open(D(p), encoding="utf-8"))
    except Exception: return None

roster = J("Game/Data/Roster.json")["fighters"]
ids_all = [f["id"] for f in roster]
byid = {f["id"]: f for f in roster}
tables = {n: J(f"Game/Data/{n}.json") for n in ("IntroLines", "IntroSeq", "Personality", "RoundReset", "Tower", "Identity")}
known_cine = set()
for fn in os.listdir(D("Game/Combat")):
    if fn.startswith("Cinematics") and fn.endswith(".gd"):
        known_cine |= set(__import__("re").findall(r'"([a-z0-9_]+)"', open(D("Game/Combat", fn), encoding="utf-8").read()))

def check(cid):
    B, W, O = [], [], []
    r = byid.get(cid)
    if not r: return [f"id '{cid}' não está em Game/Data/Roster.json"], [], []
    for k in ("name", "tag", "style", "difficulty", "stats", "intro", "win", "lose"):
        (O if k in r else B).append(f"Roster.{k}")
    c = J(f"Game/Data/Characters/{cid}.json")
    if c is None: return B + [f"Characters/{cid}.json ausente/ inválido"], W, O
    for k in ("max_hp", "walk_speed", "jump_vy", "jump_vx", "moves", "specials", "ults", "finishers"):
        if k not in c: B.append(f"Characters.{k}")
    mv = c.get("moves", {})
    for k in ("light", "heavy", "low", "air", "grab"):
        if k not in mv: B.append(f"golpe base '{k}'")
    for grp in ("specials", "ults", "finishers"):
        for slot, m in c.get(grp, {}).items():
            if m not in mv: B.append(f"{grp}.{slot} -> '{m}' não existe em moves")
    for slot in ("neutral",):
        if slot not in c.get("ults", {}): B.append("ults.neutral")
    for m, d in mv.items():
        for k in ("startup", "active", "recovery"):
            if k not in d and "cinematic" not in d: B.append(f"{m}.{k}"); break
        ci = d.get("cinematic")
        if ci:
            if ci.get("id") not in known_cine: W.append(f"cinematic '{ci.get('id')}' ({m}) sem coreografia própria -> usará fallback genérico")
            if not ci.get("hits") and not ci.get("end"): B.append(f"{m}: cinematic sem hits")
    # texto/apresentação
    for n, path in (("IntroSeq", ("chars",)), ("Personality", ("lines",)), ("RoundReset", ("chars",)), ("Tower", ("fighters",))):
        t = tables[n]
        (O if t and cid in t.get(path[0], {}) else W).append(f"{n}[{cid}]" if t and cid in t.get(path[0], {}) else f"{n}: sem entrada (usa padrão)")
    iv = (tables["IntroLines"] or {}).get("vs", {})
    miss = [o for o in ids_all if o != cid and (cid not in iv.get(o, {}) or o not in iv.get(cid, {}))]
    if miss: W.append("IntroLines: falta fala de confronto com " + ", ".join(miss))
    else: O.append("IntroLines (todos os confrontos)")
    inid = cid in (tables["Identity"] or {}).get("fighters", {})
    legacy = ids_all.index(cid) < 8   # os 8 primeiros usam tabelas fixas antigas
    (O if inid or legacy else W).append("Identity" if inid or legacy else "Identity.json: sem entrada (cores neutras)")
    pend = [n for n in ("IntroSeq", "Personality", "RoundReset", "Tower", "IntroLines") if cid in ((tables[n] or {}).get("_pending") or [])]
    if pend: W.append("textos/tabelas ainda [P] (pendentes): " + ", ".join(pend))
    if (tables["Identity"] or {}).get("fighters", {}).get(cid, {}).get("_pending"): W.append("Identity.json ainda [P]")
    # assets
    a = D("Assets/Characters", cid)
    if not os.path.exists(os.path.join(a, "Model", f"{cid}.glb")): B.append(f"Assets/Characters/{cid}/Model/{cid}.glb")
    else: O.append("modelo")
    for rel in ("Portrait/portrait.png", "Face/chart.json", "Face/rig.json"):
        (O if os.path.exists(os.path.join(a, rel)) else W).append(rel if os.path.exists(os.path.join(a, rel)) else f"{rel} ausente")
    return B, W, O

if __name__ == "__main__":
    ids = sys.argv[1:] or ids_all
    bad = 0
    for cid in ids:
        B, W, O = check(cid)
        print(f"== {cid}: {len(B)} BLOCKER, {len(W)} WARN, {len(O)} ok")
        for x in B: print("  BLOCKER", x)
        for x in W: print("  WARN   ", x)
        bad += len(B)
    sys.exit(1 if bad else 0)
