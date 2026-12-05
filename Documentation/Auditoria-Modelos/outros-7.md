# Auditoria dos modelos — os 7 restantes (2026-11-26)
Ferramentas: `Tools/Audit/glb_audit.py` (sobre os `.glb.orig`, ou seja, antes do rosto) e `Tools/Audit/model_turn.gd` (fotos com o toon do jogo; as fotos já mostram o rosto animado novo em neutro).

## Números (todos)
| Personagem | Tris | Ossos | Partes | Ilhas UV | UV útil % | Normais inv. % | Simetria X (mm) | Ossos sem vértice |
|---|---|---|---|---|---|---|---|---|
| trinity | 45000 | 26 | 1 | 2521 | 41.9 | 0.4 | 14.6 | Cape_1, Cape_2, Cape_3, Cape_4, Weapon_R |
| dan | 45000 | 23 | 1 | 2984 | 41.6 | 0.2 | 3.7 | — |
| marie | 45000 | 25 | 1 | 3589 | 38.5 | 0.6 | 5.5 | — |
| lena | 45000 | 25 | 1 | 3497 | 36.1 | 0.8 | 10.5 | — |
| hethepheres | 45000 | 25 | 1 | 2828 | 37.1 | 0.7 | 8.6 | — |
| penelope | 60000 | 21 | 1 | 5853 | 36.2 | 0.6 | 7.1 | — |
| caesar | 60000 | 21 | 1 | 2927 | 44.1 | 0.1 | 10.5 | — |
| razor | 59975 | 21 | 1 | 2387 | 45.3 | 0.2 | 10.9 | — |

Padrão comum: **1 peça só** por modelo (corpo, roupa, cabelo, capa e arma fundidos), **2,4–5,9 mil ilhas de UV minúsculas** (36–45% da área útil), 0 triângulos degenerados, normais invertidas ≤0,8%, pesos sempre somando 1. Só a Trinity tem ossos sem vértice (capa e arma); nos outros todo osso tem peso. Penelope é a mais picotada (5 853 ilhas) e, com Caesar e Razor, tem 60 mil triângulos.

## Achados por personagem (das fotos)
- **Dan:** o melhor do grupo. Silhueta fiel, asas com penas legíveis, rosto estilizado coerente. Problemas: contorno preto riscando o rosto, cabelo branco como massa única, asas presas a Wing_1/Wing_2 (balançam por osso, mas as penas são uma casca só).
- **Marie:** capa vermelha muito boa; cabelo bob legível. Problemas: rosto estourado em branco (textura clara demais sob a luz toon), contorno do cabelo cortando o rosto, adagas fundidas às pernas.
- **Lena:** estilo coerente e rosto agradável. Problemas: coroa de espinhos e cabelo branco fundidos numa só massa, capa/manto longo rígido, contorno cortando o cabelo.
- **Hethepheres:** **o ponto fora da curva.** O rosto é uma foto realista (homem de bigode) colada num corpo estilizado: quebra o estilo do elenco todo. Corpo, capa e espada boas; espada fundida ao corpo.
- **Penelope:** estilo bom (cabelo rosa, vestido gótico). Problemas: cabelo longo rígido (só Head/Chest), laço preto como mancha, a textura mais picotada de todas.
- **Caesar:** silhueta boa, rosto estilizado; cacos de cabelo soltos nas bochechas (triângulos de cabelo na frente do rosto); formas alternativas (`Forms/`) com texturas PBR não usadas pelo jogo.
- **Razor:** chapéu esconde os olhos (por isso só boca animada); casaco longo rígido; rosto com faceta visível no queixo/boca.

## O que dá para fazer aqui e o que é [P]
| Item | Dá aqui? |
|---|---|
| Limpar cacos de cabelo no rosto (Caesar, Dan, Razor) | Sim: mesmo método do rosto limpo, estendido à bochecha |
| Rosto da Hethepheres no estilo do elenco | **Parcial:** repintar a textura do rosto a partir do retrato/conceito dela (olhos, nariz, boca estilizados); a geometria continua a mesma. Refazer a cabeça = modelagem [P] |
| Rosto estourado da Marie | Sim: ajustar tom da pele no atlas |
| Capa/casaco com balanço (Marie, Lena, Hethepheres, Caesar, Razor, Penelope cabelo) | Parcial: repesar para ossos existentes; só onde houver ossos de capa/cabelo, senão criar ossos novos no .glb (possível, sem Blender) |
| Separar armas/adagas/espadas | Sim, por conectividade (como previsto para a Trinity) |
| Atlas novo com ilhas grandes | Sim, mas é a tarefa mais pesada e mexe em todos os modelos; resultado = textura mais nítida, sem detalhe novo |

## Perguntas
1. Ordem de prioridade? Minha sugestão: (a) rosto da Hethepheres, (b) rosto estourado da Marie + cacos de cabelo, (c) balanço de capas/casacos/cabelo, (d) separar armas, (e) atlas novo.
2. Hethepheres: posso estilizar o rosto a partir do conceito dela (mudança visível de identidade)? Se existir ficha dela em `GDD/Reference-Images`, uso como alvo.

## Andamento (2026-11-26)
- Feito: rosto animado nos 8; rosto da Hethepheres estilizado; pele da Marie corrigida; cabelo traseiro da Penelope balança. Capas (Marie, Lena, Hethepheres) e saia/casaco/tabardo (Penelope, Razor, Dan) já tinham balanço.
- **Separar armas: descartado por ora.** A malha de cada modelo é uma única componente conectada (`partes_soltas = 1`), então separar por conectividade, como eu havia previsto acima, não funciona; achar a espada exigiria seleção manual por geometria. E o jogo já usa props de arma por personagem (Lumina, Dagnus, Varinha, Virtuosa), então o ganho é pequeno.
- Pendente (precisa de decisão ou modelagem): cabelo longo da Lena/Marie e cachos do Caesar (receita igual à da Penelope, mas cabelo curto rende pouco); contorno preto das mechas riscando rostos (vem do casco de contorno das mechas, não separável sem editar a malha); atlas novo de textura (maior ganho de nitidez, mas mexe em todos os modelos).
