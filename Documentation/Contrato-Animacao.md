# Contrato de animação
Fluxo: `FighterLogic` (estado) → `PresentationMap.clip_for` (nome do clipe + progresso) → `AnimLibrary.sample` (pose) → `PoseUtil.apply` (ossos). O combate nunca depende da animação.

- **Clipes canônicos:** idle, walk_fwd, walk_back, crouch, jump_rise, jump_fall, dash_fwd, dash_back, light, heavy, low, air, grab, block_stand, block_crouch, hit_light, hit_heavy, grabbed, ko, win, intro. `run` está reservado (não usado).
- **Ataques** são amostrados pelo progresso do golpe, com as fases do JSON (startup → pose de golpe nos quadros ativos → recuperação). O "impacto" visual coincide com os quadros que causam dano.
- **Estilos:** `"style"` no JSON do personagem (`sword` = Trinity, `fists` = Dan). Dan usa punhos/chutes (criação original provisória; poderes dele não são canônicos).
- **Pose:** ângulos de Euler globais por osso (`_off` = deslocamento do quadril, `_root` = rotação do corpo todo, usada em KO/projeção). Capa, cabelo, trança e asa recebem movimento secundário por tempo/velocidade.
- **Transições:** mistura de 4 quadros ao trocar de clipe. Hitstop congela a pose (o tempo da view para).
- **Troca por animação de artista:** um modelo externo pode trazer um `AnimationPlayer` com os mesmos nomes de clipe; basta amostrar por `progress` no lugar de `AnimLibrary`.
