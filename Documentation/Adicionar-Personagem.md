# Como adicionar um personagem

Resumo: **dados** (JSON) + **assets** (modelo/rosto/retrato) + **verificação**. Nenhum código precisa mudar.

1. **Esqueleto de dados**
   `python3 Tools/Roster/new_character.py <id> "<Nome>" --template lena`
   Cria a entrada no Roster, `Characters/<id>.json` (cópia provisória do template), e stubs `[P]` em IntroSeq, Personality,
   RoundReset, Tower, IntroLines (confronto com todos, nos dois sentidos) e Identity. Tudo que é `[P]` aparece como WARN no checador.
2. **Modelo**: raw `.glb` estático → `Tools/Blender/rig_external.py` (entrada nova em `LANDMARKS`, medida pelas silhuetas;
   `Tools/Audit/glb_preview.py` gera vistas e métricas) → `Assets/Characters/<id>/Model/<id>.glb`. Contrato: `Documentation/Contrato-Modelo.md`.
3. **Rosto e retrato**: `Tools/Audit/face_*.py` / `face_install.sh` → `Face/chart.json`, `Face/rig.json`, `Portrait/portrait.png`.
4. **Golpes e ultimates**: reescreva `Characters/<id>.json` (padrões em `Tools/Roster/gen_new_chars.py`). Ultimates novas com `cinematic.id` sem
   coreografia própria usam o fallback genérico (derivado dos `hits` e da cor de destaque).
5. **Identidade** (`Game/Data/Identity.json`): cor de destaque, paleta das ultimates, estilo/cores do golpe, FX de introdução. Formato em `Game/Core/CharIdentity.gd`.
6. **Verificar**: `python3 Tools/Roster/check_character.py <id>` (BLOCKER = quebra; WARN = falta acabamento), depois `run_tests`, `menu_test`, e uma luta.

Procedência: marque textos e mecânicas como `[C]` (livro), `[A]` (adaptação) ou `[O]` (proposta aguardando aprovação do autor).
