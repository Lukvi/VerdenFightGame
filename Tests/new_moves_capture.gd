extends SceneTree
## Validação visual por golpe na cena real, para os personagens novos. Cada ação: reposiciona, aperta, captura 3 quadros.
## Uso: -- <id_p1> <id_p2> <pasta_saida> [ação1,ação2,...]
var scene
var n := 0
var a: Array
var ACTS := {
	"light": {"light": true}, "medium": {"medium": true}, "heavy": {"heavy": true},
	"low": {"down": true, "light": true}, "low_m": {"down": true, "medium": true}, "grab": {"grab": true},
	"sp_n": {"special": true}, "sp_fwd": {"special": true, "x": 1}, "sp_back": {"special": true, "x": -1}, "sp_down": {"special": true, "down": true},
	"jump_air": {"up": true}, "sp_air": {"up": true}, "dash": {"x": 1},
}
var seq: Array = []
const WIN := 90
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	var packed: PackedScene = load("res://Game/Core/Main.tscn")
	scene = packed.instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
	var names: PackedStringArray = a[3].split(",") if a.size() > 3 else PackedStringArray(ACTS.keys())
	for k in names: seq.append(k)
func _cur() -> Array:
	var f := n - 140   # 140 quadros de introdução/round
	if f < 0: return ["", -1]
	var i := f / WIN
	if i >= seq.size(): return ["", -2]
	return [seq[i], f % WIN]
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p2": return d
	var c := _cur()
	var k: String = c[0]; var t: int = c[1]
	if k == "": return d
	if k == "jump_air":
		if t == 4: d["up"] = true
		if t == 24: d["light"] = true
	elif k == "sp_air":
		if t == 4: d["up"] = true
		if t >= 22 and t <= 24: d["special"] = true
	elif t >= 4 and t <= 7:
		var ac: Dictionary = ACTS[k]
		d.merge(ac, true)
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	var c := _cur()
	if c[1] == -2: return true
	if c[1] == 0:
		scene.sim.f[0].x = -0.6; scene.sim.f[1].x = 0.6
		for fl in scene.sim.f: fl.hp = fl.max_hp; fl.meter = 100.0
		for fl in scene.sim.f:
			for r in fl.res: fl.res[r] = float(fl.data["resources"][r]["max"])
	if c[1] == 1 and c[0] in ["jump_air", "sp_air"]:
		scene.sim.f[1].x = 1.6
	if c[1] >= 0 and c[1] in [8, 13, 19, 27, 38]:
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [a[2], c[0], c[1]])
	return false
