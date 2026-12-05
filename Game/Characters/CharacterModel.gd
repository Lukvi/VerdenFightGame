extends Node3D
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
## Modelo 3D de lutador: carrega GLB, aplica toon, orienta para o plano lateral e aceita poses.
## Contrato: o modelo olha para +Z (padrão glTF); este nó gira 90 graus para olhar +X (direita da tela).

const ToonMaterialFactory = preload("res://Game/Rendering/ToonMaterialFactory.gd")
const Lumina = preload("res://Game/Characters/Lumina.gd")
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")
const WeaponProp = preload("res://Game/Characters/WeaponProp.gd")
const ClothRig = preload("res://Game/Characters/ClothRig.gd")
const CharacterTextures = preload("res://Game/Rendering/CharacterTextures.gd")
const LimbReshape = preload("res://Game/Characters/LimbReshape.gd")

var model: Node3D
var skeleton: Skeleton3D
var bone_names: Array = []
var weapon: Node3D = null
const ClothSim = preload("res://Game/Characters/ClothSim.gd")
var cloth = null
var cloth_on := true
var head_damp := 1.0
var cloth_vertices := 0
var garm_params: Array = []
var twist_limit := false   ## limita torção de coluna/pescoço/cabeça (elenco novo); Trinity/Dan ficam intactos


static func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := find_skeleton(c)
		if r != null:
			return r
	return null


## Escala de altura por personagem (apresentação). Dan tem a cabeça em ~1.60 m; Hethephéres (1.37 m no modelo) fica em ~1.78 m.
const HEIGHT_SCALE := {"hethepheres": 1.30}
## Massa corporal (largura, profundidade) por personagem: Hethephéres é pesado e bruto, com ombros e tronco largos.
const BULK := {"hethepheres": Vector2(1.20, 1.14)}


## Escala de altura efetiva: Identity.json -> tabela fixa -> 1.0.
static func height_scale_of(fid: String) -> float:
	return CharIdentity.height_scale(fid, float(HEIGHT_SCALE.get(fid, 1.0)))


## Carrega um .glb como cena (disco primeiro, recurso importado como reserva). Usado também pelos corpos rígidos das formas.
static func load_scene(path: String) -> Node:
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_path, st) == OK:
			return doc.generate_scene(st)
	if ResourceLoader.exists(path):
		var ps = load(path)
		if ps is PackedScene:
			return ps.instantiate()
	return null


func load_model(path: String, toon := true) -> bool:
	var scene: Node = null
	# Prefere o arquivo .glb em disco (sempre atual, inclusive quando o cache de importacao esta velho).
	# Em build exportado o arquivo nao existe em disco e cai no recurso importado.
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(abs_path, st) == OK:
			scene = doc.generate_scene(st)
	if scene == null and ResourceLoader.exists(path):
		var ps = load(path)
		if ps is PackedScene:
			scene = ps.instantiate()
	if scene == null:
		push_error("Falha ao carregar modelo: " + path)
		return false
	model = scene
	add_child(model)
	var fid := path.get_file().get_basename()
	twist_limit = not (fid in ["trinity", "dan"])
	hand_relax = HAND_RELAX.get(fid, Vector3.ZERO)
	head_damp = 0.3 if fid == "hethepheres" else 1.0
	var hscale := height_scale_of(fid)
	if hscale != 1.0:
		model.scale = Vector3.ONE * hscale   # altura de elenco: Hethephéres é mais alta que Dan
		var bk := CharIdentity.bulk(fid, BULK.get(fid, Vector2.ONE))
		if bk != Vector2.ONE:
			model.scale = Vector3(model.scale.x * bk.x, model.scale.y, model.scale.z * bk.y)
	skeleton = find_skeleton(model)
	if skeleton == null:
		push_error("Modelo sem esqueleto: " + path)
		return false
	for i in skeleton.get_bone_count():
		bone_names.append(skeleton.get_bone_name(i))
	LimbReshape.apply(model, skeleton, fid)   # receitas de forma por personagem (antes do toon/contorno)
	cloth_vertices = ClothRig.apply(model, skeleton, fid)   # ossos de tecido para casaco/saia/tabardo
	cloth_vertices += ClothRig.apply_hair(model, skeleton, fid, path)   # cabelo longo (Penelope)
	var cr: Dictionary = ClothRig.specs(fid)
	if not cr.is_empty():
		garm_params = [float(cr["k"]), float(cr["drag"]), float(cr["cone"])]
	if toon:
		ToonMaterialFactory.apply(model)
		CharacterTextures.apply(model, fid)   # textura de cor independente do GLTFDocument (Godot 4.7 não decodifica os JPEGs do .glb)
		_ensure_textures(path)
	if path.get_file().begins_with("trinity") and not path.contains("_proc"):
		weapon = Lumina.attach(skeleton)   # modelo real de Lumina na mão direita
	elif path.get_file().begins_with("marie"):
		weapon = WeaponProp.attach(skeleton, "Dagnus")   # adaga Dagnus (modelo real enviado pelo responsável)
	elif path.get_file().begins_with("lena"):
		weapon = WeaponProp.attach(skeleton, "Varinha")   # varinha mágica (prop original; Tools/Weapons/make_props.py)
	elif path.get_file().begins_with("hethepheres"):
		weapon = WeaponProp.attach(skeleton, "Virtuosa")   # espada A Virtuosa (prop original; Tools/Weapons/make_props.py)
	return true


## Garantia de textura: se algum material toon/contorno ficou sem a textura de cor (importação velha, GLTFDocument sem decoder, etc.),
## decodifica a imagem baseColor direto do .glb (res://, funciona em build exportado) e a aplica.
static var _tex_cache := {}

static func glb_base_texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	# 1) arquivos irmãos <id>_albedo.png / .jpg (mesma textura do .glb; independem do decodificador do GLTFDocument)
	for ext in ["png", "jpg"]:
		var sf := FileAccess.open(path.get_basename() + "_albedo." + ext, FileAccess.READ)
		if sf == null:
			continue
		var sb := sf.get_buffer(sf.get_length())
		sf.close()
		var simg := Image.new()
		var serr: int = simg.load_png_from_buffer(sb) if ext == "png" else simg.load_jpg_from_buffer(sb)
		if serr == OK:
			simg.generate_mipmaps()
			tex = ImageTexture.create_from_image(simg)
			_tex_cache[path] = tex
			return tex
	var f := FileAccess.open(path, FileAccess.READ)
	if f != null:
		var d := f.get_buffer(f.get_length())
		f.close()
		if d.size() > 28 and d.decode_u32(0) == 0x46546C67:
			var jl := d.decode_u32(12)
			var js = JSON.parse_string(d.slice(20, 20 + jl).get_string_from_utf8())
			var bin_start := 20 + jl + 8
			if js is Dictionary and js.has("materials") and js.has("images"):
				var mat: Dictionary = js["materials"][0]
				var bi: int = int(mat.get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("index", -1))
				if bi >= 0:
					var im: Dictionary = js["images"][int(js["textures"][bi]["source"])]
					if im.has("bufferView"):
						var bv: Dictionary = js["bufferViews"][int(im["bufferView"])]
						var off: int = bin_start + int(bv.get("byteOffset", 0))
						var bytes := d.slice(off, off + int(bv["byteLength"]))
						var img := Image.new()
						var err := img.load_jpg_from_buffer(bytes)
						if err != OK:
							err = img.load_png_from_buffer(bytes)
						if err == OK:
							img.generate_mipmaps()
							tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _ensure_textures(path: String) -> void:
	# Passe final incondicional: toda superfície toon/contorno do corpo recebe a textura baseColor decodificada do .glb
	# (independe da cadeia GLTFDocument -> ClothRig/LimbReshape -> ToonMaterialFactory).
	var tex: Texture2D = glb_base_texture(path)
	if tex == null:
		push_warning("Sem textura base em " + path)
		return
	var fixed := 0
	print("[modelo] ", path.get_file(), " textura base ", tex.get_size())
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		for si in m.get_surface_count():
			var mat = mi.get_surface_override_material(si)
			if not (mat is ShaderMaterial):
				continue
			var sm := mat as ShaderMaterial
			var rp: String = sm.shader.resource_path if sm.shader != null else ""
			if rp.ends_with("toon.gdshader"):
				var cur = sm.get_shader_parameter("albedo_tex")
				if not (cur is Texture2D) or (cur as Texture2D).get_size() != tex.get_size() or sm.get_shader_parameter("use_tex") != true:
					sm.set_shader_parameter("albedo_tex", tex)
					sm.set_shader_parameter("use_tex", true)
					sm.set_shader_parameter("albedo", Color(1, 1, 1))
					sm.set_shader_parameter("shadow_tint", Color(0.62, 0.55, 0.80))
					sm.set_shader_parameter("rim_strength", 0.22)
					fixed += 1
			elif rp.ends_with("outline.gdshader") and sm.get_shader_parameter("tex") == null and sm.get_shader_parameter("use_tex") != true:
				pass   # contorno sólido fica como está
	if fixed > 0:
		push_warning("Textura restaurada (%d materiais) em %s" % [fixed, path])


func has_standard_skeleton() -> bool:
	for n in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
			"LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot"]:
		if not bone_names.has(n):
			return false
	return true


func face(dir: int) -> void:
	rotation.y = deg_to_rad(90.0) if dir >= 0 else deg_to_rad(-90.0)


## Relaxamento de punho por personagem (graus, euler XYZ aplicado ao delta de LeftHand/RightHand; o lado direito espelha Y/Z).
const HAND_RELAX := {"razor": Vector3(0, 0, 0)}
var hand_relax := Vector3.ZERO


func pose(deltas: Dictionary, offsets := {}) -> void:
	if hand_relax != Vector3.ZERO:
		deltas = deltas.duplicate()
		var rl := Basis.from_euler(Vector3(deg_to_rad(hand_relax.x), deg_to_rad(hand_relax.y), deg_to_rad(hand_relax.z)))
		var rr := Basis.from_euler(Vector3(deg_to_rad(hand_relax.x), deg_to_rad(-hand_relax.y), deg_to_rad(-hand_relax.z)))
		deltas["LeftHand"] = (deltas["LeftHand"] as Basis if deltas.has("LeftHand") else Basis()) * rl
		deltas["RightHand"] = (deltas["RightHand"] as Basis if deltas.has("RightHand") else Basis()) * rr
	if head_damp < 1.0:
		deltas = deltas.duplicate()
		for bn in ["Head", "Neck"]:
			if deltas.has(bn):
				deltas[bn] = Basis().slerp(deltas[bn] as Basis, head_damp)   # evita cabeça tombada vinda do mocap
	PoseUtil.apply(skeleton, deltas, offsets, twist_limit)
	if cloth_on:
		if cloth == null:
			cloth = ClothSim.new()
			if garm_params.size() == 3:
				cloth.garm_k = garm_params[0]
				cloth.garm_drag = garm_params[1]
				cloth.garm_cone = garm_params[2]
			cloth.setup(skeleton)
		cloth.step()


func rest() -> void:
	PoseUtil.reset(skeleton)
