# Animações externas — origens, licenças e uso

Os arquivos FBX originais NÃO são redistribuídos. O projeto inclui apenas dados derivados (quaternions por osso já retargetados
para os rigs de Trinity e Dan) em `Assets/Animations/KinemIQ/` e `Assets/Animations/Ext/`, gerados por `Tools/Retarget/`.

| Prefixo / pasta | Pacote | Licença |
|---|---|---|
| (sem prefixo) `KinemIQ/` | KinemIQ Free Fighting Animations (curado, 35 clipes) | CC0 |
| `K_` `Ext/` | KayKit Character Animations 1.1 — Kay Lousberg | CC0 |
| `M_` `Ext/` | Motifect Combat Motion Pack e Motifect Martial Arts Motion Pack (gerados por Motifect AI) | Uso livre pessoal e comercial; não redistribuir os arquivos brutos como produto próprio (cumprido: só dados derivados) |
| `X_` `Ext/` | Pacote "Combat.zip" enviado (arquivos *_mixamo.fbx, origem Mixamo/Adobe). O usuário o descreveu como "Rokoko 13 Free Fight Animations": **a procedência real dos arquivos precisa ser confirmada** | Termos Mixamo (uso livre em projetos; sem redistribuição dos brutos) — a confirmar |

## Clipes efetivamente usados no jogo (`KinemIQ.MAP`)
**Trinity:** `K_run_a` (caminhada em postura de luta, braços da guarda de `Idle_with_a_sword`), `K_dodge_f`/`K_dodge_b` (dash/esquiva), `K_slice_h` (leve), `K_stab` (médio), `M_sword_overhead_strike` (pesado), `K_jump_chop` (aéreo), `M_sword_thrust_forward` (sp_lunge), `M_sword_parry_and_riposte` (sp_riposte), `K_hit_a`/`K_hit_b` (reações).
**Dan:** `K_run_a` (caminhada, guarda de `Idle_relaxed`), `K_dodge_f`, `M_dodge_back`, `M_sweep_kick` (baixo), `M_jump_kick` (aéreo), `M_choke_grab` (agarrão), `M_block_mid`/`M_block_low`, `M_hit_react_chest`, `M_stagger_backward`.
Demais clipes baixados ficam disponíveis em `Ext/*.json` (≈95 por personagem) mas não estão mapeados: não houve integração indiscriminada.
