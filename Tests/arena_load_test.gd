extends SceneTree
## Diagnóstico: cada módulo de arena compila e constrói? Rode na SUA Godot:
##   godot --headless --path . -s Tests/arena_load_test.gd
## Imprime OK/FALHA por arquivo. Se algum falhar, mande o texto do erro (SCRIPT ERROR / Parse Error) que aparece acima.
const FILES := ["ArenaKit", "AmbientBed", "Karamarraw", "Selamento", "CamaraArenito", "PracaGeerd", "MurosHorror", "Yettus", "Gron", "Montainezz", "Rodi", "Stage3D"]
var fr := 0
func _process(_d: float) -> bool:
	fr += 1
	if fr < 2:
		return false
	print("Godot ", Engine.get_version_info()["string"])
	var bad := 0
	for f in FILES:
		var path := "res://Game/Arenas/%s.gd" % f
		if not FileAccess.file_exists(path):
			print("  FALHA  %s: arquivo NÃO existe (patch faltando?)" % f)
			bad += 1
			continue
		var scr = load(path)
		if scr == null or not (scr as GDScript).can_instantiate():
			print("  FALHA  %s: não compila (veja o erro acima)" % f)
			bad += 1
		else:
			print("  ok     %s compila" % f)
	for id in ["karamarraw", "selamento", "camara_arenito", "praca_geerd", "muros_horror", "yettus", "gron", "montainezz", "rodi"]:
		var Stage3D = load("res://Game/Arenas/Stage3D.gd")
		var a = Stage3D.new()
		a.setup(id)
		a.build()
		root.add_child(a)
		if a.module == null:
			print("  FALHA  arena %s: módulo não carregou" % id)
			bad += 1
		else:
			print("  ok     arena %s constrói (%d nós)" % [id, _count(a)])
		a.queue_free()
	print("RESULTADO: %s" % ("TUDO OK" if bad == 0 else "%d problema(s)" % bad))
	quit(1 if bad > 0 else 0)
	return true
func _count(n: Node) -> int:
	var t := 1
	for c in n.get_children(): t += _count(c)
	return t
