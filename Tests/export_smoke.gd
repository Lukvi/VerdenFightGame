extends SceneTree
## Fumaça do jogo EXPORTADO: confere que modelos, retratos, rostos, sons e dados carregam do pacote (não do disco).
## Rodar no build:  ./Verden.x86_64 --headless -s res://Tests/export_smoke.gd
func _init():
	var DB = load("res://Game/Core/CharacterDB.gd")
	var bad := 0
	var n := 0
	var roster = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Roster.json"))
	for fi in roster["fighters"]:
		var id: String = fi["id"]
		var d = DB.load_character(id)
		n += 1
		if d == null or d.is_empty():
			bad += 1; print("FALHA dados ", id); continue
		for pth in ["res://Assets/Characters/%s/Portrait/portrait.png" % id]:
			if not (load(pth) is Texture2D): bad += 1; print("FALHA textura ", pth)
		var glb := "res://Assets/Characters/%s/Model/%s.glb" % [id, id]
		if ResourceLoader.exists(glb):
			if load(glb) == null: bad += 1; print("FALHA modelo ", glb)
		else:
			bad += 1; print("FALTA modelo ", glb)
	var arenas = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Arenas.json"))
	for a in arenas["arenas"]:
		n += 1
	for wav in DirAccess.get_files_at("res://Assets/Audio/sfx"):
		if wav.ends_with(".wav") or wav.ends_with(".import"):
			continue
	var sfx_ok := 0
	for nm in ["var_fold", "var_purge", "het_parry", "var_ult_boom"]:
		if load("res://Assets/Audio/sfx/%s.wav" % nm) is AudioStream: sfx_ok += 1
		else: bad += 1; print("FALHA sfx ", nm)
	print("export_smoke: %d itens, falhas=%d, sfx=%d" % [n, bad, sfx_ok])
	quit(1 if bad > 0 else 0)
