"""Gera Game/Data/Characters/varhen.json (Varhen Dominus Blake, aprendiz de Merlim). Fonte única do kit.
Base canônica [C] vem do livro (Prelúdio do Agouro): varinha; runa vermelha na palma e deslocamento veloz (Assalto Vital: absorve energia vital);
teletransporte por runa/vórtice negro; Fulgor Rubrum (esfera escarlate -> lança de chamas; também círculo de fogo ao redor); serpente de chamas feita do
próprio sangue (morde o pulso); vórtice negro que invoca CINCO guerreiros espectrais com lâminas etéreas; Fulgor Verdun (brilho esverdeado que empurra).
Números, tempos, nomes de ultimates/finalizações e a ligação de golpes: ADAPTAÇÃO [A] / criação [O] a aprovar. Escala igual à de Lena/Marie."""
import json, os, copy
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
P = os.path.join(ROOT, "Game", "Data", "Characters", "varhen.json")
base = json.load(open(os.path.join(ROOT, "Game", "Data", "Characters", "lena.json"), encoding="utf-8"))

def mv(st, ac, rc, dmg, hs, bs, rng, h="mid", kb=0.06, cancels=(), **kw):
    d = {"startup": st, "active": ac, "recovery": rc, "damage": dmg, "hitstun": hs, "blockstun": bs, "range": rng,
         "height": h, "knockback": kb, "meter": round(dmg * 0.11, 2), "cancels": list(cancels)}
    d.update(kw); return d

def proj(frame, x, y, vx, life, kind, name, dmg, hs, bs, kb, radius=0.3, ry=0.5, hits=1, vy=None, h="mid", **extra):
    p = {"frame": frame, "x": x, "y": y, "vx": vx, "life": life, "hits": hits, "kind": kind, "radius": radius, "ry": ry, "name": name,
         "move": {"damage": dmg, "hitstun": hs, "blockstun": bs, "knockback": kb, "meter": round(dmg * 0.08, 2), "height": h}}
    if vy is not None: p["vy"] = vy
    p["move"].update(extra); return p

def special(st, ac, rc, cost=None, dmg=0, hs=0, bs=0, rng=0.1, h="mid", kb=0.0, **kw):
    d = {"startup": st, "active": ac, "recovery": rc, "damage": dmg, "hitstun": hs, "blockstun": bs, "range": rng,
         "height": h, "knockback": kb, "meter": round(dmg * 0.11, 2), "cancels": []}
    if cost: d["cost"] = cost
    d.update(kw); return d

def ult(cid, frames, gap, hits, end, cost=None, rng=2.0, **kw):
    base_ = {"startup": 12, "active": 3, "recovery": 30, "damage": 0, "hitstun": 0, "blockstun": 0, "range": rng, "height": "mid",
             "knockback": 0, "meter": 0, "unblockable": True, "cost": cost or {"meter": 100}, "cancels": [],
             "cinematic": {"id": cid, "frames": frames, "gap": gap, "hits": hits, "end": end}}
    base_.update(kw); return base_

def hits(seq): return [{"f": f, "dmg": d, "fx": fx} for f, d, fx in seq]

m = base["moves"]
# normais: zoner — golpes de varinha longos, porém mais lentos que os de Lena; o jogo dele é o espaço
m["light"] = mv(5, 3, 9, 30, 13, 10, 1.25, kb=0.04, cancels=["heavy", "low", "medium", "special"], dir_cancel=True)
m["medium"] = mv(8, 3, 13, 52, 17, 12, 1.45, kb=0.06, adv={"from": 3, "to": 8, "vx": 0.03}, cancels=["heavy", "special"], dir_cancel=True)
m["heavy"] = mv(15, 4, 22, 98, 23, 15, 1.6, kb=0.14, cancels=["special"], dir_cancel=True)
m["grab"] = mv(6, 2, 26, 100, 30, 0, 1.15, h="grab", kb=0.22)    # Assalto Vital: palma rúnica que drena a energia vital [C]
for k in ("sp_light_beam", "sp_chi_step", "sp_chi_read", "sp_chi_riposte", "sp_vines", "sp_light_air", "ult_l1", "ult_l2", "ult_l3", "fin_l1", "fin_l2"):
    m.pop(k, None)
m["sp_rubrum"] = special(11, 1, 20, {"fulgor": 12}, spawn=[proj(12, 0.8, 1.2, 0.17, 62, "rubrum_lance", "sp_rubrum_proj", 54, 20, 12, 0.08, radius=0.3, ry=0.4)])
m["sp_verdun"] = special(9, 1, 18, {"fulgor": 15}, spawn=[proj(10, 0.8, 1.1, 0.30, 28, "verdun_wave", "sp_verdun_proj", 36, 14, 10, 0.22, radius=0.36, ry=0.55)])
m["sp_rubrum"]["spawn"][0]["move"]["ex_burn"] = {"frames": 180, "amt": 5}   # Rubrum reforçado: queimadura por 3 s [C/A]
m["purge"] = special(8, 2, 14, {"meter": 25}, no_hit=True, purge=True)   # Purificação Arcana: estalo de dedos (especial + agarrão) [C/A]
m["sp_passo"] = special(3, 8, 18, {"fulgor": 20}, rng=0.1, no_hit=True, invuln=[2, 10], adv={"from": 2, "to": 10, "vx": -0.19})
m["sp_espectros"] = special(16, 2, 26, {"fulgor": 35}, no_hit=True,
    spawn=[proj(17, 1.15, 0.9, 0.02, 72, "specters", "sp_espectros_proj", 26, 22, 14, 0.04, radius=0.55, ry=0.6, hits=3, rate=20)])
m["sp_rubrum_air"] = special(7, 1, 16, {"fulgor": 15}, air_move=True, spawn=[proj(8, 0.6, 1.0, 0.16, 44, "rubrum_lance", "sp_rubrum_air_proj", 50, 19, 12, 0.07, radius=0.26, ry=0.5, vy=-0.11, h="overhead")])
m["ult_v1"] = ult("v1_tempestade", 380, 1.3, hits([(110 + 18 * i, 20, "spectre") for i in range(5)] + [(250, 30, "spectre"), (300, 40, "verdun"), (370, 120, "final")]),
                  {"knock": 0.8, "stun": 55}, rng=3.0, line="Tempestade de Verdun & Legião Espectral")
m["ult_v2"] = ult("v2_colapso", 330, 1.1, hits([(100, 40, "rune"), (150, 30, "bone"), (190, 30, "bone"), (230, 30, "bone"), (320, 110, "final")]),
                  {"knock": 0.4, "stun": 60}, rng=1.6, line="Runa do Assalto Vital: Colapso Ósseo")
m["ult_v3"] = ult("v3_circulo_divino", 400, 1.5, hits([(120, 30, "ring"), (170, 30, "ring"), (220, 30, "ring")] + [(270 + 20 * i, 14, "hands") for i in range(4)] + [(390, 130, "final")]),
                  {"knock": 0.8, "stun": 60}, rng=3.2, line="O Círculo Divino: Casthiel, Lunarys e Plads")
m["fin_v1"] = ult("v4_consumacao", 340, 1.3, hits([(100, 0, "rune"), (170, 0, "rune"), (300, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=1.6, line="Consumação pelo Assalto Vital", finisher=True)
m["fin_v2"] = ult("v5_pira", 340, 1.3, hits([(100, 0, "flame"), (170, 0, "flame"), (300, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=3.0, line="Pira Rubra [O]", finisher=True)
m["grab"]["drain"] = 0.5   # Assalto Vital: devolve metade do dano como vida
base.update({
    "id": "varhen", "name": "Varhen",
    "origin": "Varhen Dominus Blake, aprendiz de Merlim [C]; varinha, runas vermelhas, deslocamento rúnico/vórtice negro, Fulgor Rubrum, Fulgor Verdun, Assalto Vital, serpente de sangue em chamas (livro) e cinco guerreiros espectrais [C]. Números, ligação de golpes, nomes das ultimates (exceto Fulgor/Assalto/Guerreiros Espectrais) e finalizações: ADAPTAÇÃO [A]/criação [O] a aprovar. Proposta (documento do autor): ultimates Tempestade de Verdun/Colapso Ósseo/Círculo Divino, fatality Consumação pelo Assalto Vital [C/A]. Elegância Arcana e Despertar (Representante de Merlim): implementados em versão simples [A]; Esquiva Espectral (bloqueio no instante exato) e Purificação Arcana (especial + agarrão, 25 de medidor, só com efeito negativo): implementadas [A].",
    "archetype": "Zoner arcano: projéteis, espaço e punição por runas",
    "max_hp": 920, "walk_speed": 0.05, "jump_vy": 0.215, "jump_vx": 0.05, "style": "mage_wand",
    "specials": {"neutral": "sp_rubrum", "fwd": "sp_verdun", "back": "sp_passo", "down": "sp_espectros", "air": "sp_rubrum_air"},
    "ults": {"neutral": "ult_v1", "fwd": "ult_v2", "down": "ult_v3"},
    "finishers": {"neutral": "fin_v1", "down": "fin_v2"},
    "resources": {"fulgor": {"max": 100, "start": 60, "regen": 0.05}},
    "help_extra": [
        "Esquiva Espectral: bloqueie no instante exato do golpe (some e reaparece atrás).",
        "Purificação Arcana: {S} + {G} (25 de medidor) limpa queimadura e efeitos ruins.",
        "Elegância: feitiços de longe sem ser atingido aceleram recursos e drenagem.",
        "Despertar (menos de 30% de vida): feitiços duplos, drenagem em dobro, espectros.",
    ],
    "spectral": {"win": 8, "cd": 90, "meter": 8.0},   # Esquiva Espectral: bloqueio no instante exato [C/A]
    "elegance": {"gain": 25.0, "frames": 420, "regen_mult": 2.0, "drain_mult": 2.0},
    "awakening": {"name": "Representante de Merlim", "hp_frac": 0.3, "frames": 1200, "walk_mult": 1.15, "dmg_mult": 1.12, "drain_mult": 2.0, "double_proj": True, "auto_specters": True, "color": [0.4, 1.0, 0.55]},
    "combo_notes": "Zoner: Fulgor Rubrum (orbe lento) controla o meio; Verdun empurra e abre espaço; Passo Rúnico recua com invulnerabilidade; Espectrais fecham o chão. Assalto Vital (agarrão) pune quem fica perto. [O] criação original.",
})
json.dump(base, open(P, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("ok", P, len(base["moves"]), "golpes")
