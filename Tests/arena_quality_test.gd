extends SceneTree
## Qualidade dos cenários: conta nós/instâncias por nível e roda a arena em cada um. godot --headless -s Tests/arena_quality_test.gd
const Stage3D = preload("res://Game/Arenas/Stage3D.gd")
var ok := 0
var bad := 0
var fr := 0
func chk(c: bool, m: String) -> void:
	if c:
		ok += 1
		print("  ok   ", m)
	else:
		bad += 1
		print("  FALHA ", m)
func _count(n: Node) -> int:
	var t := 1
	for c in n.get_children(): t += _count(c)
	return t
func _inst(n: Node) -> int:
	var t := 0
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		t += (n as MultiMeshInstance3D).multimesh.instance_count
	for c in n.get_children(): t += _inst(c)
	return t
func _process(_d: float) -> bool:
	fr += 1
	if fr == 2:
		for id in ["karamarraw", "selamento", "camara_arenito", "praca_geerd", "muros_horror", "yettus", "gron", "montainezz", "rodi"]:
			var inst := []
			for q in 3:
				OS.set_environment("VERDEN_ARENAQ", str(q))
				var a = Stage3D.new()
				a.setup(id)
				a.build()
				root.add_child(a)
				chk(a.module.quality == q, "%s: qualidade %d aplicada" % [id, q])
				inst.append(_inst(a))
				for i in 6: a.tick(1.0 / 60.0)
				a.queue_free()
			chk(inst[0] <= inst[1] and inst[1] <= inst[2], "%s: instâncias baixa<=média<=alta %s" % [id, str(inst)])
			chk(inst[0] < inst[2], "%s: baixa tem menos partículas que alta" % id)
		print("RESULTADO: %d passaram, %d falharam" % [ok, bad])
		quit(1 if bad > 0 else 0)
	return false
