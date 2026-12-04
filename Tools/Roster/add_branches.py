#!/usr/bin/env python3
"""Ultimates com ESCOLHA (RODAR POR ÚLTIMO, depois de gen_trio / apply_routes / add_counters).
Caesar c1_queda "Queda da Muralha": na janela 140-200 o jogador escolhe Pantera (forma A) ou Águia (forma B);
cada ramo tem a sua sequência de golpes (dano total semelhante: 275)."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
p = os.path.join(ROOT, "Game/Data/Characters/caesar.json")
d = json.load(open(p))
u = d["moves"]["ult_c1"]
ave = [{"f": 215, "dmg": 50, "fx": "wind"}, {"f": 250, "dmg": 50, "fx": "wind"}, {"f": 285, "dmg": 50, "fx": "wind"}, {"f": 345, "dmg": 125, "fx": "final"}]
pan = [{"f": 220, "dmg": 32, "fx": "claw"}, {"f": 238, "dmg": 32, "fx": "claw"}, {"f": 256, "dmg": 32, "fx": "claw"},
       {"f": 274, "dmg": 32, "fx": "claw"}, {"f": 292, "dmg": 32, "fx": "claw"}, {"f": 345, "dmg": 115, "fx": "final"}]
u["cinematic"] = {"id": "c1_queda", "frames": 400, "gap": 1.4, "hits": ave, "choice_win": [140, 200],
                  "branches": {"1": pan, "2": ave}, "end": {"knock": 0.8, "stun": 55}}
u["line"] = "Eu não vou mais ter medo!"
json.dump(d, open(p, "w"), ensure_ascii=False, indent=2)
print("ok: ult_c1 -> c1_queda com 2 ramos")
