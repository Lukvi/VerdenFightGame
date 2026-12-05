extends SceneTree
## Autoria do rig de rosto, etapa 1: renderiza 1024x1024 (câmera frontal) as passagens de posição (espaço do osso Head) e cor sem luz.
## Env: FP_DIST, FP_Y (mesmos de face_probe.gd). Uso: godot --rendering-driver opengl3 --resolution 1024x1024 -s Tools/Face/face_capture.gd -- <id> <saida_dir>
## Saída: <id>_p0/p1/p2.png (posição X/Y/Z), <id>_col.png, <id>_head.json (transformação do osso Head, p/ conferência).
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
var args: Array
var n := 0
var cm
var cam: Camera3D
var mat: ShaderMaterial
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0)
	env.environment = e; root.add_child(env)
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [args[0], args[0]], true)
	cam = Camera3D.new(); cam.fov = 18.0; root.add_child(cam)
func _process(_d: float) -> bool:
	n += 1
	var sk: Skeleton3D = cm.skeleton
	var hb := sk.find_bone("Head")
	var hw: Transform3D = sk.global_transform * sk.get_bone_global_pose(hb)
	if n == 1:
		var dist := float(OS.get_environment("FP_DIST")) if OS.get_environment("FP_DIST") != "" else 1.0
		var yoff := float(OS.get_environment("FP_Y")) if OS.get_environment("FP_Y") != "" else 0.05
		var head := hw.origin + Vector3(0, yoff, 0)
		cam.look_at_from_position(head + Vector3(0, 0, dist), head, Vector3.UP)
		cam.make_current()
		mat = ShaderMaterial.new(); mat.shader = load("res://Tools/Face/facepass.gdshader")
		mat.set_shader_parameter("to_local", hw.affine_inverse())
		var tex = null
		for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("Outline_"):
				mi.visible = false
				continue
			for s in mi.mesh.get_surface_count():
				var m = mi.get_surface_override_material(s)
				if m is ShaderMaterial and tex == null:
					tex = (m as ShaderMaterial).get_shader_parameter("albedo_tex")
				mi.set_surface_override_material(s, mat)
		mat.set_shader_parameter("tex", tex)
		mat.set_shader_parameter("mode", 0)
	var k := n - 6
	if n >= 6 and n % 4 == 2 and k / 4 < 4:
		var pass_i := k / 4
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args[1], args[0], ("col" if pass_i == 3 else "p%d" % pass_i)])
		if pass_i == 3:
			var f := FileAccess.open("%s/%s_head.json" % [args[1], args[0]], FileAccess.WRITE)
			f.store_string(JSON.stringify({"origin": [hw.origin.x, hw.origin.y, hw.origin.z]}))
			quit(); return true
		mat.set_shader_parameter("mode", pass_i + 1)
	return false
