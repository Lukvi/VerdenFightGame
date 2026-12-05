# Proposta 05 — Estilo "Mortal Kombat" (direção de arte e de combate)

> Referências do usuário (prints MK11/MK1): **só direção de arte e ritmo**. Não copiar personagens, golpes, nomes, logos, arenas ou frases. Tudo é original do Verden.
> Legenda: [C] canon · [A] adaptação · [O] original · [P] pendente.

## 1. O que os prints mostram (e o que isso pede)
| Referência | Traço | O que significa para o Verden |
|---|---|---|
| Close do rosto com máscara, fogo na mão, faíscas voando | Intro em **close extremo**, elemento (fogo/gelo/raio) nascendo no corpo, partículas | Câmera de rosto + VFX elemental por personagem |
| Dois lutadores em cenas de diálogo (close alternado, legenda) | **Troca de falas pré-luta** com cortes entre os dois | Sequência de planos: rosto A → rosto B → plano duplo → "LUTE" |
| Luta de lado, cenário profundo (templo, pátio, arquibancada) | Enquadramento 2.5D lateral, **3 planos de profundidade**, vida no fundo | Já feito nas arenas novas; ajustar câmera de luta |
| Golpe com poeira/estilhaços, impacto forte | **Peso do impacto**: hit-stop, tremor, partículas de material | Já existe HitFeel; falta variar por material/golpe |
| Luzes coloridas, poças de luz, faíscas no ar | **Iluminação dramática** (rim, contra-luz, cor por personagem) | Rim/contraluz por lutador nas cenas de intro |

## 2. Auditoria (o que já existe no projeto)
- **Já temos:** intros em 3 variantes por lutador (IntroSeq), cartões com fala, plano geral da arena com câmera própria, transição entre rounds, combos, oki, contra-ataque, esquiva perfeita, clash, raio-X, finalização contextual, ultimates cinematográficas, hit-stop/tremor (HitFeel), dano visual.
- **Câmera de intro hoje:** arco lento em plano médio (FOV 31→27, dist ≈4,4). Não há close de rosto, nem corte entre os dois, nem plano duplo, nem contra-plongée/plongée, nem VFX elemental no corpo.
- **Animações:** clipes retargetados de pacotes CC0/uso livre (KinemIQ, KayKit, Motifect, Mixamo) + poses por código. **O repositório tem 21 clipes (KinemIQ) + 19 (Ext) por personagem — não ~95 como constava antes**; vários dos 19 do `Ext` ainda não estão mapeados, úteis para intros/vitórias/golpes novos sem animar do zero.
- **Limites honestos:** não tenho Blender nem mocap aqui; animação "feita à mão" de verdade = **[P]** (você ou animador). Posso (a) mapear clipes existentes, (b) compor poses/curvas por código, (c) dirigir câmera, luz, VFX e som. Sem Godot 4.7.2 e sem jogo humano aqui: valido por captura e teste, você valida o *feeling*.

## 3. Pilares propostos (cada um é uma fatia independente, com captura e parada para sua avaliação)
1. **Diretor de cutscene** (data-driven): lista de planos por confronto/lutador — `{câmera: rosto|plano médio|ombro|plongée|contra-plongée|duplo, alvo, duração, clipe, VFX, fala}`. Base para tudo abaixo.
2. **Intro MK-style**: rosto A (fala + gesto + elemento) → rosto B (resposta) → plano duplo com tensão → "LUTE". Legenda tipo diálogo, sem inventar canon (falas ficam [A]/[P] até você aprovar).
3. **VFX elemental por lutador** nas intros e golpes (faíscas, brasas, gelo, raios, névoa): usar só os poderes canônicos de cada um.
4. **Peso de combate**: hit-stop e tremor por força, partículas por material do chão, recuo/esmagamento de câmera em golpes pesados, rim light no impacto.
5. **Câmera de luta**: enquadramento lateral mais próximo/dramático, zoom curto em golpes fortes, plongée leve em derrubadas.
6. **Golpes/animações novas**: mapear clipes não usados + poses por código para ampliar movesets e finalizações; lista de pedidos de animação [P] para o que exigir mocap/Blender.
7. **Cutscene de vitória/finalização** no mesmo vocabulário de planos.

## 4. Decisões que dependem de você
- Fatia 1 (recomendo: Diretor de cutscene + intro em close de **Trinity × Dan**).
- Fonte de animação nova: mapear os clipes `Ext` ainda não usados (rápido, mas o acervo é pequeno: 19 por personagem) × você enviar animações próprias (Blender/Mixamo) × poses por código.
- Falas das intros: eu rascunho em tom de cada personagem (marcado [A]) × você escreve/aprova antes.

## 5. Entrega e verificação
Por fatia: patch numerado + capturas reais (quadros da cutscene), testes automáticos e relato do que **não** foi testado; paro para você avaliar antes da próxima fatia. Sempre com projeto completo disponível em partes se você pedir.


## Slice 1 — implementado (2026-11-25)
Intro em close Trinity × Dan: `Game/Data/IntroCut.json` + `Game/Combat/IntroCut.gd` (diretor de planos), câmera no osso da cabeça, luz de contorno colorida, fundo escuro, partículas, falas legendadas [A] (aguardam aprovação). Confrontos sem cutscene mantêm os cartões atuais.
