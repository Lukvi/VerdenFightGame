# Plano técnico — primeira versão jogável em 3D (Trinity vs Dan)

Status (03/11/2026): **Etapas 0–4 concluídas (v1); Etapa 5 (arena final) em versão provisória; 6–8 não iniciadas.** Capturas em `Documentation/Etapa2-Capturas/`.

## 1. O que cada coisa exige
| Recurso | Eu produzo direto | Depende de ferramenta/pessoa externa | Por código |
|---|---|---|---|
| Código Godot, cenas, integração, testes | Sim | — | Sim |
| Esqueleto humanoide padrão + AnimationPlayer | Sim | — | Sim |
| Modelos 3D v1 estilizados (low-poly, partes paramétricas: cabelo, capa, túnica, espada, asa) | Sim, via script Blender (`bpy`, disponível no PyPI, **instalação ainda não testada**) ou direto em Godot | — | Sim |
| Modelos 3D de qualidade comercial, rosto fiel ao conceito | **Não** | Artista 3D ou serviço imagem→3D (a partir dos conceitos), depois retopologia/rig | — |
| Animações v1 (poses-chave por código, sincronizadas ao frame data) | Sim | — | Sim |
| Animação de qualidade AAA / mocap | **Não** | Animador ou biblioteca (ex.: Mixamo, retarget) | — |
| Arena 3D (peças góticas por primitivas/CSG, luz, névoa, partículas, shaders) | Sim, com teto de qualidade "estilizado procedural" | Arte final por artista | Sim |
| Câmera 2.5D, VFX (faíscas, rastros, contorno toon, poeira), hitstop | Sim | — | Sim |
| Texturas pintadas, rostos | **Não** | Artista/IA de imagem | Parcial (materiais lisos/toon) |
| Áudio | **Não** | Banco de sons/compositor | — |

**Teto realista da v1 feita por mim:** personagens estilizados, reconhecíveis por silhueta, cores e peças do figurino (trança e capa vermelha da Trinity; cabelo branco, uniforme preto-dourado e asa do Dan). **Não** terão o rosto/olhos do conceito. O contrato de troca (etapa 8) permite substituir por modelos melhores sem mexer no código.

## 2. Etapas
Regra de todas as etapas: não alterar `FighterLogic`/`FightSim`/JSON de forma que quebre testes; rodar `Tests/run_tests.gd` (22/22) ao fim de cada uma.

| # | Etapa | Entrega | Critério de aceite |
|---|---|---|---|
| 0 | Fundação | Interface de apresentação (`FighterView3D`) que traduz estado da simulação em nome de animação; teste de instalação do `bpy` e do ciclo Blender→GLB→Godot | 22/22; um GLB de teste importa e aparece em `Main3D` |
| 1 | Esqueleto padrão | Esqueleto humanoide único (~22 ossos, nomes compatíveis com o perfil humanoide do Godot) para os dois personagens | Poses de teste iguais nos dois |
| 2 | Modelos v1 | `trinity.glb`, `dan.glb` com materiais toon na paleta dos conceitos, espada Lumina, asa do Dan | Capturas de 4 ângulos aprovadas por você (**checkpoint de aparência**) |
| 3 | Animações v1 | Clips: idle, walk_fwd, walk_back, crouch, jump (subida/queda/pouso), light, heavy, low, air, grab, grabbed, block (em pé/agachado), hit (leve/pesado), ko, win, intro | Teste automático: todo estado/golpe do JSON tem clip; ataques amostrados pelo `move_frame` (sincronia determinística); **checkpoint de sensação de jogo** |
| 4 | Integração | `FightScene3D` usa os modelos; trava em plano lateral; hitstop pausa a animação; HUD atual mantido | Partida completa Trinity vs Dan jogável com modelos; 22/22 |
| 5 | Arena 3D | Cemitério/catedral: arcos, torres, lápides, estátua de anjo, lua, névoa, partículas, piso molhado; câmera lateral com FOV/distância dinâmicos | Capturas de tela; 60 fps no ambiente de teste |
| 6 | VFX e feedback | Faíscas 3D, rastro de arma, brilho de bloqueio, poeira no pouso, contorno toon, tremor | Verificação visual por captura |
| 7 | Loop jogável | Menu mínimo → seleção → luta (melhor de 3) → resultado; IA básica para jogar sozinho; suporte a controle; exportação Windows | Build que você abre e joga; exportação depende dos *export templates* do Godot (não testado) |
| 8 | Contrato de troca | Documento + validação: nomes de ossos, escala, clips opcionais para modelos externos | Um GLB externo entra sem alterar código |

Especiais e ultimates entram **depois** da etapa 4, reutilizando o sistema de animação.

## 3. Pontos que mudam o escopo (decisão sua)
1. **Corrida:** a simulação não tem corrida/dash. Incluí o clip, mas a mecânica exige alteração da simulação (aditiva, com testes novos).
2. **v1 procedural vs esperar modelos externos:** recomendo fazer a v1 para a jogabilidade existir já, e trocar depois.
3. **Estilo de render:** toon/cel (recomendado, combina com as referências e esconde limitações) ou PBR realista.
4. Animações de Dan dependem dos poderes dele, ainda não confirmados no livro.

## 4. Riscos
- Qualidade visual da v1 abaixo da das referências (esperado; por isso o checkpoint da etapa 2).
- Animação por código tem menos "peso" que animação à mão; ajuste fino exige iteração com você jogando.
- `bpy` pode falhar na instalação aqui; plano B: construir malhas direto em Godot.
- Nunca validei jogo em tempo real com pessoa; só simulação e capturas.
