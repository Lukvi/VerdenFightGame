# Créditos de recursos usados no jogo

Apenas recursos **efetivamente integrados** estão listados. O catálogo completo dos pacotes recebidos (incluindo os ainda não usados)
será mantido em `Documentation/EXTERNAL_ASSETS_CATALOG.md`.

| Recurso | Origem | Licença (resumo do arquivo do pacote) | Uso no jogo |
|---|---|---|---|
| Efeitos sonoros "Spell & Steel Lite" | Rasterloom | Uso comercial e não comercial, sem atribuição; proibido revender/redistribuir os áudios isoladamente ou treinar modelos de IA | Conversões mono 16 bit em `Assets/Audio/sfx/{mar,len,het}_*.wav` (Marie, Lena, Hethephéres) via `Tools/Audio/import_char_sfx.sh` |
| Covenant — Free Sampler (SFX) | Covenant | Ver `README.txt` do pacote | `het_parry.wav` (parry de espada) |
| Animações Verden KinemIQ Curated / KayKit / Motifect (Combat, Martial Arts) | Pacotes enviados pelo responsável | Ver `Assets/Animations/CREDITS.md` | Retarget para os rigs dos personagens (`Assets/Animations/*`) |
| Modelo Dagnus (adaga) | Enviado pelo responsável | Ativo do projeto | `Assets/Weapons/Dagnus` (Marie) |
| Varinha (Lena) e A Virtuosa (Hethephéres) | Criação original do projeto | — | `Assets/Weapons/{Varinha,Virtuosa}` (gerados por `Tools/Weapons/make_props.py`) |
| Modelos 3D de Marie, Lena, Hethephéres | Enviados pelo responsável (Lukvi/Verden3D) | Ativo do projeto | `Assets/Characters/*/Model` (rig de esqueleto adicionado por `Tools/Blender/rig_external.py`) |

Observação: os pacotes de shaders/VFX (hun0fx, Obssidian, Vefects, kiln, Brackeys, CrispJuice, Kenney particles) ainda não foram integrados.
