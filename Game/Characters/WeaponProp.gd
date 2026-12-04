extends RefCounted
## Arma como prop preso ao osso RightHand: mesmo método da Lumina (Game/Characters/Lumina.gd), parametrizado por pasta.
## Assets/Weapons/<Nome>/<Nome>_game.glb + frame.json (Tools/Weapons/make_frame.py) + hold.json (ajuste na mão do personagem).
static var _cache := {}
static var _frame := {}


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var j = JSON.parse_string(f.get_as_text())
	return j if typeof(j) == TYPE_DICTIONARY else {}


static func _vec(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _fresh(glb: String) -> Node3D:
	var abs_path := ProjectSettings.globalize_path(glb)
	if FileAccess.file_exists(abs_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_path, st) == OK:
			return doc.generate_scene(st) as Node3D
	return null


static func create(wname: String, scale := 1.0) -> Node3D:
	var dir := "res://Assets/Weapons/%s/" % wname
	if not _cache.has(wname):
		var glb := dir + wname + "_game.glb"
		var abs_path := ProjectSettings.globalize_path(glb)
		var scene: Node = null
		if FileAccess.file_exists(abs_path):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_path, st) == OK:
				scene = doc.generate_scene(st)
		if scene == null and ResourceLoader.exists(glb):
			var ps = load(glb)
			if ps is PackedScene:
				scene = ps.instantiate()
		if scene == null:
			push_error("Arma não encontrada: " + glb)
			return null
		_cache[wname] = scene
		_frame[wname] = _read_json(dir + "frame.json")
	var fr: Dictionary = _frame[wname]
	var wrap := Node3D.new()
	wrap.name = wname
	var inst: Node3D = _fresh(dir + wname + "_game.glb")   # cena nova a cada arma (Node.duplicate() de malhas com skin dispara "bs > sbs" no Godot 4.7)
	if inst == null:
		inst = (_cache[wname] as Node).duplicate()
	wrap.add_child(inst)
	var inv := Basis(_vec(fr["X"]), _vec(fr["Y"]), _vec(fr["Z"])).inverse()
	inst.transform = Transform3D(inv, -(inv * _vec(fr["G"])))
	var h := _read_json(dir + "hold.json")
	if h.has("X"):
		var hb := Basis(_vec(h["X"]), _vec(h["Y"]), _vec(h["Z"]))
		wrap.transform = Transform3D(hb.scaled(Vector3.ONE * scale * float(h.get("scale", 1.0))), _vec(h["pos"]))
	return wrap


static func attach(sk: Skeleton3D, wname: String, bone := "RightHand") -> Node3D:
	if sk.find_bone(bone) < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.name = wname + "Attach"
	ba.bone_name = bone
	sk.add_child(ba)
	var w := create(wname)
	if w == null:
		return null
	ba.add_child(w)
	return w
