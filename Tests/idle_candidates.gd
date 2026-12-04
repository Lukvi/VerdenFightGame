extends SceneTree
## Mostra candidatas de pose de espera lado a lado (um personagem). Uso: -- <id> <pasta> clipA clipB ...
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var n := 0
var a: Array
var cms := []
var cam: Camera3D
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	cam = Camera3D.new(); root.add_child(cam); cam.fov = 30
	var k := a.size() - 2
	for i in k:
		var cm = CharacterModel.new(); root.add_child(cm)
		cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [a[0], a[0]])
		cm.position = Vector3((i - (k - 1) * 0.5) * 1.5, 0, 0)
		cm.face(1)
		cm.cloth_on = false
		cms.append(cm)
	cam.look_at_from_position(Vector3(0, 0.9, 4.2 + k * 0.3), Vector3(0, 0.95, 0))
func _physics_process(_dt: float) -> bool:
	n += 1
	for i in cms.size():
		var clip: String = a[i + 2]
		if "|" in clip:
			var pp := clip.split("|")
			clip = pp[0]
			if cms[i].weapon != null:
				var hp: Vector3 = cms[i].weapon.position
				hp.y = float(pp[1])
				cms[i].weapon.position = hp
		var r: Dictionary
		if ":" in clip:
			var pr := clip.split(":")
			r = KinemIQ.sample(a[0], pr[0], float(pr[1]) * KinemIQ.length(a[0], pr[0]), false)
		else:
			r = KinemIQ.sample(a[0], clip, float(n) / 60.0, true)
		cms[i].pose(r["deltas"], r["offsets"])
	if n == 40: root.get_viewport().get_texture().get_image().save_png("%s/cands.png" % a[1])
	return n > 42
