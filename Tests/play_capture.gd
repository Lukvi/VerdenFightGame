extends SceneTree
## Partida real CPU x CPU capturada quadro a quadro. Uso: -- <pasta> <inicio> <fim> <passo> [kin=0|1] [id1 id2]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var n := 0
var a: Array
var node
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	KinemIQ.enabled = (a[4] if a.size() > 4 else "1") == "1"
	node = FightScene.new()
	if a.size() > 6: node.ids = [a[5], a[6]]
	node.cpu_cfg = [1, 1]
	root.add_child(node)
func _physics_process(_d: float) -> bool:
	n += 1
	if n >= int(a[1]) and (n - int(a[1])) % int(a[3]) == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [a[0], n])
	return n > int(a[2])
