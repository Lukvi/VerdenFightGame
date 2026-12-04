# VERDEN: THE LAST VESTIGE

Jogo de luta 2.5D (direção final em 3D) ambientado no universo de Verden. Engine: Godot 4.3 (GDScript).

## Executar
1. Instale o Godot 4.3 (standard, não precisa .NET), abra `project.godot` pelo Project Manager (Import) e pressione F5: a cena padrão (`Game/Core/App.tscn`) abre o menu principal 3D (Jogar, Versus, Treinamento, CPU x CPU, Galeria, Opções) e segue para seleção de personagem/arena e luta. A luta direta (sem menu) continua em `Game/Core/Main.tscn`. A versão 2D antiga é `Main2D.tscn`.
   Na primeira abertura o Godot importa os arquivos; erros de "class not found" somem após o import.
2. Controles — P1: A/D mover (toque duplo = dash), W pular, S agachar, J leve, K médio, L pesado, I agarrão, U especial (com direção: neutro/frente/trás/baixo/ar), O ultimate (medidor cheio). P2: setas, `,` leve, `.` médio, `/` pesado, `;` agarrão, `'` especial, `]` ultimate. Segure para trás para bloquear. R reinicia. Esc pausa. **Ultimate: um único comando (O / `]`, sem direcional)** — com o medidor cheio, o jogo sorteia uma das 3 ultimates do personagem (mesma chance, nunca a mesma duas vezes seguidas; a CPU usa o mesmo sorteio). Ícones de ajuda na lateral (F5–F8). **Treino:** F9 abre as ferramentas de teste (resetar posições, vida, medidor, CPU, forçar/disparar cada ultimate); elas não existem nos outros modos. CPU x CPU e níveis de IA são escolhidos no menu; a revanche preserva modo, lados e níveis.

Animações: `Documentation/Contrato-Animacao.md`. Modelos 3D v1: `Assets/Characters/<id>/Model/`; contrato em `Documentation/Contrato-Modelo.md`; movimentação em `Documentation/Movimentacao.md`.

## Testes
`godot --headless --path . -s Tests/run_tests.gd`
Captura de tela: `xvfb-run -a godot --path . --rendering-driver opengl3 -s Tests/screenshot.gd -- saida.png`

## Estrutura
`GDD/` documentos de design e referências · `Assets/` arte e áudio · `Game/` código e dados · `Documentation/` especificações (sprites) · `Tests/`.

Lógica de combate (`FighterLogic`, `FightSim`) é independente de apresentação. Para adicionar personagem: criar `Game/Data/Characters/<id>.json` e sprites em `Assets/Characters/<id>/Sprites/`.
