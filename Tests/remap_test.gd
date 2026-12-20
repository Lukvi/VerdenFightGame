extends SceneTree
## Remapeamento de teclas: troca, sem duplicar, salva e restaura.
var ok := 0
var bad := 0
func chk(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("FAIL ", m)
func _init():
	var IS = load("res://Game/Core/InputSetup.gd")
	IS.setup()
	chk(IS.get_key("p1_light") == KEY_J, "padrão leve = J")
	IS.rebind("p1_light", KEY_F)
	chk(IS.get_key("p1_light") == KEY_F, "leve virou F")
	IS.rebind("p1_medium", KEY_F)   # F já é do leve: as duas trocam
	chk(IS.get_key("p1_medium") == KEY_F and IS.get_key("p1_light") == KEY_K, "troca ao conflitar")
	var ks := {}
	var dup := false
	for pfx in ["p1_", "p2_"]:
		for b in IS.BINDABLE:
			var k: int = IS.get_key(pfx + String(b[0]))
			if ks.has(k): dup = true
			ks[k] = true
	chk(not dup, "sem teclas duplicadas")
	chk(FileAccess.file_exists(IS.KEYS_PATH), "salvou keys.cfg")
	var lab: String = load("res://Game/UI/HelpOverlay.gd").key_name("p1_medium")
	chk(lab == "F", "ajuda mostra a tecla atual (%s)" % lab)
	IS.reset_keys()
	chk(IS.get_key("p1_medium") == KEY_K and IS.get_key("p1_light") == KEY_J, "restaurou")
	chk(not FileAccess.file_exists(IS.KEYS_PATH), "apagou keys.cfg")
	print("remap_test: ok=%d bad=%d" % [ok, bad])
	quit()
