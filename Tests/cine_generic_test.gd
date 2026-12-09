extends SceneTree
## Cinemática genérica: para qualquer id sem coreografia própria, pose/câmera/mundo/FX devem existir em TODOS os quadros.
const Cin = preload("res://Game/Combat/Cinematics.gd")

class Stub:
	var calls := 0
	func glow_fx(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null): calls += 1
	func puff(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null, _g = null): calls += 1
	func spark_fx(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null): calls += 1
	func burst(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null, _g = null, _h = null): calls += 1
	func ring(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null): calls += 1
	func impact(_a = null, _b = null, _c = null, _d = null): calls += 1

func _init() -> void:
	var ok := 0
	var bad := 0
	var id := "zz_teste_generico"
	var hits := [{"f": 120, "dmg": 50, "fx": "cut"}, {"f": 160, "dmg": 60, "fx": "cut"}, {"f": 220, "dmg": 120, "fx": "final"}]
	var checks := []
	checks.append(["desconhecido antes", not Cin.is_known(id)])
	checks.append(["conhecido: t3_luz", Cin.is_known("t3_luz")])
	checks.append(["conhecido: ids reais", Cin.is_known("l1_coroas")])
	Cin.ensure(id, 300, hits, Color(0.3, 0.6, 1), Color.WHITE)
	checks.append(["registrado", Cin.CG.handles(id)])
	Cin.ensure("l1_coroas", 300, hits, Color.RED, Color.RED)
	checks.append(["não sobrescreve id real", not Cin.CG.handles("l1_coroas")])
	var good := true
	var st := Stub.new()
	for f in range(0, 300):
		for role in ["attacker", "victim"]:
			var r: Dictionary = Cin.fighter(id, role, float(f), 0.0, "sword", 1)
			if not (r.has("pose") and r.has("off") and r["pose"] is Dictionary and (r["pose"] as Dictionary).size() > 0):
				good = false
		var c: Dictionary = Cin.camera(id, float(f), -1.0, 1.0, 1)
		if not (c.has("pos") and c.has("look") and c.has("fov") and c.has("roll") and is_finite((c["pos"] as Vector3).x)):
			good = false
		var w: Dictionary = Cin.world(id, float(f))
		if not (w.has("dark") and w.has("flash") and w.has("gold") and w.has("sky")):
			good = false
		Cin.run_fx(id, f, st, -1.0, 1.0, 1, Vector3.ZERO)
	checks.append(["300 quadros completos", good])
	Cin.CG.on_hit(id, "final", 220, st, 1.0, -1.0, 1, 0.0)
	checks.append(["FX emitidos", st.calls > 0])
	for tid in Cin.CG.THEMES:
		Cin.ensure(tid, 380, hits, Color(0.3, 0.6, 1), Color.WHITE)
		var tg := true
		var st2 := Stub.new()
		for f in range(0, 380):
			var c2: Dictionary = Cin.camera(tid, float(f), -1.0, 1.0, 1)
			if not (c2.has("pos") and c2.has("look") and c2.has("fov") and is_finite((c2["pos"] as Vector3).y)): tg = false
			Cin.world(tid, float(f))
			Cin.run_fx(tid, f, st2, -1.0, 1.0, 1, Vector3.ZERO)
		for fx in ["spectre", "verdun", "rune", "bone", "ring", "hands", "flame", "final"]:
			Cin.CG.on_hit(tid, fx, 100, st2, 1.0, -1.0, 1, 0.0)
		checks.append(["tema " + tid, tg and st2.calls > 0])
	for c in checks:
		if c[1]:
			ok += 1
		else:
			bad += 1
			print("FALHA: ", c[0])
	print("cine_generic_test: ok=%d bad=%d" % [ok, bad])
	quit(1 if bad > 0 else 0)
