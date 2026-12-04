extends SceneTree
## Vistas de um GLB cru: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 700x900 -s Tests/glb_look.gd -- <arquivo.glb> <prefixo_saida> [altura]
var root_n: Node3D
var cam: Camera3D
var shots := [["front", 0.0], ["side", 90.0], ["back", 180.0], ["three", 35.0]]
var idx := -1
var wait := 0
var outp := "/tmp/claude-0/look"
var H := 1.2


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	outp = a[1]
	if a.size() > 2: H = float(a[2])
	DirAccess.make_dir_recursive_absolute(outp.get_base_dir())
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.25, 0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.8
	env.environment = e
	root.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-30, 20, 0)
	root.add_child(l)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(a[0], st)
	var sc: Node = doc.generate_scene(st)
	root_n = Node3D.new()
	root.add_child(root_n)
	root_n.add_child(sc)
	cam = Camera3D.new()
	cam.fov = 28
	root.add_child(cam)


func _process(_d: float) -> bool:
	wait += 1
	if wait < 6:
		return false
	if idx >= 0:
		root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [outp, shots[idx][0]])
	idx += 1
	if idx >= shots.size():
		quit(0)
		return false
	root_n.rotation_degrees.y = shots[idx][1]
	cam.look_at_from_position(Vector3(0, H * 0.5, H * 2.6), Vector3(0, H * 0.5, 0))
	wait = 0
	return false
