extends SceneTree
## Animação de rosto: rig carrega, piscada/glare/fala mexem nos pesos, personagem sem rig fica intacto, atlas e UVs coerentes.
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const FaceAnim = preload("res://Game/Characters/FaceAnim.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _initialize() -> void:
	# personagens com rig
	for id in ["trinity", "dan", "marie", "lena", "hethepheres", "penelope", "caesar", "razor"]:
		var cm = CharacterModel.new(); root.add_child(cm)
		check(cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [id, id], true), "%s: modelo carrega" % id)
		var fa = FaceAnim.new(); fa.manual = true; root.add_child(fa)
		check(fa.setup(cm, id), "%s: rig de rosto carrega" % id)
		var rig: Dictionary = fa.rig
		var tex: Texture2D = null
		for m in fa.mats:
			tex = (m as ShaderMaterial).get_shader_parameter("albedo_tex")
		check(tex != null and tex.get_height() >= int(rig["atlas"][1]) - 1 and tex.get_width() == int(rig["atlas"][0]), "%s: atlas tem o tamanho do rig (%s)" % [id, str(rig["atlas"])])
		# piscada
		fa.auto_blink = false
		fa.blink()
		var mx := 0.0
		for i in 12:
			fa.tick(1.0 / 60.0); mx = maxf(mx, fa.closed_cur)
		check(mx > 0.9, "%s: piscada fecha o olho (%.2f)" % [id, mx])
		for i in 20: fa.tick(1.0 / 60.0)
		check(fa.closed_cur < 0.05 and fa.blink_t < 0.0, "%s: olho reabre" % id)
		# glare
		fa.glare = 1.0
		for i in 30: fa.tick(1.0 / 60.0)
		check(fa.glare_cur > 0.9, "%s: olhar pesado" % id)
		# fala: vogais abrem, depois fecha
		fa.speak("Suas asas são rápidas.", 1.6, 0.1)
		var seen := Vector3.ZERO
		for i in 120:
			fa.tick(1.0 / 60.0); seen = Vector3(maxf(seen.x, fa.mouth_cur.x), maxf(seen.y, fa.mouth_cur.y), maxf(seen.z, fa.mouth_cur.z))
		check(seen.x > 0.5 and seen.y > 0.5 and seen.z > 0.5, "%s: fala usa A, B e O (%s)" % [id, str(seen)])
		for i in 60: fa.tick(1.0 / 60.0)
		check(not fa.talking and fa.mouth_cur.length() < 0.05, "%s: boca fecha no fim da fala" % id)
		# auto-piscar acontece sozinho
		var fb = FaceAnim.new(); fb.manual = true; root.add_child(fb); fb.setup(cm, id)
		var blinked := false
		for i in 60 * 6:
			fb.tick(1.0 / 60.0); blinked = blinked or fb.blink_t >= 0.0
		check(blinked, "%s: pisca sozinho em até 6 s" % id)
		# vértices do rosto marcados e UV dentro do atlas
		var found := 0
		for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("Outline_"): continue
			var arr: Array = mi.mesh.surface_get_arrays(0)
			var col = arr[Mesh.ARRAY_COLOR]
			var uvs = arr[Mesh.ARRAY_TEX_UV]
			if col != null and uvs != null:
				for k in col.size():
					if (col[k] as Color).r > 0.5:
						found += 1
						var u: Vector2 = uvs[k] * Vector2(float(rig["atlas"][0]), float(rig["atlas"][1]))
						if u.y < 2040.0 or u.x > 1030.0 or u.y > 3080.0:
							check(false, "%s: UV de rosto fora da região" % id); break
		check(found > 500, "%s: %d vértices de rosto marcados" % [id, found])
	# sem rig: nada muda
	var cm2 = CharacterModel.new(); root.add_child(cm2)
	cm2.load_model("res://Assets/Characters/trinity/Model/trinity.glb", true)
	var f2 = FaceAnim.new(); root.add_child(f2)
	check(not f2.setup(cm2, "__sem_rig"), "id sem rig, FaceAnim desliga (sem efeito)")
	print("RESULTADO: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
