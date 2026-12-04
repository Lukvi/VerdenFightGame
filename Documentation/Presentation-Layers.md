# Camadas de apresentação

A lógica de combate (`FighterLogic`, `FightSim`, dados JSON) não conhece nenhuma renderização.
Duas apresentações leem a mesma simulação:

| Cena | Arquivo | Papel |
|---|---|---|
| **2.5D 3D** (direção final) | `Game/Core/Main.tscn` (cena padrão, F5) + `FightScene3D.gd`, `FighterView3D.gd`, `Cemetery3D.gd` | **Cena padrão.** Modelos 3D v1 animados (Etapa 3) em arena 3D provisória. |
| 2D HD (provisória) | `Game/Core/Main2D.tscn` + `FightScene.gd`, `FighterView2D.gd` | Cena de desenvolvimento, não é mais a padrão. Valida o feeling de combate, HUD e câmera no estilo das referências. Aceita sprites se forem fornecidos. |

Nada foi descartado: os 22 testes cobrem a simulação, que é comum às duas.
O HUD (`Game/UI/HudDraw.gd`) é compartilhado.
