# Game Design (resumo) — VERDEN: THE LAST VESTIGE

## Decisões fundamentais
| # | Decisão | Origem |
|---|---|---|
| D1 | Engine: Godot 4.3 + GDScript | documento mestre |
| D2 | **Direção final: jogo 2.5D com personagens e arenas em 3D** (inalterada). A apresentação 2D HD (sprites) é uma camada **provisória/alternativa** sobre a mesma simulação, usada para validar sensação de combate e HUD no estilo das referências. Não substitui a decisão 3D. | documento mestre; esclarecido em 02/11/2026 |
| D3 | Simulação determinística a 60 ticks/s, separada da apresentação (`FightSim`/`FighterLogic` x `FightScene`/`FighterView2D`) | arquitetura |
| D4 | Dados de personagem em JSON (`Game/Data/Characters`) | arquitetura |
| D5 | Rounds melhor de 3, timer de 99 s, vitória por vida ou tempo | protótipo |
| D6 | Recurso compartilhado: **Vestígio** (0-100, 4 barras de 25) — usos a implementar (especiais, ultimate) | adaptação [O] |

## Referência visual (imagens do usuário)
HUD: retratos nos cantos, barras de vida ancoradas ao centro com dano em vermelho, timer em losango, pips de rounds, medidor azul segmentado embaixo, contador de combo lateral ("3 HITS / COUNTER"). Arena: cemitério gótico com catedral, estátua de anjo, lua/pôr do sol, partículas. Golpes com rastros luminosos coloridos por personagem (Marie: vermelho-sangue; Razor: dourado com cartas; Trinity: dourado/aço).
Obs.: Razor com chapéu e cartas e Marie com capa vermelha vêm das imagens do projeto, **não** foram confirmados como canônicos [?].

## Sistema de combate atual (implementado e testado)
Andar, recuar, pular, agachar; leve / pesado / baixo / aéreo / agarrão; bloqueio em pé e agachado (baixo e overhead), agarrão ignora bloqueio; cancels data-driven (leve→pesado etc.); escalonamento de dano nos combos (-10% por golpe, mínimo 40%); buffer de 5 frames; knockback; trocas simultâneas; KO e vitória por tempo; distância máxima entre lutadores. Hitstop e screen shake na apresentação.

## Próximos sistemas
Especiais (4 por personagem) e ultimate, esquiva/dash, quebra de agarrão, knockdown/levantar, combos aéreos (juggle), IA, menu e seleção de personagens, áudio.
