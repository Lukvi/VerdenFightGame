# Movimentação
- Andar, pular, agachar, bloquear (segurar para trás).
- **Dash** para frente e para trás: toque duplo na direção (janela de 12 quadros) ou comando explícito `dash` (-1/+1). Parâmetros padrão em `FighterLogic.DEFAULT_DASH`, sobrescrevíveis em `data["dash"]` do JSON. Sem dash no ar nem durante golpe.
- **Corrida:** NÃO implementada. `PresentationMap.RESERVED = ["run"]` mantém o nome do clipe reservado; a arquitetura aceita o estado sem alterar os existentes (DASH foi adicionado ao fim do enum).
