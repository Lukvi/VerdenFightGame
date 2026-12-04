# Auditoria 14.1 — Marie, Lena, Hethephéres (e Caesar)

Origem: clone do repositório do próprio projeto (Lukvi/Verden3D, commit "Personagens adicionados"). Nenhum modelo foi baixado de fora nem substituído.

| Arquivo | Estado |
|---|---|
| marie.glb, lena.glb, hethepheres.glb | malha estática única, SEM esqueleto/skin, ~920 mil vértices, 3 texturas PNG, 76–80 MB cada |
| caesar.glb | mesmo formato; não pedido nesta etapa (não integrado) |

## Achados
- Não há rig: nenhuma animação (nem KinemIQ, nem procedural) pode ser aplicada antes de rigging.
- Peso (76–80 MB por GLB) excede o limite de upload de 30 MiB por arquivo e é pesado demais para jogo: exige otimização (decimação/textura) sem alterar aparência.
- Diferença vs Trinity/Dan: eles têm esqueleto padronizado (Hips/Spine/Chest/Neck/Head, braços, pernas, dedos) usado por PoseUtil/KinemIQ; os novos precisam do mesmo esqueleto para reusar o pipeline.
- Identificação de qual modelo é qual: pelos nomes dos arquivos e pelo GDD (gameplay-marie-vs-trinity.png); confirmação por renderização ainda a fazer.

## Plano (sem tocar em Trinity/Dan)
1. Renderizar cada GLB para identificar personagem, acessórios, materiais.
2. Rigging com Tools/Blender/rig_external.py + LANDMARKS por personagem, gerando arquivos NOVOS (originais intactos).
3. Verificar pesos (Tools/Rig/stretch_report.py) e otimizar tamanho.
4. Retargetar clipes via Tools/Retarget com a mesma tabela de papéis.
5. Só então planejar golpes/ultimates (14.2+).
