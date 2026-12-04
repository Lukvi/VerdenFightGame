# Proposta 3: as seis ultimates
Status: **proposta para avaliação; nada implementado.** Os seis conceitos partem das suas ideias; são **adaptações para o jogo [A]**, não acontecimentos literais do livro. Cada elemento está marcado [C] canônico, [A] adaptação ou [O] criação original.

## Regras comuns (para não virar "seis ataques com cores diferentes")
- Custo: 5 segmentos de Vestígio. Ativação: botão de ultimate (ou comando) com o medidor cheio. Congelamento breve do mundo (0,3 s) e corte para a câmera cinematográfica.
- Cada ultimate tem **linguagem de câmera, ritmo, paleta, som e tipo de gameplay diferentes** (tabela abaixo). A sequência é determinística: dano fixo se conectar, para ficar testável.
- Se o gatilho falhar (golpe no vazio, bloqueado quando aplicável), há versão curta sem cinemática e o medidor é parcialmente devolvido, como ponto de balanceamento a validar jogando.
- Som: o projeto **não tem áudio**. Descrevo o desenho sonoro, mas faltam arquivos; ver pendência no fim.

| | Linguagem de câmera | Paleta | Ritmo | Tipo de gameplay |
|---|---|---|---|---|
| T1 Veredito da Clarividência | quadros travados e cortes secos em frame congelado | branco, violeta, mundo dessaturado | lento e depois instantâneo | leitura/marca + sequência de cortes |
| T2 Maré de Lumina | órbita fluida, ângulos baixos, câmera que "nada" | turquesa, azul, espuma | contínuo, em ondas | projétil/arrasto com parede |
| T3 Luz que Rompe a Escuridão | closeups da espada e do olhar, depois plano aberto anamórfico | preto, dourado, branco | carga lenta, estouro | carga e corte final de onda |
| D1 Asas de Mubarak | acompanha em voo, vertical, linhas de velocidade | aço, laranja de jato | rápido e crescente | agarra e leva ao alto, mergulhos |
| D2 Arsenal do Príncipe | montagem de insertos mecânicos, cortes rápidos | latão, verde de vapor, faíscas | staccato, em cliques | sequência de dispositivos, escala com cargas |
| D3 Inabalável | câmera baixa, heroica, tremida na mão e plano-sequência | brasa, vermelho, laranja, distorção de calor | segura, pausa, explosão | contra-ataque (armadura) |

---

## T1. Veredito da Clarividência (Trinity)
**Conceito.** Trinity lê o rastro de aura do adversário e executa uma sequência exata de cortes com Lumina. Base: Clarividência [C] (percepção de auras e rastros), esgrima [C]. A ultimate é [A]. **Não é previsão ilimitada:** ela lê só o que o rastro de aura do alvo mostra *naquele instante* (o movimento em curso e o rastro recente).

**Gatilho e condição.** Ativável quando o adversário estiver a distância média e **não estiver em hitstun longo** (é uma ultimate de neutro/punição). Se o oponente estiver sob **Leitura de Aura** ativa (marca) o dano sobe.
**Sequência (≈ 6,5 s).**
1. 0,0–0,6: Trinity fecha os olhos. O mundo dessatura, som abafa. Fios de aura violeta/branca emergem de ambos os corpos e do chão. Câmera lateral travada, leve aproximação.
2. 0,6–2,0: **"Leitura"**: o adversário aparece em silhueta com linhas de aura (pontos de articulação, rastros recentes). Câmera em plano médio de Trinity, olhos se abrem (brilho violeta). Closeup do fio de aura entre os dois.
3. 2,0–4,8: **Sete cortes em quadros congelados.** Cada corte: corte seco para outro ângulo travado (frontal, alto, baixo, costas, perfil, closeup da lâmina, plano geral) mostrando o adversário já cortado em silhueta; só o clarão do fio da lâmina e uma linha branca. Entre cortes, 6 quadros de silêncio. Mundo continua dessaturado.
4. 4,8–5,6: Quadros congelados "liberam" ao mesmo tempo: o adversário reage a todos os cortes de uma vez, com 7 linhas brancas que se abrem no corpo e o som volta com estrondo.
5. 5,6–6,5: Trinity embainha/baixa a lâmina de costas para o inimigo; cor volta ao mundo.

**Animações novas.** Olhos fechados/abrir, 7 poses de corte (alto, baixo, diagonais, estocada, giro, meia-lua, vertical), postura final de embainhar; reação do alvo congelada e depois "liberada".
**Efeitos.** Fios de aura (linhas luminosas), dessaturação por pós-processamento, quadros congelados com recorte, linhas de corte brancas, pulso no impacto final. Lumina deixa rastro branco-violeta.
**Som (descrição).** Silêncio e batimento; um "tom" suave por corte; ruído branco; estrondo seco na liberação.
**Câmera.** Travada, sem movimento orgânico (o oposto das outras). Cortes em ângulos fixos. Shake apenas na liberação.
**Gameplay.** 7 hits, dano fixo total ~400 (rascunho), sem escalonamento; ignora bloqueio se a Leitura estiver ativa. Cooldown de 5 s de ultimate evitado por consumo do medidor.
**Cenário.** Os fios de aura marcam as lápides próximas, que apagam a vela/brilho; rachaduras no chão no ponto do último corte.

| Elemento | Status |
|---|---|
| Clarividência (percepção de aura/rastros) | [C] |
| Lumina e esgrima | [C] |
| Sequência de 7 cortes, dessaturação, congelamentos | [A]/[O] |
| Nome "Veredito da Clarividência" | [A] (sugerido pelo usuário) |
| Previsão ilimitada | **não usada** |

## T2. Maré de Lumina (Trinity)
**Conceito.** Trinity ergue a água do ambiente, a molda em lâminas e correntes, e termina com uma onda pressurizada. Base: controle de água [C], lâmina líquida de poça [C], jato de água gelada [C], barreira líquida [C], técnica de lâmina com água [C]. A ultimate é [A].
**Gatilho.** Distância média a longa; o oponente é arrastado pela corrente (então vale como "ult de zona").
**Sequência (≈ 7 s).**
1. 0,0–0,8: Trinity finca Lumina no chão; as poças do cemitério e a névoa se aglutinam ao redor da lâmina. Câmera baixa, quase ao nível da poça, ondulações.
2. 0,8–2,2: **Lâminas líquidas**: 5 lâminas de água se formam ao redor do adversário (círculo). Câmera orbita 180° devagar, passando pelas lâminas.
3. 2,2–4,0: **Corrente**: as lâminas giram e cortam; uma corrente envolve e arrasta o adversário em espiral até a lateral do palco (hits em sequência). Câmera acompanha o adversário na espiral, depois sobe.
4. 4,0–5,2: Trinity salta e gira, a lâmina brilha em turquesa (água com Lumina). Time-slice leve.
5. 5,2–7,0: **Onda pressurizada**: golpe final que libera uma parede de água em jato que atravessa a tela até a borda do palco, com quebra de cerca e lápides; **pausa em impacto**, gotas em câmera lenta, cor volta.

**Animações novas.** Fincar espada, movimento de "puxar" água com as mãos, salto-giro, golpe final em duas mãos, queda do alvo em espiral.
**Efeitos.** Água por partículas e meshes translúcidos com normal animada, gotas, névoa que se condensa, refração leve, espuma na onda, poças aparecendo no chão após.
**Som (desc.).** Gotejar que sobe a rugido de corrente; sino cristalino quando Lumina brilha; estrondo úmido na onda.
**Câmera.** Fluida e orbital, ângulos baixos (contraste com a câmera travada de T1).
**Gameplay.** 6 a 8 hits + onda; dano ~360 (rascunho); consome a **reserva de Água** além do medidor (se não tiver, usa a umidade do ambiente com dano menor). Encosta o adversário na parede (wall splat).
**Cenário.** Usa poças reais do cemitério; quebra cerca e lápides; deixa o chão molhado (reflexos) no resto da luta.

| Elemento | Status |
|---|---|
| Controle de água, lâmina de poça, jato de água gelada | [C] |
| Técnica com água na lâmina | [C] (menção) |
| Sequência, arrasto em espiral, parede de água | [A]/[O] |
| Nome "Maré de Lumina" | [A] |

## T3. Luz que Rompe a Escuridão (Trinity)
**Conceito.** Concentração de magia em Lumina, sequência de golpes e corte final que libera onda de impacto. Base: Vindheed, o Corte da Ventania [C], clarão e feixe; magia concentrada na lâmina [C]. A ultimate é [A], com nome do usuário. **A espada continua o centro**, sem feixes genéricos.
**Gatilho.** Combo ou distância curta; é a ult "de clímax", com carga.
**Sequência (≈ 8 s).**
1. 0,0–1,2: Tudo escurece (o cemitério quase some, só silhuetas). Closeup da lâmina de Lumina, depois dos olhos de Trinity. Respiração e batimento.
2. 1,2–2,8: **Carga**: a lâmina acende em dourado e branco em ondas; vento nas vestes e na capa; poeira sobe. Plano médio ascendente (contra-plongée).
3. 2,8–5,0: **Três golpes** rápidos em arcos de luz (cada um um traço dourado que fica na tela), o adversário recebe os 3 e é empurrado, com câmera em planos cortados de lado a lado.
4. 5,0–6,2: Trinity salta e gira (como nos saltos do livro), enquanto o brilho aumenta até o branco total (tela clareia).
5. 6,2–8,0: **O corte.** Plano aberto anamórfico: um único golpe vertical libera uma onda de impacto que cruza o palco; a luz recorta a catedral ao fundo (a luz "rompe" a escuridão: o céu clareia por um instante). Tremor forte, pausa em branco, retorno.

**Animações novas.** Postura de carga com vento, 3 arcos (um com giro), salto com giro, golpe vertical final.
**Efeitos.** Escurecimento do cenário, traços luminosos persistentes, aumento de iluminação em tempo real, onda de choque (mesh e distorção), partículas de poeira/pétalas de luz, flare.
**Som (desc.).** Graves em crescendo, notas agudas cristalinas, silêncio imediatamente antes do corte, estrondo.
**Câmera.** Closeups estáticos na carga, cortes ritmados nos golpes, wide anamórfico no final (oposta a T1 e T2).
**Gameplay.** Carga de 1,2 s (vulnerável só no começo); 3 hits + onda; dano ~420 (rascunho, a maior das três); sem projétil, mas empurra e quebra guarda.
**Cenário.** Poeira e folhas sobem, vitrais da catedral ao fundo acendem, lápides próximas ficam com a sombra projetada pelo corte.

| Elemento | Status |
|---|---|
| Vindheed (nome e uso: feixe de luz no fio de Lumina, salto e giro) | [C] |
| Sequência de 3 golpes, onda de impacto, escurecimento | [A]/[O] |
| Nome "Luz que Rompe a Escuridão" | [A] |

---

## D1. Asas de Mubarak (Dan)
**Conceito.** Dan usa as asas mecânicas e a propulsão para uma série de ataques aéreos e mergulhos potencializados por velocidade. Base: asas e cilindros de gás nas juntas [C], voo e socos em voo [C], Mubarak [C]. A ultimate é [A].
**Gatilho.** Distância curta/média (ele agarra e leva ao alto), ou no ar.
**Sequência (≈ 7 s).**
1. 0,0–0,7: Dan puxa a alavanca; as asas se estendem com estalo metálico; câmera na altura do ombro, turbinas girando, vapor.
2. 0,7–1,6: Explosão de propulsão: ele agarra o adversário e sobe em linha reta até os pináculos da catedral (câmera segue verticalmente, o chão encolhe).
3. 1,6–4,6: **Três mergulhos**: Dan solta, cruza o céu, mergulha e acerta (soco, joelhada, cotovelada), voltando ao alto entre cada um. Linhas de velocidade; câmera de acompanhamento, ângulos inclinados.
4. 4,6–5,6: Ele sobe acima da lua (silhueta com asas abertas, closeup do olhar), pausa.
5. 5,6–7,0: **Mergulho final** em velocidade máxima, impacto no chão com cratera e onda de ar; câmera trava no impacto e depois recua.

**Animações novas.** Abrir asas, voo, 3 golpes em mergulho, agarrar e carregar, pouso agachado, queda do alvo com giro.
**Efeitos.** Jatos laterais, vapor, linhas de velocidade, rastros nas asas, anéis de condensação, cratera e poeira, relâmpago de ar.
**Som (desc.).** Estalo mecânico, turbina em crescendo, "whoosh" Doppler, estrondo metálico.
**Câmera.** Vertical e de acompanhamento (a mais móvel e a mais alta do conjunto).
**Gameplay.** Agarra (ignora bloqueio) → 4 hits → mergulho; dano ~390 (rascunho); consome 2 cargas de vapor além do medidor.
**Cenário.** Sobe e quebra um pináculo da catedral ao fundo, cratera no chão, folhas e poeira.

| Elemento | Status |
|---|---|
| Asas mecânicas com gás, voo, socos em voo | [C] |
| Agarrar e levar ao alto, mergulhos em série | [A]/[O] |
| Nome "Asas de Mubarak" | [A] |

## D2. Arsenal do Príncipe (Dan)
**Conceito.** Sequência baseada nas invenções de Dan: dardos, lâmina do antebraço, cilindro de vapor, asas e golpes físicos. Base: dardos explosivos do punho esquerdo [C], lâmina que projeta do antebraço [C], cilindro de vapor [C], asas [C], manopla/invenções no livro [C]. A ultimate é [A].
**Gatilho.** Combo ou distância curta; **o dano escala com as cargas de vapor e dardos**.
**Sequência (≈ 6,5 s).**
1. 0,0–0,6: Dan abre o casaco e mostra o arsenal (closeup das peças): cilindros, dardos, lâmina.
2. 0,6–1,6: **Dardos**: rajada do punho esquerdo, pequenas explosões nos pés e ombros do adversário. Inserto (quadro mecânico) com cada dardo.
3. 1,6–3,0: **Lâmina de antebraço**: 3 cortes rápidos. Inserto do mecanismo estalando.
4. 3,0–4,4: Ele fura um cilindro: **vapor** explode e o adversário voa contra o cenário. Câmera no cilindro furando, depois larga.
5. 4,4–5,4: Impulso de asa e voadora com os dois pés.
6. 5,4–6,5: Soco final metálico ("estrondo metálico" do livro), mini-explosão de vapor e pausa.

**Animações novas.** Abrir o casaco, rajada de dardos, 3 cortes de lâmina, furar cilindro, impulso de asa, voadora, soco final.
**Efeitos.** Faíscas, explosões pequenas e seguidas, vapor denso e quente, brilho latão, insertos de UI mecânicos (engrenagens).
**Som (desc.).** Clicks mecânicos, "tss" de vapor, estalos metálicos, explosões curtas.
**Câmera.** Montagem em cortes curtos, ângulos fechados e insertos (contraste com D1 e D3).
**Gameplay.** 9 hits em sequência; dano base ~300 + 20 por carga gasta (até ~380); consome todas as cargas.
**Cenário.** Marca de explosões no chão, vapor se espalha e reduz a visibilidade por 2 s, cerca de ferro entortada.

| Elemento | Status |
|---|---|
| Dardos do punho, lâmina do antebraço, cilindro de vapor, asas | [C] |
| Montagem em insertos, ordem da sequência | [A]/[O] |
| Nome "Arsenal do Príncipe" | [A] |

## D3. Inabalável (Dan)
**Conceito.** Dan suporta um ataque intenso com as mãos e contra-ataca com golpes brutais. Base: cena em que segura a esfera de energia com as próprias mãos para proteger seu povo, chamuscando as vestes [C] (trecho localizado e consultado), Dan luta com punhos [C]. A ultimate é [A].
**Gatilho.** É uma **ultimate de contra-ataque (armadura)**: ativada durante o startup de um ataque do adversário (janela curta). Se o adversário não ataca na janela, a ultimate é devolvida parcialmente e não gasta tudo. Não funciona contra agarrões.
**Sequência (≈ 8 s).**
1. 0,0–0,8: Dan planta os pés, estende as mãos. Câmera baixa e heroica, plano fechado nas mãos e nos olhos. O golpe do inimigo chega em câmera lenta.
2. 0,8–3,0: **Segura.** O impacto empurra o chão, vestes chamuscam, sulcos de terra sob as botas, distorção de calor; plano-sequência com tremor de câmera na mão. Dan não recua.
3. 3,0–3,6: Pausa de silêncio. Ele fecha as mãos e o golpe do inimigo é comprimido, o brilho vermelho vaza entre os dedos.
4. 3,6–7,0: **Contra-ataque:** sequência brutal de socos, cotoveladas e uma joelhada, cada impacto com zoom de impacto e abalo; o adversário é arrastado pelo palco sem sair do enquadramento (plano-sequência).
5. 7,0–8,0: Soco final com o brilho absorvido, o adversário voa e racha uma lápide; Dan fica de pé, vestes rasgadas.

**Animações novas.** Postura de resistência, mãos segurando energia, sequência de 6 golpes, soco final, reação do alvo com arrasto.
**Efeitos.** Brasa, ondas de calor (distorção), poeira levantada pelo empurrão, vestes **danificadas persistentemente** (usa o sistema de dano), flare de impacto.
**Som (desc.).** Graves comprimidos, silêncio antes do contra-ataque, impactos pesados e secos.
**Câmera.** Handheld e plano-sequência, baixa, a mais "física" (contra a estática de T1).
**Gameplay.** Janela de ativação; armadura absorve 1 golpe (não projétil de longa duração), dano da sequência ~410 (rascunho) mais o dano absorvido convertido (limite). Risco/benefício claro.
**Cenário.** Sulcos no chão, lápide trincada, folhas queimadas.

| Elemento | Status |
|---|---|
| Segurar a esfera com as mãos, vestes chamuscadas | [C] |
| Contra-ataque brutal em sequência | [A]/[O] |
| Nome "Inabalável" | [A] |

---

## O que precisa existir para implementar (pendências)
- **Câmera cinematográfica** (sistema de planos com tempos): construir uma vez e reutilizar.
- **Animações** de cada ultimate em cada personagem (sem retarget externo).
- **Efeitos**: água, aura, vapor, brasas, distorção de calor, onda de choque, dessaturação.
- **Áudio:** nenhum arquivo existe; preciso que você forneça, ou que aprove uma biblioteca CC0, ou aceite o jogo sem som por ora.
- **Teste jogado:** cada ultimate só conta como concluída com vídeo da execução no Godot e seu teste.

## Ordem sugerida de implementação (depois da sua aprovação)
Uma ultimate por vez, começando por **T3 (Luz que Rompe a Escuridão)** e **D1 (Asas de Mubarak)**, as duas mais distintas visualmente; depois T1 e D3; por último T2 e D2 (as mais dependentes de efeitos). Cada uma com vídeo e pausa.
