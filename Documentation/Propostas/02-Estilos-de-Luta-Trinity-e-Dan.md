# Proposta 2: estilos de luta de Trinity e Dan
Status: **proposta; nada implementado.** Todos os números são rascunhos de design a validar jogando.
Base canônica pesquisada por trechos do livro (não relido). [C] canônico · [A] adaptação · [O] criação original.

## 1. O que o livro sustenta
**Trinity**
- [C] Espadachim habilidosa com **Lumina**.
- [C] **Clarividência** de nascença: percebe auras, rastros e conexões de aura, localiza vestígios mágicos, tem visões e projeção para ver à distância.
- [C] **Controle de água** (diz não dominar como Diana): lâmina líquida a partir de poça, jato de água gelada, esferas de água, barreira líquida, pressão d'água em golpe.
- [C] **Vindheed, o Corte da Ventania**: magia concentrada no fio de Lumina que libera um feixe/corte de luz e impacto, usado em salto e giro; já foi combinado com água.
- [C] Ágil, usa saltos, parede e giros no ar.

**Dan**
- [C] Príncipe de Mubarak; **não usa magia**; irmão de Lena (não de Trinity). Entre Dan e Trinity há companheirismo, confiança, provocações e admiração mútua, com sinais de aproximação. Nada de relação formal ou passado inventado.
- [C] **Cilindros de vapor/gás**: perfurar um cilindro libera rajada de vapor que arremessa o inimigo.
- [C] **Punho esquerdo** que dispara pequenos dardos explosivos para interceptar esferas.
- [C] **Lâmina que projeta do antebraço**; **asas mecânicas** com cilindros de gás nas juntas (propulsão e voo), acionadas por alavanca/botão nos braços.
- [C] Soca e luta corpo a corpo ("estrondo metálico"); segurou uma esfera de energia com as próprias mãos, chamuscando as vestes, para proteger seu povo.

## 2. Identidade mecânica
### Trinity: espadachim de quatro faces (alcance médio, leitura e punição)
| Face | O que faz no jogo | Status |
|---|---|---|
| Esgrima (Lumina) | Normais longos (leve, médio, pesado; em pé, agachado, aéreo); melhor alcance horizontal; cancelamentos em cadeia de lâmina | [C] base, golpes [O] |
| Água | **Reserva de Água** (barra própria). Gasta em: jato de água gelada (projétil), lâmina líquida (zona curta no chão, a partir de poça ou da reserva), barreira líquida (defesa). Recarrega devagar e mais rápido perto de poças | [C] habilidade, mecânica [A] |
| Vindheed | Especial de lâmina: corte ascendente e corte de longo alcance, mais forte se carregado. Potencializa golpes e dá empurrão de impacto | [C] técnica, uso [A] |
| Clarividência | **Leitura de Aura**: segurar o comando abre janela curta em que o rastro de aura de um ataque que o adversário **já iniciou** fica visível e a defesa/contra-golpe dessa janela é mais forte. **Não prevê o futuro**: só lê o que já está em curso; cooldown e custo | [C] base, mecânica [A] |

Estratégia: controlar o espaço com a lâmina, punir erros com Vindheed e água, e usar a leitura para quebrar pressão. Fraqueza: curta mobilidade aérea e dependência de recurso.

### Dan: inventor de curta distância e mobilidade aérea (pressão, mistura e velocidade)
| Face | O que faz no jogo | Status |
|---|---|---|
| Luta física | Normais curtos e rápidos (socos, chutes, lâmina de antebraço no médio), melhor frame data de abertura | [C] base, golpes [O] |
| Vapor | **Cilindros** (cargas limitadas). Gasta em: rajada de vapor (empurra e abre guarda), onda de pressão no chão. Recarregar custa tempo e deixa vulnerável | [C] habilidade, mecânica [A] |
| Dardos | Punho esquerdo dispara 1 a 3 dardos explosivos: interrompem projéteis, forçam o oponente a se mexer. Cargas próprias | [C] |
| Asas | Impulso aéreo, mergulho e esquiva em jato (gasta carga). Alto jogo de cima | [C] equipamento, mecânica [A] |
| Segurar | Defesa ativa que absorve um projétil com as mãos e devolve em soco (só projéteis leves), como a cena da esfera | [A] a partir de [C] |

Estratégia: encurtar distância, pressionar, misturar e sair por cima; gerenciar cargas. Fraqueza: pouco alcance e recursos finitos.

### Movimentação própria
| | Trinity | Dan |
|---|---|---|
| Andar | passos longos e firmes, postura de esgrima | passos curtos e rápidos, guarda baixa |
| Dash | passo de esgrima com avanço longo | impulso de gás curto e baixo |
| Pulo | alto, com giro (referência: saltos do livro) | mais baixo, com opção de **asa-impulso** no ar |
| Agachar | defesa baixa com lâmina | rolagem curta |

## 3. Árvore de golpes (rascunho)
Normais: leve/médio/pesado × em pé/agachado/aéreo para cada um (hoje há 5 golpes iguais). Especiais com custo e comando:

| | Trinity | Dan |
|---|---|---|
| Projétil | Jato de água gelada (↓↘→ + golpe), custo água | Dardos do punho (↓↘→ + golpe), custo dardo |
| Anti-aéreo | Vindheed ascendente | Soco ascendente com vapor |
| Avanço | Estocada de Lumina | Impulso de asa |
| Zona | Lâmina líquida | Rajada de vapor |
| Defesa/contra | Leitura de Aura | Segurar |
| Ultimates | ver `03-Ultimates.md` | ver `03-Ultimates.md` |
| Combos exclusivos | 2 a 3 cadeias por personagem usando os especiais | idem |

## 4. Reações e animações próprias
- Trinity cai com mais elegância (giro e apoio da mão na espada); Dan reage com mais peso (arrasta os pés, protege o rosto).
- Hit-reactions por região (cabeça, tronco, baixo) e por força (leve, pesado, esmagado).
- Cada especial tem animação, efeito e som próprios (ver Proposta 3 para ultimates).

## 5. Interações (rascunho de tom, a aprovar antes de implementar)
Tom: companheirismo, confiança, provocação leve e admiração. Sem passado inventado.
- Intro: **Trinity:** "Sem moleza, alteza." · **Dan:** "Eu ia dizer o mesmo."
- Provocação: **Dan:** "Lembra de respirar, tenente." · **Trinity:** "Lembra de pousar, príncipe."
- Vitória Trinity: "Ainda bem que está do meu lado." · Vitória Dan: "Aposto que você deixou eu ganhar." (Trinity: "Aposto que não.")
Todas as falas são [O] e só entram depois da sua aprovação. Reações de Dan quando Lena é citada ficam de fora até você decidir.

## 6. Arquitetura (Kit por personagem)
`Game/Data/Characters/<id>.json` com golpes, especiais e ultimates; `Game/Characters/Kits/<Id>Kit.gd` com a regra exclusiva (água/leitura; vapor/dardos/asas). O motor continua genérico só para tempo, colisão e dano; projéteis e recursos são plugados pelo Kit. Animação e efeito de cada golpe são nomeados no JSON. Preserva os 22 testes originais.
