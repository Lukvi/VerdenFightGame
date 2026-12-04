# Contrato de modelo 3D (personagem jogável)

Objetivo: qualquer GLB que siga este contrato substitui o modelo procedural v1 sem mexer em código de combate.

- **Formato:** `Assets/Characters/<id>/Model/<id>.glb`, com esqueleto (Skin) e malhas. Altura: Trinity 1,70 m, Dan 1,80 m (provisório).
- **Orientação:** modelo olha para +Z (padrão glTF), pose de descanso em A. `CharacterModel` gira 90° para o plano lateral.
- **Esqueleto obrigatório (21 ossos, nomes do perfil humanoide do Godot):** Hips, Spine, Chest, Neck, Head, Left/Right Shoulder, UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot, Toes. Ossos extras (cabelo, capa, asa, arma) são opcionais e usam prefixos `Hair_`, `Braid_`, `Cape_`, `Wing_`, `Weapon_`.
- **Materiais (por nome):** prefixo `nooutline_` = sem contorno (olhos, boca); `metal_` = brilho metálico; `lens_`/`gem_` = emissivo. Todos recebem o shader toon + contorno por casco invertido (`ToonMaterialFactory`).
- **Poses:** `PoseUtil.apply` gira ossos em espaço global; funciona com qualquer orientação local de ossos.
- **Importação:** `CharacterModel.load_model` lê o .glb direto do disco (evita cache de importação velho); em build exportado usa o recurso importado.
- **Geração dos v1:** `Tools/Blender/build_trinity.py` e `build_dan.py` (Blender via `bpy`).

## Classificação do conteúdo
- Trinity: espada Lumina (nome CANÔNICO; aparência ADAPTAÇÃO do conceito enviado), capa vermelha e trança (conceito do usuário), calça/botas ADAPTAÇÃO.
- Dan: cabelo branco, uniforme preto/dourado, corrente com pingente, lente no ombro e asa de pena (conceito do usuário, não confirmados no livro [?]). Sem arma.
- Rostos, proporções finas e texturas: CRIAÇÃO ORIGINAL provisória (v1 procedural, abaixo da qualidade das artes de referência).
