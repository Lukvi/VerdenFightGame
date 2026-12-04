"""Finalizações (Brutality/Fatality) dos 5 personagens originais: Trinity, Dan, Marie, Lena, Hethephéres.
Escreve os golpes fin_* nos JSONs (idempotente) e gera Game/Combat/Cinematics6.gd (mesmo motor de tabelas de Cinematics5).
Nomes, encenação e números = CRIAÇÃO ORIGINAL [O] (o briefing não define finalizações para estes cinco). Rode DEPOIS de gen_trio/apply_routes."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from gen_new_chars import ult, hits
import gen_trio as G
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
E = {"knock": 0.1, "stun": 40}
FIN = {
 "trinity": {"kind": "FATALITY", "neutral": ("fin_t1", "t4_mare_silente", 340, "Maré Silente", [(90, "water"), (160, "water"), (230, "water"), (300, "final")], 0.60, (0.25, 0.55, 0.9, 0.20), "orbit", ["sp_aura_read", "medium", "sp_aura_read", "heavy"]),
             "down": ("fin_t2", "t5_aurora", 340, "Aurora Final", [(90, "dawn"), (150, "dawn"), (210, "dawn"), (290, "final")], 0.50, (1.0, 0.85, 0.4, 0.20), "dive", ["heavy", "air", "heavy", "heavy"])},
 "dan": {"kind": "BRUTALITY", "neutral": ("fin_d1", "d4_pressao", 330, "Pressão Total", [(80, "steam"), (130, "steam"), (180, "steam"), (240, "steam"), (290, "final")], 0.35, (0.8, 0.85, 1.0, 0.05), "xray", ["light", "medium", "light", "heavy", "heavy"]),
         "down": ("fin_d2", "d5_chuva", 330, "Chuva de Dardos", [(90, "dart"), (130, "dart"), (170, "dart"), (210, "dart"), (290, "final")], 0.55, (1.0, 0.7, 0.35, 0.18), "wide", ["air", "air", "air", "air", "heavy"])},
 "marie": {"kind": "FATALITY", "neutral": ("fin_m1", "m4_esquecimento", 340, "Véu do Esquecimento", [(90, "mist"), (160, "mist"), (230, "mist"), (300, "final")], 0.65, (0.7, 0.55, 0.95, 0.22), "orbit", ["sp_aura_read", "sp_aura_read", "medium", "heavy"]),
           "down": ("fin_m2", "m5_cortes", 340, "Mil Cortes", [(80, "blade"), (115, "blade"), (150, "blade"), (185, "blade"), (220, "blade"), (295, "final")], 0.55, (0.8, 0.85, 1.0, 0.18), "xray", ["light", "medium", "light", "medium", "light", "heavy"])},
 "lena": {"kind": "BRUTALITY", "neutral": ("fin_l1", "l4_colapso", 340, "Colapso de Chi", [(100, "chi"), (170, "chi"), (300, "final")], 0.55, (0.4, 1.0, 0.8, 0.20), "wide", ["sp_aura_read", "sp_aura_read", "heavy"]),
          "down": ("fin_l2", "l5_sentenca", 340, "Sentença Arcana", [(90, "arcane"), (140, "arcane"), (190, "arcane"), (290, "final")], 0.60, (0.85, 0.5, 1.0, 0.20), "orbit", ["sp_aura_read", "medium", "sp_aura_read", "heavy"])},
 "hethepheres": {"kind": "BRUTALITY", "neutral": ("fin_h1", "h4_esmagadora", 340, "Virtude Esmagadora", [(110, "crush"), (190, "crush"), (300, "final")], 0.55, (0.95, 0.85, 0.55, 0.20), "wide", ["heavy", "heavy", "heavy"]),
                 "down": ("fin_h2", "h5_dever", 340, "Dever Cumprido", [(100, "rune"), (160, "rune"), (220, "rune"), (295, "final")], 0.60, (0.95, 0.75, 0.35, 0.20), "dive", ["sp_aura_read", "heavy", "medium", "heavy"])},
}
ULTS6 = {}
chars = {}
for cid, d in FIN.items():
    f = os.path.join(ROOT, "Game/Data/Characters", cid + ".json")
    j = json.load(open(f))
    for slot in ("neutral", "down"):
        key, uid, n, line, hs, dark, tint, cam, clips = d[slot]
        j["moves"][key] = ult(uid, n, 1.3, hits([(fr, 0, fx) for fr, fx in hs]), E, rng=3.0, line=line, finisher=True)
        ULTS6[uid] = (cid, n, dark, tint, cam, clips)
    j["finishers"] = {"neutral": d["neutral"][0], "down": d["down"][0]}
    j["finisher_kind"] = d["kind"]
    json.dump(j, open(f, "w"), ensure_ascii=False, indent=1)
    chars[cid] = j["moves"]
FX = open(os.path.join(os.path.dirname(__file__), "cinematics6_fx.gd.tpl")).read()
tpl = open(os.path.join(ROOT, "Tools/Roster/cinematics5_template.gd.tpl")).read()
head = tpl.split("# ------------------------------------------------------------------ efeitos contínuos")[0]
head = head.replace("## Ultimates de Caesar (c1_voo, c2_furia, c3_perola), Razor (r1_muralha, r2_cataclismo, r3_ascensao) e Penélope (p1_fio, p2_portao, p3_manto).",
                    "## Finalizações (Brutality/Fatality) de Trinity, Dan, Marie, Lena e Hethephéres. GERADO por Tools/Roster/gen_fin_old.py.")
import re
head = re.sub(r"const IDS := \[.*?\]\n", "const IDS := [" + ", ".join('"%s"' % k for k in ULTS6) + "]\n", head, count=1)
open(os.path.join(ROOT, "Game/Combat/Cinematics6.gd"), "w").write(head.replace("##TABLE##", G.gd_table(ULTS6, chars)) + FX)
print("ok", list(ULTS6))
