"""Gera Game/Data/Characters/{marie,lena,hethepheres}.json e Documentation/Novos-Personagens/Movesets.md
a partir de UMA fonte (este arquivo). Escala de números calibrada com Trinity (1000 HP) e Dan (950 HP):
normais 30-120 de dano, especiais 40-100, ults 280-310 no total. Classificação: C canônico, A adaptação, O original.
Nenhum golpe de Trinity/Dan é tocado."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")

def mv(st, ac, rc, dmg, hs, bs, rng, h="mid", kb=0.06, cancels=(), **kw):
    d = {"startup": st, "active": ac, "recovery": rc, "damage": dmg, "hitstun": hs, "blockstun": bs, "range": rng,
         "height": h, "knockback": kb, "meter": round(dmg * 0.11, 2), "cancels": list(cancels)}
    d.update(kw); return d

def proj(frame, x, y, vx, life, kind, name, dmg, hs, bs, kb, radius=0.3, ry=0.5, hits=1, vy=None, h="mid", **extra):
    p = {"frame": frame, "x": x, "y": y, "vx": vx, "life": life, "hits": hits, "kind": kind, "radius": radius, "ry": ry,
         "name": name, "move": {"damage": dmg, "hitstun": hs, "blockstun": bs, "knockback": kb, "meter": round(dmg * 0.08, 2), "height": h}}
    if vy is not None: p["vy"] = vy
    p["move"].update(extra); return p

def special(st, ac, rc, cost=None, dmg=0, hs=0, bs=0, rng=0.1, h="mid", kb=0.0, **kw):
    d = {"startup": st, "active": ac, "recovery": rc, "damage": dmg, "hitstun": hs, "blockstun": bs, "range": rng,
         "height": h, "knockback": kb, "meter": round(dmg * 0.11, 2), "cancels": []}
    if cost: d["cost"] = cost
    d.update(kw); return d

def ult(cid, frames, gap, hits, end, cost=None, rng=2.0, counter=False, **kw):
    base = {"startup": 12, "active": 3, "recovery": 30, "damage": 0, "hitstun": 0, "blockstun": 0, "range": rng,
            "height": "mid", "knockback": 0, "meter": 0, "unblockable": True, "cost": cost or {"meter": 100}, "cancels": []}
    c = {"id": cid, "frames": frames, "gap": gap, "hits": hits, "end": end}
    if counter:
        base.update({"startup": 6, "active": 46, "recovery": 26, "range": 0.0, "counter_cine": [6, 52], "cinematic_counter": c})
    else:
        base["cinematic"] = c
    base.update(kw); return base

def hits(seq):  # [(frame, dmg, fx), ...]
    return [{"f": f, "dmg": d, "fx": fx} for f, d, fx in seq]

# ------------------------------------------------------------------------------------------------ MARIE
marie_moves = {
    "light":  mv(5, 3, 8, 36, 15, 11, 1.2, kb=0.05, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(8, 3, 13, 60, 19, 13, 1.4, kb=0.07, adv={"from": 4, "to": 8, "vx": 0.03}, cancels=["heavy", "special"]),
    "heavy":  mv(14, 4, 22, 108, 24, 16, 1.5, kb=0.13, cancels=["special"]),
    "low":    mv(7, 3, 10, 34, 14, 11, 1.15, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(9, 3, 14, 52, 17, 12, 1.35, h="low", kb=0.05, cancels=["special"]),
    "air":    mv(6, 6, 6, 58, 20, 14, 1.2, h="overhead", kb=0.08, reach_y=1.9),
    "grab":   mv(7, 2, 26, 115, 30, 0, 0.95, h="grab", kb=0.2),
    "sp_orb": special(10, 1, 22, {"nevoa": 20}, spawn=[proj(11, 0.8, 1.0, 0.12, 80, "orb", "sp_orb_proj", 62, 22, 14, 0.12, radius=0.42, ry=0.6, chip=0.1)]),
    "sp_mist_step": special(4, 12, 20, {"nevoa": 25}, dmg=44, hs=18, bs=12, rng=1.1, kb=0.08, invuln=[3, 11],
                            adv={"from": 3, "to": 13, "vx": 0.15}),
    "sp_chain": special(11, 1, 24, {"nevoa": 20}, spawn=[proj(12, 0.8, 0.9, 0.2, 42, "chain", "sp_chain_proj", 22, 40, 14, 0.02, radius=0.3, ry=0.5)]),
    "sp_beam": special(8, 1, 18, {"nevoa": 15}, spawn=[proj(9, 0.7, 1.15, 0.3, 36, "beam", "sp_beam_proj", 46, 18, 12, 0.07, radius=0.22, ry=0.35)]),
    "sp_orb_air": special(6, 1, 16, {"nevoa": 20}, air_move=True, spawn=[proj(7, 0.6, 1.0, 0.14, 50, "orb", "sp_orb_air_proj", 56, 20, 13, 0.08, radius=0.36, ry=0.6, vy=-0.1, h="overhead")]),
    "ult_m1": ult("m1_veu", 400, 1.2, hits([(120, 32, "slash"), (150, 32, "slash"), (180, 32, "slash"), (210, 32, "slash"),
                                              (270, 40, "orb"), (300, 40, "orb"), (370, 82, "final")]), {"knock": 0.6, "stun": 50}, rng=3.0),
    "ult_m2": ult("m2_racha", 350, 1.1, hits([(110, 34, "slash"), (134, 34, "slash"), (158, 34, "slash"), (205, 56, "stab"),
                                                 (320, 132, "final")]), {"knock": 0.8, "stun": 55, "break_special": 1500}, rng=2.6),
    "ult_m3": ult("m3_diluvio", 400, 1.8, hits([(140 + 14 * i, 17, "orb") for i in range(8)] + [(285, 37, "beam"), (310, 37, "beam"),
                                                 (370, 80, "final")]), {"knock": 0.9, "stun": 60}, rng=4.0, cost={"meter": 100, "nevoa": 30}),
}
marie = {"id": "marie", "name": "Marie",
    "origin": "Marie Chilgster / Le Fay [C]; névoa, esfera de energia, soco envolto em névoa, correntes, aparecer na névoa, adaga Dagnus [C]. Cura com custo físico [C] NÃO implementada (sem aliado em 1v1). Nomes dos golpes e números: ADAPTAÇÃO/CRIAÇÃO ORIGINAL.",
    "archetype": "Controladora de espaço: névoa, esferas e Dagnus (adaga)",
    "max_hp": 940, "walk_speed": 0.05, "jump_vy": 0.205, "jump_vx": 0.048, "moves": marie_moves, "style": "mage_blade",
    "specials": {"neutral": "sp_orb", "fwd": "sp_mist_step", "back": "sp_chain", "down": "sp_beam", "air": "sp_orb_air"},
    "ults": {"neutral": "ult_m1", "fwd": "ult_m2", "down": "ult_m3"},
    "resources": {"nevoa": {"max": 100, "start": 60, "regen": 0.05}}}

# ------------------------------------------------------------------------------------------------ LENA
lena_moves = {
    "light":  mv(4, 3, 8, 32, 14, 10, 1.15, kb=0.04, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(7, 3, 12, 54, 18, 13, 1.35, kb=0.06, adv={"from": 3, "to": 7, "vx": 0.035}, cancels=["heavy", "special"]),
    "heavy":  mv(13, 4, 21, 100, 23, 15, 1.5, kb=0.12, cancels=["special"]),
    "low":    mv(6, 3, 10, 30, 13, 10, 1.1, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(8, 3, 13, 48, 16, 12, 1.3, h="low", kb=0.05, cancels=["special"]),
    "air":    mv(5, 6, 6, 52, 19, 13, 1.15, h="overhead", kb=0.07, reach_y=1.9),
    "grab":   mv(6, 2, 26, 105, 30, 0, 1.2, h="grab", kb=0.22),
    "sp_light_beam": special(8, 1, 17, {"chi": 10}, spawn=[proj(9, 0.7, 1.15, 0.28, 38, "light_beam", "sp_light_beam_proj", 44, 17, 11, 0.06, radius=0.22, ry=0.35)]),
    "sp_chi_step": special(3, 10, 20, {"chi": 20}, dmg=58, hs=20, bs=13, rng=1.4, kb=0.1, invuln=[2, 9], adv={"from": 2, "to": 11, "vx": 0.14}),
    "sp_chi_read": special(3, 20, 16, {"chi": 15}, rng=0.1, no_hit=True, parry=[3, 23], riposte="sp_chi_riposte"),
    "sp_chi_riposte": special(4, 3, 16, None, dmg=105, hs=28, bs=15, rng=1.7, kb=0.14, adv={"from": 1, "to": 5, "vx": 0.1}),
    "sp_vines": special(13, 2, 22, {"chi": 30}, no_hit=True, h="low",
                        spawn=[proj(14, 1.4, 0.3, 0.0, 70, "light_vines", "sp_vines_proj", 28, 30, 18, 0.0, radius=0.6, ry=0.5, hits=2, h="low", rate=20)]),
    "sp_light_air": special(6, 1, 15, {"chi": 15}, air_move=True, spawn=[proj(7, 0.6, 1.0, 0.17, 40, "light_beam", "sp_light_air_proj", 48, 19, 12, 0.07, radius=0.24, ry=0.5, vy=-0.12, h="overhead")]),
    "ult_l1": ult("l1_feixes", 380, 1.4, hits([(110 + 18 * i, 22, "beam") for i in range(6)] + [(250, 42, "blade"), (280, 42, "blade"), (350, 64, "final")]),
                  {"knock": 0.7, "stun": 50}, rng=3.2),
    "ult_l2": ult("l2_chi", 360, 1.1, hits([(100 + 14 * i, 20, "strike") for i in range(7)] + [(215, 26, "chi"), (240, 26, "chi"), (265, 26, "chi"), (330, 62, "final")]),
                  {"knock": 0.6, "stun": 50, "exhaust": 72, "exhaust_dmg": 30}, rng=2.2, cost={"meter": 100, "chi": 30}),
    "ult_l3": ult("l3_heresia", 420, 1.5, hits([(150 + 22 * i, 24, "pulse") for i in range(5)] + [(390, 160, "final")]),
                  {"knock": 0.8, "stun": 60}, rng=3.4),
}
lena = {"id": "lena", "name": "Lena",
    "origin": "Princesa Lena de Mubarak, irmã de Dan [C]; varinha mágica e feitiços de luz (feixes, escudo, vinhas, levitação) [C]; domínio do chi (percepção desacelerada, esquiva, golpe com a ponta da varinha, exaustão) [C]. Adaga cerimonial é da seita e usada uma vez [C], não é arma dela. Alquimia: só uma fala [C]; sem golpe alquímico. Nomes e números: ADAPTAÇÃO/CRIAÇÃO ORIGINAL.",
    "archetype": "Maga de chi: luz de varinha, esquiva e punição",
    "max_hp": 900, "walk_speed": 0.06, "jump_vy": 0.215, "jump_vx": 0.052, "moves": lena_moves, "style": "mage_wand",
    "specials": {"neutral": "sp_light_beam", "fwd": "sp_chi_step", "back": "sp_chi_read", "down": "sp_vines", "air": "sp_light_air"},
    "ults": {"neutral": "ult_l1", "fwd": "ult_l2", "down": "ult_l3"},
    "resources": {"chi": {"max": 100, "start": 70, "regen": 0.055}}}

# ------------------------------------------------------------------------------------------------ HETHEPHÉRES
heth_moves = {
    "light":  mv(6, 3, 10, 44, 17, 12, 1.5, kb=0.06, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(9, 3, 15, 66, 20, 14, 1.7, kb=0.09, adv={"from": 5, "to": 9, "vx": 0.025}, cancels=["heavy", "special"]),
    "heavy":  mv(15, 4, 24, 118, 25, 17, 1.8, kb=0.14, cancels=["special"]),
    "low":    mv(8, 3, 11, 40, 15, 11, 1.4, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(10, 3, 16, 58, 18, 13, 1.6, h="low", kb=0.06, cancels=["special"]),
    "air":    mv(7, 6, 7, 70, 21, 15, 1.4, h="overhead", kb=0.09, reach_y=1.9),
    "grab":   mv(8, 2, 27, 110, 30, 0, 0.9, h="grab", kb=0.2),
    "sp_diag": special(13, 3, 22, None, dmg=88, hs=23, bs=15, rng=1.9, kb=0.13, adv={"from": 8, "to": 15, "vx": 0.04}),
    "sp_thrust": special(11, 3, 22, None, dmg=72, hs=21, bs=15, rng=2.2, kb=0.12, adv={"from": 6, "to": 13, "vx": 0.11}),
    "sp_guard": special(3, 22, 16, None, rng=0.1, no_hit=True, parry=[3, 25], riposte="sp_riposte_h"),
    "sp_riposte_h": special(5, 3, 18, None, dmg=122, hs=30, bs=16, rng=2.0, kb=0.16, adv={"from": 2, "to": 6, "vx": 0.09}),
    "sp_absorb": special(3, 22, 18, None, rng=0.1, no_hit=True, absorb=[3, 24], absorb_gain={"runa": 20}),
    "sp_air_cut": special(5, 36, 10, None, dmg=76, hs=23, bs=16, rng=1.4, h="overhead", kb=0.1, reach_y=1.9, air_move=True, v_set=[0.06, -0.2]),
    "ult_h1": ult("h1_runa", 300, 1.2, hits([(36, 30, "tear"), (84, 36, "shield"), (132, 36, "earth"), (176, 36, "armor"), (230, 130, "final")]), {"knock": 0.6, "stun": 55, "guard_break": 420}, counter=True),
    "ult_h2": ult("h2_virtude", 400, 1.3, hits([(120, 38, "diag"), (156, 38, "diag"), (192, 38, "diag"), (240, 36, "horiz"), (270, 36, "horiz"), (360, 114, "final")]),
                  {"knock": 0.7, "stun": 55}, rng=2.4, cost={"meter": 100, "runa": 40}),
    "ult_h3": ult("h3_dever", 400, 1.3, hits([(130, 40, "cut"), (170, 40, "cut"), (210, 40, "cut"), (340, 180, "final")]),
                  {"knock": 1.0, "stun": 60}, rng=2.6, armor=[1, 16]),
}
heth_moves["ult_h3"]["cinematic"]["blood"] = {"cost": 0, "scale": 1.0}   # "dever": mais forte com a vida baixa
heth = {"id": "hethepheres", "name": "Hethephéres",
    "origin": "Marechal [C]; espadachim com a espada A Virtuosa [C] (Runa da Fúria e Runa de Absorção são poderes da ESPADA [C], não magia dele); resistência alta mas ferido com frequência [C]; bengala em uma cena [C], não é arma. Estocada própria e cortes diagonais frequentes NÃO são marcas dele no livro (2 passagens): estocada = ADAPTAÇÃO flagrada [?]. Números: CRIAÇÃO ORIGINAL.",
    "archetype": "Espadachim de alcance e contra-ataque: guarda, runas e punição",
    "max_hp": 1100, "walk_speed": 0.036, "jump_vy": 0.19, "jump_vx": 0.04, "moves": heth_moves, "style": "sword_heavy",
    "specials": {"neutral": "sp_diag", "fwd": "sp_thrust", "back": "sp_guard", "down": "sp_absorb", "air": "sp_air_cut"},
    "ults": {"neutral": "ult_h1", "fwd": "ult_h2", "down": "ult_h3"},
    "resources": {"runa": {"max": 100, "start": 40, "regen": 0.025}}}

if __name__ == "__main__":
    for c in (marie, lena, heth):
        with open(os.path.join(ROOT, "Game/Data/Characters", c["id"] + ".json"), "w") as f:
            json.dump(c, f, ensure_ascii=False, indent=1)
        tot = {k: sum(h["dmg"] for h in (v.get("cinematic") or v.get("cinematic_counter"))["hits"]) for k, v in c["moves"].items() if k.startswith("ult")}
        print(c["id"], "HP", c["max_hp"], "ults", tot)


# ------------------------------------------------------------------------------------------------ DOCUMENTO 15.1
# nome, classe, base canônica/observação, VFX, SFX, condição
META = {
 "marie": {
  "light": ("Corte Rápido de Dagnus", "A", "Dagnus é a adaga Le Fay [C: livro 2674]; cortes laterais [C: 3647]", "rastro fino carmesim", "corte curto", ""),
  "medium": ("Estocada de Dagnus", "A", "estocadas com Dagnus [C: 10608, 10755]", "faísca escarlate na ponta", "estocada", "avança levemente"),
  "heavy": ("Soco de Névoa", "C", "braço envolto em névoa quebra parede [C: 1360]", "explosão de névoa carmesim no impacto", "impacto grave + sopro", ""),
  "low": ("Corte Baixo", "O", "forma de jogo", "rastro baixo", "corte curto", ""),
  "low_m": ("Varrida de Dagnus", "A", "golpes baixos com a adaga [A]", "arco carmesim rente ao chão", "corte médio", ""),
  "air": ("Corte Aéreo", "A", "luta com Dagnus [C]", "rastro em arco", "corte curto", "só no ar"),
  "grab": ("Laço de Névoa", "A", "correntes/cordas de névoa prendem [C: 1680, 14026]", "fios de névoa envolvem o alvo", "corrente + impacto", "ignora bloqueio; alcance curto"),
  "sp_orb": ("Esfera Carmesim", "C", "esfera energética que explode [C: 1325]", "esfera de névoa com halo; explosão", "carga + detonação", "projétil lento (80 q.); custa 20 névoa"),
  "sp_mist_step": ("Passo na Névoa", "C", "surge na lateral pelas brumas [C: 16299, 14059]; NÃO é teleporte livre: alcance fixo ~1,8 u, invulnerável q.3-11, 25 névoa", "dissolve em névoa e reaparece", "sopro", "só no chão"),
  "sp_chain": ("Correntes de Névoa", "C", "correntes imobilizam [C: 1680]", "corrente carmesim", "corrente", "baixo dano, hitstun longo (40 q.), sem knockback"),
  "sp_beam": ("Feixe de Névoa", "C", "feixe de névoa corta capa e arranha [C: 1327]", "lança fina carmesim", "estalo cortante", "projétil rápido; 15 névoa"),
  "sp_orb_air": ("Esfera Descendente", "A", "esfera [C] disparada do ar [A]", "esfera diagonal", "carga curta", "só no ar"),
  "ult_m1": ("Véu Escarlate", "A", "névoa cobre área [C: 1591, 2150]; aparece atrás do alvo [C: 14059]; nome/sequência = adaptação proposta", "arena tomada por névoa, cortes de Dagnus, esferas", "orquestral + cortes", "100 medidor"),
  "ult_m2": ("Dagnus: Ruptura", "A", "ponta no pescoço 'rápida como um raio' [C: 7552], rastro mágico da lâmina [C: 3647]; nome = adaptação", "silhueta cortando, descarga", "cortes secos + descarga", "100 medidor"),
  "ult_m3": ("Dilúvio Carmesim", "A", "esferas giratórias de névoa [C: 9395-9402, sob controle de Razor: FLAG] ; adaptação", "chuva de esferas convergindo", "esferas + feixes", "100 medidor + 30 névoa"),
 },
 "lena": {
  "light": ("Toque da Varinha", "C", "golpe rápido com a ponta da varinha como extensão da mão [C: 10681]", "faísca dourada", "estalo leve", ""),
  "medium": ("Giro de Varinha", "A", "luta fluida 'como dançando' [C: 10681]", "arco dourado", "sopro + estalo", "avança levemente"),
  "heavy": ("Corte de Luz", "A", "feixes como lâminas de energia [C: 7899]", "lâmina de luz curta", "corte de luz", ""),
  "low": ("Varrida Baixa", "O", "forma de jogo", "rastro baixo", "estalo curto", ""),
  "low_m": ("Estocada Baixa da Varinha", "A", "ponta da varinha [C: 10681]", "faísca baixa", "estalo", ""),
  "air": ("Golpe Aéreo", "O", "forma de jogo", "arco dourado", "estalo", "só no ar"),
  "grab": ("Levitação", "C", "feitiço que imobiliza e levanta Trinity [C: 814, 6980]", "aura dourada envolvendo o alvo", "zumbido mágico", "ignora bloqueio; alcance 1,2"),
  "sp_light_beam": ("Feixe de Luz", "C", "feixe de luz da ponta da varinha [C: 814, 844, 7899]", "feixe fino dourado", "disparo de luz", "10 chi"),
  "sp_chi_step": ("Passo de Chi", "C", "esquiva fluida + golpe rápido com chi [C: 10681]", "rastro de fumaça branca (chi) [C: 10679]", "sopro", "invulnerável q.2-9; 20 chi"),
  "sp_chi_read": ("Percepção do Chi", "C", "sentidos ampliados, vê o golpe antes dele [C: 10680-10681]; contra-ataque = adaptação", "aura branca", "sino suave", "parry q.3-23; 15 chi; se aparar: Contra-golpe"),
  "sp_chi_riposte": ("Contra-golpe de Chi", "A", "resposta da Percepção do Chi", "corte de luz + fumaça branca", "impacto cortante", "só após parry"),
  "sp_vines": ("Vinhas de Luz", "C", "vinhas de luz prendem criatura [C: 6841]", "vinhas luminosas no chão", "crescimento + estalo", "zona baixa, 2 acertos; 30 chi"),
  "sp_light_air": ("Feixe de Luz (ar)", "A", "feixe [C] disparado do ar [A]", "feixe diagonal", "disparo de luz", "só no ar"),
  "ult_l1": ("Feixes da Princesa", "A", "feixes como lâminas [C: 7899]; substitui 'Lâmina da Princesa' (a adaga não é arma dela [C])", "salva de feixes dourados", "feixes + final", "100 medidor"),
  "ult_l2": ("Chi Desacelerado", "A", "percepção desacelerada, golpes certeiros, exaustão [C: 10678-10683]; substitui 'Fórmula de Sobrevivência' (alquimia sem suporte)", "mundo dessaturado, fumaça branca, golpes em sequência", "batimento lento + golpes", "100 medidor + 30 chi"),
  "ult_l3": ("Última Heresia", "A", "confronto com o líder morkeísta [C: 887-1032]; luz roxa → dourada pura [C: 1032]; adaptação", "luz roxa que se torna dourada; pulsos; explosão", "coral abafado + pulsos + final", "100 medidor"),
 },
 "hethepheres": {
  "light": ("Corte Horizontal", "C", "golpes laterais/horizontais [C: 15334, 10504]", "arco prateado", "corte", ""),
  "medium": ("Corte Descendente", "C", "arcos descendentes [C: 3284, 15457]", "arco prateado", "corte pesado", "avança levemente"),
  "heavy": ("Golpe Largo de A Virtuosa", "C", "espada larga/longa [C: 15457, 16069]", "arco largo prateado e dourado", "corte grave", ""),
  "low": ("Chute Baixo", "A", "usa chutes [C: 6950]", "poeira", "impacto", ""),
  "low_m": ("Corte Baixo", "O", "forma de jogo", "arco baixo", "corte", ""),
  "air": ("Corte Aéreo", "O", "forma de jogo", "arco", "corte", "só no ar"),
  "grab": ("Golpe de Cabo", "A", "golpe com o cabo da espada [C: 15273]; quebra de guarda", "faísca", "impacto seco", "ignora bloqueio; alcance 0,9"),
  "sp_diag": ("Corte Diagonal", "C", "corte diagonal [C: 7592, 7613 — só 2 passagens]", "arco diagonal prateado", "corte longo", "avança"),
  "sp_thrust": ("Estocada do Marechal", "A", "NÃO há estocada própria no livro (a 10636 é sofrida); adaptação flagrada [?]", "linha prateada", "estocada", "avança, alcance 2,2"),
  "sp_guard": ("Guarda do Marechal", "C", "bloqueia e intercepta com a lâmina [C: 7598, 7620, 15341]; contra-ataca em brechas [C: 3284, 7612]", "faísca de aço", "tilintar de aço", "parry q.3-25; se aparar: Resposta do Marechal"),
  "sp_riposte_h": ("Resposta do Marechal", "A", "contra-ataque da guarda", "arco rápido + faísca", "corte", "só após parry"),
  "sp_absorb": ("Runa de Absorção", "C", "A Virtuosa absorve ataques [C: 3289, 3295]; falha no clímax [C: 16258]", "runa dourada na lâmina", "sino grave", "absorve projétil q.3-24; +20 runa"),
  "sp_air_cut": ("Corte Mergulhante", "O", "forma de jogo", "arco descendente", "corte", "só no ar"),
  "ult_h1": ("Sentença do Marechal", "A", "postura defensiva e resposta [C: 7598-7620]; título Marechal [C]", "linha de guarda e cortes sequenciais", "aço + final", "contra-ult: ativa se atingido em q.6-52; 100 medidor"),
  "ult_h2": ("A Virtude da Espada", "A", "Runa da Fúria: lâmina vibra e corta armadura 'como papel' [C: 3259, 7626]", "runa vermelha na lâmina, vibração", "zumbido + cortes", "100 medidor + 40 runa"),
  "ult_h3": ("Último Dever", "A", "ferido, continua até o fim [C: 16212-16282]", "queimaduras e fumaça, golpe final", "passos pesados + golpe", "armadura q.1-16 (absorve 1 golpe); 100 medidor"),
 },
}

def write_doc():
    out = ["# Movesets dos novos personagens — especificação 15.1", "",
           "Gerado por `Tools/Roster/gen_new_chars.py` (mesma fonte dos JSON de combate). Números: CRIAÇÃO ORIGINAL calibrada com Trinity/Dan.",
           "Classificação: **[C]** canônico (com linha do livro) · **[A]** adaptação · **[O]** original · **[?]** dúvida.",
           "Comandos: normais = Leve/Médio/Pesado/Agarrão (+ ↓ para golpes baixos); Especial = botão de especial + direção (neutro/→/←/↓/no ar); Ultimate = botão de ult (sorteio entre 3; treino escolhe).", ""]
    for c in (marie, lena, heth):
        out += [f"## {c['name']} — {c['archetype']}", f"- HP {c['max_hp']} · velocidade {c['walk_speed']} · recurso: {', '.join(c['resources'])}", f"- Origem: {c['origin']}", "",
                "| Golpe | Cl. | Comando | Q (st/at/rc) | Alcance | Dano | Hitstun | Knockback | Combina com | Bloqueio / contra | VFX | SFX | Condições / base no livro |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
        inv = {v: k for k, v in c["specials"].items()}
        inv.update({v: k for k, v in c["ults"].items()})
        for k, m in c["moves"].items():
            if k not in META[c["id"]]:
                continue
            nm, cl, base, vfx, sfx, cond = META[c["id"]][k]
            if k.startswith("ult"):
                cmd = "Ult (sorteio) / treino: " + ("neutro" if inv[k] == "neutral" else "→" if inv[k] == "fwd" else "↓")
            elif k.startswith("sp_") and k in inv:
                cmd = {"neutral": "Especial", "fwd": "Especial + →", "back": "Especial + ←", "down": "Especial + ↓", "air": "Especial no ar"}[inv[k]]
            elif k.startswith("sp_"):
                cmd = "automático (parry)"
            else:
                cmd = {"light": "Leve", "medium": "Médio", "heavy": "Pesado", "low": "↓ + Leve", "low_m": "↓ + Médio", "air": "Leve/Médio no ar", "grab": "Agarrão"}[k]
            cine = m.get("cinematic") or m.get("cinematic_counter")
            if cine:
                dmg = sum(h["dmg"] for h in cine["hits"]); q = f"{m['startup']}+{cine['frames']} q. cinemática"; rng = m["range"]; hs = f"{cine['end']['stun']} (final)"; kb = cine["end"]["knock"]
            else:
                dmg = m["damage"] if m["damage"] else (sum(p["move"]["damage"] for p in m.get("spawn", [])) or "-")
                q = f"{m['startup']}/{m['active']}/{m['recovery']}"; rng = m["range"]; hs = m["hitstun"] or (m["spawn"][0]["move"]["hitstun"] if m.get("spawn") else "-"); kb = m["knockback"] or (m["spawn"][0]["move"]["knockback"] if m.get("spawn") else "-")
            hb = f"alcance {rng} u"
            if m.get("spawn"):
                p = m["spawn"][0]; hb = f"projétil r={p['radius']} vx={p['vx']} vida {p['life']} q."; rng = f"proj. {p['x']}→"
            if m.get("cancels"):
                comb = ", ".join(m["cancels"])
            else:
                comb = "—"
            inter = "unblockable" if m.get("unblockable") else ("parry→" + m["riposte"] if m.get("parry") else ("absorve projétil" if m.get("absorb") else {"low": "baixo: bloqueio agachado", "overhead": "alto: bloqueio em pé falha só se agachado", "grab": "ignora bloqueio", "mid": "bloqueável"}.get(m["height"], "")))
            out.append(f"| **{nm}** | [{cl}] | {cmd} | {q} | {rng} ({hb}) | {dmg} | {hs} | {kb} | {comb} | {inter} | {vfx} | {sfx} | {cond}; {base} |")
        out.append("")
    p = os.path.join(ROOT, "Documentation/Novos-Personagens"); os.makedirs(p, exist_ok=True)
    open(os.path.join(p, "Movesets.md"), "w").write("\n".join(out))

write_doc()
