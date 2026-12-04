extends SceneTree
## Exporta a pose de descanso global dos esqueletos de Trinity e Dan: godot --headless -s Tools/Retarget/export_rest.gd -- <saida.json>
const CM = preload("res://Game/Characters/CharacterModel.gd")
func _initialize():
	var out := {}
	for c in (OS.get_environment("CHARS").split(",") if OS.get_environment("CHARS") != "" else ["trinity", "dan"]):
		var cm = CM.new(); root.add_child(cm)
		cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [c, c], false)
		var sk: Skeleton3D = cm.skeleton
		var arr := []
		for i in sk.get_bone_count():
			var g := sk.get_bone_global_rest(i)
			var q := g.basis.get_rotation_quaternion()
			arr.append({"n": sk.get_bone_name(i), "p": sk.get_bone_parent(i), "o": [g.origin.x, g.origin.y, g.origin.z], "q": [q.x, q.y, q.z, q.w]})
		out[c] = arr
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close()
	quit()
