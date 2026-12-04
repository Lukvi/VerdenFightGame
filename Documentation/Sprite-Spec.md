# Especificação de sprites (2D HD)

O jogo carrega sprites automaticamente de `Assets/Characters/<id>/Sprites/<anim>/*.png`.
Se a pasta não existir, o jogo usa o "DEV RIG" provisório (silhueta desenhada por código, marcada na tela).

## Formato
- PNG com transparência, um arquivo por frame, nomes ordenáveis: `00.png`, `01.png`, ...
- Todos os frames do mesmo personagem com o **mesmo tamanho de tela** (sugerido 640x640 px) e **pivô nos pés**, centro horizontal.
- Escala: 190 px = 1 m. Personagem de 1,8 m ≈ 342 px de altura (sugestão: desenhar em 2x e reduzir).
- O personagem é desenhado **olhando para a direita**; o jogo espelha automaticamente.

## Animações e quantidade sugerida de frames
| Pasta | Uso | Frames |
|---|---|---|
| idle | parado (loop) | 8 |
| walk | andar (loop) | 8 |
| crouch | agachado (loop) | 4 |
| jump | pulo | 6 |
| light | ataque leve | 6 |
| heavy | ataque pesado | 10 |
| low | ataque baixo | 6 |
| air | ataque aéreo | 6 |
| grab | agarrão | 8 |
| block | defesa | 3 |
| hit | reação a dano | 3 |
| ko | derrota | 8 |

Os frames de ataque são distribuídos **proporcionalmente** ao tempo do golpe (startup+active+recovery em `Game/Data/Characters/<id>.json`), então o frame "de impacto" deve cair por volta de `startup/total` da sequência. Ex.: leve do Trinity = 16 frames de jogo (startup 5), em 6 frames de arte o impacto deve estar no frame 02.

## Retratos
`Assets/Characters/<id>/Portrait/portrait.png` (256x256). Já gerados a partir dos conceitos enviados.

## Conceitos de referência (enviados pelo projeto)
- **Dan:** cabelo curto branco, olhos azul-claros, uniforme preto com detalhes dourados e gola/vincos vermelhos, corrente/amuleto dourado, uma asa mecânica/emplumada cinza no ombro. (Asa e poderes: criação do projeto; canonicidade [?].)
- **Trinity:** cabelo longo castanho-avermelhado com trança lateral, olhos castanhos, capa vermelha de gola alta com brasão, túnica cáqui com correias e correntes, luvas marrons, espada longa (Lumina).
- Em `GDD/Reference-Images/`: dois frames de gameplay de referência (Marie vs Trinity, Razor vs Trinity) que definem o enquadramento, HUD e escala.
