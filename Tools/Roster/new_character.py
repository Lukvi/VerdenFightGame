#!/usr/bin/env python3
"""Cria o ESQUELETO de um lutador novo (dados). Uso:
  python3 Tools/Roster/new_character.py <id> "<Nome>" [--template lena] [--tag "TAG"] [--style "texto"]
Faz: entrada em Roster.json; Characters/<id>.json copiado do template (golpes e ultimates PROVISÓRIOS — reescreva);
entradas de apresentação em IntroSeq/Personality/RoundReset/Tower/IntroLines/Identity marcadas como [P] (pendente) em '_pending'.
Depois: coloque o modelo em Assets/Characters/<id>/ (Documentation/Adicionar-Personagem.md) e rode check_character.py <id>."""
import json, os, sys, copy, argparse
R = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
P = lambda *a: os.path.join(R, "Game", "Data", *a)
def load(p): return json.load(open(p, encoding="utf-8"))
def save(p, d): json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); open(p, "a").write("\n")

ap = argparse.ArgumentParser(); ap.add_argument("id"); ap.add_argument("name")
ap.add_argument("--template", default="lena"); ap.add_argument("--tag", default="NOVO LUTADOR [P]"); ap.add_argument("--style", default="[P] descrição curta do estilo")
a = ap.parse_args(); cid = a.id
ro = load(P("Roster.json"))
if any(f["id"] == cid for f in ro["fighters"]): sys.exit(f"'{cid}' já existe no Roster")
t = next(f for f in ro["fighters"] if f["id"] == a.template)
ro["fighters"].append({"id": cid, "name": a.name, "tag": a.tag, "style": a.style, "difficulty": 3, "stats": dict(t["stats"]),
                       "intro": "[P] fala de entrada", "win": "[P] fala de vitória", "lose": "[P] fala de derrota"})
save(P("Roster.json"), ro)
c = load(P("Characters", f"{a.template}.json")); c["id"] = cid; c["name"] = a.name
c["origin"] = "[P] origem (marque [C]=livro, [A]=adaptação, [O]=a aprovar)"
save(P("Characters", f"{cid}.json"), c)
def add(fn, key, val):
    d = load(P(fn + ".json")); d[key][cid] = copy.deepcopy(val) if not callable(val) else val(d)
    d.setdefault("_pending", []); d["_pending"].append(cid) if cid not in d["_pending"] else None; save(P(fn + ".json"), d)
add("IntroSeq", "chars", load(P("IntroSeq.json"))["chars"][a.template])
add("RoundReset", "chars", load(P("RoundReset.json"))["chars"][a.template])
add("Personality", "lines", {k: ["[P]"] for k in load(P("Personality.json"))["lines"][a.template]})
add("Tower", "fighters", lambda d: {"ladder": [i for i in d["fighters"][a.template]["ladder"] if i != cid], "ending": {"title": "[P]", "text": "[P] final da Torre"}})
iv = load(P("IntroLines.json")); others = [f["id"] for f in ro["fighters"] if f["id"] != cid]
iv["vs"].setdefault(cid, {})
for o in others:
    iv["vs"][cid][o] = "…"; iv["vs"].setdefault(o, {})[cid] = "…"
iv.setdefault("_pending", []); iv["_pending"].append(cid); save(P("IntroLines.json"), iv)
idn = load(P("Identity.json")); idn["fighters"][cid] = {"accent": [0.8, 0.8, 0.8], "_pending": True}; save(P("Identity.json"), idn)
print(f"Esqueleto de '{cid}' criado. Pendente: golpes/ultimates (copiados de {a.template}), textos [P], Identity, modelo/rosto/retrato.")
