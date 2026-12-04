# Proposta 1: identidade visual e interface
Status: **proposta para avaliação. Nada disto está implementado**; os quadros em `UI/` são mockups feitos sobre uma captura real do jogo e sobre as suas artes de referência.
Legenda: [C] canônico do livro · [A] adaptação para o jogo · [O] criação original do jogo.

## 1. Conceito
**VERDEN: THE LAST VESTIGE** (título [C]). Sensação: épico sombrio e solene, com calor dourado em meio ao índigo noturno. "Vestígio" é o fio condutor: o que resta de luz, de aura, de memória. A identidade não imita nenhum jogo; usamos como referência de *qualidade* o que Injustice 2, Mortal Kombat 11 e Mortal Kombat 1 fazem bem: enquadramento cinematográfico, HUD legível em movimento, cada lutador com apresentação própria e transições que não quebram o ritmo.

| Elemento | Proposta | Status |
|---|---|---|
| Paleta | índigo-noite `#0c0817`/`#1b1235`, ouro `#d2ab55`, carmesim `#a3203a`, pergaminho `#eadcb8`, gelo `#7fb4ff` (água/Trinity), latão `#e8b64a` (vapor/Dan) | [O] |
| Símbolo | losango com borda dourada (já usado nos rounds), o "vestígio" como fragmento de luz que se parte; molduras com cantos chanfrados | [O] |
| Tipografia | **Cinzel** (títulos, menus, nomes) e **Barlow Condensed** (números e rótulos do HUD). Ambas OFL, registradas em `Assets/Fonts/FONTS.md` | licença OFL |
| Movimento | brasas à deriva no menu, transições por dissolução em brasa e faixa dourada, cursor que "acende" o item | [O] |
| Cor por personagem | Trinity: carmesim + gelo; Dan: azul-aço + latão. Acento aplicado em moldura de retrato, barra de recurso e efeitos | [O] |

## 2. Telas (quadros em `Documentation/Propostas/UI/`)
1. **Menu principal** (`ui_menu.png`): logo dourado, os dois protagonistas ladeando, brasas, opções Luta Rápida, Treino, Galeria, Opções, Modo História (em breve), Sair. Fundo é a arena real desfocada.
2. **Seleção de personagem** (`ui_select.png`): retratos grandes, elenco com vagas bloqueadas, comparação de atributos (valores ilustrativos), resumo do estilo de luta de cada um. P1 e P2 com cursor próprio.
3. **Seleção de arena** (`ui_arenasel.png`): cartões com classificação [C]/[A]/[O] visível; só o cemitério está desbloqueado.
4. **HUD** (`ui_hud.png`): barra de vida chanfrada com "dano recente" em branco, retrato com moldura da cor do lutador, timer em losango, pontos de round, contador de combo, **barra de Vestígio em 5 segmentos**, **recurso próprio** (Água da Trinity, Vapor do Dan), **indicadores de especiais** com comando e custo, ULT que acende quando pronta.
5. **Resultado** (`ui_result.png`): vencedor, estatísticas (rounds, maior combo, dano, especiais, tempo, finalização), fala de vitória (a aprovar), botões Revanche/Seleção/Menu.

## 3. Transições e animação de interface
- Entrada em tela: elementos deslizam em 0,25 s com ease-out e um brilho dourado que percorre a moldura.
- Menu ↔ seleção: dissolução em brasas (0,5 s). Seleção → luta: carregando com o retrato dos dois enfrentando-se (vs.) e o nome da arena.
- Início de round: "ROUND N" e "LUTE" com o mesmo tratamento do logo.
- Fim: câmera lenta no golpe final, tela dessatura, banner K.O. e depois a tela de resultado.

## 4. O que cada parte exige
| Parte | Eu faço direto | Observação |
|---|---|---|
| Menus, seleção, HUD, resultado, transições | Sim, em Godot (Control, shaders e tweens) | Tudo com Cinzel/Barlow |
| Ícones de habilidade | Sim, vetoriais simples por código | Arte final de artista pode substituir |
| Retratos | Uso os que você enviou | |
| Áudio de menu | **Não** | Não há banco de sons; preciso de arquivos ou uma biblioteca CC0 que você aprove |

## 5. Plano de dano e desgaste visual (planejado, não implementado)
Objetivo: o lutador "conta a luta" no corpo.
- **Parâmetro `damage` (0 a 1)** nos materiais de roupa e pele, atualizado pelo percentual de vida (3 níveis: 70%, 40%, 15%).
- **Roupas:** máscara de rasgos e chamuscado em textura procedural, revelada por nível. Dan já tem texto no livro de vestes chamuscadas ao segurar a esfera [C]; cortes superficiais no rosto e braços também aparecem [C].
- **Sujeira e marcas:** poeira e lama acumulando nas botas e na barra da capa; mesma máscara.
- **Rosto:** troca de sobrancelhas e olhos (peças separadas no modelo), boca tensa, respiração mais pesada na pose de idle.
- **Pose:** idle fica mais curvado e a guarda mais baixa abaixo de 15%.
- **Contrato:** modelos externos precisam expor materiais com o parâmetro `damage` ou aceitar overlay; documentado em `Contrato-Modelo.md` na entrega.
- Sangue explícito fica fora do escopo inicial; ferimentos são cortes, hematomas e roupa rasgada.

## 6. Modelos v2 (limite de tempo)
Conforme sua orientação, **uma** rodada focada por personagem e depois seguimos:
- **Dan:** segunda asa e disco/turbina em cada ombro, placas no macacão, botas pesadas com acabamento dourado, lâmina retrátil no antebraço [C].
- **Trinity:** saia plissada curta, meias, botas altas com placas, capelete bordado, coroa de tranças, bolsas e correntes no cinto, luvas.
- **Critério de parada:** silhueta e cores reconhecíveis ao lado da folha de referência, sem rigging quebrado. Acabamento fino fica para modelo externo, pelo contrato existente.
