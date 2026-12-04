extends SceneTree
## Captura real do modo Ecos (Marie x Trinity) na cena de luta. Para economizar tempo, o dano é acelerado (hp do Trinity reduzido)
## e as falas são puladas após alguns quadros. godot --path . -s Tests/echo_shots.gd -- <dir> [alt]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var done := {}
var fight_n := 0
var alt := false
var after_sword := 0
func shot(key: String) -> void:
	if done.has(key): return
	done[key] = true
	root.get_texture().get_image().save_png("%s/echo_%s.png" % [dir, key])
	print("captura ", key, " n=", n)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		alt = a.size() > 1 and a[1] == "alt"
		f = FightScene.new()
		f.ids = ["marie", "trinity"]
		f.mode = "versus"
		f.arena_id = "camara_areia"
		f.cpu_cfg = [2, 2]
		f.echo_id = "camara_areia"
		f.echo_alt = alt
		root.add_child(f)
		return false
	var e = f.echo
	if e == null: return false
	var ph: String = e.phase
	if ph == "title":
		if e.t == 110: shot("1_titulo")
		if e.t == 112: e.t = 229
	elif ph == "talk":
		if e.li == 0 and e.lt == 16: shot("2_fala_marie")
		if e.li == 0 and e.lt == 18: e.lt = 9999
		if e.li == 1 and e.lt == 16: shot("3_fala_trinity")
		if e.lt == 18 and e.li >= 1: e.lt = 9999
	elif ph == "fight":
		fight_n += 1
		if fight_n == 90: shot("4_luta_objetivos")
		var ti: int = e.fi["trinity"]
		if "sword" not in e.beats_done and fight_n == 150:
			f.sim.f[ti].hp = 640
		if not alt and "sword" in e.beats_done and "pin" not in e.beats_done and fight_n > 300 and fight_n % 5 == 0:
			f.sim.f[ti].hp = mini(f.sim.f[ti].hp, 280)
		if "sword" in e.beats_done:
			after_sword += 1
			if after_sword == 80: shot("6_luta_sem_espada")
			if alt and after_sword == 100: f.sim.f[e.fi["trinity"]].hp = 4
	elif ph == "beat":
		if e.cur_beat == "sword":
			if e.li == 0 and e.lt == 14: shot("5_espada_partida")
			if e.li == 1 and e.lt == 12: e.lt = 9999
		if e.cur_beat == "pin":
			if e.li == 0 and e.lt == 40: shot("7_presa")
			if e.li == 3 and e.lt == 14: shot("8_carta")
			if e.li != 0 and e.lt == 16 and e.li != 3: e.lt = 9999
			if e.li == 3 and e.lt == 18: e.lt = 9999
			if e.li == 0 and e.lt == 42: e.lt = 9999
	elif ph == "finale":
		if f.echo_hit_ft >= 0:
			var k: int = f.echo_ft - f.echo_hit_ft
			if k == 6: shot("9_soco")
			if k == 40: shot("10_parede")
	elif ph == "ending":
		if f.echo_ui.end_t > 1.6: shot("11_final")
		if f.echo_ui.end_t > 1.8:
			print("fases ok: ", e.beats_done, " recomposed=", e.recomposed)
			return true
	if n > 6000:
		print("TIMEOUT fase=", ph)
		return true
	return false
