# Auditoria do estado atual e plano de reformulação
Data: 03/11/2026 · Status: **proposta para aprovação. Nada deste plano foi implementado.**

## 1. Auditoria honesta (o que existe de verdade)

| Área | Estado real | Veredito |
|---|---|---|
| Simulação de combate | 60 Hz determinística; 5 golpes (leve, pesado, baixo, aéreo, agarrão), bloqueio, cancel, combo scaling, dash. Os dois personagens usam **o mesmo conjunto de golpes**, só com números diferentes. Não há golpe médio, especial, ultimate nem projétil. O medidor "Vestígio" enche, mas **não é gasto por nada**. | Base técnica boa; **identidade mecânica = zero** |
| Personagens (visual) | Modelos 3D procedurais v1, toon + contorno. Recognizáveis, mas bem abaixo das suas novas folhas de modelo (ver 2). | Provisório |
| Animação | 21 clipes por código, iguais em estrutura para os dois (espada vs punhos muda só os braços). Sem peso, sem antecipação/follow-through de artista. | Legível, **genérica** |
| Interface | Só HUD básico (barras, timer, retratos, rounds, combo, banners de texto). **Não existem**: menu principal, seleção de personagem, seleção de arena, resultados, transições, indicadores de habilidade. | Praticamente inexistente |
| Arena | Cemitério por primitivas (silhuetas, cerca, lápides). | Provisório |
| Efeitos | Só faíscas simples e hitstop. Sem rastro de arma, vapor, poeira, iluminação dinâmica, dano visual. | Mínimo |
| Interações | Nenhuma (sem intro, falas, provocação, vitória/derrota própria). | Inexistente |
| Testes | 56 automáticos (lógica, modelos, cena). **Nenhum teste jogado por pessoa.** | Automático ≠ jogável |

Conclusão: tenho um motor correto e uma apresentação genérica. O próximo trabalho deve ser **vertical em Trinity vs Dan**, não mais sistemas genéricos.

## 2. Novas referências visuais (suas folhas de modelo)
Salvas em `GDD/Reference-Images/{trinity,dan}_modelsheet.png`.
- **Trinity:** cabelo ruivo longo ondulado com coroa de tranças e trança lateral longa; capelete vermelho com bordado dourado; túnica cáqui com saia plissada curta, correias, cintos com bolsas e correntes; luvas marrons; meia-calça escura; botas altas de salto com placas metálicas e detalhe vermelho.
- **Dan:** cabelo branco curto e bagunçado; macacão preto com detalhes dourados e placas; **par de asas metálicas de penas cinza, com disco/turbina em cada ombro**; botas pesadas com acabamento dourado.

**Diferenças em relação ao que fiz:** Dan tem **duas** asas com turbina (eu fiz uma); Trinity tem saia, meias, botas com placas e capelete bordado (eu fiz calça e botas simples); ambos têm muito mais detalhe e acabamento.
**Limite real:** não consigo chegar a essa qualidade com modelagem procedural. O que eu posso fazer é aproximar silhueta, cores e peças (v2). Para a qualidade das folhas é preciso modelo feito por artista 3D ou conversão imagem→3D com retopologia; o contrato (`Documentation/Contrato-Modelo.md`) já permite trocar o modelo sem refazer o combate.

## 3. Consulta pontual ao livro (busca por trechos, sem releitura)
O que foi observado, **separado por status**:

**Dan**
- [C] Príncipe de Mubarak. Trinity pensa "se Dan realmente não possuía magia": ele **não usa magia**.
- [C] Usa **cilindros de vapor/gás pressurizado**: ao perfurar o cilindro, uma rajada de vapor quente e de alta pressão arremessa o inimigo contra uma árvore. Também lutou desarmado e defendeu golpes de adaga.
- [C] Tem **asas metálicas** nas costas, ativadas por alavanca, com **cilindros de gás nas juntas** que dão propulsão (jatos) para voar e para impulsionar. Aciona por botão no mecanismo dos braços; há cilindros de gás presos à cintura. Socou o líder inimigo com "estrondo metálico".
- [?] Em um trecho ele vê "sua irmã" em perigo ao olhar para Trinity. Relação exata a confirmar; **não vou inventar**.
- Não encontrei confirmação de transformações para Dan.

**Trinity**
- [C] Espada Lumina; tenente de Jord; ágil.
- [C] **Clarividência** desde o nascimento: percebe auras ("tudo que é vivo é composto por aura") e rastros/conexões de aura; usa como projeção astral para ver inimigos a distância.
- [?] "O pingente brilhou" em uma cena; relação do pingente com poderes a confirmar.
- Não há poder ofensivo de luz confirmado: ataques de luz da Lumina seriam **[A] adaptação**, a decidir por você.

Esses achados corrigem `Powers-Reference.md` (que dizia "poderes [?]"). Atualizado nesta entrega de documentação.

## 4. Arquitetura para identidade real (para não reconstruir por personagem)
Cada personagem passa a ter um **Kit**, em vez de compartilhar um conjunto genérico:
- `Game/Data/Characters/<id>.json`: atributos, lista de golpes próprios (nome, frame data, hitboxes, alturas, cancels, clipe, efeito), árvore de combos, especiais com comando, ultimate.
- `Game/Characters/Kits/<Id>Kit.gd`: regras exclusivas (ex.: recurso de vapor do Dan, janela de leitura da Trinity) com ganchos chamados pela simulação.
- O motor (`FighterLogic`/`FightSim`) fica genérico **só** em: tempo, colisão, dano, estados e eventos. Projéteis, recursos e estados especiais são plugados pelo Kit.
- Animação e efeito de cada golpe são nomeados no JSON, com clipes e FX próprios por personagem.
- Preserva os 22 testes originais e o contrato de apresentação.

## 5. Proposta de identidade mecânica (rascunho para sua aprovação)
Marcado por status; **nada é canônico além do que a seção 3 diz**.

**Trinity: espadachim de leitura e alcance médio** [A]
- Estilo: esgrima de Jord, golpes longos com a Lumina, bom neutro, punição com precisão.
- Mecânica própria **Clarividência** [A, base canônica]: segurar um comando abre uma janela curta de "leitura" que revela o ataque adversário e permite contra-golpe se acertar o tempo; custa recurso.
- Especiais [A/O a decidir]: estocada de avanço, golpe ascendente anti-aéreo, corte de longo alcance de luz da Lumina (**[A], só se você aprovar**).
- Ultimate: sequência cinematográfica com a Lumina (a definir após aprovação).

**Dan: inventor de curta distância e mobilidade aérea, sem magia** [C base, mecânica A/O]
- Estilo: socos e chutes curtos e rápidos, defesa, uso de gadgets.
- Recurso **Pressão/Vapor** [A]: cilindros com cargas limitadas; perfurar um cilindro libera rajada de vapor (empurrão, zoneamento curto).
- Asas: impulso aéreo, mergulho, esquiva em jatos [A de canon]; cada uso gasta carga.
- Ultimate: sequência com asas em voo e propulsão total (a definir).
- Sem transformação (não justificada pelo que encontrei).

## 6. Plano em entregas (cada uma com evidência e pausa para você avaliar)
Evidência de cada entrega: capturas **e vídeo curto (MP4)** gerado por partida roteirizada, mais teste automático. **Jogo real com teclado é feito por você; eu só peço o relato.** Nenhuma entrega começa sem o seu ok na anterior.

| # | Entrega | Conteúdo | Resultado a mostrar |
|---|---|---|---|
| 0 | Esta auditoria e plano | Consulta pontual, referências novas, arquitetura | Este documento. **Aguarda aprovação e decisões da seção 7** |
| 1 | Kits e golpes próprios | Formato de Kit; para cada um: leve, médio, pesado em pé/agachado/ar, agarrão, 2 a 3 combos exclusivos, movimentação própria (andar, dash, pulo diferentes). Sem especiais ainda | Vídeo comparando os dois estilos em partida roteirizada; tabela de frame data |
| 2 | Interface e identidade | Menu principal animado, seleção de personagem, seleção de arena, HUD v2 (vida, timer, medidor, retratos, indicadores de habilidade), transições, resultados. Paleta/tipografia de Verden | Vídeo navegando do menu até o resultado |
| 3 | Visual v2 dos modelos | Aproximar das folhas: Dan com duas asas/turbinas e placas; Trinity com saia, meias, botas com placas, capelete bordado, coroa de tranças. Texturas por materiais/decals. Limite honesto: procedural | Folhas de ângulos lado a lado com sua referência |
| 4 | Especiais e recursos | Especiais e recurso de cada Kit, com animação e efeito próprios, projétil/vapor, combos com especial | Vídeo de cada especial e combo |
| 5 | Efeitos e impacto | Rastros de arma, vapor, poeira, faíscas por tipo, iluminação de golpe, hitstop e câmera dinâmica ajustados, reações físicas | Vídeo comparativo antes/depois |
| 6 | Ultimates cinematográficas | Uma ultimate por personagem: câmera, animação, impacto, identidade própria | Vídeo de cada sequência |
| 7 | Interações | Intros, falas entre os dois, provocações, vitória/derrota, reações. **Roteiro das falas aprovado por você antes de entrar**, só com o que o livro sustenta | Vídeo da intro e dos finais |
| 8 | Dano progressivo | Sistema por níveis de vida (sujeira, rasgos, marcas, expressão) via parâmetros de material e troca de expressão; começa com 3 níveis | Capturas por nível de vida |
| P | Playtest | Depois de 1, 4 e 6, você joga e relata; eu ajusto | Seus relatos |

Ordem sugerida: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8. A 8 tem só o planejamento agora (arquitetura de parâmetros de material no contrato do modelo), como você pediu.

## 7. Decisões (respondidas em 03/11/2026)
1. Modelos: seguir com **v2 procedural com limite de tempo** (uma rodada por personagem), arquitetura preparada para modelo externo.
2. Trinity: **espada continua central**; quatro faces: esgrima, água, Vindheed (Corte da Ventania), Clarividência (sem previsão ilimitada). Não é maga genérica.
3. Dan e Trinity **não são irmãos** (Dan e Lena são). Relação: companheirismo, confiança, provocações, admiração, sem relação formal inventada.
4. Ultimates: seis propostas do usuário desenvolvidas em `Propostas/03-Ultimates.md`.
5. Fonte OFL aprovada: Cinzel + Barlow Condensed, registradas em `Assets/Fonts/FONTS.md`.

(Texto original das perguntas, mantido para histórico:)

### Perguntas originais
1. **Qualidade dos modelos:** seguir com v2 procedural (mais próximo, mas abaixo das folhas) ou você providenciar modelos externos (artista/IA imagem→3D) e eu integro?
2. **Lumina:** posso adotar ataques de luz como adaptação [A] ou fico só em esgrima + Clarividência?
3. **Dan e Trinity como "irmãos":** o livro tem uma menção ambígua. Posso usar apenas rivalidade/parceria nas falas (seguro), ou você confirma a relação?
4. **Ultimates:** quer sugerir a ideia de cada uma, ou eu proponho 2 opções por personagem para você escolher?
5. **Tipografia:** só tenho fontes livres embutidas. Aceita escolher uma OFL (ex.: serifada clássica) para o título e interface?
