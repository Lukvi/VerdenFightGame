"""Aplica rotas de combo (dir_cancel / jump_cancel / cancels extras) aos JSONs. Idempotente. Rode DEPOIS de gen_trio.py."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
ROUTES = {
 "caesar": {"jump": ["sp_lancador", "heavy"], "dir": ["light", "medium", "heavy", "low", "low_m"], "extra": {"sp_slide": ["medium", "light"], "sp_lancador": ["air"], "light": ["sp_bote", "low_m"], "sp_bote": ["sp_vendaval"]}},
 "razor": {"jump": ["sp_garra"], "dir": ["light", "medium", "heavy", "low", "low_m"], "extra": {"sp_garra": ["sp_ji"], "light": ["sp_garra"]}},
 "penelope": {"jump": ["heavy"], "dir": ["light", "medium", "heavy", "low", "low_m"], "extra": {"sp_riposte_p": ["medium"], "medium": ["sp_corrente"]}},
 "trinity": {"dir": ["light", "medium", "heavy"]}, "dan": {"dir": ["light", "medium", "heavy"]}, "marie": {"dir": ["light", "medium", "heavy"]},
 "lena": {"dir": ["light", "medium", "heavy"]}, "hethepheres": {"dir": ["light", "medium", "heavy"]},
}
# Despertar por vida baixa (<30% HP): adaptação de jogo das mecânicas do briefing [A]; números [O]
AWAKEN = {
 "caesar": {"name": "Pantera da Convicção", "hp_frac": 0.3, "frames": 1200, "walk_mult": 1.2, "dmg_mult": 1.1, "armor_proj": True, "color": [1.0, 0.82, 0.38]},
 "razor": {"name": "Avatar do Vestígio", "hp_frac": 0.3, "frames": 1200, "walk_mult": 1.1, "dmg_mult": 1.2, "armor_proj": False, "color": [0.55, 0.35, 0.95]},
 "penelope": {"name": "Liderança da Resistência", "hp_frac": 0.3, "frames": 1200, "walk_mult": 1.15, "dmg_mult": 1.1, "armor_proj": False, "color": [1.0, 0.5, 0.78]},
}
for cid, r in ROUTES.items():
    f = os.path.join(ROOT, "Game/Data/Characters", cid + ".json"); d = json.load(open(f))
    for m in r.get("dir", []):
        if m in d["moves"]: d["moves"][m]["dir_cancel"] = True
    for m in r.get("jump", []):
        if m in d["moves"]: d["moves"][m]["jump_cancel"] = True
    for m, ex in r.get("extra", {}).items():
        if m in d["moves"]:
            c = d["moves"][m].setdefault("cancels", [])
            for e in ex:
                if e in d["moves"] and e not in c: c.append(e)
    d["combo_notes"] = "Rotas: normais cancelam em especiais por direção (dir_cancel); lançadores/pesados com jump_cancel (cima após acertar) para combos aéreos. [O] criação original."
    if cid in AWAKEN: d["awakening"] = AWAKEN[cid]
    json.dump(d, open(f, "w"), ensure_ascii=False, indent=1)
