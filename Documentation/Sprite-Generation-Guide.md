# Guia para gerar os sprites (ferramenta externa de imagem)

**Limitação real:** o ambiente em que o Claude trabalha não tem gerador de imagens (sem GPU, sem modelos, sem acesso a serviços de geração). Os sprites finais precisam ser gerados fora e colocados nas pastas abaixo; o jogo já os carrega (ver `Sprite-Spec.md`).

## Como manter consistência entre quadros
1. Gere primeiro uma **folha de personagem** (frente, perfil, costas) a partir da imagem de conceito em `Assets/Characters/<id>/Concept/`, usando a imagem como referência de personagem.
2. Use a mesma semente/estilo e a folha como referência para cada pose (ferramentas com ControlNet/pose ou "character reference").
3. Remova o fundo (PNG transparente), alinhe os pés no mesmo ponto e redimensione tudo para a mesma tela (640x640).

## Descrição de personagem para o prompt
- **Trinity:** jovem mulher, cabelo longo castanho-avermelhado com trança lateral, olhos castanhos, capa vermelha de gola alta com brasão, túnica cáqui com correias e correntes prateadas, luvas marrons, espada longa (Lumina). Corpo inteiro, perfil olhando para a direita, fundo transparente.
- **Dan:** jovem homem atlético, cabelo curto branco, olhos azul-claros, uniforme preto com detalhes dourados e vermelhos, amuleto dourado, asa cinza mecânica/emplumada no ombro. Corpo inteiro, perfil olhando para a direita, fundo transparente.

## Poses por animação
idle, walk, crouch, jump, light, heavy, low, air, grab, block, hit, ko (quantidades em `Sprite-Spec.md`). Vitória e especiais serão pedidos depois que os golpes existirem.
