extends RefCounted
## Espada Lumina — modelo REAL do repositório Verden3D (Assets/Weapons/Lumina/Lumina_game.glb, sem alterações de geometria/texturas).
## O wrapper devolvido tem o centro do cabo na origem, lâmina ao longo de +Y (pomo → ponta), guarda ao longo de X.
## frame.json guarda os eixos medidos no mesh (PCA dos vértices); "hold.json" guarda o ajuste na mão de cada personagem.
const GLB := "res://Assets/Weapons/Lumina/Lumina_game.glb"
const FRAME := "res://Assets/Weapons/Lumina/frame.json"
const HOLD := "res://Assets/Weapons/Lumina/hold.json"
static var _cache: Node = null
static var _frame := {}


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var j = JSON.parse_string(f.get_as_text())
	return j if typeof(j) == TYPE_DICTIONARY else {}


static func _vec(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func hold() -> Dictionary:
	var h := _read_json(HOLD)
	return h if not h.is_empty() else {"rot": [0, 0, 0], "pos": [0, 0, 0], "scale": 1.0}


## Cria uma instância pronta para prender a um BoneAttachment3D. `scale` multiplica a escala original do modelo.
static func create(scale := 1.0) -> Node3D:
	if _cache == null:
		var abs_path := ProjectSettings.globalize_path(GLB)
		var scene: Node = null
		if FileAccess.file_exists(abs_path):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(abs_path, st) == OK:
				scene = doc.generate_scene(st)
		if scene == null and ResourceLoader.exists(GLB):
			var ps = load(GLB)
			if ps is PackedScene:
				scene = ps.instantiate()
		if scene == null:
			push_error("Lumina.glb não encontrada")
			return null
		_cache = scene
		_frame = _read_json(FRAME)
	var wrap := Node3D.new()
	wrap.name = "Lumina"
	var inst: Node3D = null
	var abs2 := ProjectSettings.globalize_path(GLB)
	if FileAccess.file_exists(abs2):   # cena nova (duplicate() de malha com skin dá "bs > sbs" no Godot 4.7)
		var doc2 := GLTFDocument.new()
		var st2 := GLTFState.new()
		if doc2.append_from_file(abs2, st2) == OK:
			inst = doc2.generate_scene(st2) as Node3D
	if inst == null:
		inst = _cache.duplicate()
	wrap.add_child(inst)
	var X := _vec(_frame["X"])
	var Y := _vec(_frame["Y"])
	var Z := _vec(_frame["Z"])
	var G := _vec(_frame["G"])
	var inv := Basis(X, Y, Z).inverse()
	inst.transform = Transform3D(inv, -(inv * G))
	var h := hold()
	if h.has("X"):
		var hb := Basis(_vec(h["X"]), _vec(h["Y"]), _vec(h["Z"]))
		wrap.transform = Transform3D(hb.scaled(Vector3.ONE * scale * float(h.get("scale", 1.0))), _vec(h["pos"]))
	return wrap


## Prende a Lumina ao osso RightHand do esqueleto (BoneAttachment3D: acompanha toda animação).
static func attach(sk: Skeleton3D) -> Node3D:
	if sk.find_bone("RightHand") < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.name = "LuminaAttach"
	ba.bone_name = "RightHand"
	sk.add_child(ba)
	var lum := create()
	if lum == null:
		return null
	ba.add_child(lum)
	return lum
