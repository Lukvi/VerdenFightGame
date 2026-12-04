extends SceneTree
## Esquiva perfeita, clash de golpes poderosos e clash de ultimates (sim determinística, sem cena).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
var n := 0
func _process(_dt: float) -> bool:
	n += 1
	if n == 3:
		_run()
	return false

func _mk() -> FightSim:
	var s := FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
	s.f[0].x = -0.55
	s.f[1].x = 0.55
	s.f[0].facing = 1
	s.f[1].facing = -1
	return s

func _evs(s: FightSim, t: String) -> Array:
	var r := []
	for e in s.last_events:
		if e["type"] == t: r.append(e)
	return r

func _run() -> void:
	# --- esquiva perfeita: algum atraso de dash esquiva o heavy; hp intacto, bônus e medidor
	var got := false
	var late_hit := false
	for delay in range(0, 24):
		var s := _mk()
		s.f[0]._start_move("heavy")
		var hp0: int = s.f[1].hp
		var m0: float = s.f[1].meter
		var evt := false
		for t in 40:
			if t == delay:
				s.f[1]._start_dash(1)      # para trás (Trinity olha para a esquerda; dir 1 é para trás)
			s.tick([{}, {}])
			if not _evs(s, "perfect_dodge").is_empty():
				evt = true
				check(s.f[1].hp == hp0, "esquiva perfeita: sem dano")
				check(s.f[1].perfect_left > 0 and s.f[1].meter > m0, "bônus e medidor")
				check(s.f[0].move_has_hit, "golpe marcado como errado")
				got = true
				break
		if not evt and s.f[1].hp < hp0:
			late_hit = true
	check(got, "existe janela de esquiva perfeita")
	check(late_hit, "dash tarde/cedo demais continua levando o golpe")

	# --- bônus de dano: o esquivador causa +25% e o bônus expira
	var s2 := _mk()
	s2.f[1].perfect_left = 100
	s2.f[1]._start_move("light")
	var hp: int = s2.f[0].hp
	for t in 12: s2.tick([{}, {}])
	var d_buff: int = hp - s2.f[0].hp
	var s3 := _mk()
	s3.f[1]._start_move("light")
	for t in 12: s3.tick([{}, {}])
	var d_norm: int = hp - s3.f[0].hp
	check(d_norm > 0 and d_buff > d_norm and float(d_buff) / float(d_norm) < 1.4, "dano +25%% com bônus (%d vs %d)" % [d_buff, d_norm])
	var s4 := _mk()
	s4.f[1].perfect_left = 3
	for t in 5: s4.tick([{}, {}])
	check(s4.f[1].perfect_left == 0, "bônus expira")

	# --- cooldown: não encadeia
	var s5 := _mk()
	s5.f[1].perfect_cd = 30
	s5.f[0]._start_move("heavy")
	s5.f[1]._start_dash(1)
	var any := false
	for t in 30:
		s5.tick([{}, {}])
		if not _evs(s5, "perfect_dodge").is_empty(): any = true
	check(not any, "recarga impede esquiva perfeita seguida")

	# --- clash de golpes poderosos
	var clash := false
	var nodmg := false
	for delay in range(-8, 9):
		var s6 := _mk()
		s6.f[0]._start_move("heavy")
		var h0: int = s6.f[0].hp
		var h1: int = s6.f[1].hp
		var started := false
		var cl := false
		for t in 40:
			if not started and t >= delay + 8:
				s6.f[1]._start_move("heavy")
				started = true
			if t == 0 and delay < 0: pass
			s6.tick([{}, {}])
			if not _evs(s6, "clash").is_empty(): cl = true
		if cl:
			clash = true
			nodmg = s6.f[0].hp == h0 and s6.f[1].hp == h1
			break
	check(clash, "heavy x heavy gera clash")
	check(nodmg, "clash sem dano")
	# leve x leve segue a regra normal (sem clash)
	var s7 := _mk()
	s7.f[0]._start_move("light")
	s7.f[1]._start_move("light")
	var c7 := false
	for t in 20:
		s7.tick([{}, {}])
		if not _evs(s7, "clash").is_empty(): c7 = true
	check(not c7, "leve x leve não faz clash")
	# heavy x leve: sem clash
	var s8 := _mk()
	s8.f[0]._start_move("heavy")
	s8.f[1]._start_move("light")
	var c8 := false
	for t in 30:
		s8.tick([{}, {}])
		if not _evs(s8, "clash").is_empty(): c8 = true
	check(not c8, "heavy x leve não faz clash")

	# --- clash de ultimates
	var s9 := FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("marie"))
	s9.f[0].x = -0.55
	s9.f[1].x = 0.55
	s9.f[0].facing = 1
	s9.f[1].facing = -1
	s9.f[0]._start_move("ult_m1")
	s9.f[1]._start_move("ult_m1")
	var uc := false
	for t in 30:
		s9.tick([{}, {}])
		if not _evs(s9, "ult_clash").is_empty(): uc = true
	check(uc, "ult x ult gera ult_clash")
	check(s9.cine == null, "ult_clash não inicia cena")
	check(s9.f[0].hp == s9.f[0].max_hp and s9.f[1].hp == s9.f[1].max_hp, "ult_clash sem dano")
	# ult sozinha continua funcionando
	var s10 := _mk()
	s10.f[0]._start_move("ult_m1")
	var cine := false
	for t in 30:
		s10.tick([{}, {}])
		if s10.cine != null: cine = true
	check(cine, "ult sozinha ainda inicia a cena")
	_extra()
	_extra2()
	print("combat_plus_test: ", ok, " ok, ", bad, " falhas")
	quit(1 if bad > 0 else 0)


func _extra() -> void:
	const MD = preload("res://Game/Core/MusicDirector.gd")
	const DF = preload("res://Game/Combat/DamageFx.gd")
	var md = MD.new()
	var s := _mk()
	check(md.situation(s) == "calm", "música: calma")
	s.f[0].hp = int(0.4 * s.f[0].max_hp)
	check(md.situation(s) == "tense", "música: tensa")
	s.f[1].hp = int(0.1 * s.f[1].max_hp)
	check(md.situation(s) == "climax", "música: clímax")
	check(md.layer("climax")["pitch"] > md.layer("calm")["pitch"], "camada clímax mais intensa")
	check(md.layer("ult")["db"] < 0.0, "ult abaixa a música")
	# trilhas: situação > personagem > arena > padrão, ignorando ausentes
	md.cfg = {"default": "fight", "arenas": {"a1": "arena_a"}, "characters": {"marie": "marie_theme"}, "situations": {"tense": "tense_x"}}
	var have := ["arena_a", "marie_theme", "tense_x"]
	var ex := func(n: String) -> bool: return n in have
	check(md.track_for("a1", "marie", "tense", ex) == "tense_x", "trilha da situação")
	check(md.track_for("a1", "marie", "calm", ex) == "marie_theme", "trilha do personagem")
	check(md.track_for("a1", "trinity", "calm", ex) == "arena_a", "trilha da arena")
	check(md.track_for("zz", "trinity", "calm", ex) == "fight", "padrão")
	have.clear()
	check(md.track_for("a1", "marie", "tense", ex) == "fight", "arquivo ausente cai no padrão")
	check(DF.level_for(1.0) == 0.0 and DF.level_for(0.7) == 0.0 and DF.level_for(0.35) > 0.49 and DF.level_for(0.0) == 1.0, "nível de dano visual")


func _extra2() -> void:
	const FC = preload("res://Game/Combat/FinisherContext.gd")
	# prensa na parede: heavy forte no canto causa dano extra uma vez por combo
	var s := _mk()
	s.arena_half = 3.0
	s.f[1].x = 2.9
	s.f[0].x = 2.35
	s.f[0].facing = 1
	s.f[0]._start_move("heavy")
	var splat := 0
	var hp0: int = s.f[1].hp
	for t in 40:
		s.tick([{}, {}])
		var k := _evs(s, "wall_splat").size()
		if k > 0:
			check(s.f[1].wall_used and s.f[1].hp < hp0, "wall_used marcado e dano extra aplicado")
		splat += k
	check(splat == 1, "heavy no canto gera prensa na parede (1x)")
	var s2 := _mk()
	s2.arena_half = 7.0
	s2.f[0]._start_move("heavy")
	var sp2 := 0
	for t in 40:
		s2.tick([{}, {}])
		sp2 += _evs(s2, "wall_splat").size()
	check(sp2 == 0, "sem prensa no centro do palco")
	var s3 := _mk()
	s3.arena_half = 3.0
	s3.f[1].x = 2.9
	s3.f[0].x = 2.35
	s3.f[0]._start_move("light")
	var sp3 := 0
	for t in 25:
		s3.tick([{}, {}])
		sp3 += _evs(s3, "wall_splat").size()
	check(sp3 == 0, "golpe leve não prensa")
	# contexto da finalização
	var c := _mk()
	c.arena_half = 4.0
	c.f[1].x = 3.5
	c.f[1].y = 0.0
	var r: Dictionary = FC.analyze(c, 0)
	check("ENCURRALADO" in r["tags"] and "IMPECÁVEL" in r["tags"] and r["pick"] == "down", "ctx: canto + impecável + chão")
	c.f[1].y = 0.8
	c.f[0].perfect_left = 50
	c.f[0].hp = int(0.1 * c.f[0].max_hp)
	r = FC.analyze(c, 0)
	check(r["pick"] == "neutral" and "NO AR" in r["tags"] and "CONTRA-ATAQUE PERFEITO" in r["tags"] and "ÚLTIMO SUSPIRO" in r["tags"], "ctx: ar + esquiva + último suspiro")
	check(not ("IMPECÁVEL" in r["tags"]), "ctx: não impecável")
