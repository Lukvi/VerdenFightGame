"""RODE DEPOIS de gen_trio.py/apply_routes.py/gen_fin_old.py (eles regravam os JSONs). Contra-ataques pendentes do briefing: Sinal da Pérola (Caesar), Bote do Caçador Dourado (Penélope, via Caesar) e Marionete Licantropa (Razor).
Idempotente. Números = criação original [O]; mecânica usa parry/riposte/absorb/pull da simulação."""
import json, os
R = os.path.join(os.path.dirname(__file__), "..", "..", "Game/Data/Characters")
def load(c): return json.load(open(f"{R}/{c}.json"))
def save(c, d): json.dump(d, open(f"{R}/{c}.json", "w"), ensure_ascii=False, indent=1)

c = load("caesar")
c["moves"]["sp_sinal"] = {"startup": 3, "active": 22, "recovery": 20, "damage": 0, "hitstun": 0, "blockstun": 0, "range": 0.1, "height": "mid",
    "knockback": 0.0, "meter": 0.0, "cancels": [], "cost": {"lumina": 20}, "no_hit": True, "parry": [3, 24], "riposte": "sp_sinal_r"}
c["moves"]["sp_sinal_r"] = {"startup": 3, "active": 6, "recovery": 22, "damage": 96, "hitstun": 26, "blockstun": 15, "range": 2.0, "height": "mid",
    "knockback": 0.12, "meter": 10.5, "cancels": ["light"], "cross": True, "adv": {"from": 0, "to": 8, "vx": 0.12}}
c["specials"]["down"] = "sp_sinal"
c["specials"]["air_down"] = "sp_slide"
save("caesar", c)

p = load("penelope")
r = p["moves"]["sp_riposte_p"]
r.update({"damage": 92, "knockback": 0.34, "recovery": 12, "golden_pounce": True, "hitstun": 30})
p["moves"]["sp_toque"].update({"startup": 14, "range": 2.2, "knockback": 0.12})   # Toque Astral: média distância, alma projetada
save("penelope", p)

z = load("razor")
z["moves"]["sp_marionete"] = {"startup": 14, "active": 3, "recovery": 26, "damage": 72, "hitstun": 44, "blockstun": 0, "range": 2.6, "height": "grab",
    "knockback": 0.0, "meter": 6.0, "cancels": [], "cost": {"vestigio": 25}, "absorb": [2, 30], "pull": True, "puppet": True}
z["specials"]["back"] = "sp_marionete"
z["specials"]["air_down"] = "sp_kan"
save("razor", z)
print("ok")
