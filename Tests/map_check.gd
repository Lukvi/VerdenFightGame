extends SceneTree
## Garante que todo clipe citado em KinemIQ.MAP existe nos dados do personagem.
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
func _initialize() -> void:
	var bad := 0
	for id in KinemIQ.MAP:
		for k in KinemIQ.MAP[id]:
			var e = KinemIQ.MAP[id][k]
			if e is Dictionary and e.has("clip") and not KinemIQ.has(id, e["clip"]):
				print("MAPBAD ", id, " ", k, " -> ", e["clip"]); bad += 1
			for f in ["upper", "lower"]:
				if e is Dictionary and e.has(f) and not KinemIQ.has(id, e[f]):
					print("MAPBAD ", id, " ", k, ".", f, " -> ", e[f]); bad += 1
	print("MAPCHECK ruins=", bad)
	quit()
