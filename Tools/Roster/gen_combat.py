#!/usr/bin/env python3
"""Fase 1 de combate: adiciona normais direcionais/aéreos a todos os personagens, derivados dos próprios golpes de cada um.
air_m (diagonal), air_h (spike), fwd_m (avanço, overhead), fwd_h (lançador, jump_cancel), sweep (rasteira, derruba)."""
import json, glob, copy
for path in sorted(glob.glob("Game/Data/Characters/*.json")):
    d = json.load(open(path)); m = d["moves"]
    L, M, H = m["light"], m["medium"], m["heavy"]
    low = m.get("low_m", M); air = m.get("air", L)
    def mv(base, **kw):
        x = copy.deepcopy(base)
        for k in ("cancels", "dir_cancel", "armor", "invuln", "launch", "kd"): x.pop(k, None)
        x.update(kw); return x
    m["air_m"] = mv(air, startup=air["startup"]+2, active=5, recovery=air["recovery"]+3, damage=round(air["damage"]*1.3),
                    hitstun=air["hitstun"]+2, range=air["range"]+0.15, knockback=0.1, reach_y=max(air.get("reach_y", 1.9), 2.5), height="overhead", air_move=True, cancels=["air_m", "air_h"])
    m["air_h"] = mv(air, startup=air["startup"]+7, active=4, recovery=air["recovery"]+8, damage=round(air["damage"]*1.9),
                    hitstun=26, blockstun=18, range=air["range"]+0.1, knockback=0.06, reach_y=max(air.get("reach_y", 1.9), 2.5), height="overhead", spike=True, air_move=True, cancels=[])
    m["fwd_m"] = mv(M, startup=M["startup"]+4, active=M["active"], recovery=M["recovery"]+3, damage=round(M["damage"]*1.1),
                    height="overhead", range=M["range"]+0.15, hitstun=M["hitstun"]+1, adv={"vx": 0.05, "from": 1, "to": M["startup"]+4}, cancels=["special"])
    m["fwd_h"] = mv(H, startup=H["startup"]-2, recovery=H["recovery"]-2, damage=round(H["damage"]*0.85), height="mid", range=H["range"],
                    hitstun=H["hitstun"]+4, knockback=0.04, juggle=True, jump_cancel=True, cancels=["special"], launch=0.2)
    m["sweep"] = mv(low, startup=low["startup"]+3, active=4, recovery=low["recovery"]+8, damage=round(low["damage"]*1.5),
                    height="low", range=low["range"]+0.1, hitstun=low["hitstun"]+6, knockback=0.1, kd=True, cancels=[])
    m["air"]["cancels"] = ["air_m", "air_h"]; m["air"]["air_move"] = True
    json.dump(d, open(path, "w"), indent=2, ensure_ascii=False); print(path, "ok")
