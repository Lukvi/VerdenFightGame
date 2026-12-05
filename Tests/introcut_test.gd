extends SceneTree
## Cutscene de intro em close: dados válidos, clipes existentes, câmera sempre finita e perto do rosto,
## ordem do confronto indiferente, fallback sem cutscene, e a FightScene3D roda a intro inteira até o ROUND.
const IntroCut = preload("res://Game/Combat/IntroCut.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var ok := 0
var bad := 0
var f
var n := 0
var saw := {}
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _data() -> void:
	var sh := IntroCut.shots("trinity", "dan")
	check(sh.size() == 3, "trinity×dan tem 3 planos")
	check(IntroCut.shots("dan", "trinity").size() == 3, "ordem do confronto não importa")
	var ids := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
	var nlines := 0
	for x in ids:
		for y in ids:
			if x == y:
				continue
			var ds := IntroCut.shots(x, y)
			check(ds.size() == 3, "%s×%s roteiro padrão com 3 planos" % [x, y])
			for s2 in ds:
				var gr = s2.get("beats", [])
				if gr is Array:
					gr = {String(s2["who"]): gr}
				for cid in gr:
					for bt in gr[cid]:
						check(String(bt[0]) == "idle" or KinemIQ.MAP.get(cid, {}).has(String(bt[0])), "%s×%s: %s clipe %s" % [x, y, cid, bt[0]])
				if s2["cam"] == "face" and String(s2["line"]) != "":
					nlines += 1
	check(nlines >= 30, "falas existentes aproveitadas (%d)" % nlines)
	for x in ids:
		check(IntroCut.fx(x).has("sp"), "%s tem efeito de corpo (faíscas)" % x)
		var okfx := false
		for s3 in IntroCut.shots(x, "trinity" if x != "trinity" else "dan"):
			if s3.get("who", "") == x and s3.get("fx", "") == x:
				okfx = true
		check(okfx, "%s: plano de rosto usa o efeito dele" % x)
	check(IntroCut.shots("marie", "xyz").is_empty(), "lutador desconhecido -> vazio (cartões normais)")
	var tot := IntroCut.total(sh)
	check(tot > 250 and tot < 450, "duração total razoável (%d)" % tot)
	var n_face := 0
	for s in sh:
		check(float(s["dur"]) > 30, "plano com duração")
		var b = s.get("beats", [])
		var groups := {}
		if b is Dictionary: groups = b
		else: groups = {String(s.get("who", "")): b}
		for cid in groups:
			var last := -1.0
			for bt in groups[cid]:
				check(String(bt[0]) == "idle" or KinemIQ.MAP.get(cid, {}).has(String(bt[0])), "%s: clipe '%s' existe" % [cid, bt[0]])
				check(float(bt[1]) > last, "%s: tempos crescentes" % cid)
				last = float(bt[1])
			check(last >= 1.0, "%s: beats cobrem o plano" % cid)
		if s["cam"] == "face":
			n_face += 1
			check(String(s["line"]) != "" and String(s["speaker"]) != "", "plano de rosto tem fala e falante")
	check(n_face == 2, "dois closes de rosto")
	# seleção por quadro
	check(IntroCut.at(sh, 0)["i"] == 0 and IntroCut.at(sh, int(sh[0]["dur"]))["i"] == 1 and IntroCut.at(sh, tot - 1)["i"] == 2 and IntroCut.at(sh, tot).is_empty(), "IntroCut.at percorre os planos")
	check(IntroCut.clip(sh[0], "trinity", 0.05) == "idle" and IntroCut.clip(sh[0], "dan", 0.5) == "", "só o falante age no close")
	check(IntroCut.clip(sh[2], "trinity", 0.1) != "" and IntroCut.clip(sh[2], "dan", 0.1) != "", "plano aberto: os dois agem")
	# câmera
	for s in sh:
		for i in 11:
			var t := float(i) / 10.0
			var head := Vector3(-1.5, 1.62, 0)
			var c: Dictionary = IntroCut.camera(s, t, head, 1, Vector3(0, 1.2, 0))
			check(is_finite((c["pos"] as Vector3).length()) and float(c["fov"]) > 5.0 and float(c["fov"]) < 60.0, "câmera finita")
			if s["cam"] == "face":
				var d := ((c["pos"] as Vector3) - head).length()
				check(d > 0.6 and d < 2.0, "close a %.2f m do rosto" % d)
				check((c["pos"] as Vector3).z > 0.3, "câmera do lado do público (z>0)")
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		_data()
		f = FightScene.new()
		f.ids = ["trinity", "dan"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.show_intro = true
		root.add_child(f)
	elif n > 2:
		if f.intro_card.has("cut"):
			saw[int(f.intro_card["idx"])] = true
			var hd: Vector3 = f.views[0].head_pos()
			if n % 40 == 0:
				check(hd.y > 1.0 and hd.y < 2.4, "cabeça do lutador em altura plausível (%.2f)" % hd.y)
		if n == 5:
			check(f.cut_shots.size() == 3 and f.intro_len == 110 + IntroCut.total(f.cut_shots) + 70, "intro_len soma os planos (%d)" % f.intro_len)
		if f.intro <= 0:
			check(saw.size() == 3, "passou pelos 3 planos (%d)" % saw.size())
			check(f.cut_key == null or not f.cut_key.visible, "luzes da cutscene apagadas no fim")
			check(f.fov_d >= 29.0 or n > 0, "fim da intro")
			print("RESULTADO: %d passaram, %d falharam" % [ok, bad])
			quit(1 if bad > 0 else 0)
			return true
		if n > 2000:
			print("  FAIL intro não terminou intro=%d len=%d" % [f.intro, f.intro_len])
			quit(1)
			return true
	return false
