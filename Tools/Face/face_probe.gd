extends SceneTree
## Ferramenta de autoria do rig de rosto: renderiza o rosto de frente (512x512, grade de coordenadas) e converte pixels em UV da textura.
## Env: FP_DIST (distância da câmera, m), FP_Y (altura extra sobre o osso Head, m).
## Uso: godot --path . --rendering-driver opengl3 --resolution 512x512 -s Tools/Face/face_probe.gd -- <id> <saida_dir> [x,y x,y ...]
## Sem pixels: só salva <saida>/<id>.png (com grade). Com pixels: imprime "px,py -> u,v" para cada um.
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
var args: Array
var n := 0
var cm
var cam: Camera3D
var head := Vector3.ZERO
var dist := 0.55
var yoff := 0.03

func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.2, 0.2, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.9
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-15, 10, 0); root.add_child(l)
	cm = CharacterModel.new(); root.add_child(cm)
	if OS.get_environment("FP_DIST") != "": dist = float(OS.get_environment("FP_DIST"))
	if OS.get_environment("FP_Y") != "": yoff = float(OS.get_environment("FP_Y"))
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [args[0], args[0]], true)
	cam = Camera3D.new(); cam.fov = 18.0; root.add_child(cam)

func _grid(img: Image) -> void:
	for p in range(0, 512, 32):
		var c := Color(1, 1, 0, 0.55) if p % 128 == 0 else Color(1, 1, 1, 0.22)
		for q in 512:
			img.set_pixel(p, q, img.get_pixel(p, q).lerp(c, c.a)); img.set_pixel(q, p, img.get_pixel(q, p).lerp(c, c.a))

## Interseção raio×malha (pose de repouso) -> UV
func _uv_at(px: Vector2) -> Array:
	var o := cam.project_ray_origin(px)
	var d := cam.project_ray_normal(px)
	var hits: Array = []
	for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Outline_") or mi.mesh == null:
			continue
		var gt: Transform3D = mi.global_transform
		var inv := gt.affine_inverse()
		var lo: Vector3 = inv * o
		var ld: Vector3 = (inv.basis * d).normalized()
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uvs = arr[Mesh.ARRAY_TEX_UV]
			var ix = arr[Mesh.ARRAY_INDEX]
			if uvs == null or vs.is_empty():
				continue
			var tri_n: int = (ix.size() if ix != null else vs.size()) / 3
			for t in tri_n:
				var a: int = ix[t * 3] if ix != null else t * 3
				var b: int = ix[t * 3 + 1] if ix != null else t * 3 + 1
				var c: int = ix[t * 3 + 2] if ix != null else t * 3 + 2
				var h = Geometry3D.ray_intersects_triangle(lo, ld, vs[a], vs[b], vs[c])
				if h != null:
					var dd: float = ((h as Vector3) - lo).length()
					var bc := _bary(h, vs[a], vs[b], vs[c])
					var uv: Vector2 = (uvs[a] as Vector2) * bc.x + (uvs[b] as Vector2) * bc.y + (uvs[c] as Vector2) * bc.z
					hits.append([dd, uv, String(mi.name), s])
	hits.sort_custom(func(x, y): return x[0] < y[0])
	return hits

func _bary(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var v0 := b - a; var v1 := c - a; var v2 := p - a
	var d00 := v0.dot(v0); var d01 := v0.dot(v1); var d11 := v1.dot(v1); var d20 := v2.dot(v0); var d21 := v2.dot(v1)
	var den := d00 * d11 - d01 * d01
	var v := (d11 * d20 - d01 * d21) / den
	var w := (d00 * d21 - d01 * d20) / den
	return Vector3(1.0 - v - w, v, w)

var uvmat: ShaderMaterial
var img_u: Image
var img_v: Image
func _uvpass_setup() -> void:
	uvmat = ShaderMaterial.new(); uvmat.shader = load("res://Tools/Face/uvpass.gdshader")
	uvmat.set_shader_parameter("lin", OS.get_environment("FP_LIN") != "")
	for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Outline_"):
			mi.visible = false
			continue
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, uvmat)
	var e: Environment = (root.get_node("WorldEnvironment") as WorldEnvironment).environment if root.has_node("WorldEnvironment") else null

func _dec(img: Image, x: int, y: int) -> float:
	var c := img.get_pixel(x, y)
	return (round(c.r * 255.0) * 256.0 + round(c.g * 255.0)) / 65535.0

func _process(_d: float) -> bool:
	if OS.get_environment("FP_UVPASS") != "":
		return _uv_process()
	n += 1
	if n == 1:
		var sk: Skeleton3D = cm.skeleton
		var h := sk.find_bone("Head")
		head = sk.global_transform * sk.get_bone_global_pose(h).origin + Vector3(0, yoff, 0)
		cam.look_at_from_position(head + Vector3(0, 0, dist), head, Vector3.UP)
		cam.make_current()
	if n == 6:
		var img := root.get_viewport().get_texture().get_image()
		if args.size() > 2:
			for i in range(2, args.size()):
				var xy: PackedStringArray = String(args[i]).split(",")
				var hs := _uv_at(Vector2(float(xy[0]), float(xy[1])))
				var line := "PX %s ->" % args[i]
				for k in mini(5, hs.size()):
					line += "  [%s s%d d=%.3f uv=%.5f,%.5f]" % [hs[k][2], hs[k][3], hs[k][0], (hs[k][1] as Vector2).x, (hs[k][1] as Vector2).y]
				print(line)
		else:
			_grid(img)
			img.save_png("%s/%s.png" % [args[1], args[0]])
		quit()
	return false


## Modo FP_UVPASS=1: ground truth de UV pelo próprio render (pele/GPU), sem depender de bind-pose.
func _uv_process() -> bool:
	n += 1
	if n == 1:
		var sk: Skeleton3D = cm.skeleton
		var h := sk.find_bone("Head")
		head = sk.global_transform * sk.get_bone_global_pose(h).origin + Vector3(0, yoff, 0)
		cam.look_at_from_position(head + Vector3(0, 0, dist), head, Vector3.UP)
		cam.make_current()
		_uvpass_setup()
		uvmat.set_shader_parameter("mode", 2 if OS.get_environment("FP_CAL") != "" else 0)
	if n == 6:
		img_u = root.get_viewport().get_texture().get_image()
		if OS.get_environment("FP_CAL") != "":
			var c := img_u.get_pixel(256, 256)
			print("CAL ", round(c.r * 255.0), " ", round(c.g * 255.0), " ", round(c.b * 255.0), " (esperado 64 128 191)")
			quit(); return true
		img_u.save_png("/tmp/face/%s_uvu.png" % args[0])
		uvmat.set_shader_parameter("mode", 1)
	if n == 10:
		img_v = root.get_viewport().get_texture().get_image()
		for i in range(2, args.size()):
			var xy: PackedStringArray = String(args[i]).split(",")
			var x := int(xy[0]); var y := int(xy[1])
			print("UV %s -> %.5f,%.5f" % [args[i], _dec(img_u, x, y), _dec(img_v, x, y)])
		quit()
	return false
