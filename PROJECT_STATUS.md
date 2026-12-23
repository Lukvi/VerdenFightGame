# PROJECT_STATUS

**Etapa atual:** Fase 2 (protótipo funcional) → início da Fase 3 (vertical slice, Trinity vs Dan, arena cemitério/catedral).
Última atualização: 03/11/2026.

**Checkpoint:** Etapas 3 (animações v1) e 4 (integração) concluídas a pedido do usuário: a cena padrão (`Main.tscn`) agora é a luta 3D com os modelos animados. **Falta o teste de jogo real com teclado feito por uma pessoa** (só simulação roteirizada e capturas foram feitas).

## Estado por funcionalidade
| Funcionalidade | Estado |
|---|---|
| Estrutura do projeto, GDD, References | Implementada (referências ainda parciais) |
| Simulação de combate (movimento, 5 golpes, bloqueio, cancels, combo scaling, agarrão, KO, tempo) | **Testada** (22 testes automáticos, `Tests/run_tests.gd`) |
| Cena 2D, câmera com zoom, parallax, HUD, rounds, hitstop, faíscas | **Implementada**, verificada por captura de tela (`Tests/screenshot.gd`) |
| Arena cemitério/catedral | Em desenvolvimento — versão provisória por código; falta arte final em camadas |
| Sprites de Trinity e Dan | **NÃO produzidos.** Sem gerador de imagens no ambiente. Carregador de sprites implementado mas **ainda não testado com arte real**; jogo usa silhuetas DEV RIG. Guia em `Documentation/Sprite-Generation-Guide.md` |
| Apresentação 2.5D 3D (direção final) | Restaurada como `Main3D.tscn` (cápsulas placeholder), verificada por captura |
| Dash frente/trás (simulação) | **Testado** (5 testes). Corrida reservada, não implementada |
| Toon + contorno, esqueleto padrão, `CharacterModel`/`PoseUtil` | **Implementado e testado** (testes de integração 3D) |
| Modelos 3D v1 Trinity e Dan (GLB procedural, Blender) | **Gerados**, capturas em `Documentation/Etapa2-Capturas/`. Qualidade provisória, abaixo das artes de referência; rosto simplificado; espada fica na pose de descanso horizontal até a Etapa 3 |
| Animações 3D v1 (21 clipes por código, ataques sincronizados ao frame data) | **Implementadas**, capturas em `Documentation/Etapa3-Animacoes/`. Qualidade de animação por código: legível, sem o peso de animação feita à mão |
| Integração `FightScene3D` (modelos, câmera dinâmica, rounds, hitstop, faíscas 3D, HUD) | **Implementada**, 56 testes + partida roteirizada |
| Arena 3D | Provisória por primitivas (céu, catedral em camadas, cerca, lápides, anjo); arte final na Etapa 5 |
| VFX avançados (rastro de arma, poeira) | Não iniciados |
| Especiais, ultimates, transformações | Planejada |
| IA, menus, seleção, áudio, modo história | Planejada |

## Limitações reais
- Não consigo pintar sprites finais de qualidade comercial só com código. Preciso das folhas de sprite (geradas por artista/IA de imagem a partir dos conceitos enviados) seguindo a especificação; o código as carrega sem alterações.
- Dan: poderes não confirmados no livro; golpes atuais são criação original provisória.
- Teste de jogo com teclado/controle em tempo real ainda não foi feito por uma pessoa; apenas simulação automatizada e captura de tela.

## Decisões técnicas
D1–D6 em `GDD/Game-Design.md`. D2 corrigida: direção final continua 2.5D 3D; o 2D é camada provisória (`Documentation/Presentation-Layers.md`).

## Entregue nesta etapa (modelos reais, fluxo, áudio, 6 ultimates)
- Modelos 3D reais do repositório Lukvi/Verden3D (trinity.glb, dan.glb) rigados por script (Tools/Blender/rig_external.py): esqueleto padrão de 21 ossos, capa (Trinity), asas (Dan), espada Lumina procedural, shader texturizado. Os modelos procedurais antigos ficam como <id>_proc.glb.
- Fluxo completo (Game/Core/App.gd é a cena principal): menu principal 3D (Jogar, Versus, Treinamento, CPU x CPU, Galeria, Opções), seleção de personagem, seleção de arena, introdução com cartões e falas, pausa (Esc), resultado com revanche / selecionar / menu. Mouse e teclado.
- Modos: contra CPU (3 níveis), versus local, treinamento (vida e medidor se recuperam), CPU x CPU.
- Áudio: 20 efeitos + 2 músicas SINTETIZADOS por Tools/Audio/synth.py (originais, sem licença de terceiros). Qualidade é de protótipo: serve de base até haver trilha/SFX profissional.
- Ultimates: T3 Luz que Rompe a Escuridão , T2 Maré de Lumina , T1 Veredito da Clarividência ; D1 Asas de Mubarak , D2 Arsenal do Príncipe , D3 Inabalável (contra-ataque: só dispara se o oponente atacar durante a postura; senão devolve 60% do medidor).
- Balanceamento: simulação CPU x CPU nível 1 ficou 15 x 15 em 30 lutas (nível 2: 14 x 16).
- 95 testes automatizados.
- NÃO feito / limitações honestas: só 1 arena e 2 lutadores (slots "em breve" bloqueados), sem remapeamento de teclas, sem distorção de calor real (D3 usa tinta/brasas), D2 não escala dano por cargas, T1 sem dessaturação real (usa tinta violeta), arenas ainda sem animação/reação além do escurecimento, danos progressivos nas roupas não implementados, sem teste jogado por humano ainda.

## Próximas tarefas
1. Especiais e ultimate de Trinity e Dan (consultar o livro só para poderes de Dan).
2. Esquiva/dash, quebra de agarrão, knockdown.
3. Receber sprites e integrar.
4. Menu e seleção de personagem; IA básica.

## Arquivos principais
`Game/Combat/{FighterLogic,FightSim,FightScene,FighterView2D}.gd`, `Game/UI/HudDraw.gd`, `Game/Arenas/CemeteryDev.gd`, `Game/Data/Characters/*.json`, `Tests/`.

## Testes realizados
77/77 passando (inclui kits, ultimates, IA e cena 3D) (22 originais + dash, mapa de apresentação e modelos 3D; dados, movimento, golpes, alcance, bloqueio, baixo, overhead, combo, agarrão, pulo/aéreo, KO, tempo, frame data, distância).


## Atualização (comando único, Lumina real)
- Ultimate com comando único e sorteio entre as 3 do personagem (sem repetição consecutiva; CPU igual). Treino: painel F9. Revanche preserva modo/CPU. Ultimates ≈28–31% da vida. 116 testes.
- Lumina: modelo real do Verden3D (Assets/Weapons/Lumina, hold.json/frame.json, Game/Characters/Lumina.gd) preso ao osso RightHand; espada procedural removida do rig.
- Bloqueado no ambiente (sem acesso de rede): Mixamo, Freesound/Pixabay/Sonniss, Kenney/OpenGameArt/Polyhaven/ambientCG. Precisamos dos arquivos enviados manualmente (áudio/VFX).

## KinemIQ (animações externas)
- Retargeting offline para os rigs originais; ver Documentation/KinemIQ-Registro.md. 147 testes. Fallback procedural mantido.

- Lumina otimizada (Lumina_game.glb, ~121 mil triângulos, 2048 px, 6 MB) escala 0,75; aterrissagem/recuo/recuperação ligados; pés plantados e passo casado à velocidade; ultimates com suavização + golpes mocap. Ver Documentation/KinemIQ-Registro.md.


## Etapa VFX + queda (2026-11-07)
- VFX externos integrados (Assets/VFX, CREDITS.md): cortes dourados (Trinity) / laranja (Dan) na janela ativa na posição real da lâmina/punho, impactos por personagem e intensidade, água, poeira de aterrissagem/dash, propulsão das asas, explosão do dardo, carga de ultimate, KO, bloqueio, parry.
- NOVO estado real de queda: S.DOWN (14 quadros) e S.GETUP (24 quadros), invulneráveis e sem ações. Derrubam: golpe "heavy", "grab" e fim de ultimate. O hitstun é encurtado (4 quadros + restante/2) para o tempo total mudar pouco. Duração fixa: nunca prende o jogador. Teste: test_knockdown. Balanceamento (N=30, nível 1): T12 x D18 (antes T14 x D16) — dentro do ruído, mas a verificar.
- Ajuste de tamanho dos efeitos após captura (clarão do golpe pesado cobria o adversário).
- PENDENTE/limitações: foot sliding ~25% na caminhada de Trinity (velocidade de jogo 2,52 u/s vs clipe 0,85 u/s; solução real = Foot IK ou reduzir velocidade de caminhada); esquiva ainda é rolamento invertido; vapor do especial do Dan grande/opaco; queda/levantamento sem captura visual dedicada; ultimates T1,T2,D1 sem captura nova com VFX; teste de desempenho com muitos efeitos não feito; licença do pacote "Everything" desconhecida.


## Etapa consolidação (2026-11-07)
- Rig: pesos de skinning da Trinity corrigidos (vazamento entre pernas, barra da capa presa às coxas; ferramentas em Tools/Rig) e retarget do tronco agora transfere a torção (Spine/Chest/Neck). Medidor de esticamento: Tools/Rig/stretch_report.py.
- Novos pacotes de animação retargetados (Tools/Retarget/bake_external.py): ~95 clipes por personagem em Assets/Animations/Ext; mapeamento seletivo em KinemIQ.MAP (ver Assets/Animations/CREDITS.md).
- Foot sliding: gs (velocidade de solo) agora MEDIDO no esqueleto de destino (Tools/Rig/foot_slip.py). Achado: os valores antigos estavam inflados; a 2,52 u/s o jogo exige um ciclo de corrida, não de caminhada. Caminhada = pernas de K_run_a (taxa 1,08x Trinity) + guarda de luta nos braços. Dash/esquiva = K_dodge_f/b (clipes curtos de luta), sem rolamento invertido.
- VFX: vapor do Dan translúcido e contido; explosão do golpe pesado do Dan reduzida; créditos atualizados (corte "Everything" confirmado pelo usuário).
- PENDENTE: Foot IK real; capturas dedicadas das 6 ultimates com VFX; teste de desempenho com efeitos simultâneos; investigação do 12x18 (30 partidas); vídeos.
- Personagens novos (Marie, Lena, Hethephéres): auditoria em Documentation/Auditoria-Novos-Personagens.md.


## Novos personagens — Marie (2026-11-08)
- Marie jogável (roster, retrato, rig externo + 95 clipes retargetados, Dagnus como arma na mão direita, VFX de névoa carmesim em Game/VFX/NewCharFx.gd). Moveset completo em Documentation/Novos-Personagens/Movesets.md (gerado por Tools/Roster/gen_new_chars.py).
- 3 ultimates próprias com cinemática em Game/Combat/Cinematics3.gd: m1_veu (Véu Escarlate), m2_ruptura (Dagnus: Ruptura), m3_diluvio (Dilúvio Carmesim). Sorteio aleatório sem repetição imediata; treino escolhe a específica. Capturas reais (960x540): ver entregas.
- Testes: 247 (principal) + 298 (novos personagens). Teste do menu atualizado para roster dinâmico.
- PENDENTE Marie: validação visual de bloqueio/KO/levantar/vitória; áudio próprio; CPU/treino com ela testados só na simulação.
- PENDENTE Lena (varinha + chi) e Hethephéres (A Virtuosa): modelo/arma/rig/animações/VFX/ultimates e integração. Dados e simulação já existem e passam nos testes.
- PENDENTE diretiva de expansão (catálogo de pacotes externos, game feel, HUD): não iniciada; "3D Fighter" não recebido.

## Atualização 2026-11-09 — elenco de 5 jogáveis
- Marie, Lena e Hethephéres integrados (roster dinâmico, retratos, rig externo, animações retargetadas, armas: Dagnus / Varinha / A Virtuosa, VFX e paleta de SFX próprios, 3 ultimates cada em Cinematics3/4).
- Correções pedidas pelo responsável: (1) galeria da Marie mostrava T-pose em clipes sem mapeamento — ShowFighter agora usa KinemIQ/cinemática como na luta (verificado nos 51 clipes); (2) janela minimizava ao voltar ao menu — modo de janela só é alterado se diferir do atual (corrigido por análise de código; NÃO verificável em ambiente sem janela real); (3) tecidos estáticos — Game/Characters/ClothSim.gd (verlet com gravidade/inércia nas cadeias Cape_/Hair_back_/Braid_); (4) SFX/FX dos novos personagens — Game/Core/CharSfx.gd + Tools/Audio/import_char_sfx.sh; (5) Lena sem adaga (só varinha).
- Testes: 247 + 298 passam; IA contra IA nos 10 confrontos (3600 quadros cada, sem pose de descanso).
- PENDENTE: saias/túnicas sem ossos (Lena e Hethephéres) ainda deformam só pelas pernas; validação visual de bloqueio/KO/vitória/IA/treino de Lena e Hethephéres; vídeos; revalidar Dilúvio Carmesim após novo enquadramento; catálogo EXTERNAL_ASSETS_CATALOG.md; diretiva de expansão (game feel, HUD) não iniciada.

## 2026-11-09 — Pós-processamento (primeira passada)
Classificação: [C] = canônico, [A] = adaptação, [O] = original. Tudo aqui é apresentação [O]; não altera FightSim/FighterLogic nem balanceamento.
- `Game/Rendering/PostFx.gd` (instalado por `Cemetery3D.build`, vale para luta/menu/galeria/capturas): Environment (tonemap Filmic, ajustes, névoa de profundidade), luz principal com sombras, passe de tela abaixo do HUD (`post_screen.gdshader`: grading frio/quente, vignette, aberração cromática, grão, pulso de impacto).
- Pulso de impacto: golpes (leve 0.35 / pesado 0.8) e KO (1.0) via `PostFx.pulse`.
- Contorno adaptativo à distância (`outline.gdshader`, `ref_dist`); partículas `flipbook.gdshader` com `soft` (fade na interseção com geometria) e `hdr` (energia acima do limiar do bloom).
- Opções: "Pós-processamento" DESLIGADO/MÉDIO/ALTO (`user://verden.cfg` opt/post). `VERDEN_POST=0/1/2` força o nível (capturas antes/depois: `Tests/post_capture.gd`).
- Verificado aqui (renderer Compatibility, GL por software): sombras, névoa, tonemap, passe de tela, contorno, testes (247 + 298 passam).
- NÃO verificável aqui (requer Forward+ com Vulkan): glow/bloom, SSAO, partículas soft com profundidade em Forward+ (o mapeamento de profundidade Compatibility está validado; o de Forward+ segue a documentação mas não foi visto). Precisa conferência na máquina do usuário.
- Capturas: Documentation/Captures/post/cmp_*.png (em cada imagem: acima = antes/ALTO, abaixo = depois/MÉDIO conforme o nome; cmp_1..3 = Trinity x Dan antes (cima) e depois (baixo), com a 1ª afinação de exposição/aberração, depois levemente corrigidas; cmp_niveis = Marie x Lena, ALTO (cima) vs MÉDIO (baixo)).

## 2026-11-09 — Correções de bugs reportados + polimento visual
- T-pose: causa = idles `X_fighting_idle` (Marie/Lena) e `X_sword_idle_light` (Heth) são poses rígidas de braços esticados. Trocados: Marie/Lena → `M_muay_guard`, Heth → `Idle_with_a_sword` (KinemIQ.MAP). Detector antigo (desvio do descanso) não pegava; `Tests/tpose_arms.gd` varre todos os clipes da galeria; `Tests/rig_look_capture.gd` gera folha de contato de luta real.
- Tecido: `ClothSim` com mais atrito (drag 0.26–0.30), mola mais fraca, limite de velocidade por passo e suavização quadro a quadro (slerp 0.55).
- Hethephéres: `CharacterModel.HEIGHT_SCALE = {"hethepheres": 1.30}` (cabeça ~1,78 m vs. Dan 1,60 m). Validado em captura de luta.
- HUD de combate refeito (`HudDraw.gd`): barras inclinadas com gradiente, perda recente, marcas, pulsação em vida baixa, retratos com cantoneiras, medidor de Vestígio inclinado com "ULTIMATE PRONTA" + tecla, ícones de recurso, timer ornamentado, fontes Cinzel/Barlow com contorno. Ícones de ajuda discretos (`HelpOverlay.gd`), sem texto de depuração.
- Arena (`CemeteryDetail.gd`): piso de lajes procedural, halo da lua, rosácea/vitrais, bruma, lanternas com luz cintilante, brasas.
- Não verificado: rosácea/vitrais fora do enquadramento padrão da câmera; cloth em máquina do usuário.

## 2026-11-10 — Modelos, intro, carregamento, sombra, menus
- Modelos "distorcidos/sujos": causa = contorno por casco invertido usando as normais originais (cortes duros nas costuras) → casco rasgado em pontos/riscos pretos. Agora `ToonMaterialFactory` cria um casco SEPARADO (mesmo esqueleto) com normais soldadas por posição (`Outline_*`, sem sombra projetada). MSAA 3D (2×/4× conforme nível de pós-processamento). Validado em captura dos 5 personagens.
- Sombra circular antiga removida (`FighterView3D`); a sombra vem da luz principal.
- Intro: ~8,5 s (plano geral 110f + cartão por lutador 170f + guarda/ROUND 70f), Enter pula. Falas por confronto em `Game/Data/IntroLines.json` (20 pares, [A] sem criar canon). Pose de intro: 3 variantes por personagem, sorteadas por confronto + semente da partida (`KinemIQ.MAP intro_0..2`); "win" mapeado para Marie/Lena/Heth. Câmera orbita e respeita `CharacterModel.HEIGHT_SCALE`.
- Tela de carregamento (`LoadingScreen.gd`): retratos, VS, arena, dica, etapas reais (arena → lutadores → pronto); a luta só roda após fechar.
- Menus: Controles com keycaps e painel, painéis de seleção com realce, degradê no menu principal.
- Não verificado: enquadramento do cartão de intro da Hethephéres após o último ajuste (câmera mais alta/afastada); pose de intro/win de Trinity/Dan seguem usando as variantes mapeadas (Trinity/Dan só ganharam intro_N; golpes/ultimates intactos).

## 2026-11-10 (2) — Manchas pretas/“distorção” visual dos modelos
- Diagnóstico por comparação (modelo sem toon × com toon, `NOTOON=1` em `Tests/kin_capture.gd`): as manchas pretas e linhas internas vinham do contorno (casco inflado atravessando dobras de mantos/capas), não da textura nem do rig.
- Correção: largura do contorno pela metade em malhas texturizadas e cor do contorno = textura local escurecida (`outline.gdshader`, `use_tex`/`tex_tint`) → traço colorido, sem manchas; `toon.gdshader` agora `cull_disabled` (tecidos de uma face só).
- Limites conhecidos: as malhas-fonte têm geometria irregular (barras de manto rasgadas, braços finos esticados em algumas poses); isso é da malha original, só melhora com remodelagem/limpeza no Blender. Não foi medido esticamento de skinning por pose em todas as animações.

## 2026-11-10 (3) — Rig: idle da Marie e torção
- Bug real: o idle/walk-upper da Marie apontava para `M_muay_guard`, que não existe nos dados dela → pose de fallback (braços de zumbi). Agora `Idle_with_a_sword`; intro_2 → `M_sword_parry_and_riposte`.
- `Tests/map_check.gd`: verifica que todo clipe citado em `KinemIQ.MAP` existe (0 ruins).
- `Tests/rig_stress.gd`: mede torção máxima de coluna/pescoço/cabeça por clipe. Antes: até 118° (Lena, rolamento), 94° coluna; clipes retargetados "embrulhavam" a malha.
- `PoseUtil.TWIST_LIMIT` (coluna 32°, peito 30°, pescoço 28°, cabeça 38°, braços/pernas 55–70°) aplicado só ao elenco novo (`CharacterModel.twist_limit`); Trinity/Dan ficam como antes (Dan tem soco com 64° de torção intencional).

## Ultimates — camada de apresentação (UltFx)
Só apresentação (FightSim/dano/frames intocados). Sem cut-in, retrato ou nome na tela: a ultimate entra direto (pedido do usuário).
- `post_screen.gdshader`/`PostFx`: quadro de impacto (inversão preto/branco com cor do personagem), onda de choque, linhas radiais, zoom blur, grade de cena (`PostFx.impact_frame/shockwave/burst_rays/ult_grade`).
- `Game/Combat/UltFx.gd`: por golpe — hitstop proporcional (6 / 16 no final), impact frame, kick de FOV + rolagem + tremor de câmera, reação da vítima (recuo, inclinação, tremor, clarão de dano em `FighterView3D.hit_react`), estrelas de impacto, estilhaços angulares, faíscas, anéis, onda rasteira, rachaduras no chão (final), número de dano flutuante. Paleta por personagem (escolha visual, não cânone).
- `Vfx3D`: `starburst`, `shards`, `crack`, `shock_ring`. `FightOverlay`: faixas de cinema nas ults e números de dano; HUD esmaecido durante a cinemática.
- Evidência (capturas reais, Compatibility): Documentation/Captures/ults/ (Trinity antes/depois, Lena). Testes: 253 + 298 passando.
- Limites honestos: Trinity/Dan tocados só na apresentação por pedido explícito; poses do atacante e câmeras específicas de cada ult não foram reescritas (só ganharam kicks/impacto); capturei 2 das 15 ults (t3_luz, l1_feixes); glow/SSAO não verificáveis aqui; impact frame em nível de pós-processamento 0 fica desligado.

### Ults — animação do atacante/vítima + correções da seleção
- `KinemIQ.cine_strike`: janelas de golpe alargadas (15 quadros de antecipação + 20 de follow-through, golpes sobrepostos escolhem o de maior peso). `FighterView3D`: recuo na antecipação, investida e leve salto no impacto (corpo inteiro). `KinemIQ.cine_hurt`: vítima toca clipes de dano (peito/cabeça; knockback no golpe final) a partir de cada golpe (`ctx.cine.hits`).
- Seleção: nome longo ajusta o tamanho (`_text_fit`, antes cortava HETHEPHÉRES); idle do Heth = guarda fixa `M_sword_draw_stance@0.3` (modo `still`, respiração leve) em vez de meia-passada.
- Quadrados reportados no Forward+: não reproduzidos no Compatibility; mitigação: SSAO/SSIL desligados, atlas de sombra 4096, distância de sombra 16. **Não validado em Forward+.**
- Pendente/honesto: braço esquerdo do Heth ainda parece alongado em alguns quadros (skin weights/malha da manga, não o esqueleto: comprimentos de osso batem com Lena/Dan); correção exigiria editar pesos no modelo. Ults capturadas: t3_luz, l1_feixes, h1_sentenca (contra-ataque: exige `counter` no script de captura).

## Hethephéres: braços refeitos + build pesada; tela adaptável (Nov 11)
**Braços (causa real):** na malha, mangas/antebraços/mãos estavam com pesos em Chest/Cape (não seguiam o braço) e o antebraço apontava para frente, enquanto o esqueleto-padrão das animações o tem descendo → cotovelo dobrava no lugar errado e a malha esticava. `Game/Characters/LimbReshape.gd` (receita medida na malha, aplicada no carregamento antes do toon): reatribui pesos por cápsula (ombro→cotovelo→punho→mão), move LowerArm/Hand para cotovelo/punho reais, gira a geometria para o repouso padrão e atualiza o bind pose (malha em repouso == esqueleto em repouso). Evidência: Documentation/Captures/heth_arms/. Limite: algumas dobras/espinhos de manga e capa ainda existem (malha de origem); medidas da receita são aproximações visuais.
**Build bruta:** `CharacterModel.BULK` (Heth 1.20 largura × 1.14 profundidade, altura 1.30 mantida) + respiração mais lenta/pesada na guarda. Sem mudança em dados de golpe/balanço (se quiser build pesada também no gameplay — dano/knockback/velocidade — é decisão de design à parte).
**Tela adaptável:** `Game/UI/UiFit.gd` — UI na área de projeto 1280×720 centralizada com fundos/faixas cobrindo a janela inteira (stretch canvas_items + expand), menu com mouse corrigido pelo deslocamento; câmera 3D ajusta o FOV vertical para preservar a largura visível em telas mais estreitas (`fit_fov`), mantém em telas largas. Capturas reais em 4:3, 16:9, retrato (Documentation/Captures/aspect/). 21:9 não capturado (timeout do renderizador de software). Testes: 253 + 298.
Também: nome da seleção com `_text_fit`, SSAO/SSIL desligados (suspeita dos quadrados no Forward+, não verificada).

## Heth (correção) + Caesar, Razor, Penélope (1ª integração) — 2026-11-12
Classificação: [C] nomes/falas/ultimates do briefing do responsável; [A] adaptação para luta; [O] números, câmera e FX.
- Heth: braços encurtados (0,80x/0,58x) e engrossados em LimbReshape (a malha original tinha braços ~1,5x longos), Head/Neck do mocap amortecidos a 30% (cabeça tombada), empunhadura da Virtuosa reajustada (hold.json pos y 0,03). Conferido em capturas de idle, estocada e golpe por cima; NÃO conferido em todas as animações/ults.
- Modelos de Caesar (humano), Razor e Penélope vêm do repositório Lukvi/Verden3d (malha única em T-pose, sem esqueleto). Rigados por Tools/Blender/rig_external.py (marcos medidos em silhuetas; entradas "caesar/razor/penelope"). Clipes de animação reaproveitados do pacote do Hethephéres (mesmo contrato de rig).
- Dados: Tools/Roster/gen_trio.py gera Game/Data/Characters/{caesar,razor,penelope}.json (golpes, 5 especiais, 3 ultimates cada, fala de vitória) e Game/Combat/Cinematics5.gd (9 cenas: c1_voo, c2_furia, c3_perola, r1_muralha [6 almas, uma cor por alma], r2_cataclismo, r3_ascensao, p1_fio, p2_portao, p3_manto). Roster.json/IntroLines.json com as falas do briefing. Testes: run_tests 253 ✔, new_chars_test 958 ✔ (ultimates vs todos os oponentes).
- PENDENTE (não feito): formas Pantera/Ave Dourada e transformação manual do Caesar (modelos não humanoides: sem rig/animações); mecânicas Pantera da Convicção, Sinal da Pérola, Avatar do Vestígio, Marionete Licantropa, projeção astral/fio de prata (simulação); Brutalities/Fatalities; fases próprias; tecido nas capas de Trinity/Dan; reações faciais; efeitos de ferimento; sistema de combos por personagem; armas/props específicos; SFX/FX próprios dos três.

## Fase 2 do trio — 2026-11-13
- Pano (ClothRig + ClothSim): casaco do Razor, saia da Penélope, tabardo do Dan. Ferimentos visuais (WoundLayer) no ponto atingido.
- Rotas de combo (cancelamentos direcionais/pulo), despertar (Caesar/Razor/Penélope), Brutalities/Fatalities (janela "FINALIZE!" no último round), formas do Caesar (Pantera Dourada, Ave Dourada) trocadas por comando (H/G; P2 -/=), com HUD "FORMA: ...".
- Capturas reais: Documentation/Captures/trio/ (forms_fight_pantera, fin_caesar, fin_razor).
- Ainda NÃO feito: reações faciais (modelos sem morph targets/ossos faciais), cenários por personagem, X-ray de c2/r3/p3, Sinal da Pérola, Marionete Licantropa, Bote do Caçador Dourado, projeção astral.
- Música: Assets/Music/{menu,menu_2,menu_3,menu_loading,fight_1}.mp3 (fornecidas pelo autor) substituem os placeholders sintetizados.

## Reformulação do menu — 2026-11-13
- Novo kit visual Game/UI/MenuKit.gd (painéis, logo animada, placas, sliders, toggles, teclas, brasas, transição com partículas douradas) usado por todas as telas.
- Telas: menu principal (logo, 7 opções com descrição contextual, reação dos lutadores ao trocar de opção, relógio e versão), JOGAR (contra CPU / combate local), seleção (info, atributos, recurso especial, explosão dourada ao confirmar), arena + configuração (IA / ferramentas do treino), VERSUS (placas, emblema VS, confirmar), galeria (Personagens, Animações, Cenários, Artes), opções (Áudio, Vídeo, Controles, Jogabilidade, Acessibilidade; salvas em user://verden.cfg).
- Novas opções reais: dificuldade padrão da CPU, dicas de carregamento, tremor de câmera e flashes (lidos pela luta).
- Controle (gamepad): navegação e comandos do P1 (não testado em hardware real).
- Músicas fornecidas: menu (principal/modos), menu_2 (seleção/arena/versus), menu_3 (galeria/opções), menu_loading, fight_1 (luta).
- Razor: removido o bastão que vinha embutido na malha (ele não usa armas).
- Sem vídeos nem conteúdos desbloqueáveis no jogo: categorias não criadas. Remapeamento de teclas não existe.
- Testes: run_tests 253, new_chars_test 958, combo_test 56, menu_test 24 — todos passam.

## Correções pós-feedback (Razor, texturas, finalizações)
- Razor: razor.glb refeito a partir do original; só 25 triângulos do bastão (região livre da haste) removidos, mão intacta.
- Texturas: CharacterModel._ensure_textures decodifica a textura baseColor direto do .glb se algum material toon sair sem ela (aviso no log "Textura restaurada"). Não reproduzi a falta de textura aqui (carga headless e capturas saem texturizadas); a garantia cobre importação velha/decoder ausente.
- Finalizações dos 5 originais: Trinity (Maré Silente / Aurora Final), Dan (Pressão Total / Chuva de Dardos), Marie (Véu do Esquecimento / Mil Cortes), Lena (Colapso de Chi / Sentença Arcana), Hethephéres (Virtude Esmagadora / Dever Cumprido). Gerado por Tools/Roster/gen_fin_old.py + cinematics6_fx.gd -> Game/Combat/Cinematics6.gd. Nomes/encenação [O] originais.
- Ainda pendente: Caesar nas finalizações só aparece como animal (humano não reaparece), X-ray, Sinal da Pérola, Marionete Licantropa, Bote do Caçador Dourado, projeção astral, rosto expressivo (inviável sem rig facial).

## Contra-ataques (Tools/Roster/add_counters.py, Tests/counters_test.gd)
- Caesar: Sinal da Pérola = especial agachado (sp_sinal): janela de parry [3,24]; no acerto o riposte sp_sinal_r faz Caesar atravessar para trás do atacante (flag "cross" em FightSim) e golpear. sp_slide segue no especial para frente (e ar+baixo).
- Penélope: o riposte de sp_barreira (sp_riposte_p) virou o Bote do Caçador Dourado: empurra o rival (knockback 0.34), recuperação curta, VFX de pantera dourada.
- Razor: Marionete Licantropa = especial para trás (sp_marionete): janela "absorb" [2,30] bloqueia projétil; golpe de agarrão com "pull" puxa o rival para perto (combo). sp_kan foi para ar+baixo. VFX: soldado contaminado se materializa. Números [O].
- Pendentes: raio-X, projeção astral, expressões faciais (inviável sem rig facial), props/SFX próprios de Razor/Penélope.

## Raio-X (Game/Rendering/xray.gdshader)
- Pós-processo de tela (hint_screen_texture): fundo escuro, contornos/"ossos" brilhando e varredura. Janelas por ultimate em Cinematics5.XRAY (gerado do template): c2_furia (azul-gelo), r3_ascensao (dourado/púrpura), p3_manto (rosa com fundo verde, campo astral). Chave "xray" em world().
- Não é anatomia real (sem esqueleto/ossos modelados): é o estilo Raio-X por filtro. Fraturas/veias/costelas explícitas exigiriam props próprios.
- Penélope: sp_toque agora tem alcance médio (2.2, startup 14) e projeção astral visual: alma translúcida avança presa ao corpo pelo fio de prata.

## Áudio próprio de Caesar/Razor/Penélope (Tools/Audio/synth_trio_sfx.py)
- 21 SFX originais por síntese (sem samples de terceiros): raz_* (cordas de marionete, vazio), pen_* (correntes, névoa, sino astral), cae_* (rosnado, asas, ouro). Ligados em Game/Core/CharSfx.gd (golpes, especiais, ultimates). Síntese simples: vale como placeholder de qualidade média; trocar por samples reais é só substituir os .wav.
- Texturas: Game/Rendering/CharacterTextures.gd + <id>_albedo.png (Godot 4.7 não decodifica os JPEGs embutidos nos .glb).
- Razor: a luva é a mesma do modelo original (sem dedos/rig de mão); pedir luva/punho em malha para melhorar.

## Verificação em luta real (Tests/stage_fight_capture.gd)
- Os 9 cenários novos rodaram luta completa (golpes + ultimate) sem erro de script (só avisos de vazamento do renderizador na saída, normais em headless). Captura: Documentation/Captures/verificacao/nove_cenarios_em_luta.png.
- Hethephéres em luta (andar, golpes, especial, ultimate): sem rasgos nos braços/tronco, textura e arma OK (verificacao/hethepheres_em_luta.png).
- Não verificado: Godot 4.7.2 (só o 4.3 está disponível no ambiente de build).

## Razor: braços/mãos corrigidos (LimbReshape)
- Causa real do "Razor sem mão": a malha tem os antebraços para fora/frente e a manga pesada em Chest/Cape, então no jogo o braço virava uma tábua esticada com a mão minúscula na ponta (o modelo TEM luvas sem dedos + dedos; não faltava mão).
- Correção: receita "razor" em Game/Characters/LimbReshape.gd (ombro/cotovelo/punho medidos na malha; braço encurtado 0.82/0.50; cápsulas de pesos 0.12/0.15). Descartada a ideia de modelar luva nova.
- Verificado em captura (Documentation/Captures/razor): repouso, guarda e soco; run_tests ok. Não testado no 4.7.2.
- Tests/hand_closeup.gd: captura close-up de mãos (args: id pasta clip alvo yaw fov).

## Ultimates reformuladas (Proposta 4): 1/6 — Razor "Ji… Kan"
- Game/Combat/Cinematics7.gd (novo, escrito à mão, fora das tabelas geradas): r2_cataclismo com mecânica própria. O PALCO 3D inteiro encolhe até um ponto (escala real do cenário), a vítima é sugada e encolhe, vem o vazio com a esfera pulsando e Razor caminhando, segundo selo "Kan", explosão, o palco volta com ricochete e uma CRATERA com escombros que fica até o fim do round (FightScene3D._spawn_crater / _apply_stage_pull).
- Tempos: 420 quadros, hits em 160/215/270/365 (60/60/70/120, mesmo dano total); razor.json e gen_trio.py atualizados.
- Verificado em captura real (Documentation/Captures/ultimates) e run_tests 253, new_chars 958, combo 56, sem erro de script. Falta: som próprio (Ji/Kan) e teste no 4.7.2.
- Tests/ult_xray_capture.gd ganhou o 7º argumento (quadro inicial).

## Logo e ícone oficiais
- Assets/UI/logo_verden.png e icon_verden.png (arte enviada pelo usuário, fundo preto convertido em transparência sem alterar a aparência sobre preto).
- Logo no menu principal (MenuKit.logo, com respiração e brilho dourado), ícone da janela (App.gd), ícone do projeto e tela de abertura (project.godot: config/icon, boot_splash). MenuKit.tex() carrega texturas mesmo sem importação.
- Verificado em captura do menu (Documentation/Captures/menu_com_logo.png), menu_test ok. A tela de abertura e o ícone do executável só aparecem no editor/exportação do usuário; não testei no 4.7.2.

## Ultimates reformuladas 2/6: Queda da Muralha (Caesar, `c1_queda`)
- Começa com Caesar **caindo** do céu; vira águia no ar, plana e o jogador **escolhe** (janela f140-200): **H / P2 `-` = Pantera** (5 garras de 32 + final 115) ou **G / P2 `=` = Águia** (3 mergulhos de 50 + final 125). Sem entrada, a escolha é decidida de forma determinística por (HP1+HP2)%2.
- Código: FightSim (branches/choice, evento `ult_choice`), Cinematics7 (seção c1), FightScene3D (UI da escolha), add_branches.py (rodar por último).
- Verificado: capturas das duas ramificações; run_tests 253, new_chars 958, combo 56, menu 24, counters 9 — todos OK (Godot 4.3).
- **Não testado** no Godot 4.7.2 do usuário; **sem som** próprio.

## Animações das formas animais do Caesar (Pantera e Ave Dourada)
- Antes: malhas rígidas, só balançavam. Agora têm **esqueleto e animação por ossos**: `Assets/Characters/caesar/Forms/{pantera,ave}_rig.glb` (18 ossos cada: coluna, pescoço, cabeça, cauda, patas/pés, asas). Os GLB originais ficam como fallback.
- Pantera: andar/correr (marcha diagonal, coluna ondulando), pulo, golpes (preparação, patada, recuperação), defesa, dano, K.O., cauda balançando. Ave: asas respirando, andar, bater asas no ar, golpes (asas sobem e fecham, garras), defesa, dano, K.O.
- Código: `Game/Combat/FormRig.gd` (pose por ossos, sem depender de clips), `FighterView3D._form_bones/_form_cine`. Gerador: `Tools/Forms/rig_forms.py` (+ `common.py`); captura: `Tests/forms_anim_capture.gd`.
- Verificado: capturas de todas as poses, luta real (`form_fight_capture`) e ultimate c1; run_tests 253, new_chars 958, combo 56, menu 24, counters 9.
- Limites: a águia é uma malha de asas fechadas, então asas abertas ficam "rasgadas" em ângulos grandes (por isso a abertura foi limitada); aparecem pontinhos escuros do contorno em poses esticadas; sem expressões faciais; **não testado no Godot 4.7.2**.

## Ultimates reformuladas 3/6: O Fio de Prata (Penélope, `p1_fio`)
- Cena do livro (projeção astral, fio de prata, correntes, escuridão que rasteja): o **corpo dela fica parado e vazio**, uma **alma luminosa sai do peito** e leva o alvo ao **plano astral** (alvo flutua, mundo azul-acinzentado, contador "PLANO ASTRAL 0:00→0:59" = tempo duplo). O **fio de prata é desenhado de verdade** (oscila e vai ficando tenso), 4 golpes de correntes-tentáculo (3 por golpe, 38 cada), **energia escura sobe pelo fio** quase alcançando o corpo; ela puxa, o fio estala, golpe final 130.
- Duração: 300 quadros (~5 s) + abertura e pausas de impacto ≈ 7 s no total; o roteiro de 380 quadros roda comprimido por `KP` (Cinematics7).
- Código: Cinematics7 (seção p1), FightScene3D (`_world_caption`, legenda genérica por `world["caption"]`).
- Verificado por capturas (início, fio, golpes, final) + run_tests 253, new_chars 958, combo 56, menu 24, counters 9 (Godot 4.3).
- Não implementado: o fio **não rompe por interação** (cutscene sem input) e não há som próprio; não testado no 4.7.2.

## Ultimates reformuladas 4/6: Invisível (Dan, `d1_invisivel`)
- Substitui `d1_asas` no slot ult_d1 (as asas ficam como possível 3ª ultimate). Cena do livro: poção de invisibilidade, socos "na velocidade da invisibilidade", o inimigo agarra os pulsos quando o efeito acaba.
- Dan **bebe a poção e some da tela** (novo `world["att_hide"]`): só poeira dos passos, distorção no ar e 6 impactos (24 cada) vindos de lados e alturas diferentes (o alvo vira a cabeça para onde sentiu o golpe). A poção falha (Dan pisca, os pontos de onde atacou aparecem como "padrão") e abre-se uma **janela de agarrão de 40 quadros (f205-245): o ALVO aperta um ataque** (legenda "AGARRE-O!" + barra). Agarrou: Dan reaparece preso pelos pulsos, golpe final vira aperto de 25 e o alvo não cai. Não agarrou: reaparece com o golpe final de 130 e derruba.
- Mecânica nova no motor: `choice_by:"def"` (decide o alvo), `silent`, `branch_end` (final diferente por ramo). A CPU tenta agarrar por nível (15% / 45% / 85%, decidido por semente, determinístico).
- Duração: 300 quadros (~5 s) + abertura/pausas ≈ 7 s.
- Verificado: capturas dos dois ramos; `Tests/ult_branch_test.gd` (10 checagens: Dan com/sem agarrão, antes da janela, atacante não decide; Caesar pantera/águia) + run_tests 253, new_chars 958, combo 56, menu 24, counters 9 (Godot 4.3).
- Não testado no 4.7.2; sem som próprio. Teclas do alvo no agarrão: qualquer ataque (leve/médio/pesado/agarrão/especial).
- Balanceamento do Dan corrigido depois: socos 24 ×6 + final 130 = 274 (agarrado: 144 + 25), no nível das demais ultimates (~275-285).

## Ultimates reformuladas 5/6: Figuras de Névoa (Marie, `m1_figuras`)
- Substitui `m1_veu` no slot ult_m1. Marie ergue a mão, a névoa carmesim sobe e vira **figuras humanas de névoa** ao redor do alvo (feitas de tufos de baforadas); o alvo **gasta 3 golpes nas cópias** (cada uma se desfaz em névoa e o desequilibra) enquanto Marie some (`att_hide`); ela surge ao lado com flash e corta 4× com Dagnus (32) de lados alternados; **estala os dedos**: cordas de névoa do teto e do chão **penduram o alvo no ar** (50); golpe final 100. Total 278.
- Duração: 300 quadros (~5 s) + abertura/pausas ≈ 7 s.
- Verificado por capturas (figuras, golpes nas cópias, aparição, cortes, estalo, pendurado, final) + todas as suítes (Godot 4.3).
- Limites: as figuras são tufos de baforadas (lembram bonecos de névoa, não são cópias reais dos modelos); sem som; não testado no 4.7.2.

## Ultimates reformuladas 6/6: Hethephéres "Runa da Fúria" (h1_runa)
- Substitui o contra-ataque `h1_sentenca` no slot `ult_h1` (continua sendo contra-ataque: janela [6,52] da própria ultimate).
- ~5 s: corte rasgando o ar, escudo de runas, coluna de terra, quebra da armadura e golpe final. Dano 30+36+36+36+130 = 268.
- **Guarda quebrada**: ao fim, o alvo fica ~420 quadros (7 s) sem poder defender (`FighterLogic.guard_broken`, evento `guard_break`, aviso na tela).
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 13 (novo caso Heth), new_chars 958 — todos passam em Godot 4.3.
- Não testado no 4.7.2; sem sons. Captura de contra-ataque: `ult_xray_capture.gd ... c`.
- Correção: bloco de guard_break estava no ramo de finisher do FightSim (erro de parse); movido para o ramo normal.

## Finalizações automáticas
- Removido o botão/aviso "FINALIZE!": no K.O. que decide a partida, ~1 s depois a finalização do vencedor começa sozinha (alterna 1ª/2ª por rodada) e a luta termina com a animação. Vale para humano e CPU.
- Novas sondas: `Tests/fin_probe.gd` (visibilidade/enquadramento dos modelos durante a finalização) e `fin_capture.gd ... real` (alvo caído em K.O.).
- Medição (Dan x Trinity): modelos visíveis o tempo todo; alvo fora do quadro em ~56 de 370 quadros (câmera abre/alvo é arremessado). Não consegui reproduzir "modelos não aparecem" nas capturas de Caesar, Dan, Heth, Marie/Penélope, Trinity; faltam medições das demais em 4.3 e nada foi testado no 4.7.2.

## Ultimate de Lena reformulada: "Chi Desacelerado" (l2_chi)
- Cinemática própria (Cinematics7 `l2_chi`, ~6 s): o alvo ataca em câmera lenta (rastro se arrastando), Lena desvia e entra, 7 golpes certeiros (linhas finas de chi), 3 pulsos de chi e golpe final; mundo frio. Dano 280 (7×20 + 3×26 + 62).
- **Exaustão** (novo no motor, `end.exhaust` / `exhaust_dmg`): ao fim Lena cai de joelhos, leva 30 de dano (nunca letal) e fica ~1,2 s em hitstun; evento `exhaust` + aviso "EXAUSTA".
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 16 (caso novo da Lena), new_chars 958. Não testado no 4.7.2; sem sons. Substitui a cinemática gerada antiga de `l2_chi` (Cinematics4 ainda existe, mas Cinematics7 tem prioridade).
- lena.json foi reescrito com indent=2 (diff grande só de formatação).

## Ultimate de Trinity reformulada: "Sangue e Água" (t2_sangue, slot ult_t2)
- Cinemática própria (Cinematics7 `t2_sangue`, ~6 s): sangue sobe da mão ferida e vira água (vermelho→azul), linha de água prende os pés do alvo, jato que queima (vapor) em 6 pulsos, onda final; ela termina de joelhos, pálida, com gotas vermelhas.
- **Material do corpo** (novo no motor, `cinematic.blood {cost, scale}`): custa 60 HP dela (nunca letal) e cada golpe cresce com a vida que falta (até +100%). Com HP cheio: 6×26 + 110 ≈ 285; com 300 HP: bem mais (testado).
- Substitui "Maré de Lumina" (t2_mare, Cinematics2 continua no código, sem uso).
- Testes: run_tests 253 (esperado ajustado ao dano escalado), combo 56, menu 24, counters 9, ult_branch 18, new_chars 958. Não testado no 4.7.2; sem sons.

## Ultimate de Hethephéres reformulada: "Último Dever" (h3_dever, slot ult_h3)
- Cinemática própria (Cinematics7 `h3_dever`, ~6,7 s): ferido e queimado, ele começa de joelhos em brasas, levanta tremendo, avança em 3 cortes pesados e acumula a runa na lâmina para o golpe final; termina ainda de pé (cena ~16241 do livro).
- **Dever** (reaproveita `cinematic.blood` com custo 0): quanto menos vida ele tem, mais forte cada golpe (até +100%). Vida cheia: 300 de dano; com 200 HP: ~546 (testado).
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 20, new_chars 958. Não testado no 4.7.2; sem sons. gen_new_chars.py atualizado.

## Ultimate de Caesar reformulada: "Golpes Aleatórios" (c2_golpes, slot ult_c2)
- Substitui "Fúria Feral" (c2_furia). Cinemática própria (Cinematics7 `c2_golpes`, ~6,7 s): Caesar entra confiante demais e golpeia **desajeitado** (espada girando sem controle, tropeço) enquanto o alvo desvia; legendas cômicas na tela ("Eita!", "Ops... calma...", "Eu... sei lutar!", "Ai!"); depois hesita (brilho dourado cresce, "..."), "quebra a barreira do medo" e acerta UM golpe limpo ("ACERTEI?!").
- Dano: erros encadeados crescentes 4, 10, 18, 30 e golpe limpo 220 = 282 (testado). A ultimate cômica do jogo.
- Câmera da hesitação enquadrada com o corpo inteiro (correção após captura).
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 21, new_chars 958. Não testado no 4.7.2; sem sons. gen_trio.py atualizado.

## Ultimate de Marie reformulada: "A Lâmina que Racha" (m2_racha, slot ult_m2)
- Substitui "Dagnus: Ruptura". Cinemática própria (Cinematics7 `m2_racha`, ~5,8 s): anel de névoa carmesim aperta e esquenta a arma do alvo (brilho que cresce), rachaduras em teia (raios finos), 3 cortes de Dagnus, a ponta de Dagnus estilhaça a lâmina (golpe 56) e golpe final 132. Dano 290.
- **Quebra de verdade** (novo no motor, `end.break_special`): o alvo fica 1500 quadros (25 s) sem golpes especiais (`FighterLogic.specials_broken`, evento `weapon_break`, aviso "ARMA RACHADA: SEM ESPECIAIS"); ultimates e golpes normais continuam.
- Limitação honesta: o ponto exato da lâmina do alvo na cena foi ajustado por captura (brilho sobre a lâmina OK); as linhas finas da teia ficaram discretas.
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 23 (dano 290, especiais bloqueados e controle), new_chars 958. Não testado no 4.7.2; sem sons.

## Ultimate de Penélope reformulada: "Correntes que Reaparecem" (p2_vinculo, slot ult_p2)
- Substitui "Ruína do Portão Leste". Cinemática própria (Cinematics7 `p2_vinculo`, ~6,7 s): 3 ciclos em que as correntes de luz enrolam o alvo, ele corta (elos estilhaçam) e elas **reaparecem mais apertadas e numerosas**; no fim um fio de luz liga os dois ("VÍNCULO") e o golpe final. Dano 318 (56+62+70+130).
- **Vínculo** (novo no motor, `end.bond`): por 900 quadros (15 s) o alvo sofre 60% do dano que causar a Penélope (nunca letal; `FighterLogic.bond`, `FightSim._bond_echo`, eventos `bond`/`bond_echo`, aviso na tela). Pune pressão em cima dela. Vale para golpes e projéteis.
- Testes: run_tests 253, combo 56, menu 24, counters 9, ult_branch 25, new_chars 958. Não testado no 4.7.2; sem sons. As correntes são enxame de pontos de luz (hélice), não malha de elos.

## Opção "Textos durante a luta" (Opções > Jogabilidade)
- Três níveis, salvos em verden.cfg (`opt/fight_text`): **MÍNIMO** (só nomes, vida, tempo e anúncios ROUND/K.O.), **REDUZIDO (padrão)** (sem avisos/toasts, legendas das ultimates, números de dano das ultimates, "ULTIMATE PRONTA", subtítulos de anúncio, linha de treino, tags de forma/CPU... ver abaixo) e **COMPLETO** (tudo como antes).
- Detalhe: REDUZIDO esconde toasts, legendas (`caption`), números de dano flutuantes, "ULTIMATE PRONTA", sub_banner, "ENTER pula", dica de treino; MÍNIMO esconde também tags de forma/CPU, rótulos de recursos, a palavra "HITS", frase/tag das apresentações e frase/estatísticas da vitória.
- Verificado por captura (Mínimo vs Completo) e testes (run_tests 253, menu 24, ult_branch 25). Não testado no 4.7.2.

## Combate — Fase 1: normais direcionais e aéreos (2026-11-18)
- Novos golpes nos 8 personagens (gerados por `Tools/Roster/gen_combat.py` a partir dos golpes de cada um):
  - **frente+médio** `fwd_m`: avança, overhead (vence defesa agachada).
  - **frente+pesado** `fwd_h`: lançador, permite `jump_cancel` (cima) para continuar no ar.
  - **agachado+pesado** `sweep`: rasteira baixa, derruba.
  - **médio no ar** `air_m` e **pesado no ar** `air_h` (spike: esmaga o rival e derruba). Máx. 2 normais aéreos por pulo; `air` -> `air_m` -> `air_h` encadeiam.
- Motor: `_ground_heavy/_ground_medium`, `_cancel_alias`, `air_actions`, flags de golpe `kd`/`spike`.
- Apresentação: `PresentationMap.ATTACK_ALIAS` reutiliza o clipe do golpe-base de cada personagem (animações próprias ainda não existem; ficam iguais a `air`/`medium`/`heavy`/`low_m`).
- IA usa os novos golpes ocasionalmente.
- Testes: `Tests/combat_moves_test.gd` (88), combo_test 64, run_tests 253. Não testado: Godot 4.7.2, aparência dos golpes em tela, balanceamento.
- Próximas fases: sistema de combos (escala, finalizador de combo, cancel de especial), ataques em oponente caído (oki), esquivas/laterais.

## Combate — Fase 2: sistema de combos (2026-11-18)
- Escala de dano por golpe: 1.0, 1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.35 e piso de 30% (antes: -10%/golpe, piso 40%).
- Limite de juggle: a partir do 5º golpe sofrido no ar o dano cai a 50% e o golpe não relança (acaba combo infinito).
- `combo_damage`/`juggle_hits` em FighterLogic; `_end_combo()` zera tudo; HUD mostra o dano total do combo sob "HITS" (somente texto nível >= 1).
- Testes: combat_moves_test 94, run_tests 253 (expectativa do 2º golpe ajustada para dano cheio). Não testado: 4.7.2, balanceamento em partida real.

## Combate — Fase 3: oki (2026-11-18)
- Levantar (GETUP): os 8 últimos quadros (de 24) agora são vulneráveis; caído (DOWN) segue invulnerável. Golpe com timing pega quem levanta. `GETUP_VULN` em FighterLogic.
- Testes: combat_moves_test 97, run_tests 237 (teste de queda ajustado). Não testado: 4.7.2, balanceamento.
- Pendente: "ataques laterais" (aguardando definição), animações próprias dos novos normais, sons.

## Ultimate Dan 2 — Escudo de Vento (2026-11-18)
- Substitui o "Arsenal do Príncipe" no slot `ult_d2` (frente+ult). Cena do livro: asas de Mubarak criam um escudo de vento (6041).
- Mecânica nova no motor: contra-ataque que **também pega projéteis** (`counter_proj`) e **reflexo** (`reflect.mult`): o dano do golpe/projétil que disparou volta x2 somado ao golpe final. Total = 204 + 2x dano recebido.
- Cinemática `d2_vento` em Cinematics7 (asas abrem e rebatem, 3 investidas de vento, mergulho). Dano base 30+30+34+110.
- Testes: ult_branch_test 29 (melee e projétil), run_tests 234 (d2 saiu da lista de ults com `cinematic`; agora é contra-ataque). Captura visual conferida em 4.3. Não testado: 4.7.2, sem som; poses de Dan durante as investidas são as do golpe leve/médio.

## Ultimate Razor — Não Consegue Me Tocar (2026-11-18)
- Slot `ult_r1` (neutro): substitui "Muralha de Almas". Cena do livro (6030): "você nunca vai me vencer se não conseguir me tocar".
- Mecânica nova no motor: `backlash` — na janela (quadros 30-125) o alvo pode atacar, mas cada golpe/especial para no ar e volta como 35 de dano nele (máx. 3, intervalo 18 quadros). Base 240 (70+70+100); máximo 345.
- Cinemática `r1_intocavel` em Cinematics7: Razor some, rastro de sombra cruza o palco vazio, reaparece atrás do alvo (mão na coluna, estalo), arremesso, golpe final.
- Testes: ult_branch_test 35 (0, 1 e 5 ataques do alvo). Captura visual conferida em 4.3. Não testado: 4.7.2, sem som; a IA não ataca de propósito durante a cena (só jogador humano aproveita o backlash).

## Ultimate Razor — O Estalo (2026-11-18)
- Slot `ult_r3` (baixo+ult): substitui "Ascensão do Deus". Cena do livro (16322-16326): corpo rachado, coração dourado, estalo de dedos, buraco da mão no ventre.
- Mecânica nova no motor: **dois quadros de realidade** — golpes `defer` da cena não causam dano (luta fantasma; `ult_hit` com dano 0, fx "ghost"); o golpe `collect` ("snap", quadro 250) cobra tudo de uma vez (80 + 170 acumulados = 250); final 100. Total 350.
- Cinemática `r3_estalo` em Cinematics7. FightScene3D não mostra ferimentos nos golpes fantasma.
- Testes: ult_branch_test 38 (sem dano na fase fantasma, 250 no estalo, total 350). Captura visual conferida em 4.3. Não testado: 4.7.2, sem som; a "fase pálida" do mundo é sutil.

## Ultimate Caesar 3 — Eu Não Vou Fugir Mais (2026-11-18)
- Slot `ult_c3` (baixo+ult): substitui "A Pérola do Altar" (que passa a ser só cinemática legada). Cena do livro (7542): Caesar se joga na frente do golpe para salvar Penélope.
- Mecânica nova no motor: **sacrifício** (`sacrifice.mult`) — contra-ataque (golpe ou projétil, janela 6-60) em que Caesar recebe metade do dano do golpe (nunca letal) e devolve 2x (`reflect`) somado aos cortes. Total = 220 + 2x golpe recebido.
- Cinemática `c3_escudo` em Cinematics7. Atenção: rodar `Tools/Roster/gen_trio.py` sobrescreveria `ult_c3` no caesar.json (gerador não foi atualizado).
- Testes: ult_branch_test 44 (golpe e projétil; dano devolvido e dano recebido). Captura visual conferida em 4.3. Não testado: 4.7.2, sem som.

## Ultimate Trinity 3 — Resposta ao Estalo (2026-11-19)
- Slot `ult_t3` (neutro): substitui "Luz que Rompe a Escuridão". Cena do livro (16289): a espada de Lumina atravessa o peito do oponente por trás.
- Mecânica nova no motor: **leitura de ultimate** (`counter_vs_ult`): a postura (janela 6-60) NÃO reage a golpes normais; só dispara se o rival acertar uma ultimate. A cena do rival é cancelada (medidor já gasto, evento `ult_cancel`) e a dela começa: 80+70+150 = 300 de dano, medidor do rival zerado e +50 para ela (`end.drain/gain`).
- Cinemática `t3_resposta` em Cinematics7. `run_tests` agora usa `ult_t1` no teste de dano fixo. Tests/ult_xray_capture.gd ganhou o modo `u` (P2 usa a própria ultimate).
- Riscos: postura inútil contra quem não usa ult (alto risco, alta recompensa). Testes: ult_branch_test 48. Captura visual em 4.3 (último ajuste de câmera não recapturado). Não testado: 4.7.2, sem som. `Tools/Roster/gen_trio.py` não foi atualizado (sobrescreveria `ult_t3`).

## Ultimate Lena 1 — Todas as Coroas (2026-11-19)
- Slot `ult_l1` (neutro): substitui "Feixes da Princesa". Cena do livro (571-1040): coroas de espinhos ligadas à do líder por uma rede de fios luminosos; um corte no ponto certo derruba tudo.
- Mecânica nova no motor: **ponto certo** (`truth`) — a rede mostra dois nós (botões de forma A/B, janela 100-170); o certo brilha mais (lido pelo visual via `cur_truth`). Acertou = a rede desaba (70+90+160 = 320); errou = os fios chicoteiam de volta (30+40+70 = 140). Sem escolha/CPU: resultado decidido pela simulação (determinístico, pode errar).
- Cinemática `l1_coroas` em Cinematics7; sem legenda de escolha (`silent`).
- Testes: ult_branch_test 54 (escolha 1, 2 e nenhuma). Captura visual conferida em 4.3. Não testado: 4.7.2, sem som. `Tools/Roster/gen_new_chars.py` não foi atualizado (sobrescreveria `ult_l1`).

## Ultimates Lena 3 (Adaga) e Trinity 1 (Correntes) (2026-11-19)
- **Lena 3 — Adaga Lançada por Magia** (`ult_l3`, baixo+ult): cena do livro (~940). A adaga voa em 3 passagens pelo alvo (3x45), volta à mão e o corte final a crava (120 = 255). Mecânica nova: **sangramento** (`end.dot`): 12 a cada 30 quadros por 180 quadros (+72, nunca letal), `dot_left/dot_amt` em FighterLogic. Cinemática `l3_adaga`.
- **Trinity 1 — Vindheed Quebra-Correntes** (`ult_t1`, baixo+ult): cena do livro (935). Mecânica nova: **só dispara se for agarrada** (`counter_vs_grab`; o agarrão entra de propósito em `FightSim._overlaps`). 50+50+140 = 240 e **guarda do rival quebrada por 180 quadros**. Golpe normal não dispara. Cinemática `t1_correntes`.
- Testes: ult_branch_test 60, run_tests 234 (dano fixo agora usa ult_r2; ult_l3 entra no teste de novas ults). Tests/ult_xray_capture.gd: modo `g` (P2 agarra). Capturas conferidas em 4.3 (a adaga é só um brilho com rastro, não um modelo; correntes de Trinity são pontos prateados). Não testado: 4.7.2, sem som. Geradores `gen_new_chars.py`/`gen_trio.py` não foram atualizados.

## Ultimates Marie 3 (Esfera Negra) e Heth 2 (Você Apenas Executa) (2026-11-19)
- **Marie 3 — Esfera Negra** (`ult_m3`, baixo+ult): cena do livro (~3601). Esfera negra cresce atrás dela; o alvo tem a janela 90-230 para **fugir apertando botões 8 vezes** (`mash`, `choice_by: def`). Não fugiu = 30+250 = 280; fugiu = 30+60 = 90. Com texto >= 1 aparece "FUJA!" e uma barra. A CPU não foge (sempre leva 280). Cinemática `m3_esfera`.
- **Heth 2 — Você Apenas Executa** (`ult_h2`, frente+ult): cena do livro (7605). Mecânica de **leitura**: o motor guarda os últimos 8 golpes de cada lutador (`move_hist`); o golpe final ganha +30 por repetição do golpe mais usado (200 a 380). Marcas douradas no alvo = repetições. Cinemática `h2_executa`.
- Testes: ult_branch_test 70 (Marie com e sem fuga; Heth com histórico vazio, 3 golpes distintos e 4 repetições). Capturas em 4.3 (esfera é um brilho vermelho crescente, não um modelo; marcas de Heth são pequenas). Tests/ult_xray_capture.gd: modo `m` (P2 foge). Não testado: 4.7.2, sem som. Geradores não atualizados.
- Restam sem revisão: Dan 3 (Asas de Mubarak) e Penélope 3 (Manto de dores).


## Ultimates Dan 3 (Asas de Mubarak) e Penélope 3 (Manto de Dores)
- **Dan 3** (`d3_asas`): asas se abrem, agarra e sobe, 3 mergulhos (40 cada) + queda final (120) = 240; depois a arena encolhe (meia-largura 3.5) por 720 frames (`arena` no end; clamp lógico + brilho nas bordas).
- **Penélope 3** (`p3_manto`): intro de 120 frames sem dano; 420 frames de manto em tempo real (absorve todo dano, +3 de medidor por golpe); ao fim libera onda 60 + armazenado (máx 420) em raio 3.5, derruba. Eventos `manto`, `manto_release`.
- Motor: `manto_left/store/pending`, `_manto_release`, `_arena_step`. Testes: ult_branch_test (82), run_tests (234), combo 64, counters 9, combat_moves 97, menu 24.
- Não testado: Godot 4.7.2, som, liberação do manto em captura visual, balanceamento, comportamento da IA com manto. Geradores gen_new_chars/gen_trio não atualizados (sobrescreveriam as ults).

- IA: diante de Manto de Dores o oponente não ataca e se afasta além de 4.4; Penélope com manto se aproxima (Tests/ai_manto_test.gd, 3 testes).

## Balanceamento por simulação (Tests/balance_all.gd + Tools/balance_report.py)
- `godot --headless --path . -s Tests/balance_all.gd -- 60 2 > saida.txt` (60 lutas por dupla, nível 2, lados trocados; ~2 min) e `python3 Tools/balance_report.py saida.txt`.
- Antes: Heth 76%, Dan 57%, Lena 55%, Caesar 50%, Razor 47%, Penélope 42%, Trinity 36%, Marie 36%.
- Ajustes: Heth vida 1100→1000, golpe leve 44→40, final do Último Dever 180→150 (total 270); Marie vida 940→990; Trinity vida 1000→1040.
- Depois: Heth 66%, Dan 57%, Lena 55%, Caesar 52%, Razor 48%, Penélope 43%, Marie 41%, Trinity 39%.
- Ressalvas: é IA x IA; a IA usa mal kits de contra-ataque (Trinity, Penélope) e o Manto causa só ~60 de dano porque a IA não ataca quem o usa. Não substitui teste humano.

## Modo Torre
- Menu principal: nova opção **TORRE** (2ª). Escolhe-se o lutador; segue uma escada de 7 lutas contra os outros lutadores (IA fácil, fácil, normal ×3, difícil ×2), com cartão entre lutas (`UiFit`/`TowerCard.gd`) e **final por personagem** ao vencer a última. Derrota → "Tentar novamente" (conta continues, sem limite); "Sair da torre" volta ao menu.
- Arquivos: `Game/Data/Tower.json` (ordem dos adversários, níveis da IA, finais), `Game/Modes/TowerRun.gd` (lógica pura), `Game/UI/TowerCard.gd`, fluxo em `Game/Core/App.gd` (`_tower_*`), `FightScene3D.tower` + `result_items()`.
- **Os finais e a ordem são ADAPTAÇÃO [A] provisória**, escritos só com traços já existentes em Roster/IntroLines (frases de vitória, falas de confronto). Reescrever com o enredo oficial em `Tower.json`. Razor é o chefe final de todos (Razor enfrenta Trinity por último).
- As falas de confronto pré-luta já existentes (IntroLines.json) continuam tocando no cartão de abertura da luta.
- Testes: `Tests/tower_test.gd` (53), `Tests/tower_flow_test.gd` (16, fluxo completo no App), `Tests/tower_shots.gd` (capturas). menu_test agora espera 8 opções.
- Não testado: Godot 4.7.2, uso com controle/mouse no menu novo, música própria da torre (usa a do menu/luta), progresso salvo (a torre recomeça ao sair).

## Acabamento: game feel, painel de treino e tutorial
- **Game feel** (`Game/Combat/HitFeel.gd`): impacto em 4 níveis (por dano e tipo de golpe; combo longo sobe um nível) → hitstop 3/5/8/12, tremor, pulso de pós-processo, **soco de câmera** (aproxima e empurra na direção do golpe), kick de FOV, vibração da vítima durante o hitstop e tom do som (mais grave nos pesados). K.O. dá um soco forte de câmera. Respeita a opção de tremor (acessibilidade). Só apresentação.
- **Painel de treino** (`Game/UI/TrainingInfo.gd`, só no modo Treinamento, **F10** liga/desliga): frame data do último golpe (startup/ativo/recuperação), dano, **vantagem medida na simulação** (acerto/bloqueio), combo e histórico de comandos do P1.
- **Tutorial** (`Game/Modes/Tutorial.gd` + `Game/UI/TutorialPanel.gd`, menu **TUTORIAL**): 13 lições (mover, pular, dash, bloquear, leve, médio, pesado, avanço, rasteira, golpe no ar, combo, especial, ultimate), validadas pelos eventos da simulação; instruções mostram as teclas reais do jogador; o boneco ataca na lição de bloqueio; pula lições de golpes que o lutador não tem.
- Menu principal agora tem 9 opções (JOGAR, TORRE, TUTORIAL, VERSUS, TREINAMENTO, CPU x CPU, GALERIA, OPÇÕES, SAIR).
- Testes novos: `hitfeel_test` (18), `training_info_test` (7), `tutorial_test` (40); capturas: `hitfeel_capture`, `training_shot`, `tutorial_shot`.
- Não verificado: Godot 4.7.2; o *feel* em si (só medi que os parâmetros disparam: soco de câmera até ~0,2 em luta CPU x CPU); lições de dash/aéreo jogadas à mão (testadas por eventos/estado simulados); controle/mouse nas telas novas.


## Ecos de Verden (expansão, etapa 1) — fatia vertical: "O Incidente da Câmara de Areia" (Marie × Trinity)
- Menu principal: **ECOS DE VERDEN** (2ª opção; agora 10 entradas). Tela própria: contexto, retratos, escolha do lado (Marie ou Trinity), **Histórica** ou **Realidade alternativa**, dificuldade da IA e progresso salvo.
- Dados em `Game/Data/Echoes.json`; cada trecho tem **proveniência**: `C` canônico (Prelúdio & Agouro, cap. 14 e 15), `A` adaptação de jogo, `P` pendente de definição. Falas da introdução e do evento são as do livro; nada de fala/habilidade inventada marcada como canônica.
- Lógica pura em `Game/Modes/EchoRun.gd` (fases título → diálogo → luta ⇄ cenas → final; objetivos; pisos de vida; avanço por tempo; salvamento em `user://echoes.json`). Apresentação em `Game/UI/EchoOverlay.gd` + `FightScene3D` (`_echo_*`).
- Cena histórica: espada de Trinity se parte aos 70% de vida (some da mão, fragmentos caem; dano dela -30% [A]); aos 30% a névoa a prende na parede (suspensa, com Marie lendo a carta, falas do livro); soco de névoa de Marie **rompe a parede de verdade** (`Stage3D.break_wall`) e Trinity é arremessada; cartão final com objetivos. Pisos de vida impedem outro resultado; se o jogador não conduz, o Eco avança por tempo ("O ECO SE RECOMPÕE").
- Realidade alternativa: só a quebra da espada permanece; sem pisos, K.O. livre; cartão final **marcado "A DEFINIR"** (o que acontece depois não é canônico).
- Arena nova `camara_areia` (somente Ecos; não entra na Torre/seleção normal).
- Motor: `FighterLogic.dmg_out_mult` (1.0 por padrão, sem efeito fora dos Ecos).
- **Pendente [P]**: modelo da espada antiga de Trinity (usa a atual), Gabe (sem modelo, não aparece), outros Ecos, vozes/música.
- Testes: `Tests/echo_test.gd` (39); `Tests/echo_shots.gd` captura a cena real.
- Não testado: Godot 4.7.2, som, mouse/controle na tela de Ecos além do básico, jogo humano completo (capturas aceleram o dano).

## Expansão de combate (etapa 2, parcial): esquiva perfeita, clash, clash de ultimates, dano visual, música dinâmica
- **Esquiva Perfeita** (`FightSim._perfect_dodge`): dash nos 9 primeiros quadros contra golpe de contato (não agarrão, não ultimate, não inesquivável) faz o golpe passar. Recompensa: +12 de medidor e **+25% de dano por 2,5 s** (`perfect_left`); recarga de ~1,2 s. Câmera lenta curta, anel dourado, aviso e faíscas douradas enquanto o bônus dura.
- **Clash de golpes** (`_clash`): dois golpes de dano ≥ 80 (pesados) que se encontram no mesmo quadro anulam-se; ambos recuam, sem dano, +8 de medidor. Leve/médio e pesado×leve seguem a troca normal.
- **Clash de ultimates**: duas ultimates no mesmo quadro cancelam-se (sem cena, sem dano; recuo longo).
- **Dano visual progressivo** (`DamageFx` + `Game/Shaders/damage_overlay.gdshader`): abaixo de 70% de vida o corpo ganha manchas, arranhões e sujeira presos ao modelo; cresce até a vida zero.
- **Música dinâmica** (`MusicDirector` + `Game/Data/Music.json`): camadas calma/tensa/clímax/ultimate (andamento e volume suavizados em `GameAudio.tune`); trilhas por situação, personagem e arena (prioridade nessa ordem) já configuráveis; arquivo ausente cai no padrão. Hoje só existe `fight_1.mp3`, então só a intensidade (andamento/volume) é audível.
- Testes: `Tests/combat_plus_test.gd` (51); `Tests/combat_shots.gd` captura (arg 0 esquiva, 1 clash, 2 ult clash, 3 dano; um estágio por execução).
- `Tests/run_tests.gd`: a verificação "dash pode ser atingido" agora aceita a esquiva perfeita como resultado válido (mudança de regra intencional).
- **Ainda não feito nesta etapa**: interações/destruição de cenário além da parede dos Ecos e dos adereços já existentes; finalizações contextuais; dano visual de roupa rasgada/sangue por zona; não testado em 4.7.2, sem áudio real, sem teste humano de equilíbrio (a esquiva perfeita e o clash precisam de sensação de jogo).

## Expansão de combate (etapa 2, complemento): prensa na parede, finalização contextual e correções
- **Prensa na parede** (`FightSim._wall_splat`): golpe de dano ≥ 70 que empurra o rival contra a borda do palco (±0,2) o esmaga: +35 de dano (nunca letal), +14 quadros de stun, +6 de medidor para quem bateu; 1x por combo. A cena reage (hitstop, tremor, poeira, adereços do cenário via `arena.on_hit`, aviso "PRENSA NA PAREDE").
- **Finalização contextual** (`Game/Combat/FinisherContext.gd`): a escolha entre as 2 finalizações do personagem agora depende da situação do K.O. (rival no ar → `neutral`; no chão → `down`); selos exibidos no "K.O." (ENCURRALADO, CONTRA-ATAQUE PERFEITO, IMPECÁVEL, ÚLTIMO SUSPIRO, NO AR). Rival encurralado também faz o cenário reagir. **Não há finalizações novas**: só as já existentes são escolhidas por contexto.
- **Correção (bug antigo)**: a câmera da finalização usava posições zeradas porque o evento `ult_start` se perdia quando a finalização começa fora de `sim.tick`; fora do centro do palco a cena aparecia vazia e sem os efeitos de carga. Agora o evento é tratado na hora.
- **Correção (bug antigo)**: o limite horizontal da câmera era ±3,0 com palco de ±7,0; quem encostava na borda saía do quadro. Agora ±4,1.
- Testes: `combat_plus_test` 58. Capturas: `Tests/combat_shots.gd` (4 = prensa, 5 = finalização, 5 c = finalização no centro).
- Não verificado: os selos do "K.O." em tela (a legenda só aparece no nível de texto ≥ 2 do HUD e não apareceu na captura); outros personagens além de Marie × Trinity; sensação de jogo dos valores.

## Vida útil: Perfil, Conquistas e Desafio Diário
- **Perfil** (`Game/Core/Profile.gd`, `user://profile.json`): XP por partida (vitória, esquiva perfeita, clash, prensa na parede, rodada perfeita, virada, vitória com modificador), níveis com títulos, histórico das últimas 30 partidas.
- **Conquistas** (`Game/Data/Achievements.json`): 30+ metas com progresso. Valores de XP e metas são **[O]** (originais, sem canon) e precisam de balanceamento por jogo real.
- **Modificadores** (`Game/Data/Mutators.json`, `Game/Combat/Mutators.gd`): Titãs, Vidro, Sede de Sangue, Ult Livre, Reflexo. Aplicados em `_new_round`; aviso no round 1.
- **Desafio Diário** (`Game/Modes/DailyChallenge.gd`): adversário, arena, IA e 2 modificadores determinísticos pela data (hash FNV); pontuação, melhor do dia e sequência de dias. Usa a data do sistema.
- Telas: menu principal com 12 itens, DESAFIO DIÁRIO e PERFIL; cartão de resultado compacto com PONTUAÇÃO/SEQUÊNCIA/XP/CONQUISTA.
- Testes: `Tests/profile_test.gd` (63); capturas: `Tests/daily_shots.gd`, `Tests/menu_shots.gd`. Só `versus` humano contra CPU grava perfil (não Ecos/tutorial/CPU×CPU).

## Personalidade dos lutadores (Fase 1, parcial)
- `Game/Data/Personality.json` **[A]**: 6 eventos (provocação, vida baixa, ultimate, esquiva perfeita, combo ≥8, vitória de round) × 8 lutadores × 2–3 falas, ancoradas em Roster/IntroLines; não são canon.
- `Game/Core/Voice.gd`: estrutura de dublagem — coloque `res://Audio/Voice/<personagem>/<evento>_<n>.ogg` e a fala toca junto da legenda, sem mexer em scripts (volume: Opções > Áudio > Volume das vozes).
- Provocação: tecla **T** (J1) / **\\** (J2), só parado, intervalo de 4 s, usa a pose de introdução do personagem; é só apresentação (não altera a simulação).
- Legendas na parte de baixo da luta (respeita Opções > Textos; nível "mínimo" oculta). Tela de vitória mostra também a fala de derrota do adversário.
- Testes: `Tests/personality_test.gd` (62); capturas: `Tests/persona_shots.gd`.
- **Pendente da Fase 1:** reformulação visual restante dos menus; intros/vitórias/derrotas individuais com animação própria (hoje reaproveitam as poses existentes); reações de dano/knockdown; slider de volume de voz.

## Coreografia de introdução e vitória (Fase 1, parcial)
- `Game/Data/IntroSeq.json` **[A]** + `Game/Characters/IntroSeq.gd`: cada lutador tem 3 introduções em sequência (vários clipes em ordem, ritmo próprio: Razor lento, Caesar hesitante, Dan em rajada etc.) e uma vitória em duas etapas. Usa SÓ clipes que já existem em `KinemIQ.MAP` (nenhum clipe ou poder novo); o teste confere que todos existem.
- A variante da intro continua escolhida pelo confronto; a vitória começa depois do fim da luta (após a finalização).
- Limite honesto: são combinações de clipes existentes, não animações novas feitas à mão. Mocap/animação específica por personagem continua **[P]**.
- Testes: `Tests/introseq_test.gd` (280); `run_tests` ajustado (vencedor agora segue a coreografia, não só o clipe "win"). Captura: `Tests/introseq_shots.gd`.

## Torneio dos Reinos (Fase 2)
- `Game/Modes/Tournament.gd`: chave de 4/8 (16 aceito pela lógica), sorteio por semente, humanos em metades opostas, lutas CPU x CPU resolvidas por simulação real (FightSim + FighterAI, melhor de 3), eliminação, "simular o restante", colocação (CAMPEÃO / VICE / ELIMINADO NAS …).
- UI: entrada TORNEIO no menu (agora 13 itens), tela de configuração (participantes, IA, 1 ou 2 jogadores) com Salão dos Campeões; `Game/UI/TournamentCard.gd` mostra a chave, a fase, a luta, eliminação e campeão. Fluxo no `App.gd`.
- Perfil: histórico dos últimos 20 torneios, XP (participação + vitórias + título/vice) e 4 conquistas novas.
- Pendente do briefing: torneio personalizado completo (escolher os participantes, melhor de N), ranking/temporadas, apresentação cinematográfica com câmera 3D de cada fase (hoje é cartão 2D), prêmios cosméticos.
- Testes: `tournament_test` (20), `tournament_flow_test` (20, perfil em arquivo temporário). Capturas: `tournament_shots.gd`.

## Transição física entre rounds
- Antes: ao fim do round a cena recriava a simulação e os lutadores apareciam instantaneamente nas posições iniciais. Agora (`Game/Combat/RoundTransition.gd`, dados em `Game/Data/RoundReset.json` **[A]**): com a simulação congelada, o derrotado fica no chão, se levanta (estado GETUP real, clipe de levantar existente) e os dois CAMINHAM (estado WALK real, velocidade de caminhada do próprio personagem, animação de andar para frente/trás conforme o sentido) até as posições iniciais, sem cruzar e sem se aproximar além de 0,95; depois fazem a preparação (clipe de introdução do personagem) e o round seguinte começa com a apresentação habitual.
- Lados preservados: se o jogador 0 terminou à direita, o próximo round começa com ele à direita (nada de cruzar). Empate, duplo K.O. e vitória por tempo (derrotado de pé) são tratados. Vida, placar, combos e estatísticas não mudam durante a transição; o placar na tela só atualiza quando os lutadores chegam.
- Personalidade: atraso para levantar, velocidade de levantar, ritmo de caminhada (vencedor e derrotado separados) e pausa de recomposição próprios dos 8 (Dan rápido, Caesar demora, Razor lento, Lena respira, Hethepheres recua devagar etc.).
- Treino e Ecos mantêm o comportamento anterior. Partida decisiva (resultado final) não tem transição.
- Testes: `Tests/round_transition_test.gd` (397; unidade + cena), `Tests/round_match_test.gd -- <0..3>` (partida CPU x CPU completa, uma dupla por processo, roda à parte). Captura: `Tests/transition_shots.gd`.
- Limite: não há clipe novo de "cansaço"/"irritação"; a personalidade vem de tempos e escolha de clipes existentes.

## Parte 13 — Expansão ambiental: Karamarraw — Praia dos Esqueletos (patch_arena_karamarraw)
- Arena nova `karamarraw` (Stage3D theme + Arenas.json, selecionável no menu). **[A] adaptação visual** de "Prelúdio e Agouro".
- [C] do livro: praia pequena de areia fina cercada por rochas escuras como muralhas; ondas suaves; pôr do sol vermelho/roxo; mata de árvores colossais retorcidas com raízes expostas; esqueletos vestidos; manchas de sangue e marcas de projétil em troncos; pingente naval de Jord; nenhum ser vivo; rio termina em grande cachoeira.
- [A]/[O]: posição da cachoeira, composição das rochas, número/posição dos esqueletos.
- Eventos exclusivos (só visuais): rajada de areia (também agita panos dos esqueletos e a mata), onda que arrebenta com respingos, "silêncio da mata" (balanço para, luz pálida). Interação: nuvens de areia nos golpes e marcas de impacto acumuladas (máx. 10).
- Testes: menu 24, echo 39, run_tests 234 OK; partida CPU×CPU headless passou por transição de round na arena. NÃO testado: Godot 4.7.2, jogo humano, áudio ambiente (ainda não implementado), intro cinematográfica da arena, variações de horário/clima, opções de qualidade.
- Capturas: Tests/karamarraw_shots.gd.

- Karamarraw v2 (a pedido: "muito simples"): arena refeita como módulo próprio `Game/Arenas/Karamarraw.gd` (Stage3D só delega). Rochas e árvores procedurais (ruído), areia texturizada com ondulações do vento, mar/céu/nuvens/sol por shader (brilho do sol na água, espuma animada), cachoeira animada, raios de luz, esqueletos com costelas/ossos/roupa/arma, pingente de Jord, parâmetro `quality` (0-2) para reduzir peças. Ainda sem áudio, intro da arena, horário/clima. Árvores ainda são troncos simples (sem folhagem texturizada).
- Karamarraw v3: folhagem em MultiMesh com shader de vento (reage à rajada), mapas de normais em areia/rochas/cascas, rim light do sol, poças de maré que refletem o céu, madeira à deriva, algas, mastro com pano rasgado [A], raios de sol em leque, poeira suspensa, rajada com partículas visíveis. Ainda sem áudio, intro de arena, horário/clima, LOD por distância.

## Parte 13 — arena 2: Topo dos Muros do Horror (patch_arenas_karamarraw_muros)
- Refatoração: `Game/Arenas/ArenaKit.gd` (helpers/texturas procedurais comuns) + arenas modulares (`th["module"]` na Stage3D): Karamarraw.gd e MurosHorror.gd. Hooks: build/post_build/tick/on_hit (+ on_ult opcional). `no_grid` esconde a grade do chão.
- Muros do Horror: **[C]** pedra negra, torres altas, noite de tempestade com relâmpagos, lua encoberta, trovões, chuva, tochas de chamas esverdeadas (Prelúdio e Agouro cap. 28/29/44). **[A/O]** passarela do topo, parapeito, estandartes sem brasão, porta da torre, cidade pobre ao fundo. Sem soldados/NPCs.
- Eventos exclusivos (≥3): raio (flash em céu/luz/poças + raio desenhado), tempestade que se intensifica (chuva, vento, névoa), rajada que apaga e reacende as chamas, bandeira arrancada pelo vento (1x por luta). Sinal `arena_event(name)` para áudio futuro.
- Interação: poeira e rachaduras acumuladas na laje (máx. 8), ondas na poça em golpe forte.
- Testes: menu 24, echo 39, run_tests 234; luta CPU×CPU completa até round 2 em ambas as arenas. NÃO testado: Godot 4.7.2, jogo humano, GPU real, áudio ambiente (não implementado), intro da arena, variações horário/clima, LOD.

## Parte 13 — arena 3: Deserto Yettus — Minas de Flerin (patch_arena_yettus)
- Arena `yettus` (Game/Arenas/Yettus.gd, módulo sobre ArenaKit). **[C]** areia e enormes rochas sedimentares, dunas como ondas, sol escaldante, muralhas de Flerin ao longe, minas com cabanas/estruturas rústicas, entrada colapsada por imensas rochas, trabalhadores como sombras sob o sol. **[A/O]** composição, carrinho/trilhos, caixas, barris, cactos, arbustos, andaime. Só variante "dia" (noite fria = pendente).
- Rochas sedimentares por shader de camadas (cores por faixa de altura). Eventos: tempestade de areia, desabamento na mina, redemoinho de poeira, rajada nos toldos; sinal `arena_event`. Interação: caixas/barris de madeira se quebram com golpe forte, poeira, marcas na areia.
- Correção: faixa escura de chão (laje `darkened` da Stage3D) aparecia atrás da praia/deserto; planos de fundo subidos a y=0.006 (Karamarraw também).
- Testes: menu 24, echo 39, run_tests 234; luta CPU×CPU até o round 2. NÃO testado: Godot 4.7.2, jogo humano, GPU real; sem áudio, sem variante noturna, sem trabalhadores animados de verdade (só silhuetas andando), sem miragem (removida: shader de tela renderizava cinza).

## Parte 13 — arena 4: Floresta Gron — Clareira dos Haddock (patch_arena_gron)
- Arena `gron` (Game/Arenas/Gron.gd). **[C]** copas que bloqueiam a lua, chão úmido, arco natural de árvores imensas na entrada da clareira, folhas de brilho suave, fogueira de chamas esverdeadas, tribo Haddock dançando, dálias do norte sensíveis a auras ruins. **[A/O]** composição, lanternas, toras, esporos luminosos, reação das dálias aos golpes. Haddock só como silhuetas distantes. Só variante noturna (entardecer = pendente).
- Kit: árvores/folhagem (`_tree`, `_build_foliage`, FOLIAGE_SHADER com brilho) e RAY_SHADER movidos para ArenaKit.gd (Karamarraw e Gron compartilham).
- Eventos: onda de brilho nas folhas, vento nas copas (folhas luminosas caem), neblina rasteira, fogueira estala (faíscas + clarão). Golpe forte: dálias fecham (reabrem em 6 s), folhas caem, buracos de pisada.
- Testes: menu 24, echo 39, run_tests 234; luta CPU×CPU até o round 2 em Gron. NÃO testado: Godot 4.7.2, jogo humano, GPU real; sem áudio, sem intro de arena, sem variante entardecer, chamas ainda são geometria simples.

## Parte 13 — arena 5: Templo Yak — Montainezz (patch_arena_montainezz)
- Arena `montainezz` (Game/Arenas/Montainezz.gd). **[C]** montanhas nevadas de Montainezz, Casa da Paz entre nuvens, ipês rosas, monges em meditação, silêncio; Templo Yak com esculturas de pedra, vitrais que filtram o sol em padrões no piso, fontes de água, paredes com runas que brilham. **[A/O]** mármore (livro diz pedra), planta do salão, abertura central, colunas, velas, urnas, procissão. Monges só silhuetas. Só amanhecer.
- Vitrais por shader, luz colorida no piso, runas em MultiMesh com onda de brilho, neve por shader, fontes animadas. Eventos: luz dos vitrais (nuvem cobre/libera o sol), pulso das runas, rajada de neve (velas/lanternas oscilam), procissão de monges. Golpe forte: lascas no piso, urnas de barro se quebram.
- Removido `var quality` duplicado de Yettus/MurosHorror (agora vem do ArenaKit).
- Testes: menu 24, echo 39, run_tests 234; CPU×CPU até o round 2 em Montainezz. NÃO testado: Godot 4.7.2, jogo humano, GPU real; sem áudio (sino/eco), sem intro de arena, sem variantes entardecer/noite; vitrais ainda em grade de quadrados (sem figuras), monges são cones.

## Parte 13 — Catálogo visual de arenas (patch após patch_arena_montainezz)
- Miniaturas reais (capturas da própria cena 3D, sem HUD, 340x191) em Assets/Arenas/: karamarraw, muros_horror, yettus, gron, montainezz (+ camara_areia, arena echo_only).
- Seleção de arena: 8 cartões por linha (ARENA_PER), nome curto no cartão, título + subtítulo no painel, navegação ↑↓ usa ARENA_PER.
- Testes: run_tests 234, menu_test 24 (o "Parameter m is null" no stderr já existia antes), echo_test 39. Captura real da tela conferida (Godot 4.3, render por software).
- NÃO testado: Godot 4.7.2, GPU real, jogo humano, controle/gamepad na grade nova.

## Parte 13 — Áudio ambiente por arena (patch após patch_arena_catalogo)
- Game/Arenas/AmbientBed.gd: camadas contínuas SINTETIZADAS em código (vento, deserto, chuva, mar, fogo, água, grilos) + sons avulsos (trovão, desabamento, estalo, sino de vitral/runa). Espacializadas (AudioStreamPlayer3D nas posições reais: braseiros, fogueira, fontes), laço sem emenda, cache por tipo (~1,3 s de síntese no total, uma vez).
- Reage ao sinal arena_event de cada módulo (Karamarraw ganhou "rajada"/"onda") e recua ~4 dB em golpe forte. Camadas em -16 a -31 dB: abaixo de golpes/vozes.
- Karamarraw só tem mar e vento: canon "nenhum ser vivo" [C], sem grilos/pássaros.
- Opção nova "Volume do ambiente" (Opções > Áudio; mínimo = MUDO), salva em user://verden.cfg, lida ao vivo.
- Testes: Tests/ambient_test.gd (39 verificações estruturais), run_tests 234, menu_test 24, echo_test 39, luta completa em muros e karamarraw (round 1→2).
- NÃO testado: como SOA (ninguém ouviu; níveis/timbres são palpite), Godot 4.7.2, jogo humano, espacialização em fones/alto-falantes reais. Sons sintéticos simples: podem soar artificiais; trocar por gravações reais depois é só trocar o stream.

## Parte 13 — Intro cinematográfica da arena (patch após patch_arena_audio_ambiente)
- Cada módulo (Karamarraw, Muros, Yettus, Gron, Montainezz) tem câmera de apresentação própria (intro_a → intro_b, via ArenaKit.intro_cam) revelando seu elemento marcante, e um "beat" (intro_beat) que dispara o evento-assinatura da arena durante o plano geral (raio, rajada/onda, redemoinho, brilho/vento, vitrais/runas) — o áudio ambiente reage pelo mesmo sinal arena_event.
- Legenda da arena na intro: primeira frase da descrição de Arenas.json (Stage3D.arena_blurb), junto do título; depois seguem os cartões dos lutadores como antes. Arenas antigas mantêm o plano geral anterior.
- Testes: run_tests 234, menu_test 24, echo_test 39, round_transition 397, introseq 280, ambient 39; luta completa em Montainezz (round 1→2). Capturas reais da intro (Tests/arena_intro_shots.gd) das 5 arenas.
- NÃO testado: Godot 4.7.2, GPU real, olho humano (ritmo/duração do plano), áudio da intro. O evento-assinatura pode não aparecer nos quadros amostrados.

## Parte 13 — Qualidade dos cenários e LOD (patch após patch_arena_intro)
- Opção "Qualidade dos cenários" (Opções > Vídeo): BAIXA/MÉDIA/ALTA (user://verden.cfg "arena_q"; VERDEN_ARENAQ força em testes). Antes o campo quality do kit nunca era ligado à opção: agora Stage3D.load_quality() define module.quality antes do build.
- Efeito: menos folhas, chuva, neve, areia, runas e partículas (ex.: Gron 1522→810 instâncias, Karamarraw 846→452, Yettus 140→60 riscos, Muros 320→160). BAIXA também anima o módulo à metade da frequência (LOD de animação). Vale na próxima luta.
- Testes: Tests/arena_quality_test.gd (25), run_tests 234, menu_test 24, ambient 39; luta completa em Gron com qualidade baixa. Captura real de Gron e Karamarraw em BAIXA.
- NÃO medido: FPS em GPU real (só software GL), consumo em máquina fraca, LOD geométrico de malhas (só contagem de partículas e frequência de animação).

## Parte 13 — Arena 6: Rodi — Canais ao Alvorecer (patch após patch_arena_qualidade)
- Fonte: "Prelúdio e Agouro", chegada a Rodi [C]: cidade sobre canais com ruas líquidas refletindo fachadas coloridas e janelas adormecidas, lamparinas em varais de ferro, gôndolas em estacas, pontezinha de madeira, taverna acesa com velho de cachimbo na entrada, céu clareando para o alvorecer, silêncio; encapuzados de túnica escura que perambulam pelas margens [C]. Cais de pedra onde se luta, cores/composição, reflexos e eventos [A/O]. Localização da cidade [P] (o livro só dá a trilha pelas dunas; nada do entorno é mostrado).
- Game/Arenas/Rodi.gd (módulo): água com shader (ondulação, anel no golpe, tom de alvorecer), 9–10 fachadas com reboco/umidade, janelas (poucas acesas) com brilho e reflexo, telhados, taverna com porta/placa/luz, velho de cachimbo (silhueta) e fumaça, ponte de madeira, 3 gôndolas que boiam, varais com lamparinas que balançam, postes com luz, barris, estrelas que somem.
- Eventos exclusivos: alvorecer (céu/luz/fachadas clareiam e voltam), brisa (varais balançam), encapuzados cruzam a margem distante, a porta da taverna range e a luz invade o cais. Interação: anel na água no golpe, gôndolas balançam com golpe forte, lamparinas balançam, lascas no cais (máx. 8), poeira.
- Integração: THEMES/Arenas.json (17 arenas; 16 visíveis), miniatura real, intro própria (câmera baixa pelos varais/taverna + beat de alvorecer), áudio ambiente (água, vento leve, fogo da taverna; brisa/taverna/alvorecer reagem), qualidade 0–2 (menos estrelas e lamparinas).
- Legenda da intro agora cortada em uma linha (Stage3D.arena_blurb).
- Testes: luta completa round 1→2, arena_quality_test 30, ambient_test 43, menu_test 24, run_tests 234, echo_test 39; capturas reais (normal, evento, intro).
- NÃO testado: Godot 4.7.2, GPU real, jogo humano, som. Limitações: ponte vista de frente parece escada, velho é silhueta simples, gôndolas simples, reflexos são faixas aditivas (não reflexo real), só variante de alvorecer.

## Correção — Muros do Horror aparecia vazio no teste do usuário (Godot 4.7.2)
- Sintoma (print do usuário): só céu em degradê, faixa roxa e chão liso; nada do módulo (sem lua, nuvens, torres, chuva). No Godot 4.3 aqui o Muros renderiza completo (captura conferida) e arena_load_test passa para as 6 arenas.
- Hipóteses (não confirmadas — não tenho a Godot 4.7.2: o download foi negado pelo ambiente): (a) arquivos de patches aplicados fora de ordem/faltando (ex.: MurosHorror.gd antigo ainda declara `var quality`, que passou a existir no ArenaKit → erro de parse e módulo vazio); (b) incompatibilidade de script na 4.7.2 que a 4.3 aceita.
- Endurecimento: Stage3D agora detecta módulo que não carrega, grava push_error claro e escreve um aviso na própria arena (antes falhava calado); AmbientBed também protegido. Novo Tests/arena_load_test.gd: roda na Godot do usuário e diz exatamente qual arquivo não compila/construiu.
- Entregue pacote cumulativo (todos os arquivos de arena desde Karamarraw v3) para eliminar mistura de versões.

## Parte 13 — Variantes de hora do dia/clima (1ª: Yettus à NOITE)
- Mecanismo: Stage3D.VARIANTS (por arena: paleta "th" sobrescrita + `variant` repassado ao módulo), Stage3D.variant_options(id); Menu: tecla [Alt]/Y na seleção de arena alterna a variante da arena selecionada (chip "◐ NOITE [ALT] alternar" no painel, dica na barra); cfg "arena_variant" → App.gd → FightScene3D.arena_variant → Stage3D.setup(id, variant).
- Yettus NOITE: céu noturno, lua e véu frio no horizonte, estrelas, luz de lua, areia sem emissão, trabalhadores ausentes ([C] trabalham sob o sol), fogueira do acampamento e tochas nos esteios da mina (luz tremulante, só visual). Eventos (tempestade de areia, desabamento, redemoinho, rajada) continuam.
- Testes: arena_load_test OK, menu_test 24, run_tests 234, arena_quality_test 30, echo_test 39, luta completa em Yettus noite (round 1→2). Capturas reais do menu e da arena.
- NÃO feito: miniatura da variante na grade (mostra a padrão), variantes das outras arenas, áudio específico da noite (grilos etc.). NÃO testado: Godot 4.7.2, GPU real, jogo humano.
- retratos de Trinity e Dan regenerados do modelo 3D (Tests/portrait_capture.gd: trinity 1.58 1.4 18; dan 1.72 1.4 18); arte conceitual preservada em Portrait/concept.png

## Estilo MK — Fatia 1: intro em close Trinity × Dan (2026-11-25)
- Novo: Game/Data/IntroCut.json (planos por confronto), Game/Combat/IntroCut.gd (diretor), FighterView3D.head_pos() + ctx "intro_clip", FightScene3D._cut_camera/_cut_off (câmera no osso Head, luz key/rim coloridas, fundo escuro, brasas), FightOverlay._draw_cut (nome + fala legendada).
- Planos: close Trinity (125 qd) → close Dan (125) → plano aberto dos dois com flash leve (95). Duração da intro = 110 + 345 + 70. Confrontos sem cutscene mantêm os cartões antigos.
- Falas = [A] rascunho (as duas já estavam em IntroLines.json); aguardam aprovação.
- Testes: introcut_test 138 ok; run_tests 234, introseq 280, round_transition 397, menu 24, echo 39. Capturas: Tests/introcut_shots.gd.
- NÃO testado: GPU real / Godot 4.7.2 / áudio / jogo humano. Limites: clipes existentes (Trinity inclina a cabeça no clipe intro_0), sem animação nova de rosto/boca, partículas simples.

## Rostos animados — piloto Trinity (2026-11-26)
- Diagnóstico: modelos sem blendshapes/ossos de rosto; UV picotado (≈2 500 ilhas). Solução: **região de rosto limpa no atlas** (Tools/Audit/face_chart.py: projeção frontal da camada de pele mais ao fundo — a pele que a franja esconde —, atlas 2048×3200, vértices de rosto marcados com COLOR_0.r=1), **variantes de olho/boca** (Tools/Audit/face_paint.py: olho meio fechado e fechado por *deformação da própria textura*; bocas A/B/O) e **troca em tempo real no toon.gdshader** (uniforms face_*; face_on=0 = nada muda).
- Game/Characters/FaceAnim.gd: piscar automático, olhar pesado (glare), fala por texto (vogais → A/B/O), formato de boca manual. Dados em Assets/Characters/<id>/Face/rig.json (sem rig = sem efeito).
- FighterView3D: cria FaceAnim; `_head_look` vira a cabeça para a câmera nos closes; ctx intro_speak/intro_glare/intro_look vindos da FightScene3D.
- Originais preservados: trinity.glb.orig, trinity_albedo.png.orig / .jpg.orig (as ferramentas sempre partem deles).
- Testes: Tests/face_test.gd (11), introcut_test (139), run_tests 234, introseq 280, round_transition 397, menu 24, echo 39.
- Limites: só a Trinity tem rig; fala não tem áudio; olho fechado é um quadro curto de piscada (aceitável a 0,16 s, não para pose parada); linhas pretas do contorno do cabelo cruzam o rosto (já existiam); sem 4.7.2/GPU real/jogo humano.
- Próximos: Dan, Marie, Lena, Hethepheres, Penelope (olhos+boca), Caesar e Razor (só boca; olhos cobertos).

## Rosto animado — todos os personagens (fatia 2)
- Rig de rosto (piscar, olhar pesado, boca por vogal/texto) aplicado a Dan, Marie, Lena, Hethepheres, Penelope (olhos+boca) e Caesar, Razor (só boca; olhos escondidos por franja/chapéu).
- Pipeline: `Tools/Audit/face_geo.py` (picos em `Tools/Face/regions.json` → malha) → `face_auto.py` (gráfico em 2 camadas: olhos pela camada de trás, boca/queixo pela da frente; proposta + overlay) → `face_paint.py` → `face_install.sh` (faz backup `.orig`). Backups originais: `*.glb.orig`, `*_albedo.png/.jpg.orig` em cada personagem.
- Posições de olhos/boca de 6 dos 7 foram propostas automaticamente e conferidas só em capturas estáticas (`Tools/Audit/face_states.gd`); ajustes manuais: Hethepheres e Caesar (boca +), Marie (linha de emenda). **Não testado em partida real nem em movimento**; Caesar/Razor sem olhos, e olho direito de Dan parcialmente coberto pelo contorno (pré-existente).
- Testes: `face_test` 81/81.

## Hethepheres — rosto estilizado
- O rosto fotográfico foi reestilizado no gráfico limpo (`Tools/Audit/face_style.py`, chamado por `face_paint.py` via `STYLE`): pele chapada com sombra suave, bigode e lábios chapados, sobrancelhas e olhos pintados no estilo do elenco. Sem ficha de referência (o usuário autorizou seguir o estilo dos outros). Backup: `hethepheres_albedo.*.orig`. Geometria inalterada.
- Marie: pele estourada corrigida (ganho por canal na metade de baixo do rosto, `TONE` em face_paint.py). Só textura; backup .orig.

## Cabelo longo da Penelope balança
- `ClothRig.apply_hair`: 3 cadeias `HairR<k>_1..4` (filhas de Head) criadas em tempo de carga; os vértices do cabelo de TRÁS (z atrás da cabeça, abaixo da cabeça, cor rosa da textura) passam a ser pesados nelas, com mistura suave para a raiz. Mechas da frente ficam rígidas (puxá-las para trás esticava a malha). `ClothSim` simula as cadeias (inércia ao correr/pular). Só apresentação.
- Teste: `Tests/hair_check.gd` (OK) e captura da corrida (`Tests/cloth_check.gd`); run_tests 234/234. NÃO visto em partida real; a captura mostra mechas finas esticadas no meio do cabelo quando ele voa para trás. Parâmetros em `ClothRig.HAIR` (k, drag, cone).

## MK fatia 2 — peso do KO
- No KO (não por tempo): câmera lenta (80 quadros), hit-stop extra de 9, anel de choque + faíscas + estilhaços no derrotado e a câmera de luta se aproxima do derrotado por ~1,5 s e volta (`FightScene3D._ko_moment`, `_ko_cam_weight`). Só apresentação; os eventos de finalização/ultimate (`sim.cine`) mantêm a própria câmera.
- Capturas: `Tests/ko_shots.gd` (Trinity × Dan, cemitério; HP do Dan zerado à força, por isso ele fica de pé). Testes: run_tests 234, round_transition 420, hitfeel 18, introseq 280. NÃO validado no feeling real nem com queda/animação de KO verdadeira.

## MK fatia 3 — câmera de luta
- Câmera de luta um pouco mais próxima (distância mínima 7.4→7.0, folga 3.4→3.2) e **plongée de derrubada**: enquanto alguém está caído/levantando (`S.DOWN`/`S.GETUP`), a câmera sobe ~0,4 m, olha para baixo e se inclina para o caído (`cam_dive`, suavizado). Zoom em golpes fortes já existia (HitFeel). Só apresentação.
- Captura `Tests/dive_shots.gd` (estado forçado). Testes: 234 / 420 / 18 / 280. NÃO validado jogando; o ajuste de distância mexe no enquadramento de todas as lutas, então vale conferir se ninguém sai do quadro nas bordas.

## MK fatia 4 — intro em close para TODOS os confrontos
- `IntroCut.default_shots`: qualquer par dos 8 lutadores (56 ordens) ganha a intro em close (rosto A → rosto B → plano duplo) com luz de contorno/brasas na cor de destaque de cada lutador (paleta de `MenuKit.accent`) e a fala de `IntroLines.json` (as mesmas [A] de antes — nada novo inventado). `IntroCut.json` continua mandando onde há roteiro próprio (Trinity × Dan). Altura do olho por lutador em `IntroCut.EYE_UP` (ajustada por captura de 6 pares).
- `FightOverlay._draw_cut`: falas longas quebram em até 2 linhas; sem fala (alguns pares, ex. Lena × Caesar) não desenha aspas vazias.
- Testes: introcut 756 (inclui os 56 pares), run_tests 234, round_transition 420, introseq 280, menu 24. Capturas de Marie×Lena, Hethepheres×Caesar, Razor×Penelope, Lena×Caesar; os demais pares não foram vistos. NÃO jogado; o framing do rosto pode precisar de ajuste fino por par (ex.: Lena e Caesar, cabelo cobre os olhos).
- VFX elemental no corpo (fogo na mão etc.) NÃO feito: precisa da lista de poderes canônicos por lutador; só há cor + brasas.

## MK fatia 5 — close de vitória
- Ao fim da luta (não nos Ecos), antes do painel de resultado: close de ~2,3 s no rosto do vencedor (contra-plongée leve, fundo escuro, luz de contorno na cor dele, brasas), faixas de cinema, nome e a fala de vitória [A] legendados, olhar firme e boca sincronizada com a fala. Enter pula o close. O painel de resultado e o menu só aceitam comandos depois (`FightScene3D.VICTORY_CLOSE`, `result_gate()`; `IntroCut.victory_shot`).
- Captura `Tests/victory_shots.gd` (Trinity vence Dan). Testes: run_tests 234, round_transition 420, personality 62, profile 63, tournament_flow 20, echo 39, introcut 756, tower_flow sem falhas. Só Trinity × Dan vista; NÃO jogado. Cena de finalização (fatality-like) segue com as cinemáticas existentes.

## MK fatia 6 — efeito de corpo nos closes (a partir do livro)
- Leitura por trechos do livro (agentes de pesquisa) → `GDD/References/Powers-Reference.md` atualizado com citações/linhas. `IntroCut.FX`: cada lutador tem faíscas + névoa/vapor conforme o canon ([A] só a forma visual): Trinity gotas de água; Dan vapor dos cilindros; Marie névoa carmesim; Lena luz lilás + fumaça do chi; Hethephéres faíscas douradas da runa; Caesar luz dourada; Razor aura negra; Penélope aura rosada + névoa. Usado nas intros em close e no close de vitória (`FightScene3D._cut_body_fx`).
- Não feito: brilho dos olhos de Razor (vermelho) e Penélope (verde) e efeitos nas mãos; transformações de Caesar são mecânica de jogo à parte. Capturas: Razor×Marie, Dan×Penélope, Hethephéres×Lena. Testes: introcut 772, run_tests 234. NÃO jogado.

## Brilho dos olhos (Marie, Penélope)
- `toon.gdshader` (`face_glow`) + `FaceAnim.GLOW`: nas intros/vitória (olhar pesado), os pixels coloridos da íris emitem luz — Marie vermelho ([C] "brilho sinistro" [1356]), Penélope verde-claro ([C] olhos esverdeados brilhando [7377]); some ao piscar. Visto na captura da Marie; na da Penélope a franja cobria os olhos, então NÃO confirmado visualmente. Razor (olhos vermelhos [C]) NÃO feito: o rosto dele não tem gráfico de olhos (chapéu/sombra); precisaria de pintura do olho na textura ou de sprites presos à cabeça. Testes: face_test 81, run_tests 234.

## 28/11 — Brilho dos olhos do Razor
- FaceAnim.EYES3D: dois pontos de luz aditivos presos ao osso Head (Razor não tem gráfico de olhos). Ligam com o olhar pesado (intro/vitória) e somem ao piscar. Cor vermelha [C: aura/olhos vermelhos]. Não testado por humano.

## 28/11 — Título de finalização (FATALITY/BRUTALITY)
- Game/UI/FinTitle.gd: título grande vermelho com faixa escura, entra com tremor e some em 2,5 s; camada própria (o HUD escurece a 25% nas cinemáticas).
- FightScene3D: ao iniciar a finalização, hit-stop 14 quadros, tremor e anel vermelho no alvo. Só apresentação; combate intacto (run_tests 234).
- Não testado por humano. Captura: Trinity × Dan. Falta: pausa/câmera antes da finalização e impacto no golpe final.

## 28/11 — Finalização: close no vencedor e impacto no golpe final
- A finalização começa 2 s após o K.O. (antes 1,2 s): 1 s de dive no derrotado e 1 s de corte seco no rosto do vencedor (victory_shot), sem o banner K.O. por cima.
- Golpe final da finalização: hit-stop 24 quadros, tremor forte, pulso de tela, dois anéis (branco e vermelho) e explosão de faíscas. Só apresentação; run_tests 234.
- Capturado só Trinity × Dan; as outras finalizações não foram vistas. Sem teste humano.
- 28/11: o close do vencedor antes da finalização agora liga o olhar pesado (ctx intro_glare) → brilho dos olhos (Marie/Penélope/Razor). Visto na captura Marie × Razor (olho vermelho aceso). Sem teste humano.

## 28/11 — Falas de intro completas (56 pares)
- Preenchidas as 16 falas que faltavam em Game/Data/IntroLines.json. Todas ADAPTAÇÃO [A], só traços de combate já descritos (aura negra, vapor, chi, runa, espíritos, transformações); aguardam aprovação do autor. introcut_test 772, run_tests 234.

## 28/11 — Abertura profissional e menu principal novo
- Game/UI/BootScreen.gd + App._boot: logo animado, brasas e barra de progresso real (ResourceLoader.load_threaded_request nos 8 modelos, prévias das arenas e música; mínimo 3 s). Em headless ou com VERDEN_NOBOOT=1 pula a abertura (testes).
- Tela de título (screen "title", só na 1ª abertura): logo grande, "PRESSIONE QUALQUER TECLA", dois lutadores ao fundo.
- Menu principal novo (screen "main"): 6 categorias + SAIR numa faixa inferior (Jogar, Aventuras, Treino, Perfil, Galeria, Opções), título grande, texto e lista do que há dentro, um herói 3D por categoria, chip de nível/título do perfil. Substitui a lista vertical de 13 itens (constante MAIN removida; agora HUB).
- Sub-telas de cartões "cards_adv" (Ecos, Torre, Torneio, Desafio diário) e "cards_train" (Tutorial, Treinamento, CPU x CPU); o Voltar de cada modo retorna ao hub de origem (_back_to). VERSUS saiu da lista principal: continua em Jogar > Combate local.
- Testes: menu_test 30, run_tests 234, tournament_flow 20; tower_flow já tinha 5 erros de script antes (process_mode em nó liberado), não causados por esta mudança. Sem teste humano de sensação/navegação com controle.
- 29/11 — Fundo do menu trocado: saiu o cenário 3D com personagem; entrou Game/UI/MenuBackdrop.gd, fundo 2D procedural sem personagens: lua-eclipse com o emblema da categoria gravado e anel rúnico girando, 3 camadas de torres em ruínas em paralaxe, lago negro com reflexo, névoa carmesim, penas e cinzas caindo, onda de acento ao trocar de categoria. Usado em título, menu principal e cartões; a arena 3D fica oculta nessas telas. Capturado (main, título, cartões). Atenção: menu_test não desenha, então um erro de sintaxe no fundo não é pego por ele; conferir por captura (menu_shots).

## Combate — fatia 1: ferimentos novos
- Ferimentos agora são pintados na textura (toon.gdshader: corte, hematoma, arranhões, ralado, respingos), presos à pele/roupa pelo UV do vértice atingido; nunca no remendo do rosto; golpes na cabeça vão para pescoço/ombro.
- WoundLayer reescrito (mesma API); DamageFx não é mais aplicado. Apenas visual.
- Verificado: run_tests 234, hitfeel 18, combat_plus 58, captura de luta. Não testado por humano.

## Combate — fatia 2: impacto
- Clarão branco na vítima (uniform hit_flash no toon.gdshader, via WoundLayer.flash), faíscas em leque na direção do golpe (Vfx3D.dir_sparks), achatar/esticar da vítima durante o hitstop (FighterView3D.squash), câmera lenta curta (12 quadros, reutiliza slow_left) nos golpes de nível 3. Parâmetros em HitFeel (FLASH, SQUASH, SPARKS, SLOW). Só apresentação.
- Verificado: run_tests 234, hitfeel 18, combat_plus 58; capturas mostram o clarão e as faíscas. Squash e câmera lenta não conferidos visualmente; sem playtest humano.

## Acabamento — etapa 1: telas no estilo do menu novo
- MenuKit.panel redesenhado (chapa lisa, barra de acento, sem moldura ornamental); MenuKit.header à esquerda por padrão; botão VOLTAR no canto inferior esquerdo.
- Opções, Perfil, Desafio diário, Ecos e Torneio usam o fundo 2D (MenuBackdrop) em vez do cenário 3D; Galeria com abas no canto superior direito. Seleção e arena mantêm o palco 3D (precisam dos modelos), com o novo painel.
- Verificado por captura: Opções, Galeria, Perfil, Arena. Seleção, Daily, Ecos e Torneio não reconferidos visualmente depois da mudança.

## Acabamento — etapa 2: pausa e estabilidade
- Menu de pausa redesenhado (título grande à esquerda, lista com placa inclinada); a mesma lista estilizada vale para a tela de resultado (botões). Capturada a pausa; o resultado não foi capturado depois da mudança.
- App._fight: corrigido o erro de "process_mode em nó liberado" quando a luta é descartada durante o carregamento; tower_flow_test agora roda sem erros de script.
- Já existiam (não refeitos): Opções completas com salvamento, tutorial, dicas de carregamento, sons de interface, estatísticas na tela de resultado.

## Acabamento — etapa 3: ajustes de áudio na pausa
- Pausa ganhou "Ajustes de áudio" (música, efeitos, vozes; ◄► muda em passos de 10%, grava em user://verden.cfg e vale na hora). Capturado.
- tournament_flow_test passa (20), mas imprime 1 SCRIPT ERROR ("line" em Dictionary, FightScene3D._sync) — não investigado se é anterior; não afeta o resultado do teste.

## Acabamento — etapa 4: estabilidade e transições
- Tests/char_smoke_test.gd: partida CPU x CPU de 5400 quadros por lutador (8 pares rodados em modo headless): nenhum SCRIPT ERROR.
- FightScene3D: result.get("line") (defensivo); tournament_flow_test deixou de imprimir erro (o teste montava um resultado incompleto).
- App._swap: entrada com fade (preto -> transparente, 0,4 s) entre luta, cartões e menus. Não roda em headless, então não foi visto em captura.

## Acabamento — etapa 5: mixagem
- Música abaixa 10 dB na pausa e 5 dB na finalização/resultado (GameAudio.duck_db, suavizado); zera ao sair da luta. Música por tela e por intensidade de luta já existiam (MusicDirector, MUSIC no menu). Não ouvido por humano.

## Profissionalização — primeiro acesso e treino
- Primeiro acesso: ao chegar no menu principal pela primeira vez, aviso "Primeira vez por aqui?" (Fazer o tutorial / Ir ao menu); grava `meta/welcomed` em user://verden.cfg; nunca aparece em headless. Capturado.
- Treino: F9 → "Gravar ação do boneco" (P2 controla, até 15 s) e "Repetir gravação em loop"; indicador na tela; Tests/training_rec_test.gd (7 ok).
- TrainingInfo: a vantagem em quadros ganha rótulo vantagem / seguro / ARRISCADO (heurística de leitura: pior que -3 = arriscado).
- Já existiam (auditado, não refeito): poeira de passos/aterrissagem, combo e dano do combo no HUD, frame data, histórico de comandos, tutorial.
- Não feito: números de dano flutuantes (o combo já mostra dano total); modo história; online.

## Gameplay — defesa avançada e reforços
- Escape de agarrão (AGARRAR até 10 quadros antes do contato; também contra agarrões de especial), quebra-combo (frente + PESADO em combo de 2+ golpes, 50 de medidor, 1 por combo), levantar com opções (segurar para trás = rolar; PESADO = golpe de despertar, 25 de medidor, invulnerável até ficar ativo), especial reforçado (ESPECIAL + MÉDIO, 25 de medidor, +30% dano, +4 hitstun, +3 blockstun).
- IA (FighterAI._extras) usa as quatro mecânicas por nível (fácil não usa quebra-combo/despertar/reforço).
- Ajuda (F5): bloco "Defesa avançada e reforços". Eventos "tech" e "breaker" com efeito e aviso na tela.
- Testes: Tests/defense_test.gd (24 ok); run_tests 234; combat_plus 58; introcut 772.
- Balanceamento: Hethephéres −7% e Penélope/Razor +6%/+5% de dano nos golpes (não ultimates). Trinity não foi alterada porque run_tests fixa os números dela. Matriz CPU×CPU (1 execução determinística por par): Hethephéres 1,42, Lena 1,18, Caesar 1,08, Marie 1,06, Dan 0,96, Penélope 0,87, Razor 0,84, Trinity 0,77 (razão dano causado/sofrido). Ainda desigual: a causa provável é estrutural (defesa/parry da Hethephéres, uso de água pela CPU em Trinity), não só números.
- Não feito: normais com identidade por lutador além dos ajustes acima; lições novas no tutorial para as mecânicas; teste humano.

## Tensão de luta (apresentação)
- Vida baixa (≤22% de qualquer lutador, luta valendo): batimento em dois pulsos (mais rápido quanto menor a vida), pulso de tela e borda vermelha pulsante (FightScene3D._fx_low_hp, FightOverlay). Capturado (versus, 13% de vida).
- Fim de round sem finalização: subtítulo "PERFEITO" (vencedor com vida cheia) ou "NA RAÇA" (vencedor com ≤10%).
- Tests/char_smoke_test.gd: com 5º argumento imprime os eventos mais frequentes por golpe (diagnóstico de equilíbrio).
- Não verificado: o som do batimento (usa hit_heavy grave); PERFEITO/NA RAÇA sem captura.

## Tutorial — lições de defesa e reforço
- Três lições novas (após Especial): Especial reforçado, Escapar de agarrão (o boneco agarra a cada ~110 quadros) e Quebra-combo (o boneco encadeia leve, médio, pesado; o medidor do jogador é mantido em 60+). Tests/tutorial_defense_test.gd (5 ok): confere que o boneco realmente agarra e consegue combo de 2+ golpes.
- Não verificado: a dificuldade de escapar/quebrar no tempo certo em jogo real; nenhuma captura do painel das lições novas.

## Modo Sobrevivência (novo) [O]
- Lutas seguidas sem fim contra a CPU, uma vida só: a primeira derrota encerra a corrida. Adversários em rotação embaralhada (sem repetir em seguida), arena variando, IA sobe de nível (fácil 0–1 vitórias, normal 2–5, difícil 6+).
- Vida carregada entre lutas: a luta seguinte começa com (vida restante + 30%), mínimo 45%, máximo 100%; vale para o 1º round da luta (os rounds seguintes reiniciam como sempre).
- Recorde (`survival_best`) guardado no perfil. Menu: Aventuras → SOBREVIVÊNCIA. Arquivos: Game/Modes/SurvivalRun.gd (lógica), Game/UI/SurvivalCard.gd (telas), App `_surv_*`, FightScene3D `survival`/`carry_hp`.
- Testes: Tests/survival_test.gd (82 ok); menu_test ajustado (8 modos); regressões run_tests 234, tower_flow 16, tournament_flow 20, defense 24, combat_plus 58 sem falhas. Capturas reais dos cartões feitas (Tests/survival_shots.gd).
- NÃO verificado por jogo humano: sensação de dificuldade/recuperação de 30%, progressão de nível da IA, fluxo completo com luta real até o fim.

## Acabamento visual: assinatura de golpe + gradação por arena
- Auditoria: pós-processamento (grade/vinheta/grão/bloom) e close de vitória/KO já existiam; lacunas reais: (1) Caesar, Razor e Penélope usavam o efeito de golpe genérico do Dan; (2) gradação de cor única para todas as arenas.
- Golpe com identidade [A, só visual; cores = acento do lutador]: Caesar = corte dourado + rastro de luz; Razor = névoa/estilhaços violeta + círculo arcano; Penélope = fios prateados-rosa cruzados + brilho de estrela. Código: NewCharFx.ID_PAL/identity_hit, gancho em Vfx3D.impact (hit/heavy) e corte no ataque em FightScene3D.
- Gradação por arena: PostFx.GRADES (tom de sombra/luz, saturação, contraste, vinheta) por id de arena; `PostFx.arena_hint` definido pela cena de luta; menu/galeria seguem o padrão.
- Robustez: guarda `is_instance_valid(audio)` em FightScene3D._physics_process/_exit_tree.
- Verificado: capturas reais dos 3 golpes (Tests/identity_fx_shots.gd) e de 5 arenas (Tests/arena_grade_shots.gd); run_tests 234, hitfeel 18, menu 30, survival 82 ok.
- NÃO verificado: golpes em movimento (só quadros parados), ultimates desses 3, resto das 17 gradações (vi só cemitério, karamarraw, palusfor, gron, flerin — os tons são estimativas [A] e precisam do seu olho).

## Sistema de adicionar personagens (dez/2026)
- `Game/Data/Identity.json` + `Game/Core/CharIdentity.gd`: cor/ult/golpe/intro de cada lutador por DADOS (8 primeiros seguem nas tabelas antigas).
- `Tools/Roster/new_character.py` (esqueleto), `check_character.py` (BLOCKER/WARN), guia em `Documentation/Adicionar-Personagem.md`.
- `Game/Combat/CinematicsGeneric.gd`: ultimates com `cinematic.id` sem coreografia própria usam fallback genérico (teste `cine_generic_test`).
- Próximo: Varhen (modelo em rig, golpes, textos [A]/[O]).

## Varhen (jogável, 1ª versão) — dez/2026
- Modelo rigado (rig_external.py, LANDMARKS "varhen" + `arm_z`), retrato, kit zoner (`Tools/Roster/gen_varhen.py`), Identity vermelho/escarlate, recurso FULGOR no HUD.
- Canônico [C] (livro): varinha, Assalto Vital (agarrão), Fulgor Rubrum (orbe), Fulgor Verdun (onda verde), Guerreiros Espectrais (vórtice negro, 5 espectros), serpente de sangue em chamas, deslocamento rúnico.
- Alinhado ao documento do autor (reenviado): ultimates Tempestade de Verdun & Legião Espectral, Colapso Ósseo, Círculo Divino; confrontos com Dan/Penélope/Trinity/Razor e frases de vitória literais; Assalto Vital drena 50% do dano (campo `drain`). Falta: Elegância Arcana, Purificação Arcana, Esquiva Espectral, despertar próprio, arenas e trajes alternativos.
- Pendente: rosto animado (Face/chart+rig), coreografia própria das ultimates (hoje usam o fallback genérico), SFX próprios, capturas de projéteis.

## Desafios de Combo
- Novo modo no menu (card "DESAFIOS DE COMBO"): luta de treino contra boneco com sequências geradas do grafo de cancelamentos de cada lutador (`Tutorial.create_trials`).
- Cada desafio é validado por simulação antes de entrar (`Tutorial._validate`), então só aparecem combos comprovadamente cumpríveis. Varhen tem menos desafios (heavy lento).
- Correção de motor: cancelamento normal→especial agora funciona (a lista de dados usa "special", mas o código comparava o nome concreto). Afeta todos os lutadores.
- Teste: `Tests/trials_test.gd` (56 ok).

## Varhen: Esquiva Espectral e Purificação Arcana (do documento do autor)
- Esquiva Espectral: segurar para trás no instante exato do golpe de contato (janela de 8 quadros, recarga 90): o golpe passa em falso, Varhen reaparece atrás do atacante, que fica 14 quadros atordoado. Fala "Sem classe alguma...". Dados em `varhen.json` → `spectral`.
- Purificação Arcana: especial + agarrão juntos, 25 de medidor, só dispara se houver efeito negativo (sangramento/queimadura, especiais quebrados, guarda quebrada). Brilho dourado.
- Fulgor Rubrum reforçado (especial + médio) agora queima por 3 s (`ex_burn`).
- Ainda faltam: Guerreiros Espectrais automáticos no Despertar, projéteis duplos no Despertar, trajes e arenas alternativas, face animada, SFX próprio.
- Teste: `Tests/varhen_spectral_test.gd`.

## Varhen: Despertar completo e SFX próprios
- Despertar ("Representante de Merlim"): Rubrum e Verdun saem em projétil duplo (o gêmeo causa 70% do dano), Assalto Vital drena em dobro e os Guerreiros Espectrais surgem sozinhos ao dar o passo (Sp. Passo) e na Esquiva Espectral.
- SFX originais por síntese (`Tools/Audio/synth_varhen_sfx.py`, 11 sons `var_*`), ligados em `CharSfx.PAL["varhen"]`.
- Ainda faltam: face animada, arenas alternativas (Câmara de Arenito, Círculo de Selamento, Praça de Geerd). Trajes alternativos foram dispensados pelo autor por ora.

## Arena: Karamarraw — Círculo de Selamento
- Módulo `Game/Arenas/Selamento.gd` (id `selamento`): planície sombria, círculo de terra queimada com runas que pulsam (evento "pulso"), cinzas à deriva (evento "cinzas"), ossadas, árvores mortas, céu de brasa. Golpes fortes acendem as runas; a ultimate acende o selo todo. Tudo visual.
- Ligada em Stage3D, Arenas.json, AmbientBed, PostFx e nos testes de arena. Captura: `Tests/arena_shots.gd -- <dir> selamento`.
- Pendentes das arenas do documento do Varhen: Câmara de Arenito (Zigurate de Flerin) e Praça de Geerd.

## Varhen: rosto animado
- Rig de rosto (piscar, olhar pesado, fala A/B/O) pelo pipeline padrão: `regions.json`/`geo.json` → `face_auto.py` → `face_paint.py` (com `CLEAN`, nova faixa limpa sob o nariz) → `face_install.sh`. Originais em `*.orig`.
- Conferido só em capturas estáticas (`face_states.gd`); `face_test` 81/81, `check_character` sem WARN. Não testado em movimento na partida real.

## Arenas do documento do Varhen (completas)
- `camara_arenito` (Zigurate de Flerin — Câmara de Arenito): salão de adobe, pilares com runas âmbar, tapeçarias, mesa oval, tochas que avivam (evento "tochas"), feixes de luz com poeira (evento "poeira"), vasos que tombam com golpes fortes.
- `praca_geerd` (Veroogh — Praça de Geerd ao Entardecer): neve caindo, estátuas nevadas, lanternas de chama viva, fachada de O Porco Dourado com janelas acesas; eventos "neve" e "lanternas". A transição para o interior da estalagem ficou de fora.
- Visual mais simples que o Selamento; revisar na SUA Godot (iluminação da Câmara está bem alaranjada).

## Exportação (Windows e Linux)
- `export_presets.cfg` com dois perfis ("Windows" e "Linux"), pacote embutido no executável, sem Tests/Tools/Documentation. Saída em `Build/` (ignorada pelo git). Exportar: `godot --headless --export-release "Windows" Build/Windows/Verden.exe` (precisa dos modelos de exportação 4.3 instalados).
- Achado e corrigido: o ícone da janela e os retratos da tela de carregamento eram lidos do disco (`Image.load_from_file`) e falhavam no jogo exportado. Agora usam `TexUtil.load_tex` (importado ou solto).
- `Tests/export_smoke.gd`: conferência do build exportado (personagens, modelos, retratos, sons). Rodou 29 itens, 0 falhas, num build de depuração com o teste incluído.
- NÃO testado: janela do jogo exportado em máquina real, desempenho, controle, áudio real (esta máquina não tem placa de som).

## Créditos e remapeamento de teclas (Opções)
- Aba CRÉDITOS lê `Game/Data/Credits.json`; a linha "Trilha sonora" está vazia (autoria da música desconhecida) e fica oculta até ser preenchida.
- Aba CONTROLES: 12 ações por jogador (P1/P2) remapeáveis no teclado (↑↓ ação, ◄► jogador, Enter captura, Esc cancela). Conflito troca as teclas entre as ações; F1–F12, Enter e Tab são reservadas. Salvo em `user://keys.cfg`; "Restaurar teclas padrão" volta ao original. A ajuda (F6) mostra as teclas atuais.
- Botões do controle (gamepad) continuam fixos. `Tests/remap_test.gd` 8/8. NÃO testado por pessoa em partida real.

## Energia recarregável (todos os lutadores)
- A barra de ultimate (antes "ULT"/Vestígio, igual para todos) agora é a **barra de energia com nome próprio** por lutador, na cor dele: `Game/Data/Energy.json` (lido por `Game/Core/Energy.gd`). Nomes são ADAPTAÇÃO [A], fáceis de trocar: Trinity CLARIVIDÊNCIA, Dan ENGENHO, Caesar CONVICÇÃO, Hethephéres VIGÍLIA, Lena CENTELHA, Marie CREPÚSCULO, Penélope TRAMA, Razor DOMÍNIO, Varhen RUBRUM. As barras de recurso (Água, Vapor, Chi, Lumina, Fio, Vestígio, Fulgor...) continuam; Lumina/Fio/Vestígio ganharam rótulo e cor.
- **Botão Recarregar** (segurar): P1 `R`, P2 `[`, controle RT; remapeável em Opções > Controles. Parado no chão (sem andar, pular ou agachar), sobe 0,5 de energia por quadro (~3,3 s do vazio ao cheio) e para em 100. Exposto: dano recebido +25% enquanto carrega (`CHARGE_EXPOSED`). Qualquer golpe, andar, pular ou agachar interrompe. A energia é a mesma que paga EX, quebra-combo, despertar e ultimate.
- Apresentação: pose de guarda alta (reaproveita `block_stand`), aura que sobe na cor da energia, anel a cada 24 quadros com som `charge_pulse`, acorde `charge_full` ao encher; HUD mostra "NOME · RECARREGANDO". Sons sintetizados por `Tools/Audio/synth_charge_sfx.py`.
- IA (Normal e Difícil): recarrega quando o rival está longe (>3,6) ou caído, sem projétil em jogo; interrompe se ele se aproxima ou ataca.
- `Tests/charge_test.gd` 44/44 (9 lutadores, nomes únicos, interrupções, +25%, entrada). Conferido em captura real (Varhen). NÃO testado por pessoa; o equilíbrio (taxa e risco) é um palpite para ajustar jogando.

## Duplas (Tag) — fase 1: motor, cena, HUD, IA (menu ainda não)
- Regras escolhidas pelo usuário: **Tag** (um lutador por lado em campo, o parceiro espera no banco), **vida separada, energia compartilhada**.
- `FightSim`: `set_partners(d1, d2)`, `bench[]`, `can_tag(i)`, `team_hp(i)`. Troca manual com o botão Trocar (P1 `P`, P2 `0`, controle LT; remapeável), recarga de 120 quadros; o que entra herda posição, direção e energia e fica invulnerável 30 quadros. Se o lutador em campo cai e o parceiro vive, o parceiro entra após 55 quadros de K.O.; a luta só acaba quando a dupla inteira cai. Por tempo, vence a maior soma de vida da dupla. Sem parceiro (1v1) nada muda.
- `FightScene3D`: `partner_ids` (["", ""] = 1v1); vistas do banco ficam ocultas e trocam com as de campo (`_swap_views`); cada round recomeça com os titulares; efeito e aviso "X ENTRA".
- HUD: retrato pequeno do parceiro com vida própria, "TROCAR [tecla]" quando pronto e "FORA" se caiu.
- IA (Normal/Difícil): troca quando a vida está baixa e o parceiro bem mais saudável.
- Falta: seleção de duplas no menu (hoje só por código: `partner_ids`), golpe de assistência, finalizações/ultimates/introduções pensados para dupla, resultado com 4 lutadores, balanceamento. `Tests/tag_test.gd` 18/18; conferido em captura real (Trinity+Lena × Dan+Razor, troca manual e por K.O.).

## Duplas (Tag) — fase 2: seleção no menu
- Em Contra a CPU e Versus Local, na seleção de lutador, **Tab (Y no controle)** liga/desliga "Duplas". Com duplas ligadas, depois dos titulares vem a etapa "Escolha o parceiro" (P1, e P2 no Versus); na CPU o parceiro do adversário é sorteado, sem repetir ninguém (4 lutadores distintos). Esc volta etapa por etapa. Treino, Torre, Sobrevivência etc. ignoram duplas.
- `cfg["partners"]` chega à `FightScene3D.partner_ids` (App.gd); a revanche reaproveita a mesma dupla. Ajuda (F6) explica a troca quando há parceiros.
- Controles: linha "Trocar de parceiro (duplas)" (P1 `P`, P2 `0`, LT) e texto do controle ajustado. `Tests/team_menu_test.gd` 12/12.
- Ainda falta: assistência, cinemáticas/resultado/intro para quatro lutadores, mostrar o parceiro no painel da seleção, equilíbrio. Nunca jogado por pessoa.

## Duplas (Tag) — fase 3: assistência, entrada em salto, resultado, seleção, simulação em massa
- **Assistência**: Tag + Agachar. O parceiro entra em salto, faz o golpe definido em `Game/Data/Assists.json` (um por lutador, [A]), e o titular volta quando o golpe acaba (máx. 90 quadros). Custa 25 de energia compartilhada; espera de 150 quadros depois. Se o parceiro apanhar durante a assistência, fica em campo como numa troca normal. HUD mostra "↓+[tecla] ASSISTE" quando disponível.
- **Entrada em salto** (`FighterView3D.start_enter`): o parceiro chega de trás em arco em ~16 quadros (só visual).
- **Resultado**: mostra "DUPLA VENCEDORA · A + B". **Seleção**: na etapa de parceiros cada lado mostra o parceiro já escolhido ("PARCEIRO"), o candidato ("PARCEIRO?") ou o titular; "CONFIRMADO" só aparece quando é de fato confirmado.
- **IA**: também usa a assistência (Normal/Difícil) com energia sobrando e distância média.
- `Tests/tag_test.gd` 63/63 (assistência nos 9). `Tests/team_sim_test.gd`: 40 lutas CPU×CPU em dupla (Difícil, duplas sorteadas): 40/40 terminaram, todas por queda da dupla inteira, ~3300 quadros (55 s) em média, 222 trocas (62 por K.O., 85 assistências), vitórias P1/P2 20×20, energia sempre entre 0 e 100.
- Ainda não feito: introdução e finalização/ultimates com cenas pensadas para os quatro (a introdução mostra só os titulares); equilíbrio ajustado jogando.

## Polimento visual — leva 1
- **Superfícies das arenas antigas** (`Stage3D._flat`): as caixas lisas "unshaded" viram um shader leve (`SURF`): variação de ruído por mundo, luz de cima, e escurecimento no pé das paredes (oclusão falsa). Peças translúcidas (névoa etc.) continuam iguais.
- **`Game/Arenas/ArenaPolish.gd`** (todas as arenas): poça de luz no piso sob a luta; nas arenas sem módulo próprio, também feixes de luz inclinados e poeira em suspensão (MultiMesh animada na GPU, 24/48/80 partículas por qualidade). Intensidade reduzida automaticamente em cenários claros.
- **Barra de energia (HUD)**: segmentos vazios na cor da energia, brilho atrás do preenchido, reflexo no topo, faixa de brilho correndo enquanto recarrega, porcentagem ao lado e nome maior.
- Testes: arena_load, arena_quality (45), run_tests (234), menu_test (30), tag_test (63). Conferido em captura (cemitério, Flerin, Taverna, Palusfor, Jord, Portão).

## Polimento visual — leva 2
- Menus revisados por captura: nome do cartão de seleção ("CAESAR NAGAMURA") não é mais cortado (cartão mostra o primeiro nome); rótulos/descrições de Opções que estouravam a largura foram encurtados.
- Cenografia na área de luta (antes os adereços ficavam fora do enquadramento): Taverna (lareira com luz, janelas ao luar, barris, lustre, garrafas no manto), Palusfor (cogumelos luminosos com luz rosa/verde e juncos), Flerin (palmeiras e estandartes).
- Testes: arena_load OK, arena_quality 45/0, run_tests 234/0, menu_test 30/0.
- Pendente: opções/Áudio e tela de resultado das duplas não recapturadas; nada visto por humano.

## Polimento visual — leva 3 (transições de menu)
- `MenuKit.sweep` virou uma cortina diagonal: borda dourada brilhante com fagulhas e rastros, curtina escura em dois planos; ao fechar cresce da esquerda p/ direita e ao abrir continua no mesmo sentido (antes era um fade com riscos que voltava pelo mesmo caminho). Suavização smoothstep; tempos de ida/volta ligeiramente mais longos. Chamada: `MenuKit.sweep(ui, trans, tt, pending == "")`.
- Verificado por capturas de quadros intermediários (menu principal → modos). Não visto em movimento por humano.

## Polimento visual — leva 4 (arenas antigas)
- Névoa (`_mist_plane`): antes eram retângulos de bordas duras (visíveis em Santuário, Masmorra, Palácio…); agora usam textura radial suave compartilhada. Vale para todas as arenas que usam névoa.
- Masmorra: portão de ferro em arco no centro, correntes, ossos, mesa com vela, barril. Quartel: estandartes, rack de armas, carroça quebrada, fissuras mágicas na área central.
- Conferido por captura: Masmorra, Quartel, Santuário. Não recapturados após a névoa suave: Palácio, Jord, Portão, Beco da Câmara de Areia (este último nem foi visto).

## Polimento visual — leva 5
- Duplas: cartão de abertura da luta mostra "A + B × C + D" (`FightScene3D._team_label`); fonte do cartão se ajusta ao comprimento (`FightOverlay`). Conferido em captura (Trinity + Lena × Dan + Caesar Nagamura). Cartões individuais da introdução, ultimates e finishers continuam só com o lutador em campo.
- Jord: faixa marrom no horizonte substituída por mar raso (o chão distante ficava aparente).
- Conferidas por captura: Palácio, Portão, Beco da Câmara de Areia, Jord.

## Opção de tamanho de janela
- Opções > Vídeo > "Tamanho da janela": 1280×720, 1600×900, 1920×1080, 2560×1440 (limitado à tela; só em modo janela; centraliza). Salvo em `win_size`. Só reaplica quando o valor muda (não briga com redimensionamento manual). Testado: menu_test 30/0 e captura da tela; **não testado em janela real** (headless/xvfb não redimensiona de verdade).

## Remapeamento do controle (gamepad)
- Opções > Controles ganhou a coluna "CONTROLE (P1)": leve, médio, pesado, agarrão, especial, ultimate, recarregar e trocar parceiro (botões ou gatilhos LT/RT). Movimento (direcional/analógico) e Start (pausa) ficam fixos e não podem ser atribuídos; se o botão escolhido já é de outra ação, as duas trocam. Salvo em `user://pad.cfg`; "Restaurar" volta teclas e botões ao padrão.
- `InputSetup`: `pad_get/pad_rebind/pad_label/save_pad/load_pad/reset_pad`. Teste: `Tests/pad_remap_test.gd` (18). Captura da tela conferida.
- **Não testado com controle real** (nem o mapeamento padrão foi). Formas A/B do Caesar: R3/L3 por padrão (remapeáveis).

## Acessibilidade e refinamentos
- Opções > Acessibilidade > "Cores da barra de vida": PADRÃO ou DALTONISMO (azul → amarelo → magenta). Chave `opt/colorblind`; `HudDraw.colorblind` lido em `FightScene3D._ready`. Só a barra de vida (e a mini-barra do parceiro) muda; as cores das barras de recurso/energia não.
- Masmorra: ossos e crânios com forma própria (haste com extremidades, abóbada e órbitas). Taverna: brilho suave atrás das chamas e chamas menores.
- Não testei a paleta de daltonismo em captura.

- Fogo de partículas (`Stage3D._flame`, CPUParticles3D aditivo com textura macia): substitui os triângulos nas tochas de todas as arenas antigas e na lareira da Taverna. Paleta de daltonismo conferida em captura (barras azuis).

## Revisão de luta (impacto, pausa, resultado)
- Efeitos de impacto e pausa/ajustes de áudio revisados por captura: já estavam bons, sem mudanças.
- HUD: o selo "CPU DIFÍCIL" se sobrepunha à barra de recurso; agora fica abaixo dela (selo de forma logo depois).
- Tela de resultado: "1 HITS" → "1 HIT"; stats mais compactos e menu um pouco mais abaixo (antes o menu encostava no último valor). Título "VITÓRIA DA DUPLA · A + B" conferido numa captura forçada.
- Observação: um fim de partida real tem finisher (~300+ quadros) antes da tela de resultado; não é travamento.

## Polimento de interface e textos (fantasia sombria e elegante)
- MenuKit.text: sombra só em texto claro (texto escuro sobre dourado ficava borrado).
- Versus: nomes ajustados à largura do painel, slogans e linha da arena maiores.
- Seleção: painéis de info movidos abaixo do divisor do cabeçalho (y=128).
- HUD: rótulos pequenos (energia, forma, CPU, trocar) aumentados para 14–16 px; capturado em dupla na Taverna, sem sobreposição.
- Textos das opções mais curtos e claros.
- Não confirmado: Opções (abas), galeria e toasts em jogo após o ajuste de fontes; nada testado por humano.
- Opções: descrições das linhas 15 px e mais contraste (confirmado nas abas Áudio/Vídeo/Jogabilidade; Controles e Acessibilidade não recapturadas).
- Avisos em jogo (toasts): fonte serifada do jogo, dourado, entrada com pop (capturado). Rótulo "DARDOS" do Dan corrigido (folga da barra, capturado).
- Cartão de apresentação individual em duplas: mostra "COM <parceiro>" e "CONTRA <time adversário>" (capturado com cortes desligados à força). Cartões de ultimate e finalização seguem só com o lutador ativo.

## Modo foto
- Pause → "Modo foto": HUD e interface somem, câmera livre (setas/WASD movem, Q/E ou LB/RB aproximam/afastam, Z/C inclinam, Enter/A salva, Esc/B volta). PNG em user://fotos/verden_AAAAMMDD_HHMMSS.png, aviso "FOTO SALVA".
- Verificado por captura forçada (deslocamento, inclinação, salvamento, saída restaurando HUD). Entrada real por teclado/controle não testada por humano.
- Modo daltônico: agora também capturado com vida média (55% azul) e baixa (18% magenta), rastro de dano laranja legível. Nota: a ultimate não tem cartão com nome/retrato de propósito (UltFx.start limpa cut_in).
