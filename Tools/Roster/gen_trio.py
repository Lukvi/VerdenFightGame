"""Gera Game/Data/Characters/{caesar,razor,penelope}.json e Game/Combat/Cinematics5.gd (tabelas das 9 ultimates).
Classificação: [C] canônico (nomes de golpes/ultimates/falas vindos do briefing do responsável), [A] adaptação para luta,
[O] números e montagem de câmera = criação original. Nenhum golpe dos 5 personagens anteriores é tocado.
As falas ficam nos dados ("line"), prontas para áudio; não são exibidas na tela (instrução do responsável: ultimates sem cut-in/nome)."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from gen_new_chars import mv, proj, special, ult, hits
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")

# ------------------------------------------------------------------------------------------------ CAESAR (humano)
caesar_moves = {
    "light":  mv(4, 3, 8, 34, 14, 10, 1.1, kb=0.04, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(7, 3, 12, 54, 18, 13, 1.3, kb=0.06, adv={"from": 3, "to": 7, "vx": 0.04}, cancels=["heavy", "special"]),
    "heavy":  mv(13, 4, 20, 100, 23, 15, 1.4, kb=0.12, cancels=["special"]),
    "low":    mv(6, 3, 10, 30, 13, 10, 1.1, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(8, 3, 13, 48, 16, 12, 1.25, h="low", kb=0.05, cancels=["special"]),
    "air":    mv(5, 6, 6, 54, 19, 13, 1.15, h="overhead", kb=0.07, reach_y=1.9),
    "grab":   mv(7, 2, 25, 104, 30, 0, 0.9, h="grab", kb=0.2),
    # Especiais: [C] nomes do briefing. Execução/dados = [O].
    "sp_vendaval": special(10, 1, 20, {"lumina": 20}, spawn=[proj(11, 0.7, 1.0, 0.2, 60, "beam", "sp_vendaval_proj", 52, 20, 13, 0.08, radius=0.3, ry=0.5, hits=2)]),
    "sp_bote": special(8, 8, 20, {"lumina": 25}, dmg=78, hs=22, bs=14, rng=1.5, kb=0.12, adv={"from": 6, "to": 14, "vx": 0.16}),
    "sp_slide": special(6, 8, 18, None, dmg=46, hs=20, bs=12, rng=1.3, h="low", kb=0.06, adv={"from": 4, "to": 12, "vx": 0.14}),
    "sp_lancador": special(9, 4, 22, None, dmg=60, hs=34, bs=15, rng=1.15, kb=0.04, launch=0.22),
    "sp_desespero": special(7, 1, 18, {"lumina": 15}, air_move=True, spawn=[proj(8, 0.6, 1.0, 0.18, 50, "orb", "sp_desespero_proj", 58, 20, 13, 0.08, radius=0.3, ry=0.5, vy=-0.12, h="overhead")]),
    "ult_c1": ult("c1_voo", 380, 1.4, hits([(130, 40, "wind"), (160, 40, "wind"), (190, 40, "wind"), (220, 40, "wind"), (250, 40, "wind"), (330, 112, "final")]),
                  {"knock": 0.8, "stun": 55}, rng=3.0, line="Impulso de Lumina: Voo dos Céus"),
    "ult_c2": ult("c2_golpes", 400, 1.2, hits([(110, 4, "tapa"), (140, 10, "tapa"), (170, 18, "tapa"), (200, 30, "tapa"), (340, 220, "final")]),
                  {"knock": 0.8, "stun": 60}, rng=2.2, line="Fúria Feral de Mørke"),
    "ult_c3": ult("c3_perola", 380, 1.6, hits([(150, 60, "pearl"), (210, 70, "pearl"), (330, 160, "final")]),
                  {"knock": 1.0, "stun": 60}, rng=4.0, line="Eu não vou fugir mais!"),
    "sp_desespero_g": special(11, 1, 22, {"lumina": 15}, spawn=[proj(12, 0.6, 1.0, 0.18, 50, "orb", "sp_desespero_g_proj", 58, 20, 13, 0.08, radius=0.3, ry=0.5)]),
    # Forma Pantera Dourada [C nome]: rápida, garras e mordida; golpes sobrescrevem os normais enquanto a forma está ativa
    "p_light":  mv(3, 3, 7, 30, 13, 9, 1.0, kb=0.04, cancels=["heavy", "low", "medium", "special"]),
    "p_medium": mv(6, 3, 11, 50, 17, 12, 1.2, kb=0.06, adv={"from": 2, "to": 7, "vx": 0.09}, cancels=["heavy", "special"]),
    "p_heavy":  mv(11, 4, 18, 96, 22, 14, 1.3, kb=0.12, adv={"from": 5, "to": 12, "vx": 0.12}, cancels=["special"]),
    "p_low":    mv(5, 3, 9, 28, 12, 9, 1.0, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "p_air":    mv(4, 6, 6, 52, 18, 12, 1.1, h="overhead", kb=0.07, reach_y=1.9),
    "sp_bote_l": special(10, 8, 22, {"lumina": 30}, dmg=92, hs=24, bs=15, rng=2.2, kb=0.14, adv={"from": 7, "to": 16, "vx": 0.22}),
    # Forma Ave Dourada [C nome]: voa baixo, vento e rajadas à distância
    "a_light":  mv(5, 3, 9, 28, 14, 9, 1.2, kb=0.04, cancels=["heavy", "low", "medium", "special"]),
    "a_medium": mv(8, 3, 13, 46, 18, 12, 1.5, kb=0.06, cancels=["heavy", "special"]),
    "a_heavy":  mv(13, 4, 21, 90, 23, 15, 1.7, kb=0.12, cancels=["special"]),
    "a_low":    mv(7, 3, 11, 26, 13, 9, 1.3, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "a_air":    mv(5, 8, 6, 50, 19, 13, 1.4, h="overhead", kb=0.07, reach_y=2.2),
    "sp_vendaval_f": special(10, 1, 20, {"lumina": 20}, spawn=[proj(11, 0.7, 1.4, 0.2, 60, "beam", "sp_vendaval_f_proj", 52, 20, 13, 0.08, radius=0.3, ry=0.5, hits=2, vy=-0.05, h="overhead")]),
    "sp_vendaval_d": special(11, 1, 22, {"lumina": 20}, spawn=[proj(12, 0.6, 0.3, 0.2, 60, "beam", "sp_vendaval_d_proj", 48, 20, 13, 0.08, radius=0.3, ry=0.35, hits=2, h="low")]),
    # Brutalities (Caesar) [C nomes do briefing; encenação O]: só jogáveis na janela de finalização
    "fin_c1": ult("c4_penas", 330, 1.2, hits([(80, 0, "feather"), (130, 0, "feather"), (180, 0, "feather"), (260, 0, "final")]), {"knock": 0.2, "stun": 40}, rng=3.0, line="Corte das Penas Douradas", finisher=True),
    "fin_c2": ult("c5_presa", 330, 1.0, hits([(100, 0, "bite"), (170, 0, "bite"), (260, 0, "final")]), {"knock": 0.2, "stun": 40}, rng=3.0, line="Presa do Caçador", finisher=True),
}
caesar = {"id": "caesar", "name": "Caesar Nagamura",
    "origin": "Nome, golpes, ultimates e falas do briefing do responsável [C]. Formas Pantera/Ave Dourada: modelos existem (Verden3D) mas rig/transformação manual PENDENTES. Números = CRIAÇÃO ORIGINAL.",
    "archetype": "Rushdown ágil: velocidade, lançadores e mix-up de alto/baixo (forma humana)",
    "max_hp": 960, "walk_speed": 0.052, "jump_vy": 0.21, "jump_vx": 0.05, "moves": caesar_moves, "style": "martial",
    "specials": {"neutral": "sp_desespero_g", "fwd": "sp_slide", "back": "sp_lancador", "down": "sp_slide", "air": "sp_desespero"},
    "forms": {
        "1": {"label": "Pantera Dourada", "walk_mult": 1.35, "jump_mult": 0.9, "dmg_mult": 1.0, "gravity_mult": 1.0,
              "move_map": {"light": "p_light", "medium": "p_medium", "heavy": "p_heavy", "low": "p_low", "air": "p_air"},
              "specials": {"neutral": "sp_bote", "fwd": "sp_bote_l", "back": "sp_lancador", "down": "sp_slide", "air": "sp_desespero"}},
        "2": {"label": "Ave Dourada", "walk_mult": 0.85, "jump_mult": 1.25, "dmg_mult": 0.95, "gravity_mult": 0.55,
              "move_map": {"light": "a_light", "medium": "a_medium", "heavy": "a_heavy", "low": "a_low", "air": "a_air"},
              "specials": {"neutral": "sp_vendaval", "fwd": "sp_vendaval_f", "back": "sp_lancador", "down": "sp_vendaval_d", "air": "sp_vendaval"}},
    },
    "ults": {"neutral": "ult_c1", "fwd": "ult_c2", "down": "ult_c3"},
    "resources": {"lumina": {"max": 100, "start": 50, "regen": 0.05}},
    "intro_lines": {"trinity": "", "hethepheres": "", "penelope": "", "razor": ""},
    "finishers": {"neutral": "fin_c1", "down": "fin_c2"}, "finisher_kind": "BRUTALITY",
    "win_line": "Eu... eu realmente consegui?! A Capitã e o Marechal vão ficar orgulhosos!"}

# ------------------------------------------------------------------------------------------------ RAZOR (zoner)
razor_moves = {
    "light":  mv(6, 3, 10, 40, 16, 11, 1.3, kb=0.05, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(9, 3, 15, 62, 20, 14, 1.5, kb=0.08, adv={"from": 5, "to": 9, "vx": 0.025}, cancels=["heavy", "special"]),
    "heavy":  mv(15, 4, 24, 112, 25, 17, 1.7, kb=0.14, cancels=["special"]),
    "low":    mv(8, 3, 11, 38, 15, 11, 1.3, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(10, 3, 16, 56, 18, 13, 1.5, h="low", kb=0.06, cancels=["special"]),
    "air":    mv(7, 6, 7, 62, 21, 15, 1.3, h="overhead", kb=0.08, reach_y=1.9),
    "grab":   mv(8, 2, 27, 108, 30, 0, 0.9, h="grab", kb=0.2),
    "sp_ji": special(12, 1, 24, {"vestigio": 15}, spawn=[proj(13, 0.8, 1.1, 0.14, 90, "orb", "sp_ji_proj", 66, 22, 14, 0.1, radius=0.4, ry=0.6)]),
    "sp_kan": special(12, 1, 26, {"vestigio": 20}, spawn=[proj(13, 0.8, 1.6, 0.12, 80, "orb", "sp_kan_proj", 60, 22, 14, 0.1, radius=0.4, ry=0.6, vy=-0.07, h="overhead")]),
    "sp_sente": special(9, 2, 28, {"vestigio": 25}, dmg=128, hs=34, bs=0, rng=1.0, h="grab", kb=0.2),
    "sp_garra": special(12, 3, 22, None, dmg=84, hs=23, bs=15, rng=2.0, kb=0.12, adv={"from": 6, "to": 14, "vx": 0.05}),
    "sp_ji_air": special(7, 1, 16, {"vestigio": 15}, air_move=True, spawn=[proj(8, 0.6, 1.0, 0.14, 55, "orb", "sp_ji_air_proj", 56, 20, 13, 0.08, radius=0.36, ry=0.6, vy=-0.1, h="overhead")]),
    "ult_r1": ult("r1_muralha", 400, 1.6, hits([(120, 36, "soul0"), (150, 36, "soul1"), (180, 36, "soul2"), (210, 36, "soul3"), (240, 36, "soul4"), (270, 36, "soul5"), (360, 96, "final")]),
                  {"knock": 0.8, "stun": 55}, rng=4.0, line="Muralha de Almas"),
    "ult_r2": ult("r2_cataclismo", 420, 1.6, hits([(160, 60, "ji"), (215, 60, "ji"), (270, 70, "ji"), (365, 120, "final")]),
                  {"knock": 1.0, "stun": 60}, rng=4.0, line="Hora de ver o estrago... Kan"),
    "ult_r3": ult("r3_ascensao", 380, 1.2, hits([(140, 50, "xray"), (190, 60, "xray"), (240, 70, "xray"), (330, 130, "final")]),
                  {"knock": 1.0, "stun": 60}, rng=2.4, line="Ascensão do Deus: O Coração do Vestígio"),
    "fin_r1": ult("r4_nada", 340, 1.4, hits([(90, 0, "strings"), (150, 0, "strings"), (210, 0, "strings"), (290, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=3.0, line="Você vai se matar", finisher=True),
    "fin_r2": ult("r5_carnificina", 340, 1.2, hits([(90, 0, "glass"), (140, 0, "glass"), (190, 0, "glass"), (240, 0, "glass"), (300, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=3.0, line="Carnificina Translúcida", finisher=True),
}
razor = {"id": "razor", "name": "Razor Kitsuji",
    "origin": "Nome, golpes, ultimates, almas (Alric, Daria, Ethan, Lydia, Bronn, Lynce) e falas do briefing [C]. Mecânicas Avatar do Vestígio/Marionete Licantropa PENDENTES na simulação. Números = CRIAÇÃO ORIGINAL.",
    "archetype": "Zoner e controle de espaço: projéteis, agarrão por comando e marionete",
    "max_hp": 1000, "walk_speed": 0.036, "jump_vy": 0.19, "jump_vx": 0.04, "moves": razor_moves, "style": "mage_blade",
    "specials": {"neutral": "sp_ji", "fwd": "sp_garra", "back": "sp_kan", "down": "sp_sente", "air": "sp_ji_air"},
    "ults": {"neutral": "ult_r1", "fwd": "ult_r2", "down": "ult_r3"},
    "resources": {"vestigio": {"max": 100, "start": 50, "regen": 0.05}},
    "finishers": {"neutral": "fin_r1", "down": "fin_r2"}, "finisher_kind": "FATALITY",
    "win_line": "O nada é a única coisa verdadeira... a única virtude sem ilusões."}

# ------------------------------------------------------------------------------------------------ PENÉLOPE (médio alcance / controle)
pen_moves = {
    "light":  mv(5, 3, 9, 36, 15, 10, 1.25, kb=0.04, cancels=["heavy", "low", "medium", "special"]),
    "medium": mv(8, 3, 13, 58, 19, 13, 1.45, kb=0.07, adv={"from": 4, "to": 8, "vx": 0.03}, cancels=["heavy", "special"]),
    "heavy":  mv(14, 4, 22, 104, 24, 16, 1.6, kb=0.13, cancels=["special"]),
    "low":    mv(7, 3, 10, 32, 14, 10, 1.2, h="low", kb=0.04, cancels=["heavy", "low_m", "special"]),
    "low_m":  mv(9, 3, 14, 50, 17, 12, 1.4, h="low", kb=0.05, cancels=["special"]),
    "air":    mv(6, 6, 6, 56, 20, 14, 1.2, h="overhead", kb=0.07, reach_y=1.9),
    "grab":   mv(7, 2, 25, 106, 30, 0, 0.95, h="grab", kb=0.2),
    "sp_corrente": special(11, 1, 24, {"fio": 15}, spawn=[proj(12, 0.8, 0.9, 0.2, 44, "chain", "sp_corrente_proj", 26, 40, 14, 0.02, radius=0.3, ry=0.5)]),
    "sp_nevoa": special(10, 1, 22, {"fio": 20}, spawn=[proj(11, 0.7, 1.0, 0.1, 100, "orb", "sp_nevoa_proj", 48, 20, 13, 0.06, radius=0.5, ry=0.7, hits=3)]),
    "sp_toque": special(9, 2, 26, {"fio": 25}, dmg=118, hs=32, bs=0, rng=1.0, h="grab", kb=0.2),
    "sp_barreira": special(3, 22, 18, {"fio": 10}, rng=0.1, no_hit=True, parry=[3, 25], riposte="sp_riposte_p"),
    "sp_riposte_p": special(5, 3, 18, None, dmg=104, hs=28, bs=16, rng=1.8, kb=0.14, adv={"from": 2, "to": 6, "vx": 0.07}),
    "sp_corrente_air": special(6, 1, 16, {"fio": 15}, air_move=True, spawn=[proj(7, 0.6, 1.0, 0.18, 48, "chain", "sp_corrente_air_proj", 24, 36, 13, 0.02, radius=0.3, ry=0.5, vy=-0.1, h="overhead")]),
    "ult_p1": ult("p1_fio", 300, 1.3, hits([(103, 38, "thread"), (134, 38, "thread"), (165, 38, "thread"), (197, 38, "thread"), (268, 130, "final")]),
                  {"knock": 0.8, "stun": 55}, rng=3.0, line="Desconexão Astral: O Fio de Prata"),
    "ult_p2": ult("p2_vinculo", 400, 1.5, hits([(140, 56, "crush"), (200, 62, "crush"), (260, 70, "crush"), (360, 130, "final")]),
                  {"knock": 1.2, "stun": 60, "bond": 900}, rng=3.2, line="Correntes que Reaparecem"),
    "ult_p3": ult("p3_manto", 400, 1.3, hits([(120, 36, "astral"), (160, 36, "astral"), (200, 36, "astral"), (240, 36, "astral"), (280, 40, "astral"), (360, 116, "final")]),
                  {"knock": 0.9, "stun": 60}, rng=2.4, line="Arrancada do Manto Astral de Dores"),
    "fin_p1": ult("p4_desconexao", 340, 1.4, hits([(90, 0, "thread"), (160, 0, "thread"), (230, 0, "thread"), (300, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=3.0, line="Desconexão da Consciência", finisher=True),
    "fin_p2": ult("p5_correntes", 340, 1.2, hits([(100, 0, "chains"), (150, 0, "chains"), (200, 0, "chains"), (290, 0, "final")]), {"knock": 0.1, "stun": 40}, rng=3.0, line="Esmagamento por Correntes da Resistência", finisher=True),
}
penelope = {"id": "penelope", "name": "Penélope",
    "origin": "Nome, golpes, ultimates e falas do briefing [C]. Projeção astral com fio de prata (corpo vulnerável) PENDENTE na simulação. Números = CRIAÇÃO ORIGINAL.",
    "archetype": "Médio alcance e controle de multidão: correntes, névoa e mix-up espectral",
    "max_hp": 940, "walk_speed": 0.046, "jump_vy": 0.2, "jump_vx": 0.046, "moves": pen_moves, "style": "mage_blade",
    "specials": {"neutral": "sp_corrente", "fwd": "sp_nevoa", "back": "sp_barreira", "down": "sp_toque", "air": "sp_corrente_air"},
    "ults": {"neutral": "ult_p1", "fwd": "ult_p2", "down": "ult_p3"},
    "resources": {"fio": {"max": 100, "start": 50, "regen": 0.05}},
    "finishers": {"neutral": "fin_p1", "down": "fin_p2"}, "finisher_kind": "FATALITY",
    "win_line": "Nós sobrevivemos... Por Darius, por meu pai e pelo futuro de Nagdaar."}

# ------------------------------------------------------------------------------------------------ Cinematics5 (tabelas)
# (id, n, dark, tint(r,g,b,a), padrão de câmera, clipes do atacante por golpe)
ULTS = {
    "c1_voo":        ("caesar", 380, 0.30, (1.0, 0.85, 0.35, 0.16), "dive",   ["air", "air", "air", "air", "air", "heavy"]),
    "c2_furia":      ("caesar", 400, 0.62, (0.55, 0.05, 0.10, 0.22), "xray",  ["heavy", "light", "medium", "heavy", "light", "heavy"]),
    "c3_perola":     ("caesar", 380, 0.50, (1.0, 0.80, 0.9, 0.16),  "wide",   ["sp_aura_read", "sp_aura_read", "heavy"]),
    "r1_muralha":    ("razor", 400, 0.55, (0.5, 0.45, 0.75, 0.20),  "orbit",  ["sp_aura_read", "sp_aura_read", "sp_aura_read", "sp_aura_read", "sp_aura_read", "sp_aura_read", "heavy"]),
    "r2_cataclismo": ("razor", 400, 0.60, (0.15, 0.10, 0.25, 0.26), "wide",  ["sp_aura_read", "sp_aura_read", "sp_aura_read", "heavy"]),
    "r3_ascensao":   ("razor", 380, 0.65, (0.35, 0.80, 1.0, 0.18),  "xray",  ["sp_aura_read", "medium", "sp_aura_read", "heavy"]),
    "p1_fio":        ("penelope", 380, 0.45, (0.75, 0.82, 1.0, 0.18), "orbit", ["sp_aura_read", "medium", "sp_aura_read", "medium", "heavy"]),
    "p2_portao":     ("penelope", 400, 0.50, (0.55, 0.45, 0.4, 0.18), "dive", ["heavy", "medium", "heavy", "heavy"]),
    "p3_manto":      ("penelope", 400, 0.60, (1.0, 0.45, 0.75, 0.20), "xray", ["sp_aura_read", "sp_aura_read", "medium", "sp_aura_read", "medium", "heavy"]),
    # finalizações
    "c4_penas":      ("caesar", 330, 0.55, (1.0, 0.85, 0.4, 0.18), "dive", ["air", "heavy", "air", "heavy"]),
    "c5_presa":      ("caesar", 330, 0.65, (0.6, 0.1, 0.1, 0.24), "wide", ["heavy", "heavy", "heavy"]),
    "r4_nada":       ("razor", 340, 0.70, (0.2, 0.1, 0.3, 0.28), "orbit", ["sp_aura_read", "sp_aura_read", "sp_aura_read", "heavy"]),
    "r5_carnificina": ("razor", 340, 0.60, (0.5, 0.8, 1.0, 0.2), "xray", ["medium", "heavy", "medium", "heavy", "heavy"]),
    "p4_desconexao": ("penelope", 340, 0.55, (0.75, 0.82, 1.0, 0.2), "orbit", ["sp_aura_read", "medium", "sp_aura_read", "heavy"]),
    "p5_correntes":  ("penelope", 340, 0.65, (0.45, 0.4, 0.4, 0.22), "wide", ["medium", "heavy", "medium", "heavy"]),
}

def gd_table(ULTS=None, chars=None):
    ULTS = ULTS or globals()["ULTS"]
    chars = chars or {"caesar": caesar_moves, "razor": razor_moves, "penelope": pen_moves}
    out = []
    for uid, (cid, n, dark, tint, cam, clips) in ULTS.items():
        mvk = [k for k, v in chars[cid].items() if (k.startswith("ult") or k.startswith("fin")) and (v.get("cinematic") or v.get("cinematic_counter"))["id"] == uid][0]
        hs = [h["f"] for h in chars[cid][mvk]["cinematic"]["hits"]]
        att = [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, hs[0] - 20, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0]]
        vic = [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], ]
        for i, h in enumerate(hs):
            f0 = hs[0] - 20 if i == 0 else hs[i - 1] + 8
            f1 = h + 24 if i == len(hs) - 1 else hs[i] + 8
            if i == len(hs) - 1: f1 = n
            up = 0.0
            if cam == "dive" and i < len(hs) - 1: up = 0.4 + 0.2 * i
            att.append([f0, f1, clips[min(i, len(clips) - 1)], 0.4, 1.0, 0.5 + 0.1 * i, 0.6 + 0.1 * i, up, up, 0])
            v0 = hs[0] - 20 if i == 0 else hs[i - 1] + 4
            vic.append([v0, (n if i == len(hs) - 1 else h + 8), "hit_heavy" if i == len(hs) - 1 else "hit_light", 0.45, 0.6 if i < len(hs) - 1 else 1.0, 0.0, 0.2 if i < len(hs) - 1 else 3.0, up, up])
        # câmera por padrão
        c = [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0]]
        for i, h in enumerate(hs[:-1]):
            if cam == "dive": c.append([h - 6, [(-1) ** i * 1.6, 0.6 + 0.9 * (i % 3), 3.2], [0.9, 1.3 + 0.2 * i, 0], 28, 3 * (-1) ** i, 1])
            elif cam == "xray": c.append([h - 6, [0.3 * (-1) ** i, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1])   # close apertado: cena de raio-X
            elif cam == "orbit": c.append([h - 6, [2.2 * (-1) ** i, 1.5 + 0.2 * (i % 2), 3.6], [0.9, 1.4, 0], 28, 2 * (-1) ** i, 1])
            else: c.append([h - 6, [(-1) ** i * 0.8, 1.6, 5.6 + 0.3 * i], [0.9, 1.4, 0], 32, 0, 1])
        c.append([hs[-1] - 8, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1])
        c.append([hs[-1] + 18, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0])
        out.append((uid, hs, n, att, vic, c, tint, dark))
    def lit(x):
        if isinstance(x, str): return '"%s"' % x
        if isinstance(x, list): return "[" + ", ".join(lit(i) for i in x) + "]"
        if isinstance(x, float): return ("%g" % x) if "." in ("%g" % x) else ("%g" % x) + ".0"
        return str(x)
    s = ["const T := {"]
    for uid, hs, n, att, vic, c, tint, dark in out:
        s.append('\t"%s": {' % uid)
        s.append('\t\t"hits": %s, "n": %d,' % (lit(hs), n))
        s.append('\t\t"att": %s,' % lit(att))
        s.append('\t\t"vic": %s,' % lit(vic))
        s.append('\t\t"cam": %s,' % lit(c))
        s.append('\t\t"tint": Color(%g, %g, %g, %g), "dark": %g,' % (*tint, dark))
        s.append("\t},")
    s.append("}")
    return "\n".join(s)

if __name__ == "__main__":
    for c in (caesar, razor, penelope):
        with open(os.path.join(ROOT, "Game/Data/Characters", c["id"] + ".json"), "w") as f:
            json.dump(c, f, ensure_ascii=False, indent=1)
        print(c["id"], "HP", c["max_hp"], {k: sum(h["dmg"] for h in v["cinematic"]["hits"]) for k, v in c["moves"].items() if k.startswith("ult")})
    tpl = open(os.path.join(ROOT, "Tools/Roster/cinematics5_template.gd.tpl")).read()
    open(os.path.join(ROOT, "Game/Combat/Cinematics5.gd"), "w").write(tpl.replace("##TABLE##", gd_table()))
    print("Cinematics5.gd gerado")
