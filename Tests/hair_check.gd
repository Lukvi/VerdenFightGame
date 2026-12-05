extends SceneTree
## Verifica as cadeias de cabelo longo (ClothRig.apply_hair + ClothSim): vértices, cadeias e movimento sob inércia.
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
var cm
var n := 0
var maxang := 0.0
func _initialize() -> void:
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/penelope/Model/penelope.glb")
	print("cloth_vertices ", cm.cloth_vertices)
func _physics_process(_dt: float) -> bool:
	n += 1
	cm.pose({}, {})
	cm.position = Vector3(minf(n * 0.08, 2.0) if n < 60 else 2.0, 0, 0)
	var sk: Skeleton3D = cm.skeleton
	var bi := sk.find_bone("HairR1_3")
	if bi >= 0:
		var q := sk.get_bone_pose_rotation(bi)
		maxang = maxf(maxang, rad_to_deg(q.get_angle()))
	if n == 90:
		var chains := 0
		for ch in cm.cloth.chains:
			chains += 1
		print("cadeias ", chains, " ang_max_HairR1_3 ", snappedf(maxang, 0.01), " bone ", bi)
		print("OK" if cm.cloth_vertices > 500 and maxang > 1.0 else "FALHA")
	return n > 90
