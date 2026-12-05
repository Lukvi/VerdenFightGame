# Auditoria do modelo — Trinity (2026-11-25)
Ferramentas: `Tools/Audit/glb_audit.py` (números) e `Tools/Audit/model_turn.gd` (fotos com o toon do jogo). Referência de design: `GDD/Reference-Images/trinity_modelsheet.png`.

## Números
| Item | Valor | Leitura |
|---|---|---|
| Triângulos / vértices | 45 000 / 43 069 | Contagem boa para o jogo. Só 22 460 posições únicas: metade dos vértices é duplicada por costura de UV. |
| Malha | 1 peça só (corpo, roupa, cabelo, capa, espada fundidos) | Não dá para esconder/trocar peças (capa, espada, cabelo) sem separar. |
| Ilhas de UV | ~2 521 ilhas minúsculas, 42% da área útil | **Problema central.** Textura picotada: rosto sem região própria, pintura impossível, borrão no rosto. |
| Ossos | 26, todos os de corpo com peso; Cape_1–4 e Weapon_R **sem vértice** | Capa e cabelo se movem presos ao peito; sem balanço. |
| Pesos | soma = 1 em todos; Chest 33 mil vértices, Head 11 mil | Corpo OK. Cabelo longo e trança seguem Chest/Head, rígidos. |
| Normais invertidas | 0,4% | Pequeno; corrigível. |
| Triângulos degenerados | 0 | OK |
| Simetria X | 14,6 mm de erro médio | Aceitável (parte é a espada e a trança lateral). |
| Cabeça | 5 062 vértices dominados por Head, ~34 cm de largura com cabelo | Rosto = poucos triângulos de ~11 mm: sem relevo (nariz, olhos, lábios). |

## Fotos (4 ângulos do corpo, 3 do rosto): ver `trinity_turnaround.png` e `trinity_cabeca.png`
**O que está bom:** silhueta e proporção batem com a ficha; capa vermelha, correias, saia, botas e luvas reconhecíveis; cor e paleta fiéis; frente muito próxima do conceito.

**Problemas encontrados (do mais grave ao menos):**
1. **Rosto:** textura projetada de frente e esticada; no perfil o olho some, o nariz é uma mancha, os lábios borram; sombras pintadas no queixo viram faixas. Sem geometria de olho/boca.
2. **Textura picotada** (2 521 ilhas): detalhe de bordado, fivelas e correntes vira ruído; qualquer edição fina é impossível sem refazer o UV.
3. **Cabelo:** massa única opaca; faltam a coroa de tranças e as ondas da frente da ficha; a franja não separa do rosto; vista de trás, "um tapete" liso.
4. **Capa e cabelo rígidos** (ossos de capa sem peso).
5. **Detalhe perdido vs ficha:** placas metálicas das botas, bolsas e correntes do cinto, brasão do ombro viram manchas.
6. **Espada fundida ao corpo** (some do braço na pose "a vazio"; não dá para guardar/trocar).
7. **Pose de referência em A com braços abertos** (ok para animação; só nota).

## O que eu consigo corrigir (sem Blender) e o que não
| Item | Dá para fazer aqui? |
|---|---|
| 1. Rosto | **Sim, parcialmente:** repintar rosto como textura limpa (UV novo só da cabeça, reprojetando o render frontal e criando olhos/boca/nariz em perfil à mão por código), e peças de olho/boca. Relevo 3D de nariz/olhos: ajuste de vértices por script (leve), não escultura. |
| 2. Textura | **Sim:** reprojetar o modelo em atlas novo, com ilhas grandes por parte (corpo, rosto, cabelo, capa, botas), usando as cores atuais como fonte. Resolução e nitidez sobem; detalhes finos perdidos não voltam sozinhos. |
| 3. Cabelo | **Parcial:** separar a malha do cabelo, suavizar, aplicar balanço por ossos; criar tranças novas = modelagem [P]. |
| 4. Capa/cabelo | **Sim:** repesar vértices da capa e do cabelo para os ossos já existentes (Cape_1–4) e adicionar física leve. |
| 5. Detalhes metálicos | **Só pintando textura** em cima do atlas novo; formas 3D novas = [P]. |
| 6. Espada | **Sim:** separar a espada da malha por conectividade e ligar ao osso Weapon_R. |

## Perguntas para você (suas orientações)
1. Prioridade: rosto, textura geral, cabelo ou capa/espada (ordem)?
2. Quer fidelidade à ficha (mais detalhado) ou manter o visual atual e só limpar?
3. Rosto: estilo da ficha (olhos grandes, anime realista) ou o que o modelo já mostra?
4. Posso mexer no cabelo (franja, coroa de tranças) ou só limpar o que existe?

## Adendo 28/11 — viabilidade do atlas novo (medido)
- Densidade de textura atual (atlas 2048×3200): mediana 730 texels/m (~1,4 mm por texel); 25%–95% da área entre 588 e 873. Só 5% da área fica abaixo de 150.
- O atlas usa 34% da área UV. Reempacotar para ~65% daria no máximo ~1,4× de densidade linear, mas a fonte é a própria textura atual: reprojetar não cria detalhe novo.
- Conclusão: ganho de nitidez desprezível; o benefício real seria só facilitar pintura manual futura. Risco: tocar nos 8 modelos, com costuras novas e esticamento (sem xatlas/Blender). **Não vale como etapa grande; recomendado pular.**
- O rosto, o ponto mais fraco, já foi resolvido pelo gráfico de rosto (rig por troca de região).
