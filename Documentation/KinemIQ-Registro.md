# Registro das animações KinemIQ (CC0 — Quaternius / KinemIQ Universal Animation Library)

Pacote: `Verden_Animation_Pack_KinemIQ_Curated.zip` (21 clipes, esqueleto Quaternius de 66 ossos, 30 fps). Licença CC0 1.0.

## Pipeline (reproduzível)
1. `godot --headless -s Tools/Retarget/export_rest.gd -- rest.json` — exporta a pose de descanso global dos rigs **originais** de Trinity e Dan.
2. `python3 Tools/Retarget/bake_kinemiq.py <pacote> rest.json Assets/Animations/KinemIQ` — retarget offline → `trinity.json`, `dan.json`.
3. `Game/Characters/KinemIQ.gd` amostra os deltas globais (contrato do `PoseUtil.apply`); `FighterView3D.gd` usa o clipe KinemIQ quando existe mapeamento e cai no `AnimLibrary` procedural quando não existe (`KinemIQ.enabled=false` desliga tudo).

Método: ossos de membro/tronco por *swing* (direção do osso na pose da fonte → direção no rig alvo; independe de T/A-pose e de eixos locais; tronco/pescoço usam só a variação em relação ao descanso da fonte); mãos, pés (dedos) e cabeça por rotação relativa ao osso-pai; Hips por delta global + deslocamento vertical escalado pela razão das alturas dos quadris; deriva de root motion removida (jogo controla o deslocamento). Malha, pesos, hierarquia, capa, asas e Lumina não são alterados.

## Clipes usados
| Estado (canônico) | Trinity | Dan |
|---|---|---|
| idle | Idle_with_a_sword | Idle_relaxed |
| walk_fwd / walk_back | Walk_forwards (reverso na volta) | idem |
| crouch | Idle_crouching | idem |
| jump_rise / jump_fall | Jump_take_off / Jump_in_the_air | idem |
| dash_fwd | Run_sprint | Run_sprint |
| light | (procedural) | Punch_jab_left_2 |
| medium | (procedural) | Punch_cross_right_2 |
| heavy | Sword_slash | Punch_hook_right_2 |
| block_stand | Block_with_the_sword | (procedural) |
| hit_light / hit_heavy / grabbed | Hit_to_the_chest / Hit_knockback / Hit_to_the_head | idem |
| ko | Death_fall_backwards | idem |

Alinhamento de impacto: os quadros ativos do golpe são mapeados para a janela de impacto do clipe (velocidade máxima da mão medida na fonte).

## Ainda sem clipe KinemIQ (fallback procedural) / lacunas — pedir 2º pacote
- Trinity: golpes leve e médio de espada (estocada/corte curto), golpe baixo, golpe aéreo, bloqueio agachado, agarrão, recuo (back dash), especiais e ultimates.
- Dan: bloqueio em pé/agachado (sem postura de guarda desarmada), golpe baixo, aéreo, agarrão, especiais e ultimates; animações complementares das asas (abrir/fechar/bater) — hoje elas só acompanham o tronco.
- Ambos: aterrissagem (Jump_landing e Dodge_roll/Move_get_up já estão baixados e retargetados, mas ainda não ligados aos estados), corrida de aproximação (Run_jog), vitória/derrota expressivas, intro.
- Limitações conhecidas: sem correção de pés (deslizamento) por IK; sem torção do antebraço no retarget; a capa segue o tronco rigidamente.

## Esclarecimento: o que é retarget (KinemIQ) e o que continua procedural
- **Lumina nas ultimates:** a espada acompanha a mão em todas as ultimates porque é presa ao osso RightHand (vale para qualquer pose, procedural ou mocap). Isso **não** significa que as ultimates usem animação KinemIQ: o relatório anterior validou a *posição* da espada, não a origem das poses.
- **Retargetadas (KinemIQ) de fato:** idle, caminhada (frente/trás), corrida/dash frente, salto (subida/ar), agachar, golpes (Trinity: golpe pesado; Dan: leve/médio/pesado), bloqueio em pé de Trinity, reações a dano (leve/pesado/agarrão), KO, aterrissagem, recuo (rolamento invertido) e recuperação após golpe pesado.
- **Ultimates (agora):** base **procedural** (poses do `Cinematics*.gd`, suavizadas com filtro passa-baixa) + **golpes KinemIQ misturados** nos quadros de impacto: Trinity T1/T2/T3 usam `Sword_slash`; Dan D2/D3 usam jab/cross/hook. **Sem mocap (procedural puro):** D1 (mergulhos aéreos), abertura/aura/carga de todas, golpes finais, T2 (giro aéreo), D2 (dardos, vapor, chute) e D3 (joelhada).
- **Ainda procedural fora das ultimates:** golpes leve/médio/baixo/aéreo de Trinity, golpe baixo/aéreo/agarrão de Dan, bloqueio de Dan, bloqueio agachado, especiais.

## Foot sliding / pés
- Cadência do passo casada com a velocidade real do lutador (`gs` = velocidade de solo do clipe, `rate = v/gs`, limitada a 0,6–2,2 na caminhada); fase do passo integrada.
- Pés plantados: altura do quadril recalculada por quadro a partir do pé/ponta mais baixo (exceto clipes aéreos); ataques/bloqueios/reações sem avanço do quadril.
- Limitação medida: a velocidade de caminhada do jogo (2,52 u/s) é ~3x a do clipe (0,86 u/s para Trinity); com o teto de 2,2x sobra ~25% de deslize para não acelerar o passo de forma artificial. Correção completa exigiria clipe de caminhada mais rápido (2º pacote) ou IK de pés.
