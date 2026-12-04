# Movesets dos novos personagens — especificação 15.1

Gerado por `Tools/Roster/gen_new_chars.py` (mesma fonte dos JSON de combate). Números: CRIAÇÃO ORIGINAL calibrada com Trinity/Dan.
Classificação: **[C]** canônico (com linha do livro) · **[A]** adaptação · **[O]** original · **[?]** dúvida.
Comandos: normais = Leve/Médio/Pesado/Agarrão (+ ↓ para golpes baixos); Especial = botão de especial + direção (neutro/→/←/↓/no ar); Ultimate = botão de ult (sorteio entre 3; treino escolhe).

## Marie — Controladora de espaço: névoa, esferas e Dagnus (adaga)
- HP 940 · velocidade 0.05 · recurso: nevoa
- Origem: Marie Chilgster / Le Fay [C]; névoa, esfera de energia, soco envolto em névoa, correntes, aparecer na névoa, adaga Dagnus [C]. Cura com custo físico [C] NÃO implementada (sem aliado em 1v1). Nomes dos golpes e números: ADAPTAÇÃO/CRIAÇÃO ORIGINAL.

| Golpe | Cl. | Comando | Q (st/at/rc) | Alcance | Dano | Hitstun | Knockback | Combina com | Bloqueio / contra | VFX | SFX | Condições / base no livro |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Corte Rápido de Dagnus** | [A] | Leve | 5/3/8 | 1.2 (alcance 1.2 u) | 36 | 15 | 0.05 | heavy, low, medium, special | bloqueável | rastro fino carmesim | corte curto | ; Dagnus é a adaga Le Fay [C: livro 2674]; cortes laterais [C: 3647] |
| **Estocada de Dagnus** | [A] | Médio | 8/3/13 | 1.4 (alcance 1.4 u) | 60 | 19 | 0.07 | heavy, special | bloqueável | faísca escarlate na ponta | estocada | avança levemente; estocadas com Dagnus [C: 10608, 10755] |
| **Soco de Névoa** | [C] | Pesado | 14/4/22 | 1.5 (alcance 1.5 u) | 108 | 24 | 0.13 | special | bloqueável | explosão de névoa carmesim no impacto | impacto grave + sopro | ; braço envolto em névoa quebra parede [C: 1360] |
| **Corte Baixo** | [O] | ↓ + Leve | 7/3/10 | 1.15 (alcance 1.15 u) | 34 | 14 | 0.04 | heavy, low_m, special | baixo: bloqueio agachado | rastro baixo | corte curto | ; forma de jogo |
| **Varrida de Dagnus** | [A] | ↓ + Médio | 9/3/14 | 1.35 (alcance 1.35 u) | 52 | 17 | 0.05 | special | baixo: bloqueio agachado | arco carmesim rente ao chão | corte médio | ; golpes baixos com a adaga [A] |
| **Corte Aéreo** | [A] | Leve/Médio no ar | 6/6/6 | 1.2 (alcance 1.2 u) | 58 | 20 | 0.08 | — | alto: bloqueio em pé falha só se agachado | rastro em arco | corte curto | só no ar; luta com Dagnus [C] |
| **Laço de Névoa** | [A] | Agarrão | 7/2/26 | 0.95 (alcance 0.95 u) | 115 | 30 | 0.2 | — | ignora bloqueio | fios de névoa envolvem o alvo | corrente + impacto | ignora bloqueio; alcance curto; correntes/cordas de névoa prendem [C: 1680, 14026] |
| **Esfera Carmesim** | [C] | Especial | 10/1/22 | proj. 0.8→ (projétil r=0.42 vx=0.12 vida 80 q.) | 62 | 22 | 0.12 | — | bloqueável | esfera de névoa com halo; explosão | carga + detonação | projétil lento (80 q.); custa 20 névoa; esfera energética que explode [C: 1325] |
| **Passo na Névoa** | [C] | Especial + → | 4/12/20 | 1.1 (alcance 1.1 u) | 44 | 18 | 0.08 | — | bloqueável | dissolve em névoa e reaparece | sopro | só no chão; surge na lateral pelas brumas [C: 16299, 14059]; NÃO é teleporte livre: alcance fixo ~1,8 u, invulnerável q.3-11, 25 névoa |
| **Correntes de Névoa** | [C] | Especial + ← | 11/1/24 | proj. 0.8→ (projétil r=0.3 vx=0.2 vida 42 q.) | 22 | 40 | 0.02 | — | bloqueável | corrente carmesim | corrente | baixo dano, hitstun longo (40 q.), sem knockback; correntes imobilizam [C: 1680] |
| **Feixe de Névoa** | [C] | Especial + ↓ | 8/1/18 | proj. 0.7→ (projétil r=0.22 vx=0.3 vida 36 q.) | 46 | 18 | 0.07 | — | bloqueável | lança fina carmesim | estalo cortante | projétil rápido; 15 névoa; feixe de névoa corta capa e arranha [C: 1327] |
| **Esfera Descendente** | [A] | Especial no ar | 6/1/16 | proj. 0.6→ (projétil r=0.36 vx=0.14 vida 50 q.) | 56 | 20 | 0.08 | — | bloqueável | esfera diagonal | carga curta | só no ar; esfera [C] disparada do ar [A] |
| **Véu Escarlate** | [A] | Ult (sorteio) / treino: neutro | 12+400 q. cinemática | 3.0 (alcance 3.0 u) | 290 | 50 (final) | 0.6 | — | unblockable | arena tomada por névoa, cortes de Dagnus, esferas | orquestral + cortes | 100 medidor; névoa cobre área [C: 1591, 2150]; aparece atrás do alvo [C: 14059]; nome/sequência = adaptação proposta |
| **Dagnus: Ruptura** | [A] | Ult (sorteio) / treino: → | 12+350 q. cinemática | 2.6 (alcance 2.6 u) | 290 | 55 (final) | 0.8 | — | unblockable | silhueta cortando, descarga | cortes secos + descarga | 100 medidor; ponta no pescoço 'rápida como um raio' [C: 7552], rastro mágico da lâmina [C: 3647]; nome = adaptação |
| **Dilúvio Carmesim** | [A] | Ult (sorteio) / treino: ↓ | 12+400 q. cinemática | 4.0 (alcance 4.0 u) | 290 | 60 (final) | 0.9 | — | unblockable | chuva de esferas convergindo | esferas + feixes | 100 medidor + 30 névoa; esferas giratórias de névoa [C: 9395-9402, sob controle de Razor: FLAG] ; adaptação |

## Lena — Maga de chi: luz de varinha, esquiva e punição
- HP 900 · velocidade 0.06 · recurso: chi
- Origem: Princesa Lena de Mubarak, irmã de Dan [C]; varinha mágica e feitiços de luz (feixes, escudo, vinhas, levitação) [C]; domínio do chi (percepção desacelerada, esquiva, golpe com a ponta da varinha, exaustão) [C]. Adaga cerimonial é da seita e usada uma vez [C], não é arma dela. Alquimia: só uma fala [C]; sem golpe alquímico. Nomes e números: ADAPTAÇÃO/CRIAÇÃO ORIGINAL.

| Golpe | Cl. | Comando | Q (st/at/rc) | Alcance | Dano | Hitstun | Knockback | Combina com | Bloqueio / contra | VFX | SFX | Condições / base no livro |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Toque da Varinha** | [C] | Leve | 4/3/8 | 1.15 (alcance 1.15 u) | 32 | 14 | 0.04 | heavy, low, medium, special | bloqueável | faísca dourada | estalo leve | ; golpe rápido com a ponta da varinha como extensão da mão [C: 10681] |
| **Giro de Varinha** | [A] | Médio | 7/3/12 | 1.35 (alcance 1.35 u) | 54 | 18 | 0.06 | heavy, special | bloqueável | arco dourado | sopro + estalo | avança levemente; luta fluida 'como dançando' [C: 10681] |
| **Corte de Luz** | [A] | Pesado | 13/4/21 | 1.5 (alcance 1.5 u) | 100 | 23 | 0.12 | special | bloqueável | lâmina de luz curta | corte de luz | ; feixes como lâminas de energia [C: 7899] |
| **Varrida Baixa** | [O] | ↓ + Leve | 6/3/10 | 1.1 (alcance 1.1 u) | 30 | 13 | 0.04 | heavy, low_m, special | baixo: bloqueio agachado | rastro baixo | estalo curto | ; forma de jogo |
| **Estocada Baixa da Varinha** | [A] | ↓ + Médio | 8/3/13 | 1.3 (alcance 1.3 u) | 48 | 16 | 0.05 | special | baixo: bloqueio agachado | faísca baixa | estalo | ; ponta da varinha [C: 10681] |
| **Golpe Aéreo** | [O] | Leve/Médio no ar | 5/6/6 | 1.15 (alcance 1.15 u) | 52 | 19 | 0.07 | — | alto: bloqueio em pé falha só se agachado | arco dourado | estalo | só no ar; forma de jogo |
| **Levitação** | [C] | Agarrão | 6/2/26 | 1.2 (alcance 1.2 u) | 105 | 30 | 0.22 | — | ignora bloqueio | aura dourada envolvendo o alvo | zumbido mágico | ignora bloqueio; alcance 1,2; feitiço que imobiliza e levanta Trinity [C: 814, 6980] |
| **Feixe de Luz** | [C] | Especial | 8/1/17 | proj. 0.7→ (projétil r=0.22 vx=0.28 vida 38 q.) | 44 | 17 | 0.06 | — | bloqueável | feixe fino dourado | disparo de luz | 10 chi; feixe de luz da ponta da varinha [C: 814, 844, 7899] |
| **Passo de Chi** | [C] | Especial + → | 3/10/20 | 1.4 (alcance 1.4 u) | 58 | 20 | 0.1 | — | bloqueável | rastro de fumaça branca (chi) [C: 10679] | sopro | invulnerável q.2-9; 20 chi; esquiva fluida + golpe rápido com chi [C: 10681] |
| **Percepção do Chi** | [C] | Especial + ← | 3/20/16 | 0.1 (alcance 0.1 u) | - | - | - | — | parry→sp_chi_riposte | aura branca | sino suave | parry q.3-23; 15 chi; se aparar: Contra-golpe; sentidos ampliados, vê o golpe antes dele [C: 10680-10681]; contra-ataque = adaptação |
| **Contra-golpe de Chi** | [A] | automático (parry) | 4/3/16 | 1.7 (alcance 1.7 u) | 105 | 28 | 0.14 | — | bloqueável | corte de luz + fumaça branca | impacto cortante | só após parry; resposta da Percepção do Chi |
| **Vinhas de Luz** | [C] | Especial + ↓ | 13/2/22 | proj. 1.4→ (projétil r=0.6 vx=0.0 vida 70 q.) | 28 | 30 | 0.0 | — | baixo: bloqueio agachado | vinhas luminosas no chão | crescimento + estalo | zona baixa, 2 acertos; 30 chi; vinhas de luz prendem criatura [C: 6841] |
| **Feixe de Luz (ar)** | [A] | Especial no ar | 6/1/15 | proj. 0.6→ (projétil r=0.24 vx=0.17 vida 40 q.) | 48 | 19 | 0.07 | — | bloqueável | feixe diagonal | disparo de luz | só no ar; feixe [C] disparado do ar [A] |
| **Feixes da Princesa** | [A] | Ult (sorteio) / treino: neutro | 12+380 q. cinemática | 3.2 (alcance 3.2 u) | 280 | 50 (final) | 0.7 | — | unblockable | salva de feixes dourados | feixes + final | 100 medidor; feixes como lâminas [C: 7899]; substitui 'Lâmina da Princesa' (a adaga não é arma dela [C]) |
| **Chi Desacelerado** | [A] | Ult (sorteio) / treino: → | 12+360 q. cinemática | 2.2 (alcance 2.2 u) | 280 | 50 (final) | 0.6 | — | unblockable | mundo dessaturado, fumaça branca, golpes em sequência | batimento lento + golpes | 100 medidor + 30 chi; percepção desacelerada, golpes certeiros, exaustão [C: 10678-10683]; substitui 'Fórmula de Sobrevivência' (alquimia sem suporte) |
| **Última Heresia** | [A] | Ult (sorteio) / treino: ↓ | 12+420 q. cinemática | 3.4 (alcance 3.4 u) | 280 | 60 (final) | 0.8 | — | unblockable | luz roxa que se torna dourada; pulsos; explosão | coral abafado + pulsos + final | 100 medidor; confronto com o líder morkeísta [C: 887-1032]; luz roxa → dourada pura [C: 1032]; adaptação |

## Hethephéres — Espadachim de alcance e contra-ataque: guarda, runas e punição
- HP 1100 · velocidade 0.036 · recurso: runa
- Origem: Marechal [C]; espadachim com a espada A Virtuosa [C] (Runa da Fúria e Runa de Absorção são poderes da ESPADA [C], não magia dele); resistência alta mas ferido com frequência [C]; bengala em uma cena [C], não é arma. Estocada própria e cortes diagonais frequentes NÃO são marcas dele no livro (2 passagens): estocada = ADAPTAÇÃO flagrada [?]. Números: CRIAÇÃO ORIGINAL.

| Golpe | Cl. | Comando | Q (st/at/rc) | Alcance | Dano | Hitstun | Knockback | Combina com | Bloqueio / contra | VFX | SFX | Condições / base no livro |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Corte Horizontal** | [C] | Leve | 6/3/10 | 1.5 (alcance 1.5 u) | 44 | 17 | 0.06 | heavy, low, medium, special | bloqueável | arco prateado | corte | ; golpes laterais/horizontais [C: 15334, 10504] |
| **Corte Descendente** | [C] | Médio | 9/3/15 | 1.7 (alcance 1.7 u) | 66 | 20 | 0.09 | heavy, special | bloqueável | arco prateado | corte pesado | avança levemente; arcos descendentes [C: 3284, 15457] |
| **Golpe Largo de A Virtuosa** | [C] | Pesado | 15/4/24 | 1.8 (alcance 1.8 u) | 118 | 25 | 0.14 | special | bloqueável | arco largo prateado e dourado | corte grave | ; espada larga/longa [C: 15457, 16069] |
| **Chute Baixo** | [A] | ↓ + Leve | 8/3/11 | 1.4 (alcance 1.4 u) | 40 | 15 | 0.04 | heavy, low_m, special | baixo: bloqueio agachado | poeira | impacto | ; usa chutes [C: 6950] |
| **Corte Baixo** | [O] | ↓ + Médio | 10/3/16 | 1.6 (alcance 1.6 u) | 58 | 18 | 0.06 | special | baixo: bloqueio agachado | arco baixo | corte | ; forma de jogo |
| **Corte Aéreo** | [O] | Leve/Médio no ar | 7/6/7 | 1.4 (alcance 1.4 u) | 70 | 21 | 0.09 | — | alto: bloqueio em pé falha só se agachado | arco | corte | só no ar; forma de jogo |
| **Golpe de Cabo** | [A] | Agarrão | 8/2/27 | 0.9 (alcance 0.9 u) | 110 | 30 | 0.2 | — | ignora bloqueio | faísca | impacto seco | ignora bloqueio; alcance 0,9; golpe com o cabo da espada [C: 15273]; quebra de guarda |
| **Corte Diagonal** | [C] | Especial | 13/3/22 | 1.9 (alcance 1.9 u) | 88 | 23 | 0.13 | — | bloqueável | arco diagonal prateado | corte longo | avança; corte diagonal [C: 7592, 7613 — só 2 passagens] |
| **Estocada do Marechal** | [A] | Especial + → | 11/3/22 | 2.2 (alcance 2.2 u) | 72 | 21 | 0.12 | — | bloqueável | linha prateada | estocada | avança, alcance 2,2; NÃO há estocada própria no livro (a 10636 é sofrida); adaptação flagrada [?] |
| **Guarda do Marechal** | [C] | Especial + ← | 3/22/16 | 0.1 (alcance 0.1 u) | - | - | - | — | parry→sp_riposte_h | faísca de aço | tilintar de aço | parry q.3-25; se aparar: Resposta do Marechal; bloqueia e intercepta com a lâmina [C: 7598, 7620, 15341]; contra-ataca em brechas [C: 3284, 7612] |
| **Resposta do Marechal** | [A] | automático (parry) | 5/3/18 | 2.0 (alcance 2.0 u) | 122 | 30 | 0.16 | — | bloqueável | arco rápido + faísca | corte | só após parry; contra-ataque da guarda |
| **Runa de Absorção** | [C] | Especial + ↓ | 3/22/18 | 0.1 (alcance 0.1 u) | - | - | - | — | absorve projétil | runa dourada na lâmina | sino grave | absorve projétil q.3-24; +20 runa; A Virtuosa absorve ataques [C: 3289, 3295]; falha no clímax [C: 16258] |
| **Corte Mergulhante** | [O] | Especial no ar | 5/36/10 | 1.4 (alcance 1.4 u) | 76 | 23 | 0.1 | — | alto: bloqueio em pé falha só se agachado | arco descendente | corte | só no ar; forma de jogo |
| **Sentença do Marechal** | [A] | Ult (sorteio) / treino: neutro | 6+360 q. cinemática | 0.0 (alcance 0.0 u) | 300 | 55 (final) | 0.6 | — | unblockable | linha de guarda e cortes sequenciais | aço + final | contra-ult: ativa se atingido em q.6-52; 100 medidor; postura defensiva e resposta [C: 7598-7620]; título Marechal [C] |
| **A Virtude da Espada** | [A] | Ult (sorteio) / treino: → | 12+400 q. cinemática | 2.4 (alcance 2.4 u) | 300 | 55 (final) | 0.7 | — | unblockable | runa vermelha na lâmina, vibração | zumbido + cortes | 100 medidor + 40 runa; Runa da Fúria: lâmina vibra e corta armadura 'como papel' [C: 3259, 7626] |
| **Último Dever** | [A] | Ult (sorteio) / treino: ↓ | 12+380 q. cinemática | 2.6 (alcance 2.6 u) | 300 | 60 (final) | 1.0 | — | unblockable | queimaduras e fumaça, golpe final | passos pesados + golpe | armadura q.1-16 (absorve 1 golpe); 100 medidor; ferido, continua até o fim [C: 16212-16282] |
