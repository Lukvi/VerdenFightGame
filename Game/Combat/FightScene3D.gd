extends Node3D
## Apresentação 2.5D (DIREÇÃO FINAL): lutadores 3D animados + arena 3D, jogabilidade em plano lateral.
## Usa a mesma simulação (FightSim) de sempre; aqui só há apresentação, câmera, rounds e feedback.

const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterView3D = preload("res://Game/Combat/FighterView3D.gd")
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const Energy = preload("res://Game/Core/Energy.gd")
const Cemetery3D = preload("res://Game/Arenas/Cemetery3D.gd")
const Stage3D = preload("res://Game/Arenas/Stage3D.gd")
const PostFx = preload("res://Game/Rendering/PostFx.gd")
const UltFx = preload("res://Game/Combat/UltFx.gd")
const UiFit = preload("res://Game/UI/UiFit.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const InputSetup = preload("res://Game/Core/InputSetup.gd")
const HudDraw = preload("res://Game/UI/HudDraw.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const Vfx3D = preload("res://Game/VFX/Vfx3D.gd")
const Cinematics = preload("res://Game/Combat/Cinematics.gd")
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
const NewCharFx = preload("res://Game/VFX/NewCharFx.gd")
const CharSfx = preload("res://Game/Core/CharSfx.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
const HelpOverlay = preload("res://Game/UI/HelpOverlay.gd")
const FightOverlay = preload("res://Game/UI/FightOverlay.gd")
const GameAudio = preload("res://Game/Core/GameAudio.gd")

signal exit_requested(action: String)   ## "menu" | "select"
const PAUSE_ITEMS := ["Continuar", "Reiniciar luta", "Lista de golpes (F5–F8)", "Ajustes de áudio", "Modo foto", "Voltar ao menu"]
const PAUSE_AUDIO := [["Música", "music", -40.0], ["Efeitos", "sfx", -20.0], ["Vozes", "voice", -30.0]]   # rótulo, chave em verden.cfg, dB mínimo
const TutorialRun = preload("res://Game/Modes/Tutorial.gd")
const TutorialPanel = preload("res://Game/UI/TutorialPanel.gd")
var tutorial_on := false   ## modo Tutorial (treino com lições)
var tutorial: RefCounted = null
var trials_on := false     ## Desafios de Combo (usa o painel do tutorial com sequências do próprio lutador)
const TrainingInfo = preload("res://Game/UI/TrainingInfo.gd")
var train_info: Control = null   ## só no modo treino
const HitFeel = preload("res://Game/Combat/HitFeel.gd")
var cam_punch := 0.0   ## soco de câmera (aproxima e empurra) dos impactos; decai sozinho
var cam_push := 0.0
var hit_fov := 0.0
var hit_jit := [0.0, 0.0]   ## vibração da vítima durante o hitstop
const RESULT_ITEMS := ["Revanche", "Selecionar personagens", "Menu principal"]
var tournament := false  ## Torneio dos Reinos: sem revanche; o resultado segue a chave
var survival := false   ## modo Sobrevivência: derrota encerra a corrida
var carry_hp := -1.0    ## fração de vida do jogador 1 ao começar a luta (-1 = cheia)
var tower := false   ## modo Torre: o resultado oferece continuar/tentar de novo em vez de revanche


const ProfileDB = preload("res://Game/Core/Profile.gd")
const MatchStats = preload("res://Game/Combat/MatchStats.gd")
const Mutators = preload("res://Game/Combat/Mutators.gd")
const IntroSeq = preload("res://Game/Characters/IntroSeq.gd")
const IntroCut = preload("res://Game/Combat/IntroCut.gd")
const RoundTransition = preload("res://Game/Combat/RoundTransition.gd")
const Voice = preload("res://Game/Core/Voice.gd")
const DailyChallenge = preload("res://Game/Modes/DailyChallenge.gd")
const FinTitle = preload("res://Game/UI/FinTitle.gd")
const FinisherContext = preload("res://Game/Combat/FinisherContext.gd")
const MusicDirector = preload("res://Game/Core/MusicDirector.gd")
const DamageFx = preload("res://Game/Combat/DamageFx.gd")
const EchoRun = preload("res://Game/Modes/EchoRun.gd")
const EchoOverlay = preload("res://Game/UI/EchoOverlay.gd")
var mutator_ids: Array = []   ## modificadores de partida (Mutators.json)
var daily: Dictionary = {}    ## Desafio Diário em andamento ({date, cpu_level, ...}); vazio = partida normal
var mstats = MatchStats.new()
var profile_report := {}
var echo_id := ""            ## Ecos de Verden: id da batalha histórica ("" = modo normal)
var echo_alt := false        ## realidade alternativa
var echo: RefCounted = null
var echo_ui: Control = null
var echo_fx := {"lift": [0.0, 0.0], "tz": [0.0, 0.0], "thrown": -1}
var echo_ft := 0
var echo_hit_ft := -1
var echo_end_wait := 0
var echo_extra: Array = []   ## nós temporários (fragmentos, véus de névoa, carta)
var echo_letter: MeshInstance3D = null


var music_dir: RefCounted = null
var music_sit := ""


## Música dinâmica: a cada 20 quadros reavalia a situação; troca de faixa só se existir arquivo para ela.
func _music_update() -> void:
	if music_dir == null or sim == null:
		return
	var sit: String = music_dir.situation(sim)
	if echo != null and echo.busy():
		sit = "calm"
	if sit == music_sit:
		return
	music_sit = sit
	var lay: Dictionary = music_dir.layer(sit)
	audio.tune(float(lay["pitch"]), float(lay["db"]))
	var tr: String = music_dir.track_for(arena_id, String(ids[0]), sit)
	if tr != audio.cur_music and tr != "fight" and MusicDirector.track_exists(tr):
		audio.music(tr)


var slow_left := 0           ## Esquiva Perfeita: câmera lenta (a sim avança em quadros alternados)
var perfect_fx := 0


func _slow_skip() -> bool:
	slow_left -= 1
	return slow_left % 2 == 1


## Valor (dB) de um ajuste de áudio, lido do arquivo de opções (mesmo do menu principal).
func audio_setting(key: String) -> float:
	var c := ConfigFile.new()
	var d := {"music": -8.0, "sfx": 0.0, "voice": 0.0}
	if c.load("user://verden.cfg") == OK:
		return float(c.get_value("opt", key, d[key]))
	return float(d[key])


func _pause_audio_input() -> void:
	if _nav("nav_up"):
		pause_aidx = (pause_aidx + PAUSE_AUDIO.size() - 1) % PAUSE_AUDIO.size()
		audio.sfx("ui_move")
	if _nav("nav_down"):
		pause_aidx = (pause_aidx + 1) % PAUSE_AUDIO.size()
		audio.sfx("ui_move")
	var dir := (1 if _nav("nav_right") else 0) - (1 if _nav("nav_left") else 0)
	if dir != 0:
		var row: Array = PAUSE_AUDIO[pause_aidx]
		var lo: float = row[2]
		var v: float = clampf(audio_setting(String(row[1])) + float(dir) * (-lo) * 0.1, lo, 0.0)
		var c := ConfigFile.new()
		c.load("user://verden.cfg")
		c.set_value("opt", String(row[1]), v)
		c.save("user://verden.cfg")
		match String(row[1]):
			"music": audio.set_music_volume(v)
			"sfx": audio.vol_sfx = v
			"voice": audio.vol_voice = v
		audio.sfx("ui_move")
	if _nav("pause") or _nav("nav_back") or _nav("nav_ok"):
		pause_sub = false
		audio.sfx("ui_back")


func result_items() -> Array:
	if echo != null:
		return ["Jogar novamente", "Voltar ao menu"]
	if not daily.is_empty():
		return ["Tentar de novo", "Voltar ao menu"]
	if tournament:
		return ["Continuar", "Sair do torneio"]
	if survival:
		return ["Continuar" if int(result.get("winner", 1)) == 0 else "Ver resultado", "Desistir"]
	if tower:
		return ["Continuar" if int(result.get("winner", 1)) == 0 else "Tentar novamente", "Sair da torre"]
	return RESULT_ITEMS

const INTRO_FRAMES := 120
const END_FRAMES := 170

var sim
var ids := ["trinity", "dan"]
## Duplas (Tag): parceiro de cada lado ("" = luta 1v1). Troca de lugar com ids[i] quando entram em campo.
var partner_ids := ["", ""]
var bench_views: Array = [null, null]
var team_start := ["", ""]     ## quem começa cada round em campo
var views: Array = []
var cam: Camera3D
var hud
var wins := [0, 0]
var round_no := 1
var intro := 0
var after := 0
var hitstop := 0
var shake := 0.0
var text_level := 1     ## Opções > Textos durante a luta: 0 mínimo, 1 reduzido, 2 completo
var acc_shake := 1.0   ## Opções > Acessibilidade: escala do tremor de câmera
var acc_flash := 1.0   ## Opções > Acessibilidade: escala dos flashes de tela
var fov_kick := 0.0
var roll_kick := 0.0
var cut_in: Dictionary = {}
var ult_pops: Array = []
var sparks: Array = []
var match_over := false
var cam_x := 0.0
var cam_d := 10.0
var cam_y := 1.55
var vfx
var arena
var overlay: ColorRect
var xray_rect: ColorRect
var gold_light: OmniLight3D
var cine_start := [0.0, 0.0]
var key_base := 1.0
var fill_base := 0.45
var amb_base := 0.45
var bg_base := Color(0.07, 0.05, 0.14)
var cine_id := ""
var moon: MeshInstance3D
var cpu_lv := [1, 1]
var train_force := ["", ""]
var train_fire := [false, false]
var train_panel := false
var train_sel := 0
var cpu := [null, null]   ## FighterAI por jogador, ou null = humano
var cpu_level := 1
var help
var mode := "versus"            ## versus | training
var arena_id := "cemetery"
var arena_variant := ""   # hora do dia/clima escolhido na seleção de arena ("" = padrão)
var cpu_cfg := [-1, -1]         ## nível da IA por jogador (-1 = humano); definido pelo menu antes de entrar na árvore
var show_intro := false   ## o App liga (intro longa com cartões)
var intro_len := 120
var cut_shots: Array = []   ## planos da cutscene de intro deste confronto (IntroCut); [] = cartões normais
var cut_key: OmniLight3D
var cut_rim: OmniLight3D
var cut_fog: CPUParticles3D
var cut_fx_who := ""
var cut_fx: CPUParticles3D
var cut_last := -1
var intro_card := {}
var match_seed := 0
var rt = null                   ## transição física entre rounds (RoundTransition) ou null
var subtitle := {}              ## {name, text, t, side} legenda de personalidade (presentation only)
var taunt_t := [0, 0]
var taunt_cd := [0, 0]
var say_cd := 0
var low_said := [false, false]
var combo_said := [false, false]
var voice_player: AudioStreamPlayer = null
var intro_lines := {}
const INTRO_ESTAB := 110   ## plano geral da arena
const INTRO_CARD := 170    ## cada cartão de lutador
const INTRO_FINAL := 70    ## guarda + ROUND/LUTE
var pause_open := false
var photo_open := false   ## modo foto: HUD oculto, câmera livre, salva PNG em user://fotos
var photo_off := Vector3.ZERO
var photo_roll := 0.0
var pause_idx := 0
var pause_sub := false   ## painel de ajustes de áudio aberto dentro da pausa
var pause_aidx := 0
var result := {}
var roster := {}
var audio
var fx_ui
var prev_move := ["", ""]
var max_combo := [0, 0]
var start_hp := [0, 0]
var ko_played := false
var cam_dive := 0.0          ## 0..1: plongée leve quando alguém está caído (suaviza entrando/saindo)
const VICTORY_CLOSE := 140   ## quadros do close de vitória antes do painel de resultado (Enter pula)
var ko_t := 0                ## quadros desde o KO (câmera lenta + aproximação no derrotado)
var fin_ctx := {}         # contexto da finalização (FinisherContext)
var fin_wait := 0         # janela de finalização (Brutality/Fatality) após o K.O. decisivo
var fin_checked := false
var fin_kind := ""
var fin_ui                ## FinTitle
var fin_title_t := 0     ## quadros restantes do título FATALITY/BRUTALITY (só apresentação)
const FIN_TITLE := 150
const FIN_START := 210      ## fin_wait (de 330) em que a finalização começa; 270..210 = close no vencedor
const FIN_CLOSE_FROM := 270
var res_cam := 0.0
var age := 0
var rec_mode := 0         ## treino: 0 parado, 1 gravando o boneco (P2 controla), 2 repetindo a gravação em loop
var rec_buf: Array = []
var rec_i := 0
const REC_MAX := 900      ## 15 s
var acc_cb := false   ## acessibilidade: paleta de vida para daltonismo
var scripted = null   ## teste/captura: Callable(prefix:String)->Dictionary para substituir o teclado


func _ready() -> void:
	var _cfg := ConfigFile.new()
	if _cfg.load("user://verden.cfg") == OK:
		acc_shake = float(_cfg.get_value("opt", "shake", 1.0))
		acc_flash = float(_cfg.get_value("opt", "flash", 1.0))
		text_level = clampi(int(_cfg.get_value("opt", "fight_text", 1)), 0, 2)
		acc_cb = bool(_cfg.get_value("opt", "colorblind", false))
	InputSetup.setup()
	audio = GameAudio.get_inst(self)
	var rf := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
	if rf != null:
		var rj = JSON.parse_string(rf.get_as_text())
		if typeof(rj) == TYPE_DICTIONARY:
			for fi in rj["fighters"]:
				roster[fi["id"]] = fi
	match_seed = randi()
	var lf := FileAccess.open("res://Game/Data/IntroLines.json", FileAccess.READ)
	if lf != null:
		var lj = JSON.parse_string(lf.get_as_text())
		if typeof(lj) == TYPE_DICTIONARY:
			intro_lines = lj.get("vs", {})
	PostFx.arena_hint = arena_id
	if Stage3D.has_theme(arena_id):
		arena = Stage3D.new()
		arena.setup(arena_id, arena_variant)
	else:
		arena = Cemetery3D.new()
	add_child(arena)
	arena.build()
	key_base = arena.key_light.light_energy
	fill_base = arena.fill_light.light_energy
	amb_base = arena.env.ambient_light_energy
	vfx = Vfx3D.new()
	add_child(vfx)
	gold_light = OmniLight3D.new()
	gold_light.light_color = Color(1.0, 0.82, 0.4)
	gold_light.light_energy = 0.0
	gold_light.omni_range = 7.0
	add_child(gold_light)
	for i in 2:
		var v := FighterView3D.new()
		add_child(v)
		v.setup(ids[i], CharacterDB.load_character(ids[i]))
		views.append(v)
	team_start = [String(ids[0]), String(ids[1])]
	for i in 2:
		if String(partner_ids[i]) != "":
			var bv := FighterView3D.new()
			add_child(bv)
			bv.setup(partner_ids[i], CharacterDB.load_character(partner_ids[i]))
			bv.visible = false
			bench_views[i] = bv
	cam = Camera3D.new()
	cam.fov = 30
	if is_inside_tree():
		get_viewport().size_changed.connect(_refit_fov)
	add_child(cam)
	var ol := CanvasLayer.new()
	ol.layer = 5
	add_child(ol)
	overlay = ColorRect.new()
	overlay.color = Color(1, 1, 1, 0)
	overlay.size = Vector2(1280, 720)
	overlay.anchor_right = 1.0
	overlay.anchor_bottom = 1.0
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ol.add_child(overlay)
	xray_rect = ColorRect.new()
	xray_rect.color = Color(1, 1, 1, 1)
	xray_rect.anchor_right = 1.0
	xray_rect.anchor_bottom = 1.0
	xray_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xm := ShaderMaterial.new()
	xm.shader = load("res://Game/Rendering/xray.gdshader")
	xray_rect.material = xm
	xray_rect.visible = false
	ol.add_child(xray_rect)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	hud = HudDraw.new()
	cl.add_child(hud)
	fin_ui = FinTitle.new()
	cl.add_child(fin_ui)
	help = HelpOverlay.new()
	cl.add_child(help)
	fx_ui = FightOverlay.new()
	fx_ui.scene = self
	cl.add_child(fx_ui)
	if mode == "training":
		train_info = TrainingInfo.new()
		cl.add_child(train_info)
	if echo_id != "":
		echo = EchoRun.create(echo_id, ids, echo_alt)
		var el := CanvasLayer.new()
		el.layer = 12
		add_child(el)
		echo_ui = EchoOverlay.new()
		echo_ui.run = echo
		echo_ui.scene = self
		el.add_child(echo_ui)
		show_intro = false
	if tutorial_on:
		train_info.shown = false
		tutorial = TutorialRun.create_trials(CharacterDB.load_character(ids[0])) if trials_on else TutorialRun.create(CharacterDB.load_character(ids[0]).get("moves", {}))
		var tp := TutorialPanel.new()
		tp.tut = tutorial
		cl.add_child(tp)
		scripted = func(prefix: String):
			return InputSetup.read("p1") if prefix == "p1" else tutorial.dummy_input(sim)
	_refresh_portraits()
	_new_round()
	apply_cpu_cfg()
	music_dir = MusicDirector.new()
	audio.music(music_dir.track_for(arena_id, String(ids[0]), "calm"))
	_update_camera(true)
	_sync()


## Troca quem está em campo no lado `s` (visual): vistas, ids e retratos. Só apresentação; a lógica está em FightSim._swap.
func _swap_views(s: int, from_x: float = NAN) -> void:
	var inn = bench_views[s]
	if inn == null:
		return
	var out = views[s]
	bench_views[s] = out
	views[s] = inn
	var t: String = ids[s]
	ids[s] = partner_ids[s]
	partner_ids[s] = t
	out.visible = false
	inn.visible = true
	_refresh_portraits()


func _portrait(id: String) -> Texture2D:
	return TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % id) if id != "" else null


func _refresh_portraits() -> void:
	hud.set_portraits(_portrait(ids[0]), _portrait(ids[1]), _portrait(partner_ids[0]), _portrait(partner_ids[1]))


func _new_round() -> void:
	rt = null
	var old_sim = sim
	for s_i in 2:
		if bench_views[s_i] != null and String(ids[s_i]) != String(team_start[s_i]):
			_swap_views(s_i)
	sim = FightSim.new(CharacterDB.load_character(ids[0]), CharacterDB.load_character(ids[1]))
	sim.set_partners(CharacterDB.load_character(partner_ids[0]) if String(partner_ids[0]) != "" else {}, CharacterDB.load_character(partner_ids[1]) if String(partner_ids[1]) != "" else {})
	for i in 2:
		sim.f[i].ult_seed = 7919 + i * 104729 + round_no * 31
		if old_sim != null and round_no > 1:
			sim.f[i].ult_last = old_sim.f[i].ult_last
		if mode == "training":
			sim.f[i].ult_force = train_force[i]
	if not mutator_ids.is_empty():
		Mutators.apply(sim, mutator_ids)
		if round_no == 1:
			call_deferred("_toast", "MODIFICADORES: " + " · ".join(Mutators.names(mutator_ids)), true)
	if carry_hp >= 0.0 and round_no == 1 and wins[0] == 0 and wins[1] == 0:
		sim.f[0].hp = maxi(1, int(round(float(sim.f[0].max_hp) * clampf(carry_hp, 0.0, 1.0))))
	low_said = [false, false]
	combo_said = [false, false]
	taunt_t = [0, 0]
	hud.sim = sim
	hud.text_level = text_level
	hud.colorblind = acc_cb
	help.sim = sim
	hud.wins = wins
	hud.combo = [{"n": 0, "t": 0}, {"n": 0, "t": 0}]
	var long_intro: bool = show_intro and round_no == 1 and wins[0] == 0 and wins[1] == 0
	cut_shots = IntroCut.shots(String(ids[0]), String(ids[1])) if long_intro else []
	intro_len = (INTRO_ESTAB + (IntroCut.total(cut_shots) if not cut_shots.is_empty() else INTRO_CARD * 2) + INTRO_FINAL) if long_intro else INTRO_FRAMES
	intro = intro_len
	if wins[0] == 1 and wins[1] == 1 and mode != "training" and not long_intro:   # round decisivo: impacto na abertura
		audio.sfx("hit_heavy", -3.0, 0.55)
		PostFx.pulse(0.6)
	intro_card = {}
	result = {}
	ko_played = false
	ko_t = 0
	cam_dive = 0.0
	fin_wait = 0
	fin_checked = false
	fin_kind = ""
	fin_title_t = 0
	prev_move = ["", ""]
	if mode == "training":
		intro = 30
		intro_len = 30
	after = 0
	hitstop = 0
	fov_kick = 0.0
	cam_punch = 0.0
	cam_push = 0.0
	hit_fov = 0.0
	hit_jit = [0.0, 0.0]
	roll_kick = 0.0
	cut_in = {}
	ult_pops = []
	PostFx.ult_grade(0.0)
	for s in sparks:
		s["node"].queue_free()
	sparks.clear()
	vfx.clear_all()
	_clear_craters()
	cine_id = ""
	_apply_world({"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0})


func _nav(action: String) -> bool:
	return Input.is_action_just_pressed(action)


func _ui_input() -> bool:
	age += 1
	if age < 15:
		return false
	## Retorna true se a luta deve ficar congelada neste quadro.
	if not result.is_empty():
		result["t"] += 1
		if echo == null and int(result["t"]) < VICTORY_CLOSE and _nav("nav_ok"):
			result["t"] = VICTORY_CLOSE   # pula o close de vitória
		if result["t"] > result_gate():
			if _nav("nav_up"):
				result["idx"] = (result["idx"] + result_items().size() - 1) % result_items().size()
				audio.sfx("ui_move")
			if _nav("nav_down"):
				result["idx"] = (result["idx"] + 1) % result_items().size()
				audio.sfx("ui_move")
			if _nav("nav_ok"):
				audio.sfx("ui_select")
				if echo != null:
					exit_requested.emit("echo_again" if int(result["idx"]) == 0 else "menu")
					return false
				if not daily.is_empty():
					if int(result["idx"]) == 0:
						restart_match()
					else:
						exit_requested.emit("menu")
					return false
				if tournament:
					if int(result["idx"]) == 0:
						exit_requested.emit("tour_win" if int(result.get("winner", 1)) == 0 else "tour_loss")
					else:
						exit_requested.emit("menu")
					return false
				if survival:
					if int(result["idx"]) == 0:
						exit_requested.emit("surv_win" if int(result.get("winner", 1)) == 0 else "surv_loss")
					else:
						exit_requested.emit("surv_loss")
					return false
				if tower:
					if int(result["idx"]) == 0:
						exit_requested.emit("tower_win" if int(result.get("winner", 1)) == 0 else "tower_retry")
					else:
						exit_requested.emit("menu")
					return false
				match int(result["idx"]):
					0:
						restart_match()
					1:
						exit_requested.emit("select")
					2:
						exit_requested.emit("menu")
		return false
	if train_panel:
		_train_input()
		return true
	if mode == "training" and Input.is_action_just_pressed("train_panel"):
		train_panel = true
		train_sel = 0
		audio.sfx("ui_select")
		return true
	if pause_open and photo_open:
		_photo_input()
		return true
	if pause_open:
		if pause_sub:
			_pause_audio_input()
			return true
		if _nav("nav_up"):
			pause_idx = (pause_idx + PAUSE_ITEMS.size() - 1) % PAUSE_ITEMS.size()
			audio.sfx("ui_move")
		if _nav("nav_down"):
			pause_idx = (pause_idx + 1) % PAUSE_ITEMS.size()
			audio.sfx("ui_move")
		if _nav("pause") or _nav("nav_back"):
			pause_open = false
			audio.sfx("ui_back")
		elif _nav("nav_ok"):
			audio.sfx("ui_select")
			match pause_idx:
				0:
					pause_open = false
				1:
					pause_open = false
					restart_match()
				2:
					pause_open = false
					help.toggle("basic")
				3:
					pause_sub = true
					pause_aidx = 0
				4:
					photo_open = true
					photo_off = Vector3.ZERO
					photo_roll = 0.0
				5:
					exit_requested.emit("menu")
		return true
	if _nav("pause"):
		pause_open = true
		pause_idx = 0
		pause_sub = false
		audio.sfx("ui_select")
		return true
	return false


func train_items() -> Array:
	var names := []
	for i in 2:
		var pool: Array = sim.f[i].ult_pool()
		var f: String = train_force[i]
		var lab := "ALEATÓRIA (3)"
		if f != "":
			lab = String(HelpOverlay.LABELS.get(f, f))
		names.append(lab)
	var p2 := "LIGADA (%s)" % FighterAI.LEVEL_NAMES[cpu_lv[1]] if cpu[1] != null else "DESLIGADA (boneco)"
	return [
		["Resetar posições", ""],
		["Restaurar vida", ""],
		["Encher medidor e recursos", ""],
		["Zerar medidor", ""],
		["Reiniciar situação de combate", ""],
		["CPU no oponente", p2],
		["Ultimate do Jogador 1  (◄ ►)", names[0]],
		["Ultimate do Jogador 2  (◄ ►)", names[1]],
		["Disparar ultimate do Jogador 1 agora", ""],
		["Disparar ultimate do Jogador 2 agora", ""],
		["Gravar ação do boneco (Jogador 2 controla)", ("GRAVANDO %d/%d" % [rec_buf.size(), REC_MAX]) if rec_mode == 1 else ("%d quadros" % rec_buf.size() if not rec_buf.is_empty() else "vazio")],
		["Repetir gravação em loop", "REPETINDO" if rec_mode == 2 else ("parado" if not rec_buf.is_empty() else "grave primeiro")],
		["Fechar", ""],
	]


func _train_input() -> void:
	var n := train_items().size()
	if _nav("nav_up"):
		train_sel = (train_sel + n - 1) % n
		audio.sfx("ui_move")
	if _nav("nav_down"):
		train_sel = (train_sel + 1) % n
		audio.sfx("ui_move")
	if _nav("nav_back") or Input.is_action_just_pressed("train_panel"):
		train_panel = false
		audio.sfx("ui_back")
		return
	var dir := 0
	if _nav("nav_left"):
		dir = -1
	if _nav("nav_right"):
		dir = 1
	if train_sel in [6, 7] and dir != 0:
		var i := train_sel - 6
		var opts: Array = [""] + sim.f[i].ult_pool()
		var k: int = opts.find(train_force[i])
		train_force[i] = opts[(k + dir + opts.size()) % opts.size()]
		sim.f[i].ult_force = train_force[i]
		audio.sfx("ui_move")
	if train_sel == 5 and dir != 0:
		cpu_lv[1] = (cpu_lv[1] + dir + 3) % 3
		if cpu[1] != null:
			set_cpu(1, true)
	if not _nav("nav_ok"):
		return
	audio.sfx("ui_select")
	match train_sel:
		0:
			sim.f[0].x = -2.0
			sim.f[1].x = 2.0
		1:
			for fl in sim.f:
				fl.hp = fl.max_hp
		2:
			for fl in sim.f:
				fl.meter = 100.0
				for k in fl.res:
					fl.res[k] = fl.res_max[k]
		3:
			for fl in sim.f:
				fl.meter = 0.0
		4:
			_new_round()
			train_panel = false
		5:
			set_cpu(1, cpu[1] == null)
			cpu_cfg[1] = cpu_lv[1] if cpu[1] != null else -1
		8, 9:
			var i := train_sel - 8
			sim.f[i].meter = 100.0
			train_fire[i] = true
			train_panel = false
		10:   # gravar: liga a gravação (boneco passa a obedecer ao teclado do P2); nova seleção encerra
			if rec_mode == 1:
				rec_mode = 0
			else:
				set_cpu(1, false)
				cpu_cfg[1] = -1
				rec_buf = []
				rec_mode = 1
				train_panel = false
		11:
			if rec_mode == 2:
				rec_mode = 0
			elif not rec_buf.is_empty():
				set_cpu(1, false)
				cpu_cfg[1] = -1
				rec_mode = 2
				rec_i = 0
				train_panel = false
		12:
			train_panel = false


func restart_match() -> void:
	wins = [0, 0]
	round_no = 1
	match_over = false
	hud.banner = ""
	hud.sub_banner = ""
	subtitle = {}
	max_combo = [0, 0]
	mstats = MatchStats.new()
	profile_report = {}
	_new_round()
	apply_cpu_cfg()   # a revanche preserva modo, lados e nível de cada CPU


func apply_cpu_cfg() -> void:
	for pi in 2:
		if cpu_cfg[pi] >= 0:
			set_cpu(pi, true, cpu_cfg[pi])
		else:
			set_cpu(pi, false)


func _exit_tree() -> void:
	PostFx.arena_hint = ""
	if audio != null and is_instance_valid(audio):
		audio.duck_db = 0.0


var low_k := 0.0        ## 0..1: intensidade do aviso de vida baixa (borda vermelha pulsante), só apresentação
var heart_t := 0


## Vida baixa: batimento (2 pulsos) e borda vermelha. Só quando a luta está valendo.
func _fx_low_hp() -> void:
	var worst := 1.0
	if sim.winner == -1 and sim.cine == null and intro <= 0 and not pause_open:
		for i in 2:
			worst = minf(worst, float(sim.f[i].hp) / float(sim.f[i].max_hp))
	var target := clampf((0.22 - worst) / 0.22, 0.0, 1.0) if worst > 0.0 else 0.0
	low_k = lerpf(low_k, target, 0.05)
	if target <= 0.0:
		heart_t = 0
		return
	heart_t += 1
	var period := int(lerpf(78.0, 46.0, target))
	var ph := heart_t % period
	if ph == 0 or ph == 11:
		audio.sfx("hit_heavy", -15.0 if ph == 0 else -19.0, 0.42)
		PostFx.pulse(0.16 if ph == 0 else 0.09)


## Apresentação dos reforços (especial reforçado e golpe de despertar): clarão e anel na cor do lutador.
func _fx_boosts() -> void:
	for i in 2:
		var fl = sim.f[i]
		if fl.eleg_just:
			vfx.ring(Vector3(fl.x, 1.1, 0.4), Color(0.45, 1.0, 0.6, 0.95), 0.2, 2.2, 18, true)
			audio.sfx("parry", 0.0, 1.3)
			_toast("ELEGÂNCIA ARCANA")
		if fl.purge_just:   # Purificação Arcana: estalo de dedos e brilho dourado
			vfx.ring(Vector3(fl.x, 1.1, 0.4), Color(1.0, 0.88, 0.4, 0.95), 0.2, 2.0, 20, true)
			vfx.burst(Vector3(fl.x, 1.2, 0.4), Color(1.0, 0.9, 0.5, 0.9), 26, 0.12, 30, 0.05)
			audio.sfx("var_purge", 0.0, 1.0)
			_toast("PURIFICAÇÃO ARCANA")
		if fl.ex_just or fl.wake_just:
			vfx.ring(Vector3(fl.x, 1.1, 0.4), Color(1.0, 0.85, 0.4, 0.95), 0.2, 2.4, 18, true)
			PostFx.pulse(0.4)
			audio.sfx("parry", 0.0, 1.5)
			if fl.wake_just:
				_toast("DESPERTAR")


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(audio):
		return
	audio.duck_db = -10.0 if pause_open else (-5.0 if (fin_wait > 0 or not result.is_empty()) else 0.0)
	if arena.has_method("tick"):
		arena.tick(_delta)
	if _ui_input():
		_update_camera(false)
		return
	if echo != null and echo.phase == "ending":
		hud.visible = false
		help.visible = false
		_sync()
		_update_camera(false)
		return
	if echo != null and echo.busy():
		hud.visible = false
		help.visible = false
		_echo_busy()
		_sync()
		_update_camera(false)
		_update_sparks()
		return
	_update_banner()
	var cin: bool = not intro_card.is_empty() or not result.is_empty()
	hud.visible = not cin
	UltFx.step(self)
	hud.modulate.a = lerpf(hud.modulate.a, 0.25 if sim.cine != null else 1.0, 0.2)
	help.visible = not cin
	if intro > 0:
		if intro > INTRO_FINAL + 20 and age > 20 and _nav("nav_ok") and intro_len > 200:
			intro = INTRO_FINAL + 20
		intro -= 1
		_intro_cards()
	elif hitstop > 0:
		hitstop -= 1
	elif slow_left > 0 and _slow_skip():
		pass
	else:
		var ins := [_pad("p1"), _pad("p2")]
		if echo != null:
			_echo_pre_tick()
		sim.tick(ins)
		_fx_boosts()
		_fx_low_hp()
		mstats.tick()
		_personality_step()
		if train_info != null:
			train_info.feed(sim, ins[0], sim.last_events)
		if tutorial != null:
			tutorial.feed(sim, sim.last_events)
		_handle_events()
		if echo != null:
			_echo_post_tick()
		if age % 20 == 0:
			_music_update()
		_status_fx()
		_awaken_fx()
		_audio_moves()
		for i in 2:
			max_combo[i] = maxi(max_combo[i], int(hud.combo[i]["n"]))
		if mode == "training":
			_training_rules()
		if sim.winner != -1 and not ko_played:
			ko_played = true
			audio.sfx("ko")
			PostFx.pulse(1.0)
			cam_punch = 0.7
			hit_fov = -2.5
			_ko_moment()
		if ko_played and sim.winner != -1:
			ko_t += 1
		if fin_title_t > 0:
			fin_title_t -= 1
		if sim.winner != -1 and echo == null:
			_finisher_step()
		if echo != null:
			pass
		elif sim.winner != -1 and fin_wait <= 0 and sim.cine == null:
			after += 1
			if mode == "training":
				if after == 70:
					_new_round()
			elif after == END_FRAMES and not match_over:
				_end_round()
			elif rt != null:
				_rt_tick()
	_sync()
	_update_camera(false)
	_update_sparks()


## Peso do KO: câmera lenta + impacto extra + estilhaços no derrotado (só apresentação).
func _ko_moment() -> void:
	if sim.winner < 0 or sim.winner > 1 or sim.cine != null or sim.f[1 - sim.winner].hp > 0:   # só KO (não por tempo)
		return
	slow_left = maxi(slow_left, 80)
	hitstop = maxi(hitstop, 9)
	var lo: Variant = sim.f[1 - sim.winner]
	var wp := Vector3(float(lo.x), float(lo.y) + 1.2, 0.5)
	vfx.shock_ring(Vector3(float(lo.x), 0.05, 0.4), Color(1.0, 0.9, 0.75, 0.9), 2.6, 26)
	vfx.burst(wp, Color(1.0, 0.85, 0.6, 1.0), 30, 0.32, 26, 0.08)
	vfx.shards(wp, Color(0.9, 0.85, 0.8, 1.0), 16, 0.22, 34, 0.09, 0.006)


func _ko_cam_weight() -> float:
	if not ko_played or sim.winner < 0 or sim.winner > 1 or sim.cine != null or sim.f[1 - sim.winner].hp > 0:
		return 0.0
	var t := float(ko_t)
	return smoothstep(0.0, 14.0, t) * (1.0 - smoothstep(70.0, 110.0, t))


## Quadros até o menu de resultado aceitar comandos (close de vitória + 50).
func result_gate() -> int:
	return 50 + (VICTORY_CLOSE if echo == null else 0)


func set_cpu(player: int, enabled: bool, level := -1) -> void:
	if level >= 0:
		cpu_lv[player] = level
		cpu_level = level
	var lv: int = cpu_lv[player]
	cpu[player] = FighterAI.new(player, lv, 4242 + wins[0] * 31 + round_no) if enabled else null
	hud.cpu_tag[player] = ("CPU " + FighterAI.LEVEL_NAMES[lv]) if enabled else ""


func _pad(prefix: String) -> Dictionary:
	var pi := 0 if prefix == "p1" else 1
	var d: Dictionary
	if cpu[pi] != null:
		d = cpu[pi].decide(sim)
	elif scripted != null:
		d = scripted.call(prefix)
	else:
		d = InputSetup.read(prefix)
	if mode == "training" and pi == 1 and cpu[1] == null and scripted == null:
		if rec_mode == 1:
			rec_buf.append(d.duplicate())
			if rec_buf.size() >= REC_MAX:
				rec_mode = 0
		elif rec_mode == 2 and not rec_buf.is_empty():
			d = (rec_buf[rec_i % rec_buf.size()] as Dictionary).duplicate()
			rec_i += 1
	if train_fire[pi]:
		train_fire[pi] = false
		d["ult"] = true
	return d


## Finalização automática: após o K.O. que decide a partida, o vencedor (se tiver finalizações) executa uma delas
## sozinho (alterna entre as duas), sem botão nem aviso; a luta termina com a animação. Só apresentação + sim.begin_finisher (dano 0).
func _finisher_step() -> void:
	if sim.cine != null:
		fin_wait = 0
		return
	if not fin_checked:
		fin_checked = true
		var w: int = sim.winner
		if mode != "training" and w in [0, 1] and sim.f[w].hp > 0 and sim.f[1 - w].hp <= 0 and not sim.finisher_done \
				and sim.f[w].data.has("finishers") and wins[w] + 1 >= 2:
			fin_wait = 330
			fin_kind = String(sim.f[w].data.get("finisher_kind", "FATALITY"))
			fin_ctx = FinisherContext.analyze(sim, w)
			if fin_ctx["edge"] and arena != null and arena.has_method("on_hit"):
				arena.on_hit(sim.f[1 - w].x, true, int(sim.f[w].facing))
		return
	if fin_wait <= 0:
		return
	fin_wait -= 1
	var w2: int = sim.winner
	var choice := ""
	var fins: Dictionary = sim.f[w2].data["finishers"]
	# Automática (sem botão): após ~1,2 s do K.O. a finalização começa sozinha e a luta termina com ela.
	if fin_wait < FIN_START:
		choice = String(fins[String(fin_ctx.get("pick", "down"))])
	if choice != "" and sim.begin_finisher(w2, choice):
		# begin_finisher roda fora do sim.tick: trata agora o "ult_start" (posições da câmera da cena, efeitos); antes ele se perdia
		var all_ev: Array = sim.last_events
		sim.last_events = all_ev.filter(func(x): return x["type"] == "ult_start")
		_handle_events()
		sim.last_events = all_ev
		fin_wait = 0
		after = maxi(0, END_FRAMES - 100)


## Despertar (vida baixa): explosão de aura na ativação e brasas enquanto durar. Só apresentação.
func _awaken_fx() -> void:
	for i in 2:
		var fl = sim.f[i]
		var tag := ""
		if fl.data.has("forms"):
			tag = "FORMA: " + ("HUMANA" if fl.form == 0 else String(fl.data["forms"][str(fl.form)]["label"]).to_upper())
		if fl.awake_left > 0:
			tag += ("   " if tag != "" else "") + String(fl.data["awakening"].get("name", "")).to_upper()
		hud.form_tag[i] = tag
		if not fl.data.has("awakening"):
			continue
		var c: Array = fl.data["awakening"].get("color", [1, 1, 1])
		var col := Color(c[0], c[1], c[2], 0.9)
		if fl.awake_just:
			vfx.ring(Vector3(fl.x, 1.0, 0.4), col, 0.3, 4.0, 22, true)
			vfx.ring(Vector3(fl.x, 0.05, 0.2), col, 0.4, 5.0, 28)
			vfx.burst(Vector3(fl.x, 1.1, 0.4), col, 18, 0.2, 24, 0.07)
			shake = 0.2
			PostFx.pulse(0.9)
			hitstop = maxi(hitstop, 10)
		elif fl.awake_left > 0 and sim.frame % 5 == 0:
			vfx.puff(Vector3(fl.x + randf_range(-0.3, 0.3), 0.2 + randf() * 1.5, 0.3), Color(col.r, col.g, col.b, 0.35), 0.1, 0.5, 22, -0.01)


## Efeitos contínuos de estados longos: Manto de Dores (Penélope) e palco encolhido (Dan).
func _status_fx() -> void:
	var tick_n: int = sim.frame
	for i in 2:
		var fi = sim.f[i]
		if fi.manto_left > 0 and tick_n % 5 == 0:
			var ang: float = float(tick_n) * 0.2
			var load_k: float = clampf(float(fi.manto_store) / 200.0, 0.0, 1.0)
			vfx.glow_fx(Vector3(fi.x + 0.4 * cos(ang), 0.5 + 1.0 * fmod(float(tick_n) * 0.02, 1.0), 0.3 + 0.4 * sin(ang)), "flare_01",
				Color(0.5 + 0.5 * load_k, 0.15, 0.7 - 0.3 * load_k, 0.9), 0.35 + 0.3 * load_k, 14, 1.4)
	if sim.arena_left > 0 and tick_n % 12 == 0:
		for sgn in [-1.0, 1.0]:
			vfx.glow_fx(Vector3(sgn * sim.arena_half, 0.9 + 0.3 * sin(float(tick_n) * 0.1), 0.3), "flare_01", Color(1.0, 0.7, 0.3, 0.8), 0.6, 18, 1.4)


func _handle_events() -> void:
	for ev in sim.last_events:
		mstats.event(ev)
		var t: String = ev["type"]
		if t == "perfect_dodge" or t == "spectral_in":
			_say(int(ev["attacker"]), "dodge", t == "spectral_in")
		elif t == "ult_start":
			var uk := "ult_" + String(ev["move"])   # fala própria da ultimate, se o lutador tiver
			_say(int(ev["attacker"]), uk if Voice.count(String(ids[int(ev["attacker"])]), uk) > 0 else "ult", true)
		if t == "tag":
			var ts: int = ev["attacker"]
			var tcol := Color(0.9, 0.85, 1.0, 0.9)
			vfx.burst(Vector3(float(ev["pos"][0]), 1.0, 0.4), tcol, 22, 0.1, 26, 0.08, 0.0)
			vfx.shock_ring(Vector3(float(ev["pos"][0]), 0.1, 0.4), tcol, 1.6, 18)
			audio.sfx("charge_full", -8.0, 1.25)
			_swap_views(ts)
			if ev["move"] != "assist_end":
				views[ts].start_enter()
			if ev["move"] == "assist":
				_toast("%s  ASSISTE" % String(sim.f[ts].data["name"]).to_upper(), false)
			elif ev["move"] != "assist_end":
				_toast("%s  ENTRA" % String(sim.f[ts].data["name"]).to_upper(), false)
			continue
		var ai: int = ev["attacker"]
		var a = sim.f[ai]
		var d = sim.f[ev["defender"]]
		var p := Vector3(float(ev["pos"][0]), float(ev["pos"][1]), 0.5)
		match t:
			"spectral", "spectral_in":
				var jade := Color(0.4, 1.0, 0.6, 0.9)
				vfx.burst(Vector3(p.x, 1.1, 0.4), jade, 30, 0.14, 28, 0.05)
				vfx.ring(Vector3(p.x, 1.0, 0.4), jade, 0.15, 1.8, 18, true)
				if t == "spectral":
					audio.sfx("var_fold", 0.0, 1.0)
					hitstop = 4
					_toast("ESQUIVA ESPECTRAL")
				else:
					audio.sfx("parry", 0.0, 1.4)
			"perfect_dodge":
				var gold := Color(1.0, 0.85, 0.35, 0.95)
				vfx.ring(Vector3(a.x, 1.1, 0.4), gold, 0.2, 2.6, 22, true)
				vfx.burst(Vector3(a.x, 1.2, 0.4), gold, 22, 0.14, 26, 0.06)
				PostFx.pulse(0.7)
				cam_punch = 0.3
				slow_left = 44
				audio.sfx("parry", 0.0, 1.35)
				_toast("ESQUIVA PERFEITA")
			"wall_splat":
				hitstop = 9
				shake = 0.6
				PostFx.pulse(0.8)
				cam_punch = 0.5
				var wxp: float = d.x
				vfx.burst(Vector3(wxp, 1.3, 0.2), Color(0.9, 0.8, 0.6, 0.9), 30, 0.25, 26, 0.08, 0.004)
				vfx.shock_ring(Vector3(wxp, 0.0, 0.2), Color(1.0, 0.85, 0.5, 0.8), 3.0, 20)
				if arena != null and arena.has_method("on_hit"):
					arena.on_hit(wxp, true, int(a.facing))
				audio.sfx("hit_heavy", 2.0, 0.7)
				_toast("PRENSA NA PAREDE")
			"clash":
				hitstop = 12
				shake = 0.5
				PostFx.impact_frame(4, Color(1.0, 0.95, 0.8))
				vfx.ring(p, Color(1.0, 0.95, 0.75, 0.95), 0.3, 4.0, 22, true)
				vfx.shock_ring(Vector3(p.x, 0.0, 0.3), Color(1.0, 0.85, 0.5, 0.9), 4.5, 24)
				vfx.burst(p, Color(1.0, 0.9, 0.6, 1.0), 40, 0.4, 24, 0.09)
				audio.sfx("het_clash", 0.0, 0.9)
				_toast("CLASH!")
			"ult_clash":
				hitstop = 22
				shake = 1.0
				PostFx.impact_frame(8, Color(1.0, 1.0, 1.0))
				vfx.ring(p, Color(1.0, 1.0, 0.9, 1.0), 0.4, 9.0, 30, true)
				vfx.shock_ring(Vector3(p.x, 0.0, 0.3), Color(1.0, 0.7, 0.4, 0.95), 9.0, 34)
				vfx.burst(p, Color(1.0, 0.95, 0.8, 1.0), 70, 0.7, 30, 0.1)
				audio.sfx("gong", 0.0, 0.8)
				audio.sfx("ult_boom", -3.0, 0.8)
				_toast("CLASH DE ULTIMATES")
			"bond":
				vfx.ring(Vector3(d.x, 1.2, 0.4), Color(0.75, 0.8, 1.0, 0.95), 0.2, 2.2, 24, true)
				_toast("VÍNCULO: O QUE ELA SOFRE, VOCÊ SOFRE")
			"manto":
				vfx.ring(Vector3(a.x, 1.0, 0.4), Color(0.55, 0.2, 0.8, 0.95), 0.2, 3.0, 24, true)
				audio.sfx("pen_astral", 0.0, 0.8)
				_toast("MANTO DE DORES: ABSORVE TUDO")
			"manto_release":
				var rp := Vector3(a.x, 1.2, 0.5)
				hitstop = 10
				shake = 0.4
				audio.sfx("pen_ult_boom")
				PostFx.impact_frame(4, Color(0.7, 0.3, 1.0))
				vfx.ring(rp, Color(0.8, 0.5, 1.0, 0.95), 0.3, 8.0, 24, true)
				vfx.shock_ring(Vector3(a.x, 0.0, 0.3), Color(0.7, 0.3, 1.0, 0.9), 8.0, 30)
				vfx.burst(rp, Color(0.9, 0.7, 1.0, 1.0), 50, 0.8, 28, 0.1)
				if int(ev["damage"]) > 0:
					ult_pops.append({"p": Vector3(d.x, 1.4, 0.5), "n": int(ev["damage"]), "t": 0, "col": Color(0.8, 0.5, 1.0), "big": true})
			"arena":
				vfx.shock_ring(Vector3(0.0, 0.0, 0.3), Color(1.0, 0.7, 0.3, 0.9), 6.0, 24)
				audio.sfx("ult_boom", -4.0, 0.7)
				_toast("O CHÃO ENCOLHE")
			"bond_echo":
				vfx.burst(Vector3(d.x, 1.2, 0.4), Color(0.75, 0.8, 1.0, 1.0), 14, 0.2, 18, 0.06)
				vfx.ring(Vector3(d.x, 1.2, 0.4), Color(0.75, 0.8, 1.0, 0.9), 0.1, 1.2, 14, true)
			"weapon_break":
				vfx.burst(Vector3(d.x, 1.2, 0.4), Color(1.0, 0.4, 0.45, 1.0), 26, 0.3, 24, 0.07)
				_toast("ARMA RACHADA: SEM ESPECIAIS")
			"exhaust":
				vfx.ring(Vector3(a.x, 1.0, 0.4), Color(0.8, 1.0, 0.95, 0.9), 0.2, 1.8, 20, true)
				_toast("EXAUSTA")
			"tech":
				vfx.ring(Vector3(float(ev["pos"][0]), 1.2, 0.5), Color(0.75, 0.95, 1.0, 0.95), 0.2, 2.2, 18, true)
				vfx.dir_sparks(Vector3(float(ev["pos"][0]), 1.2, 0.5), Color(0.85, 0.97, 1.0, 1.0), 1, 6, 0.2, 14)
				audio.sfx("parry", 0.0, 0.8)
				hitstop = 6
				shake = 0.04
				_toast("ESCAPE")
			"breaker":
				var bx := float(ev["pos"][0])
				vfx.ring(Vector3(bx, 1.2, 0.5), Color(1.0, 0.75, 0.3, 1.0), 0.2, 3.4, 22, true)
				vfx.burst(Vector3(bx, 1.2, 0.5), Color(1.0, 0.8, 0.4, 1.0), 26, 0.34, 22, 0.08)
				audio.sfx("parry", 0.0, 0.7)
				hitstop = 9
				shake = 0.1
				PostFx.pulse(0.7)
				_toast("QUEBRA-COMBO")
			"guard_break":
				vfx.ring(Vector3(d.x, 1.1, 0.4), Color(0.7, 0.85, 1.0, 0.95), 0.2, 2.6, 22, true)
				vfx.burst(Vector3(d.x, 1.1, 0.4), Color(0.7, 0.85, 1.0, 1.0), 28, 0.3, 24, 0.08)
				_toast("GUARDA QUEBRADA")
			"hit", "block", "parry", "absorb", "armor":
				var hf: Dictionary = HitFeel.params(t, String(ev["move"]), int(ev["damage"]), int(d.combo_hits))
				var heavy: bool = int(hf["tier"]) >= 2
				hitstop = int(hf["hitstop"])
				shake = float(hf["shake"])
				if t != "block":
					PostFx.pulse(float(hf["pulse"]))
					cam_punch = maxf(cam_punch, float(hf["punch"]))
					cam_push = float(hf["push"]) * a.facing
					hit_fov = minf(hit_fov, float(hf["fov"]))
					hit_jit[ev["defender"]] = float(hf["jitter"])
					if t == "hit":
						var dv = views[ev["defender"]]
						dv.squash = float(hf["squash"])
						if dv.wounds != null:
							dv.wounds.flash(float(hf["flash"]))
						if int(hf["slow"]) > 0 and sim.cine == null:
							slow_left = maxi(slow_left, int(hf["slow"]))
				if ev["move"].ends_with("_proj"):
					p.x = float(ev["pos"][0])
				else:
					p = Vector3(d.x - a.facing * 0.25, d.y + 1.2, 0.5)
				vfx.impact(p, t if t != "hit" else ("heavy" if heavy else "hit"), a.facing, heavy, views[ai].cid)
				if t == "hit":
					vfx.dir_sparks(p, Color(1.0, 0.92, 0.7, 1.0), a.facing, int(hf["sparks"]), 0.22 + 0.05 * int(hf["tier"]), 14 + 3 * int(hf["tier"]))
				if String(ev["move"]).contains("dart"):
					vfx.flip_fx(p, "explosion", Color(1.0, 0.85, 0.6), 1.5, 16, {"energy": 1.1})
					vfx.dust_fx(p + Vector3(0, -0.1, 0), Color(0.5, 0.47, 0.5, 0.55), 0.6, 2, 0.4, 26, 0.008)
				if t == "parry":
					audio.sfx("parry", 0.0, randf_range(0.93, 1.07))
				else:
					_csfx(String(views[ai].cid), "block" if t == "block" else ("hit_heavy" if heavy else "hit_light"), "block" if t == "block" else ("hit_heavy" if heavy else "hit_light"), "", 0.0, randf_range(0.93, 1.07) * float(hf["pitch"]))
				if arena.has_method("on_hit"):
					arena.on_hit(float(d.x), heavy, int(a.facing))
				if t == "hit":
					var vw = views[ev["defender"]].wounds
					if vw != null:
						var yy: float = float(ev["pos"][1]) - float(d.y) if not String(ev["move"]).ends_with("_proj") else 1.0
						vw.hit(clampf(yy / 1.8, 0.0, 1.0), int(ev["damage"]), heavy, float(d.hp) < 0.35 * float(d.max_hp), String(ev["move"]))
					hud.combo[ai] = {"n": d.combo_hits, "t": 90, "dmg": d.combo_damage}
					hud.combo[ev["defender"]] = {"n": 0, "t": 0}
			"spawn":
				match ev["move"]:
					"vindheed":
						audio.sfx("whoosh_big")
						vfx.ring(p, Color(1.0, 0.9, 0.6, 0.8), 0.1, 0.9, 10, true)
					"water_jet", "water_blades":
						audio.sfx("water")
						vfx.puff(p, Color(0.5, 0.85, 1.0, 0.5), 0.1, 0.6, 14)
						vfx.flip_fx(p, "wavy_blue", Color(0.7, 0.9, 1.0), 1.4, 16, {"energy": 1.1})
						vfx.slash_fx(p, "blue", 2, 1.6, a.facing, -15.0 * a.facing, 12)
					"steam":
						audio.sfx("steam")
						for k in 3:   # vapor: translúcido e contido, para não esconder o lutador
							vfx.puff(p + Vector3(randf_range(-0.25, 0.25), 0, 0), Color(0.88, 0.92, 0.98, 0.24), 0.12, 0.5, 26, 0.012)
					"orb", "beam", "chain", "light_beam", "light_vines", "verdun_wave", "specters", "rubrum_lance":
						_csfx(String(views[ai].cid), "spawn", "whoosh_big", String(ev["move"]), -3.0)
						NewCharFx.spawn_fx(vfx, String(ev["move"]), p, a.facing)
					"dart":
						audio.sfx("dart")
						vfx.burst(p, Color(1.0, 0.85, 0.5, 0.9), 3, 0.05, 8, 0.04)
						vfx.glow_fx(p, "muzzle_03", Color(1.0, 0.75, 0.4), 0.9, 8, 1.6)
						vfx.spark_fx(p, Color(1.0, 0.8, 0.45), 3, 0.18, 9, a.facing)
			"ult_start":
				if arena.has_method("on_ult"):
					arena.on_ult(true)
				cine_id = String(ev["move"])
				var _up: Array = CharIdentity.ult_pair(String(views[int(sim.cine["att"])].cid), [Color(0.9, 0.9, 1.0), Color.WHITE])
				Cinematics.ensure(cine_id, int(sim.cine["total"]), sim.cine["hits"], _up[0], _up[1])
				_csfx(String(views[int(sim.cine["att"])].cid), "ult_charge", "ult_charge")
				cine_start = [sim.f[sim.cine["att"]].x, sim.f[sim.cine["def"]].x]
				hitstop = 0
				if sim.cine.get("finisher", false):   # título e impacto da finalização (só apresentação)
					fin_title_t = FIN_TITLE
					_cut_off()
					hitstop = 14
					shake = 0.7
					PostFx.pulse(1.0)
					vfx.ring(Vector3(sim.f[int(sim.cine["def"])].x, 1.1, 0.4), Color(1.0, 0.12, 0.1, 0.95), 0.2, 4.5, 20, true)
				vfx.ring(Vector3(a.x, 1.2, 0.3), Color(1, 1, 1, 0.9), 0.2, 2.5, 14, true)
				var ucol := Color(1.0, 0.88, 0.55) if views[ai].cid == "trinity" else (Color(1.0, 0.25, 0.35) if views[ai].cid == "marie" else (Color(1.0, 0.9, 0.5) if views[ai].cid == "lena" else (Color(0.8, 0.88, 1.0) if views[ai].cid == "hethepheres" else Color(1.0, 0.62, 0.3))))
				var id_ult: bool = CharIdentity.entry(String(views[ai].cid)).has("ult")   # lutador novo: cores vêm da Identity.json
				if id_ult:
					ucol = _up[0]
				if views[ai].cid in ["marie", "lena", "hethepheres"]:
					# névoa carmesim própria (sem flipbook laranja/verde genérico)
					vfx.ring(Vector3(a.x, 0.06, 0.2), Color(ucol.r, ucol.g, ucol.b, 0.7), 0.3, 3.5, 30)
					vfx.glow_fx(Vector3(a.x, 1.2, 0.45), "star_04", ucol, 1.1, 40, 1.3)
					for k in 3:
						vfx.puff(Vector3(a.x + randf_range(-0.5, 0.5), 0.3 + 0.4 * k, 0.2), Color(ucol.r * 0.8, ucol.g * 0.5, ucol.b * 0.5, 0.35) if views[ai].cid == "marie" else Color(ucol.r, ucol.g, ucol.b, 0.18), 0.2, 0.8, 40, 0.01)
				else:
					vfx.flip_fx(Vector3(a.x, 1.2, 0.45), "charge", ucol, 2.2 if id_ult else 3.0, 70, {"energy": 1.2, "fade": 0.3})
				if views[ai].cid in ["marie", "lena", "hethepheres"]:
					pass
				elif views[ai].cid == "trinity":
					vfx.flip_fx(Vector3(a.x, 1.2, 0.4), "lightstreaks", Color(1.0, 0.9, 0.6), 2.6, 50, {"energy": 1.0})
				else:
					vfx.flip_fx(Vector3(a.x, 1.2, 0.4), "vortex", _up[1] if id_ult else Color(1.0, 0.65, 0.3), 2.6, 60, {"energy": 1.1})
				UltFx.start(self, ai, String(views[ai].cid), cine_id)
			"ult_hit":
				hitstop = 0
				_csfx(String(views[int(sim.cine["att"])].cid), "ult_boom" if ev["move"] == "final" else "ult_hit", "ult_boom" if ev["move"] == "final" else "ult_hit")
				shake = 0.10 if ev["move"] != "final" else 0.3
				if ev["move"] == "final" and sim.cine != null and sim.cine.get("finisher", false):   # impacto da finalização (só apresentação)
					hitstop = 24
					shake = 0.95
					PostFx.pulse(1.6)
					vfx.ring(Vector3(d.x, 1.1, 0.4), Color(1.0, 0.95, 0.85, 1.0), 0.2, 6.0, 16, true)
					vfx.ring(Vector3(d.x, 1.1, 0.4), Color(1.0, 0.12, 0.1, 0.9), 0.1, 9.0, 28, true)
					vfx.burst(Vector3(d.x, 1.2, 0.5), Color(1.0, 0.2, 0.15, 1.0), 26, 0.25, 30, 0.08)
				var dir: int = a.facing
				var uw = views[ev["defender"]].wounds
				if uw != null and ev["move"] != "ghost":
					uw.hit(randf_range(0.3, 0.9), 70 if ev["move"] != "final" else 120, ev["move"] == "final", true, "ult")
				if cine_id == "t3_luz" and ev["move"] == "slash":
					var n: int = 0
					for h in Cinematics.T3_HITS:
						if sim.cine != null and int(sim.cine["frame"]) >= h:
							n += 1
					vfx.slash_arc(Vector3(d.x, 1.3 + 0.15 * n, 0.4), Color(1.0, 0.85, 0.45, 0.95), [-35.0, 28.0, -80.0][clampi(n - 1, 0, 2)], 2.2, 70, dir)
					vfx.burst(Vector3(d.x, 1.3, 0.5), Color(1.0, 0.9, 0.6, 1.0), 12, 0.12, 16, 0.06)
				elif Cinematics.CG.handles(cine_id):
					Cinematics.CG.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, Cinematics.CG.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0)
				elif cine_id in Cinematics.C7.IDS:
					var vy7: float = Cinematics.C7.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C7.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy7)
					if cine_id == "r2_cataclismo" and String(ev["move"]) == "final":
						_spawn_crater(d.x)
						shake = 0.6
				elif cine_id in Cinematics.C6.IDS:
					var vy6: float = Cinematics.C6.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C6.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy6)
				elif cine_id in Cinematics.C5.IDS:
					var vy5: float = Cinematics.C5.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C5.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy5)
				elif cine_id in Cinematics.C4.IDS:
					var vy4: float = Cinematics.C4.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C4.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy4)
				elif cine_id in Cinematics.C3.IDS:
					var vy3: float = Cinematics.C3.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C3.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy3)
				elif cine_id in Cinematics.C2.IDS:
					var vy: float = Cinematics.C2.fighter(cine_id, "victim", float(sim.cine["frame"]), 0.0, "sword", dir)["off"].y if sim.cine != null else 0.0
					Cinematics.C2.on_hit(cine_id, String(ev["move"]), int(sim.cine["frame"]) if sim.cine != null else 0, vfx, d.x, a.x, dir, vy)
				elif cine_id == "d1_asas":
					vfx.impact(Vector3(d.x - dir * 0.2, 7.0 if ev["move"] == "dive" else 1.2, 0.5), "heavy", dir, true)
					vfx.ring(Vector3(d.x, 7.0 if ev["move"] == "dive" else 1.2, 0.5), Color(1.0, 0.8, 0.5, 0.9), 0.2, 3.0, 16, true)
				UltFx.hit(self, ev, a, d, String(views[ai].cid), cine_id)
			"ult_end":
				UltFx.finish(self)
				cine_id = ""
				if moon != null:
					moon.queue_free()
					moon = null


## Toca o som da paleta do personagem (CharSfx) ou, se não houver, o som genérico.
func _csfx(cid: String, key: String, generic: String, sub := "", db := 0.0, pitch := 1.0) -> void:
	var e: Array = CharSfx.get_sound(cid, key, sub)
	if e.size() >= 2:
		audio.sfx(String(e[0]), float(e[1]) + db, pitch)
	else:
		audio.sfx(generic, db, pitch)


func _audio_moves() -> void:
	for i in 2:
		var fl = sim.f[i]
		if fl.move_name != prev_move[i]:
			prev_move[i] = fl.move_name
			var m: String = fl.move_name
			if m == "" or m.begins_with("ult_"):
				continue
			var cs: Array = CharSfx.get_sound(String(views[i].cid), "move", m)
			if cs.size() >= 2:
				audio.sfx(String(cs[0]), float(cs[1]))
			elif CharSfx.PAL.has(String(views[i].cid)):
				var big: bool = m in ["heavy", "grab", "low_m", "air_h"]
				_csfx(String(views[i].cid), "swing_big" if big else "swing", "whoosh", "", 0.0, randf_range(0.92, 1.08))
			elif m == "sp_wing_dash":
				audio.sfx("flap")
			elif m in ["sp_water_air", "sp_blade_zone"]:
				audio.sfx("water")
			elif m == "sp_steam":
				audio.sfx("steam")
			elif m in ["heavy", "sp_lunge", "sp_dive", "grab", "low_m"]:
				audio.sfx("whoosh_big", -4.0)
			else:
				audio.sfx("whoosh", -6.0, randf_range(0.9, 1.1))


func _training_rules() -> void:
	sim.frames_left = 99 * 60
	for fl in sim.f:
		if fl.hp < int(fl.max_hp * 0.3) and fl.hp > 0 and fl.state != FighterLogic.S.HITSTUN:
			fl.hp = fl.max_hp
		if fl.state == FighterLogic.S.IDLE and fl.meter < 100.0:
			fl.meter = minf(100.0, fl.meter + 0.3)


## Nome do lado `i` para os cartões: "A" ou, em duplas, "A + B" (parceiro vem de partner_ids).
func _partner_name(i: int) -> String:
	var pid := String(partner_ids[i]) if i < partner_ids.size() else ""
	return String(roster[pid].get("name", pid)).to_upper() if pid != "" and roster.has(pid) else ""


func _team_label(i: int) -> String:
	var n := String(sim.f[i].data["name"]).to_upper()
	var pid := String(partner_ids[i]) if i < partner_ids.size() else ""
	if pid != "" and roster.has(pid):
		n += " + " + String(roster[pid].get("name", pid)).to_upper()
	return n


func _intro_cards() -> void:
	var e := intro_len - intro
	intro_card = {}
	if intro_len > 200:
		var cards_end := INTRO_ESTAB + (IntroCut.total(cut_shots) if not cut_shots.is_empty() else INTRO_CARD * 2)
		if e < INTRO_ESTAB:
			intro_card = {"side": -1, "t": float(e) / float(INTRO_ESTAB), "arena": (Stage3D.theme_name(arena_id).to_upper() if Stage3D.has_theme(arena_id) else "CEMITÉRIO SOB A CATEDRAL"), "name": "%s  ×  %s" % [_team_label(0), _team_label(1)], "tag": "", "line": "", "blurb": (Stage3D.arena_blurb(arena_id) if Stage3D.has_theme(arena_id) else "")}
			if float(e) / float(INTRO_ESTAB) > 0.2 and arena.get("module") != null and arena.module.has_method("intro_beat"):
				arena.module.intro_beat()
		elif e < cards_end and not cut_shots.is_empty():
			var c: Dictionary = IntroCut.at(cut_shots, e - INTRO_ESTAB)
			var sh: Dictionary = c["shot"]
			var who: int = ids.find(String(sh.get("who", ""))) if String(sh.get("cam", "")) == "face" else -1
			intro_card = {"side": who, "t": float(c["t"]), "cut": sh, "name": "", "tag": "", "line": String(sh.get("line", "")), "speaker": String(sh.get("speaker", "")), "idx": int(c["i"])}
			if int(c["i"]) != cut_last:
				cut_last = int(c["i"])
				audio.sfx("hit_light")
		elif e < cards_end:
			var side := 0 if e < INTRO_ESTAB + INTRO_CARD else 1
			var tt := float(e - INTRO_ESTAB - side * INTRO_CARD) / float(INTRO_CARD)
			var info: Dictionary = roster.get(ids[side], {})
			var line := String(info.get("intro", ""))
			var vl: Dictionary = intro_lines.get(ids[side], {})
			if vl.has(ids[1 - side]):
				line = String(vl[ids[1 - side]])
			intro_card = {"side": side, "t": tt, "name": sim.f[side].data["name"], "tag": info.get("tag", ""), "line": line, "vs": _team_label(1 - side), "with": _partner_name(side)}
		if e == 0:
			audio.sfx("gong")
		if e == INTRO_ESTAB or e == INTRO_ESTAB + INTRO_CARD:
			audio.sfx("hit_light")
	if not intro_card.has("cut"):
		_cut_off()
	if intro == 50:
		audio.sfx("round_start")


## Câmera e luz de um plano de cutscene: close no rosto do falante (osso Head) ou plano aberto dos dois.
func _cut_camera(sh: Dictionary, t: float, who: int) -> void:
	var mid := Vector3((sim.f[0].x + sim.f[1].x) * 0.5, 1.2, 0)
	var head := Vector3(mid.x, 1.6, 0)
	var face := 1
	if who >= 0:
		head = views[who].head_pos()
		face = int(sim.f[who].facing)
	var c: Dictionary = IntroCut.camera(sh, t, head, face, mid)
	fov_d = float(c["fov"])
	cam.look_at_from_position(c["pos"], c["look"])
	cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(c["roll"])))
	var fl := 0.0
	if sh.has("flash_end") and t > float(sh["flash_end"]):
		fl = clampf((t - float(sh["flash_end"])) / (1.0 - float(sh["flash_end"])), 0.0, 1.0) * 0.3
	var base_dark := float(sh.get("dark", 0.5))
	var dk: float = base_dark * clampf(t * 8.0, 0.0, 1.0)
	_apply_world({"dark": dk, "flash": fl, "gold": 0.0, "sky": 0.0})
	if cut_key == null:
		cut_key = OmniLight3D.new(); cut_rim = OmniLight3D.new()
		cut_key.omni_range = 5.0; cut_rim.omni_range = 4.0
		add_child(cut_key); add_child(cut_rim)
		cut_fx = CPUParticles3D.new()
		cut_fx.amount = 36; cut_fx.lifetime = 2.2; cut_fx.emitting = true
		cut_fx.direction = Vector3(0, 1, 0); cut_fx.spread = 40.0
		cut_fx.initial_velocity_min = 0.15; cut_fx.initial_velocity_max = 0.5
		cut_fx.gravity = Vector3(0, 0.12, 0)
		cut_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; cut_fx.emission_sphere_radius = 0.7
		cut_fx.scale_amount_min = 0.5; cut_fx.scale_amount_max = 1.2
		var qm := SphereMesh.new(); qm.radius = 0.007; qm.height = 0.014; qm.radial_segments = 6; qm.rings = 3
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.vertex_color_use_as_albedo = true; mt.albedo_color = Color(1, 1, 1)
		qm.material = mt; cut_fx.mesh = qm
		add_child(cut_fx)
	var ramp: float = clampf(t * 6.0, 0.0, 1.0)
	var kc: Color = IntroCut.color(sh, "key", Color(1, 0.9, 0.8))
	var rc: Color = IntroCut.color(sh, "rim", Color(0.6, 0.6, 1))
	cut_key.visible = true; cut_rim.visible = true; cut_fx.visible = true
	cut_key.light_color = kc; cut_rim.light_color = rc
	cut_key.light_energy = 0.75 * ramp if who >= 0 else 0.9 * ramp
	cut_rim.light_energy = 1.8 * ramp if who >= 0 else 1.4 * ramp
	cut_key.position = (c["pos"] as Vector3) + Vector3(0.0, 0.35, 0.1) if who >= 0 else Vector3(mid.x, 2.4, 3.0)
	cut_rim.position = head + Vector3(-float(face) * 0.9, 0.35, -0.9) if who >= 0 else Vector3(mid.x, 1.8, -2.0)
	cut_fx.global_position = head + Vector3(0, -0.05, -0.3) if who >= 0 else Vector3(mid.x, 0.4, 0.3)
	cut_fx.color = IntroCut.color(sh, "ember", Color(1, 0.7, 0.3))
	_cut_body_fx(String(sh.get("fx", "")), head)


## Efeito de corpo do lutador em close (faíscas + névoa/vapor conforme o poder canônico; ver IntroCut.FX).
func _cut_body_fx(who: String, head: Vector3) -> void:
	var f: Dictionary = IntroCut.fx(who)
	if cut_fog == null:
		cut_fog = CPUParticles3D.new()
		cut_fog.lifetime = 2.6; cut_fog.direction = Vector3(0, 1, 0); cut_fog.spread = 60.0
		cut_fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; cut_fog.emission_sphere_radius = 0.28
		var gt := GradientTexture2D.new()
		var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); gt.width = 64; gt.height = 64
		var qm := QuadMesh.new(); qm.size = Vector2(1, 1)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.vertex_color_use_as_albedo = true; mt.albedo_texture = gt
		mt.no_depth_test = false
		qm.material = mt; cut_fog.mesh = qm
		var sc := Curve.new(); sc.add_point(Vector2(0, 0.4)); sc.add_point(Vector2(1, 1.3)); cut_fog.scale_amount_curve = sc
		add_child(cut_fog)
	if who != cut_fx_who:
		cut_fx_who = who
		if f.has("sp"):
			var sp: Array = f["sp"]
			cut_fx.amount = int(sp[1]); cut_fx.initial_velocity_min = float((sp[2] as Array)[0]); cut_fx.initial_velocity_max = float((sp[2] as Array)[1])
			cut_fx.gravity = Vector3(0, float(sp[3]), 0)
		if f.has("fog"):
			var fg: Array = f["fog"]
			cut_fog.amount = int(fg[1]); cut_fog.scale_amount_min = float((fg[2] as Array)[0]) * 5.0; cut_fog.scale_amount_max = float((fg[2] as Array)[1]) * 5.0
			cut_fog.initial_velocity_min = 0.05; cut_fog.initial_velocity_max = 0.2
			cut_fog.gravity = Vector3(0, float(fg[3]), 0)
			var c: Array = fg[0]
			cut_fog.color = Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
		cut_fog.restart(); cut_fx.restart()
	if f.has("sp"):
		var sp2: Array = f["sp"]
		cut_fx.color = Color(float((sp2[0] as Array)[0]), float((sp2[0] as Array)[1]), float((sp2[0] as Array)[2]), 1.0)
	cut_fog.visible = f.has("fog")
	cut_fog.emitting = f.has("fog")
	if f.has("fog"):
		cut_fog.global_position = head + Vector3(0, float(f.get("fy", -0.3)), -0.05)


## Desliga luzes e partículas da cutscene (fim da intro / pulo).
func _cut_off() -> void:
	if cut_key != null and cut_key.visible:
		cut_key.visible = false; cut_rim.visible = false; cut_fx.visible = false
		if cut_fog != null:
			cut_fog.visible = false; cut_fog.emitting = false
		cut_fx_who = ""
		cut_last = -1
		_apply_world({"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0})


func _make_moon() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 3.2
	s.height = 6.4
	m.mesh = s
	m.material_override = Vfx3D.mat(Color(0.96, 0.93, 0.85, 1.0), false)
	m.position = Vector3(cine_start[0] + 1.0, 14.0, -22.0)
	add_child(m)
	return m


func _sync() -> void:
	for i in 2:
		var ctx := {"idx": i, "winner": sim.winner, "intro": intro > 0, "paused": hitstop > 0, "taunt": taunt_t[i] > 0, "win_t": float(after) / 60.0, "rt": rt.phase if rt != null else ""}
		if rt != null and String(rt.prep_clip[i]) != "":
			ctx["rt_clip"] = String(rt.prep_clip[i])
		if intro > 0 and intro_card.has("cut"):
			ctx["intro_clip"] = IntroCut.clip(intro_card["cut"], String(ids[i]), float(intro_card["t"]))
			if int(intro_card["side"]) == i and String(intro_card["line"]) != "":
				ctx["intro_speak"] = {"line": String(intro_card["line"]), "dur": float((intro_card["cut"] as Dictionary)["dur"]) / 60.0}
			if int(intro_card["side"]) == i:
				ctx["intro_glare"] = true
				ctx["intro_look"] = cam.global_position
		elif intro > 0 and not intro_card.is_empty() and int(intro_card["side"]) >= 0:
			ctx["intro_who"] = int(intro_card["side"])
			ctx["intro_t"] = float(intro_card["t"])
			ctx["intro_var"] = absi(hash(String(ids[0]) + String(ids[1]) + str(match_seed))) % 3
		if not result.is_empty() and echo == null and int(result["t"]) < VICTORY_CLOSE and int(result["winner"]) == i:
			ctx["intro_glare"] = true
			ctx["intro_look"] = cam.global_position
			if String(result.get("line", "")) != "":
				ctx["intro_speak"] = {"line": String(result.get("line", "")), "dur": float(VICTORY_CLOSE) / 60.0}
		if fin_wait > 0 and fin_wait <= FIN_CLOSE_FROM and echo == null and sim.winner == i and sim.cine == null:
			ctx["intro_glare"] = true   # close antes da finalização: olhar pesado (e brilho dos olhos de quem tem)
			ctx["intro_look"] = cam.global_position
		if sim.cine != null:
			Cinematics.C7.cur_choice = int(sim.cine.get("choice", 0))
			Cinematics.C7.cur_truth = int(sim.cine.get("truth", 0))
			Cinematics.C7.cur_read = int(sim.cine.get("read_n", 0))
			Cinematics.C7.cur_mash = float(sim.cine.get("mash_n", 0)) / maxf(float(sim.cine.get("mash", 1)), 1.0)
			_choice_ui()
			ctx["cine"] = {"id": sim.cine["id"], "frame": sim.cine["frame"], "dir": sim.f[sim.cine["att"]].facing, "hits": _cine_hits()}
		views[i].squash = views[i].squash * (0.97 if hitstop > 0 else 0.8) if views[i].squash > 0.004 else 0.0
		views[i].update_from(sim.f[i], ctx)
		if absf(float(hit_jit[i])) > 0.0005:
			if hitstop > 0:
				views[i].position.x += float(hit_jit[i]) * (1.0 if (hitstop % 2) == 0 else -1.0)
			hit_jit[i] = float(hit_jit[i]) * 0.8
	if echo != null:
		for i in 2:
			views[i].position.y += float(echo_fx["lift"][i])
			views[i].position.z += float(echo_fx["tz"][i])
	for i in 2:
		pass   # ferimentos agora são pintados na textura (WoundLayer); a camada de manchas por vida foi aposentada
		if sim.f[i].perfect_left > 0 and age % 9 == 0:
			vfx.burst(Vector3(sim.f[i].x, 1.0 + sim.f[i].y, 0.3), Color(1.0, 0.85, 0.35, 0.7), 3, 0.05, 20, 0.04)
		_charge_fx(i)
	vfx.sync_projectiles(sim.projs)
	if hitstop == 0:
		vfx.tick()
		_cine_fx()
	_trails()
	_ambient_fx()


## Recarga de energia (só apresentação): aura subindo na cor da energia do lutador, pulso a cada 24 quadros, acorde ao encher.
var _charge_prev := [0.0, 0.0]


func _charge_fx(i: int) -> void:
	var fl = sim.f[i]
	var m: float = fl.meter
	var was: float = _charge_prev[i]
	_charge_prev[i] = m
	if not fl.charging:
		return
	var col: Color = Energy.color(String(ids[i]))
	var base := Vector3(fl.x, fl.y, 0.3)
	if fl.charge_frames % 4 == 1:
		vfx.burst(base + Vector3(randf_range(-0.35, 0.35), 0.05, 0.0), Color(col, 0.8), 2, 0.012, 34, 0.05, -0.0008, Vector3(0, 1.0, 0))
	if fl.charge_frames % 24 == 1:
		vfx.shock_ring(base + Vector3(0, 0.06, 0), Color(col, 0.7), 1.1, 22)
		audio.sfx("charge_pulse", -6.0, 0.9 + 0.2 * (m / 100.0))
	if m >= 100.0 and was < 100.0:
		vfx.burst(base + Vector3(0, 1.0, 0), Color(col.lightened(0.4), 0.95), 26, 0.14, 30, 0.08, 0.0)
		vfx.shock_ring(base + Vector3(0, 0.9, 0), Color(1.0, 0.92, 0.6, 0.9), 2.4, 20)
		audio.sfx("charge_full", -3.0)


var _hits_cache := {"id": "", "v": []}


func _cine_hits() -> Array:
	var id := String(sim.cine["id"])
	if _hits_cache["id"] != id:
		var v: Array = []
		for h in sim.cine["hits"]:
			v.append({"f": int(h["f"]), "final": String(h.get("fx", "")) == "final"})
		_hits_cache = {"id": id, "v": v}
	return _hits_cache["v"]


func _cine_fx() -> void:
	if sim.cine == null:
		return
	var id: String = sim.cine["id"]
	var fr: int = sim.cine["frame"]
	var dir: int = sim.f[sim.cine["att"]].facing
	var tip := Vector3.ZERO
	Cinematics.run_fx(id, fr, vfx, cine_start[0], cine_start[1], dir, tip)
	if gold_light != null:
		var w := Cinematics.world(id, float(fr))
		var a = views[sim.cine["att"]]
		gold_light.position = a.position + Vector3(dir * 0.6, 1.6, 1.4)
		gold_light.light_energy = 6.0 * float(w["gold"])


var _blade_was := [false, false]
var _prev_st := [-1, -1]
var _fx_n := 0


## Efeitos presos aos movimentos reais: corte no início da janela ativa, propulsão das asas, poeira de pouso/esquiva, KO.
func _ambient_fx() -> void:
	if sim.cine != null or hitstop > 0:
		return
	_fx_n += 1
	for i in 2:
		var fl = sim.f[i]
		var v = views[i]
		var who: String = v.cid
		var pal := "gold" if who == "trinity" else "orange"
		var newc: bool = NewCharFx.has(who)
		# corte/impacto de arma no instante em que a janela ativa abre (posição real da lâmina/punho)
		var act: bool = fl.state == fl.S.ATTACK and not fl.move.is_empty() and fl.move_frame >= int(fl.move["startup"]) and fl.move_frame <= int(fl.move["startup"]) + int(fl.move["active"]) and (int(fl.move["damage"]) > 0 or fl.move.has("spawn"))
		if act and not _blade_was[i]:
			var hp: Dictionary = v.hand_points(0.9 if who == "trinity" else (0.45 if who == "marie" else (0.35 if who == "lena" else (1.0 if who == "hethepheres" else 0.12))))
			if not hp.is_empty():
				var mid: Vector3 = (hp["base"] as Vector3).lerp(hp["tip"], 0.6 if who == "trinity" else 0.0)
				mid.z = 0.45
				var mv: String = String(fl.move_name)
				var big := mv in ["heavy", "sp_lunge", "sp_riposte", "sp_wing_dash"]
				var kind := 1 if big else (2 if mv in ["medium", "air"] else (5 if mv == "low" else 2))
				if newc:
					var big2 := mv in ["heavy", "sp_diag", "sp_thrust", "sp_riposte_h", "sp_chi_riposte", "sp_mist_step"]
					if mv != "grab" and not (fl.move.has("spawn")):
						vfx.slash_fx(mid, String(NewCharFx.PAL[who]["slash"]), 1 if big2 else kind, 1.3 if big2 else 0.95, fl.facing, -25.0 * fl.facing, 12, NewCharFx.SLASH_TINT[who])
				elif who == "trinity":
					vfx.slash_fx(mid, "gold", 4 if mv == "sp_lunge" else kind, 1.5 if big else 1.1, fl.facing, -25.0 * fl.facing, 12)
				elif mv != "grab" and NewCharFx.has_identity(who):
					var idp: Dictionary = NewCharFx.id_pal(who)
					vfx.slash_fx(mid, String(idp["slash"]), 1 if big else kind, 1.15 if big else 0.85, fl.facing, -25.0 * fl.facing, 11, idp["tint"])
				elif mv != "grab":
					vfx.slash_fx(mid, "orange", 4 if not big else 1, 0.8 if not big else 1.2, fl.facing, 0.0, 10)
		_blade_was[i] = act
		# Contra-ataques do elenco novo: soldado contaminado (Razor), pantera dourada (Caesar/Penélope)
		if fl.state == fl.S.ATTACK and not fl.move.is_empty():
			var mn: String = String(fl.move_name)
			if mn == "sp_marionete" and fl.move_frame in [2, 9]:
				var sx: float = fl.x + fl.facing * (0.7 if fl.move_frame == 2 else 1.6)
				vfx.puff(Vector3(sx, 0.9, 0.3), Color(0.25, 0.1, 0.3, 0.7), 0.7, 1.3, 26, 0.01)   # soldado nagdaariano contaminado se materializa
				vfx.ring(Vector3(sx, 0.05, 0.1), Color(0.55, 0.2, 0.7, 0.9), 0.3, 1.6, 16)
			elif mn == "sp_toque":
				# Projeção astral: a alma se desprende e avança presa ao corpo pelo fio de prata
				var reach: float = minf(2.2, float(fl.move_frame) * 0.2)
				var gx: float = fl.x + fl.facing * reach
				vfx.puff(Vector3(gx, 1.1, 0.3), Color(1.0, 0.6, 0.9, 0.16), 0.3, 0.1, 3, 0.0)
				if fl.move_frame % 2 == 0:
					for k in 6:
						var t: float = float(k) / 5.0
						vfx.glow_fx(Vector3(lerpf(fl.x, gx, t), 1.15 + sin(t * 3.14159) * 0.1, 0.3), "star_04", Color(0.9, 0.95, 1.0, 1.0), 0.22, 8, 1.0)   # fio de prata
			elif (mn == "sp_riposte_p" or mn == "sp_sinal_r") and fl.move_frame == 1:
				vfx.speed_lines(Vector3(fl.x, 0.9, 0.3), Color(1.0, 0.8, 0.3, 0.95), 6, 2.4, 10, true)   # bote da Pantera Dourada
				vfx.puff(Vector3(fl.x, 0.9, 0.3), Color(1.0, 0.85, 0.45, 0.55), 0.5, 1.1, 20, 0.01)
		# Dan: propulsão das asas mecânicas (dash, investida e subida do salto)
		if who == "dan":
			var thrust: bool = fl.state == fl.S.DASH or String(fl.move_name) == "sp_wing_dash" or (fl.state == fl.S.JUMP and fl.vy > 0.12)
			if thrust and _fx_n % 2 == 0:
				var wp := Vector3(fl.x - fl.facing * 0.45, fl.y + 1.45, -0.15)
				vfx.flip_fx(wp, "fire_point", Color(1.0, 0.7, 0.35), 0.8, 14, {"energy": 1.1, "vel": Vector3(-fl.facing * 0.02, -0.01, 0)})
				if _fx_n % 6 == 0:
					vfx.dust_fx(wp, Color(0.55, 0.52, 0.55, 0.45), 0.5, 1, 0.1, 24, 0.004)
		# aterrissagem: poeira quando os pés tocam o chão
		if v.just_landed:
			v.just_landed = false
			vfx.dust_fx(Vector3(fl.x, 0.1, 0.3), Color(0.66, 0.6, 0.62, 0.55), 0.7, 3, 0.8, 26)
		# esquiva para trás / início de dash: poeira nos pés
		if fl.state == fl.S.DASH and _prev_st[i] != fl.S.DASH:
			vfx.dust_fx(Vector3(fl.x, 0.1, 0.3), Color(0.66, 0.6, 0.62, 0.5), 0.55, 2, 0.5, 22)
		# KO
		if fl.state == fl.S.KO and _prev_st[i] != fl.S.KO:
			vfx.flip_fx(Vector3(fl.x, fl.y + 1.1, 0.5), "big_hit", Color(1.0, 0.9, 0.7), 3.2, 20, {"energy": 1.1})
			vfx.dust_fx(Vector3(fl.x, 0.1, 0.3), Color(0.6, 0.55, 0.58, 0.6), 1.0, 4, 1.0, 34)
		_prev_st[i] = fl.state


func _trails() -> void:
	if sim.cine != null:
		for i in 2:
			vfx.trail_pts[i].clear()
			if vfx.trail_mesh.size() > i:
				vfx.trail_mesh[i].mesh.clear_surfaces()
		return
	for i in 2:
		var fl = sim.f[i]
		var active := false
		var reach := 0.9 if views[i].style == "sword" else 0.12
		var col := Color(1.0, 0.92, 0.7, 0.8) if views[i].style == "sword" else Color(1.0, 0.7, 0.4, 0.55)
		if NewCharFx.has(views[i].cid):
			var nc: Color = NewCharFx.PAL[views[i].cid]["main"]
			col = Color(nc.r, nc.g, nc.b, 0.45)
			reach = 0.45 if views[i].cid == "marie" else (0.4 if views[i].cid == "lena" else 1.0)
		if fl.state == fl.S.ATTACK and not fl.move.is_empty() and hitstop == 0:
			var st: int = int(fl.move["startup"])
			active = fl.move_frame >= int(st * 0.5) and fl.move_frame <= st + int(fl.move["active"]) + 4 and (int(fl.move["damage"]) > 0 or fl.move.has("spawn"))
		var hp: Dictionary = views[i].hand_points(reach)
		if hp.is_empty():
			continue
		vfx.update_trail(i, hp["base"], hp["tip"], active, col)


func _spawn_spark(pos: Vector3, blocked: bool, big: bool, dir: int) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var col := Color(0.55, 0.78, 1.0) if blocked else Color(1.0, 0.86, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var count := 10 if big else 7
	for k in count:
		var pivot := Node3D.new()
		pivot.rotation.z = TAU * float(k) / float(count)
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.5 if big else 0.34, 0.05, 0.05)
		mi.mesh = b
		mi.material_override = m
		mi.position = Vector3(0.25, 0, 0)
		pivot.add_child(mi)
		n.add_child(pivot)
	sparks.append({"node": n, "t": 0, "mat": m, "big": big})


func _update_sparks() -> void:
	var keep: Array = []
	for s in sparks:
		s["t"] += 1
		var k: float = float(s["t"]) / 12.0
		if k >= 1.0:
			s["node"].queue_free()
			continue
		s["node"].scale = Vector3.ONE * (0.6 + k * (1.8 if s["big"] else 1.3))
		(s["mat"] as StandardMaterial3D).albedo_color.a = 1.0 - k
		keep.append(s)
	sparks = keep


## Perfil/conquistas/Desafio Diário: só partidas com jogador humano no lado 1, fora de treino/tutorial/Ecos.
func _profile_commit(w: int) -> void:
	if mode != "versus" or echo != null or cpu[0] != null or tutorial_on:
		return
	var s: Dictionary = mstats.summary(0, int(max_combo[0]))
	s["win"] = w == 0
	s["char"] = String(ids[0])
	s["opp"] = String(ids[1])
	s["mode"] = "torneio" if tournament else "torre" if tower else ("diario" if not daily.is_empty() else ("cpu" if cpu[1] != null else "versus"))
	s["mutated"] = not mutator_ids.is_empty()
	var hp_pct := int(round(100.0 * float(sim.f[0].hp) / float(sim.f[0].max_hp)))
	var score := 0
	if not daily.is_empty():
		score = DailyChallenge.score(s, hp_pct, int(daily.get("cpu_level", 1)))
		s["score"] = score
	var pf = ProfileDB.open()
	var rep: Dictionary = pf.commit_match(s)
	var extra: Array = []
	var unlocked: Array = rep["unlocked"]
	if not daily.is_empty() and score > 0:
		var dr: Dictionary = pf.daily_result(String(daily["date"]), score)
		unlocked.append_array(dr["unlocked"])
		extra.append(["PONTUAÇÃO DO DIA", "%d%s" % [score, "  ·  NOVO RECORDE" if dr["new_best"] else ""]])
		extra.append(["SEQUÊNCIA", "%d DIA%s" % [dr["streak"], "" if int(dr["streak"]) == 1 else "S"]])
	extra.append(["XP", "+%d  ·  NÍVEL %d%s" % [rep["xp"], pf.level(), "  ·  SUBIU!" if rep["level_up"] else ""]])
	for u in unlocked:
		if extra.size() >= 3:
			break
		extra.append(["CONQUISTA", String(u["name"])])
	profile_report = {"xp": rep["xp"], "unlocked": unlocked, "score": score}
	for r in extra:
		result["stats"].append(r)


func _end_round() -> void:
	mstats.round_end(sim, sim.winner, sim.finisher_done)
	if sim.winner < 2:
		wins[sim.winner] += 1
	if sim.winner < 2 and wins[0] < 2 and wins[1] < 2:
		_say(sim.winner, "round_win", true)
	if wins[0] >= 2 or wins[1] >= 2:
		match_over = true
		hud.banner = ""
		hud.sub_banner = ""
		var w: int = 0 if wins[0] >= 2 else 1
		var wid: String = ids[w]
		var info: Dictionary = roster.get(wid, {})
		result = {
			"winner": w, "idx": 0, "t": 0,
			"name": sim.f[w].data["name"],
			"line": info.get("win", ""),
			"lose_line": String((roster.get(String(ids[1 - w]), {}) as Dictionary).get("lose", "")),
			"lose_name": String(sim.f[1 - w].data["name"]),
			"stats": [
				["ROUNDS", "%d x %d" % [wins[w], wins[1 - w]]],
				["VIDA RESTANTE", "%d%%" % int(round(100.0 * float(sim.f[w].hp) / float(sim.f[w].max_hp)))],
				["MAIOR COMBO", ("%d HIT" if max_combo[w] == 1 else "%d HITS") % max_combo[w]],
			],
		}
		_profile_commit(w)
		audio.sfx("win")
		return
	if mode == "training" or echo != null:
		round_no += 1
		_new_round()
		return
	_rt_begin()


## Início da transição entre rounds: o placar na tela só muda quando os lutadores voltam às posições.
func _rt_begin() -> void:
	var shown: Array = wins.duplicate()
	if sim.winner < 2:
		shown[sim.winner] -= 1
	hud.wins = shown
	rt = RoundTransition.new(sim, sim.winner, ids)


func _rt_tick() -> void:
	if rt == null:
		return
	if rt.tick():
		var done_rt = rt
		rt = null
		round_no += 1
		_new_round()
		# mesmas posições e lados em que os lutadores terminaram a caminhada (sem salto visível)
		for i in 2:
			sim.f[i].x = done_rt.targets[i]
			sim.f[i].facing = 1 if done_rt.targets[i] < done_rt.targets[1 - i] else -1


func _update_banner() -> void:
	if fin_ui != null:
		fin_ui.fin_title = fin_kind if fin_title_t > 0 else ""
		fin_ui.fin_title_t = fin_title_t
	hud.flair = ""
	if match_over:
		return
	if intro > 0:
		var decisive: bool = wins[0] == 1 and wins[1] == 1 and mode != "training"
		hud.banner = ("" if not intro_card.is_empty() else (("ROUND FINAL" if decisive else "ROUND %d" % round_no) if intro > 50 else "LUTE!"))
		hud.sub_banner = ""
		hud.flair = "QUEM CAIR, PERDE" if (decisive and intro > 50 and intro_card.is_empty()) else ""
	elif fin_wait > 0:
		hud.banner = "K.O." if (fin_wait > FIN_CLOSE_FROM or echo != null) else ""   # no close do vencedor o banner sairia por cima do rosto
		hud.sub_banner = "  ·  ".join(fin_ctx.get("tags", []))
		hud.flair = "PERFEITO" if sim.winner >= 0 and sim.winner <= 1 and sim.f[sim.winner].hp >= sim.f[sim.winner].max_hp else ""   # round sem perder vida
	elif sim.cine != null and sim.cine.get("finisher", false):
		hud.banner = ""
		hud.sub_banner = ""
	elif sim.winner != -1 and rt != null and rt.phase != "hold":
		hud.banner = ""
		hud.sub_banner = ""
	elif sim.winner != -1:
		hud.banner = "EMPATE" if sim.winner == 2 else ("K.O." if sim.f[0].hp <= 0 or sim.f[1].hp <= 0 else "TEMPO")
		hud.sub_banner = ""
		if sim.winner == 0 or sim.winner == 1:
			var wf = sim.f[sim.winner]
			if wf.hp >= wf.max_hp:
				hud.sub_banner = "PERFEITO"
			elif float(wf.hp) <= float(wf.max_hp) * 0.1:
				hud.sub_banner = "NA RAÇA"
	else:
		hud.banner = ""
		hud.sub_banner = ""


func _apply_world(w: Dictionary) -> void:
	var dark: float = w["dark"]
	arena.key_light.light_energy = key_base * (1.0 - dark * 0.9) + float(w.get("sky", 0.0)) * 1.2
	arena.fill_light.light_energy = fill_base * (1.0 - dark * 0.8)
	arena.env.ambient_light_energy = amb_base * (1.0 - dark * 0.75) + float(w.get("sky", 0.0)) * 0.6
	arena.env.background_color = bg_base.lerp(Color(0.01, 0.0, 0.02), dark).lerp(Color(0.9, 0.7, 0.5), float(w.get("sky", 0.0)))
	var xa: float = float(w.get("xray", 0.0))
	xray_rect.visible = xa > 0.01
	if xray_rect.visible:
		var xm2: ShaderMaterial = xray_rect.material
		xm2.set_shader_parameter("amount", xa)
		xm2.set_shader_parameter("col_a", w["xray_col"])
		xm2.set_shader_parameter("col_b", w["xray_col2"])
	_apply_stage_pull(w)
	overlay.color = Color(1, 1, 1, float(w["flash"]) * acc_flash) if float(w["flash"]) > 0.0 else (w["tint"] if w.has("tint") else Color(1, 1, 1, 0))
	if float(w["gold"]) <= 0.0:
		gold_light.light_energy = 0.0


## Ultimates que mexem no palco (Razor: Ji… Kan): escala do cenário em torno do ponto médio, encolhimento/ocultação da vítima.
func _apply_stage_pull(w: Dictionary) -> void:
	var sc: float = float(w.get("arena_scale", 1.0))
	if sc != 1.0 or arena.scale != Vector3.ONE:
		var cx: float = (float(cine_start[0]) + float(cine_start[1])) * 0.5 if sim.cine != null else 0.0
		var c := Vector3(cx, 1.15, 0.3)
		arena.scale = Vector3.ONE * maxf(sc, 0.001)
		arena.position = c * (1.0 - maxf(sc, 0.001))
		arena.visible = sc > 0.045   # palco reduzido a um ponto: some; fica só o vazio e a esfera
	_world_caption(String(w.get("caption", "")))
	var vl: float = float(w.get("void_light", 0.0))
	if vl > 0.001 or _void_light != null:
		if _void_light == null:
			_void_light = OmniLight3D.new()
			_void_light.omni_range = 9.0
			_void_light.light_color = Color(0.75, 0.55, 1.0)
			add_child(_void_light)
		var cx2: float = (float(cine_start[0]) + float(cine_start[1])) * 0.5
		_void_light.position = Vector3(cx2, 1.3, 1.2)
		_void_light.light_energy = 5.0 * vl
		_void_light.visible = vl > 0.001
	if sim != null and views.size() == 2:
		var vi := 1 - int(sim.cine["att"]) if sim.cine != null else -1
		for i in 2:
			var want_s := float(w.get("vic_scale", 1.0)) if i == vi else 1.0
			var want_v: bool = not (i == vi and bool(w.get("vic_hide", false))) and not (i != vi and bool(w.get("att_hide", false)))
			if views[i].scale.x != want_s:
				views[i].scale = Vector3.ONE * want_s
			if views[i].visible != want_v:
				views[i].visible = want_v


var _choice_lbl: Label
var _choice_t := 0


## Ultimate com escolha (Caesar): mostra as duas opções durante a janela e o resultado logo depois.
func _ensure_choice_lbl() -> void:
	if _choice_lbl == null:
		_choice_lbl = Label.new()
		_choice_lbl.size = Vector2(1280, 80)
		_choice_lbl.position = Vector2(0, 560)
		_choice_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_choice_lbl.add_theme_font_size_override("font_size", 34)
		_choice_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
		_choice_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.15))
		_choice_lbl.add_theme_constant_override("outline_size", 8)
		overlay.get_parent().add_child(_choice_lbl)


func _choice_ui() -> void:
	if sim.cine != null and sim.cine.has("mash") and text_level >= 1 and int(sim.cine["choice"]) == 0:
		_ensure_choice_lbl()
		var mw: Array = sim.cine["choice_win"]
		_choice_lbl.visible = int(sim.cine["frame"]) >= int(mw[0]) - 10
		_choice_lbl.text = "FUJA!  (aperte os botões)\n%s" % "▮".repeat(clampi(int(sim.cine["mash_n"]) * 14 / maxi(int(sim.cine["mash"]), 1), 0, 14))
		return
	if sim.cine == null or not sim.cine.has("branches") or bool(sim.cine.get("silent", false)):
		if _choice_lbl != null:
			_choice_lbl.visible = false
		return
	_ensure_choice_lbl()
	var fr: int = int(sim.cine["frame"])
	var win: Array = sim.cine["choice_win"]
	var ch: int = int(sim.cine["choice"])
	var att: int = int(sim.cine["att"])
	var ka := "H" if att == 0 else "-"
	var kb := "G" if att == 0 else "="
	if fr >= int(win[0]) - 10 and ch == 0:
		var left: int = maxi(0, int(win[1]) - fr)
		_choice_lbl.text = "[%s]  PANTERA          ESCOLHA          ÁGUIA  [%s]\n%s" % [ka, kb, "▮".repeat(clampi(left / 5, 0, 14))]
		_choice_lbl.visible = true
		_choice_t = 0
	elif ch != 0 and _choice_t < 60:
		_choice_t += 1
		_choice_lbl.text = "PANTERA DOURADA!" if ch == 1 else "ÁGUIA DOURADA!"
		_choice_lbl.visible = true
	else:
		_choice_lbl.visible = false


var _cap_lbl: Label


## aviso curto no alto da tela (some sozinho)
func _toast(txt: String, force := false) -> void:
	if text_level < 2 and not force:
		return
	if overlay == null or not is_inside_tree():
		return
	var l := Label.new()
	l.text = txt
	l.size = Vector2(1280, 50)
	l.position = Vector2(0, 118)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Fonts.title(700))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.16))
	l.add_theme_constant_override("outline_size", 9)
	l.pivot_offset = Vector2(640, 25)
	l.scale = Vector2(1.18, 1.18)
	l.modulate.a = 0.0
	overlay.get_parent().add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18)
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.chain().tween_interval(1.4)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(l.queue_free)


## Legenda de ultimates (ex.: contador do plano astral); texto vazio esconde.
func _world_caption(txt: String) -> void:
	if text_level < 2:
		txt = ""
	if txt == "" and _cap_lbl == null:
		return
	if _cap_lbl == null:
		_cap_lbl = Label.new()
		_cap_lbl.size = Vector2(1280, 60)
		_cap_lbl.position = Vector2(0, 150)
		_cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cap_lbl.add_theme_font_size_override("font_size", 30)
		_cap_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_cap_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.2))
		_cap_lbl.add_theme_constant_override("outline_size", 8)
		overlay.get_parent().add_child(_cap_lbl)
	_cap_lbl.text = txt
	_cap_lbl.visible = txt != ""


var _craters: Array = []
var _void_light: OmniLight3D


## Cratera e escombros que ficam até o fim do round (só apresentação).
func _spawn_crater(x: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, 0.0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.03, 0.07)
	dark.roughness = 1.0
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.5, 0.1, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(0.9, 0.2, 0.6)
	glow.emission_energy_multiplier = 1.6
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.9
	cm.bottom_radius = 1.9
	cm.height = 0.04
	disc.mesh = cm
	disc.material_override = dark
	disc.position = Vector3(0, 0.025, 0.1)
	root.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.85
	tm.outer_radius = 2.0
	ring.mesh = tm
	ring.material_override = glow
	ring.scale = Vector3(1, 0.12, 1)
	ring.position = Vector3(0, 0.05, 0.1)
	root.add_child(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	for i in 16:
		var rb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(0.12, 0.45), rng.randf_range(0.1, 0.35), rng.randf_range(0.12, 0.4))
		rb.mesh = bm
		rb.material_override = dark
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(1.5, 3.6)
		rb.position = Vector3(cos(ang) * rad, bm.size.y * 0.4, sin(ang) * rad * 0.35 + 0.1)
		rb.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		root.add_child(rb)
	add_child(root)
	_craters.append(root)


func _clear_craters() -> void:
	for n in _craters:
		if is_instance_valid(n):
			n.queue_free()
	_craters.clear()


var fov_d := 30.0   ## FOV de projeto (16:9); cam.fov recebe a versão ajustada à proporção da janela


func _refit_fov() -> void:
	cam.fov = UiFit.fit_fov(fov_d, get_viewport().get_visible_rect().size)


## Modo foto: setas/WASD movem a câmera, Q/E (ou LB/RB) aproximam e afastam, Z/C inclinam, Enter/A tira a foto, Esc/B volta.
func _photo_input() -> void:
	hud.visible = false
	help.visible = false
	fx_ui.visible = false
	var sp := 0.06
	if Input.is_action_pressed("nav_left"): photo_off.x -= sp
	if Input.is_action_pressed("nav_right"): photo_off.x += sp
	if Input.is_action_pressed("nav_up"): photo_off.y += sp
	if Input.is_action_pressed("nav_down"): photo_off.y -= sp
	if Input.is_key_pressed(KEY_Q) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER): photo_off.z -= sp
	if Input.is_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER): photo_off.z += sp
	if Input.is_key_pressed(KEY_Z): photo_roll -= 0.6
	if Input.is_key_pressed(KEY_C): photo_roll += 0.6
	photo_off = photo_off.clamp(Vector3(-8, -3, -6), Vector3(8, 5, 8))
	photo_roll = clampf(photo_roll, -25.0, 25.0)
	if _nav("nav_ok"):
		_photo_save()
	elif _nav("pause") or _nav("nav_back"):
		_photo_exit()


func _photo_exit() -> void:
	photo_open = false
	fx_ui.visible = true
	audio.sfx("ui_back")


func _photo_save() -> void:
	DirAccess.make_dir_recursive_absolute("user://fotos")
	var t := Time.get_datetime_dict_from_system()
	var path := "user://fotos/verden_%04d%02d%02d_%02d%02d%02d.png" % [t["year"], t["month"], t["day"], t["hour"], t["minute"], t["second"]]
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	photo_saved = path
	audio.sfx("ui_select")
	_toast("FOTO SALVA", true)


var photo_saved := ""


func _update_camera(snap: bool) -> void:
	_update_camera_inner(snap)
	if photo_open:
		cam.translate_object_local(photo_off)
		cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(photo_roll))
	var hk: float = hit_fov if sim.cine == null else 0.0
	hit_fov *= 0.88
	if absf(hit_fov) < 0.01:
		hit_fov = 0.0
	cam.fov = UiFit.fit_fov(fov_d + hk, get_viewport().get_visible_rect().size) if is_inside_tree() else fov_d


func _update_camera_inner(snap: bool) -> void:
	if sim.cine != null:
		var id: String = sim.cine["id"]
		var fr := float(sim.cine["frame"])
		var dir: int = sim.f[sim.cine["att"]].facing
		var c := Cinematics.camera(id, fr, cine_start[0], cine_start[1], dir)
		var off := Vector3.ZERO
		if shake > 0.002:
			off = Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0) * acc_shake
			shake *= 0.9
		fov_d = maxf(8.0, float(c["fov"]) + fov_kick)
		cam.look_at_from_position(c["pos"] + off, c["look"] + off)
		cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(c["roll"]) + roll_kick))
		_apply_world(Cinematics.world(id, fr))
		cam_x = (cine_start[0] + cine_start[1]) * 0.5
		cam_d = float(c["pos"].z)
		return
	if not intro_card.is_empty():
		var s: int = intro_card["side"]
		var kk: float = float(intro_card["t"])
		if intro_card.has("cut"):
			_cut_camera(intro_card["cut"], kk, s)
			return
		if s < 0 and arena.get("module") != null and arena.module.has_method("intro_cam"):   # câmera própria da arena
			var ic: Dictionary = arena.module.intro_cam(kk)
			fov_d = float(ic["fov"])
			cam.look_at_from_position(ic["pos"], ic["look"])
			return
		if s < 0:   # plano geral: câmera baixa avançando pela arena
			var k2: float = kk * kk * (3.0 - 2.0 * kk)
			fov_d = lerpf(38.0, 30.0, k2)
			cam.look_at_from_position(Vector3(lerpf(-5.5, 0.0, k2), lerpf(1.1, 1.9, k2), lerpf(12.5, 9.0, k2)), Vector3(lerpf(-1.0, 0.0, k2), 1.5, 0))
			return
		var fl = sim.f[s]
		var kq: float = kk * kk * (3.0 - 2.0 * kk)
		var orbit: float = (-0.5 + kq) * 0.35 * float(fl.facing)   # arco lento em volta do lutador
		var hs: float = CharacterModel.height_scale_of(ids[s])   # lutadores mais altos: enquadra mais alto e mais longe
		fov_d = 31.0 - kq * 4.0
		var look := Vector3(fl.x, 1.38 + (hs - 1.0) * 0.4, 0.0)
		var dist: float = (4.4 - kq * 0.8) * hs * (1.0 + (hs - 1.0) * 0.4)
		cam.look_at_from_position(look + Vector3(sin(orbit) * dist * 0.9 + float(fl.facing) * 0.6, 0.05 + kq * 0.1, cos(orbit) * dist), look)
		return
	if fin_wait > 0 and fin_wait <= FIN_CLOSE_FROM and echo == null and sim.winner in [0, 1] and sim.cine == null:
		# a finalização vem aí: corte seco no rosto do vencedor (olhar pesado), como o close de vitória
		_cut_camera(IntroCut.victory_shot(String(ids[sim.winner])), clampf(float(FIN_CLOSE_FROM - fin_wait) / float(FIN_CLOSE_FROM - FIN_START), 0.0, 1.0) * 0.6, sim.winner)
		return
	if not result.is_empty():
		var w: int = result["winner"]
		var fl = sim.f[w]
		res_cam += 1.0 / 60.0
		if echo == null and int(result["t"]) < VICTORY_CLOSE:   # close de vitória (rosto do vencedor, luz de contorno)
			_cut_camera(IntroCut.victory_shot(String(ids[w])), float(result["t"]) / float(VICTORY_CLOSE), w)
			return
		_cut_off()
		fov_d = 24.0
		var tx: float = fl.x - 0.8 if w == 0 else fl.x + 0.8
		var ang: float = res_cam * 0.25
		cam.look_at_from_position(Vector3(tx + sin(ang) * 0.5, 1.5, 4.3 - cos(ang) * 0.2), Vector3(tx, 1.32, 0))
		return
	if fov_d != 30.0:
		fov_d = 30.0
		_apply_world({"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0})
	elif arena.scale != Vector3.ONE or not views[0].visible or not views[1].visible or views[0].scale != Vector3.ONE or views[1].scale != Vector3.ONE:
		_world_caption("")
		_apply_stage_pull({})   # restaura palco e lutadores depois de uma ultimate que mexe no cenário
	var a = sim.f[0]
	var b = sim.f[1]
	var gap: float = absf(a.x - b.x)
	var want_d: float = clampf((gap + 3.2) / 0.95, 7.0, 13.0)   # um pouco mais perto (mais dramático)
	var mid: float = (a.x + b.x) * 0.5
	var lim: float = 4.1   # o palco vai até ±7: com 3.0 quem encostava na borda saía do quadro (visível a ~±3.5 do centro)
	cam_d = want_d if snap else lerpf(cam_d, want_d, 0.08)
	cam_x = clampf(mid, -lim, lim) if snap else lerpf(cam_x, clampf(mid, -lim, lim), 0.12)
	var off := Vector3.ZERO
	if shake > 0.002:
		off = Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0) * acc_shake
		shake *= 0.82
	var top: float = maxf(a.y, b.y)
	cam_y = lerpf(cam_y, 1.55 + clampf(top * 0.45, 0.0, 1.0), 0.1)
	var pz: float = cam_punch * acc_shake
	var px: float = cam_push * acc_shake
	var cpos := Vector3(cam_x + px, cam_y + 0.15, cam_d - pz)
	var clook := Vector3(cam_x + px, cam_y, 0)
	var down_i := -1
	for di in 2:
		if sim.f[di].state == FighterLogic.S.DOWN or sim.f[di].state == FighterLogic.S.GETUP:
			down_i = di
	cam_dive = lerpf(cam_dive, 1.0 if down_i >= 0 and sim.winner == -1 else 0.0, 0.07 if down_i >= 0 else 0.05)
	if cam_dive > 0.002:   # derrubada: câmera sobe um pouco, olha para baixo e se inclina para o caído
		var dx: float = float(sim.f[maxi(down_i, 0)].x) if down_i >= 0 else cam_x
		cpos += Vector3((dx - cam_x) * 0.22, 0.38, -0.7) * cam_dive
		clook += Vector3((dx - cam_x) * 0.3, -0.30, 0.0) * cam_dive
	var kok := _ko_cam_weight()
	if kok > 0.001:   # momento do KO: câmera se aproxima do derrotado (junto da câmera lenta)
		var lo: Variant = sim.f[1 - sim.winner]
		cpos = cpos.lerp(Vector3(lerpf(cam_x, float(lo.x), 0.75), 1.45, 5.6), kok * 0.85)
		clook = clook.lerp(Vector3(float(lo.x), maxf(1.0, float(lo.y) + 0.9), 0.0), kok)
	cam.look_at_from_position(cpos + off, clook + off)
	cam_punch *= 0.86
	cam_push *= 0.84


# ---------------------------------------------------------------- Ecos de Verden
func _echo_idx(id: String) -> int:
	return int(echo.fi.get(id, -1))


func _echo_pre_tick() -> void:
	for i in 2:
		sim.f[i].dmg_out_mult = echo.dmg_mult(String(ids[i]))


func _echo_post_tick() -> void:
	if echo.phase != "fight" or echo_end_wait > 0:
		if echo_end_wait > 0:
			echo_end_wait -= 1
			if echo_end_wait == 0:
				_echo_finish()
		return
	var ev: String = echo.after_tick(sim)
	for tz in echo.toasts:
		echo_ui.show_banner(String(tz["text"]))
	echo.toasts.clear()
	if ev.begins_with("beat:"):
		_echo_beat_start(ev.substr(5))
	elif ev == "end_alt":
		echo_end_wait = 170


func _echo_finish() -> void:
	echo.finish()
	echo.save_result()
	var un: Array = ProfileDB.open().echo_done(echo_alt)
	if not un.is_empty():
		echo_ui.show_banner("CONQUISTA: " + String(un[0]["name"]).to_upper())
	result = {"winner": 0, "idx": 0, "t": 0, "name": "", "line": "", "stats": []}
	match_over = true
	hud.banner = ""
	hud.sub_banner = ""


func _echo_busy() -> void:
	var ok := Input.is_action_just_pressed("nav_ok") and age > 15
	if echo.phase == "finale":
		_echo_finale()
	else:
		var ev: String = echo.step_busy(ok)
		if ev == "talk_start":
			audio.sfx("ui_select")
		elif ev.begins_with("beat_end:"):
			_echo_beat_end(ev.substr(9))
	# névoa/peças animam sempre
	for n in echo_extra.duplicate():
		if not is_instance_valid(n):
			echo_extra.erase(n)
			continue
		if n.has_meta("v"):
			var v: Vector3 = n.get_meta("v")
			n.position += v / 60.0
			n.set_meta("v", v + Vector3(0, -9.0 / 60.0, 0))
			n.rotation.z += float(n.get_meta("w", 0.0)) / 60.0
			if n.position.y < 0.05 and n.has_meta("v"):
				n.position.y = 0.05
				n.set_meta("v", Vector3.ZERO)
		if n.has_meta("pulse"):
			n.scale = Vector3.ONE * (1.0 + 0.06 * sin(float(age) * 0.2 + float(n.get_meta("pulse"))))
	for i in 2:
		echo_fx["lift"][i] = lerpf(float(echo_fx["lift"][i]), float(echo_fx.get("lift_t", [0.0, 0.0])[i]), 0.12)
		echo_fx["tz"][i] = lerpf(float(echo_fx["tz"][i]), float(echo_fx.get("tz_t", [0.0, 0.0])[i]), 0.12)


func _echo_mat(c: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _echo_node(mesh: Mesh, pos: Vector3, c: Color, add := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _echo_mat(c, add)
	mi.position = pos
	add_child(mi)
	echo_extra.append(mi)
	return mi


func _echo_beat_start(id: String) -> void:
	var ti := _echo_idx("trinity")
	var mi := _echo_idx("marie")
	PostFx.pulse(0.8)
	cam_punch = 0.5
	match id:
		"sword":
			var tx: float = sim.f[ti].x
			var dir: float = float(sim.f[ti].facing)
			var w = views[ti].cm.weapon
			if w != null:
				w.visible = false
			# duas metades da lâmina caem ao chão
			for k in 2:
				var bm := BoxMesh.new()
				bm.size = Vector3(0.05, 0.42 + 0.1 * k, 0.015)
				var piece := _echo_node(bm, Vector3(tx + dir * 0.45, 1.1 + 0.15 * k, 0.1), Color(0.82, 0.85, 0.95, 1.0))
				piece.set_meta("v", Vector3(dir * (0.6 + k * 0.7), 1.6 + k * 0.8, 0.2))
				piece.set_meta("w", 7.0 * (1.0 if k == 0 else -1.0))
			vfx.burst(Vector3(tx + dir * 0.4, 1.2, 0.4), Color(1.0, 0.25, 0.3, 0.9), 26, 0.12, 30, 0.06)
			vfx.ring(Vector3(tx + dir * 0.4, 1.2, 0.4), Color(1.0, 0.2, 0.3, 0.9), 0.2, 2.4, 22, true)
			audio.sfx("weapon_break", 0.0, 1.0)
			sim.f[ti].force_stun(30, "parried")
		"pin":
			var tf = sim.f[ti]
			var mf = sim.f[mi]
			var dir2: float = 1.0 if tf.x >= mf.x else -1.0
			tf.x = clampf(tf.x, -4.0, 4.0)
			mf.x = tf.x - dir2 * 1.15
			mf.facing = int(dir2)
			tf.facing = int(-dir2)
			tf.force_stun(900, "parried")
			echo_fx["lift_t"] = [0.0, 0.0]
			echo_fx["tz_t"] = [0.0, 0.0]
			echo_fx["lift_t"][ti] = 0.45
			echo_fx["tz_t"][ti] = -2.3
			echo_fx["tz_t"][mi] = -1.3
			# véus de névoa carmesim prendendo punhos e tronco
			for k in 5:
				var qm := QuadMesh.new()
				qm.size = Vector2(0.1, 1.4 + 0.2 * k)
				var ang := -0.9 + 0.45 * k
				var q := _echo_node(qm, Vector3(tf.x + sin(ang) * 0.5, 1.5 + cos(ang) * 0.1, -2.2), Color(0.95, 0.12, 0.25, 0.55), true)
				q.rotation.z = ang * 0.8
				q.set_meta("pulse", float(k))
			var pm := QuadMesh.new()
			pm.size = Vector2(0.26, 0.19)
			echo_letter = _echo_node(pm, Vector3(mf.x + dir2 * 0.34, 0.95, -1.15), Color(0.97, 0.93, 0.8, 1.0))
			echo_letter.rotation.z = 0.12
			vfx.burst(Vector3(tf.x, 1.3, -2.0), Color(1.0, 0.2, 0.3, 0.9), 30, 0.1, 36, 0.06)


func _echo_beat_end(id: String) -> void:
	if id == "sword":
		echo_ui.show_banner("ESPADA PARTIDA · DANO -30%")
		hud.visible = true
	elif id == "pin":
		echo_ft = 0
		echo_hit_ft = -1


## Fim da cena: Marie golpeia com o braço envolto em névoa; a parede cede (arena.break_wall) e Trinity é arremessada.
func _echo_finale() -> void:
	echo_ft += 1
	var ti := _echo_idx("trinity")
	var mi := _echo_idx("marie")
	var ins := [{}, {}]
	var inj := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
	if echo_ft == 30:
		inj["heavy"] = true
	ins[mi] = inj
	ins[ti] = inj.duplicate()
	ins[ti]["heavy"] = false
	sim.f[ti].stun_left = maxi(sim.f[ti].stun_left, 20)
	sim.tick(ins)
	_handle_events()
	var floor_hp := int(0.06 * float(sim.f[ti].max_hp))
	if sim.f[ti].hp < floor_hp:
		sim.f[ti].hp = floor_hp
	sim.winner = -1
	if echo_ft > 30 and echo_hit_ft < 0 and (sim.f[mi].move_has_hit or echo_ft > 120):
		echo_hit_ft = echo_ft
		var wx: float = sim.f[ti].x
		if arena.has_method("break_wall"):
			arena.break_wall(wx, 2.6)
		shake = 1.0
		PostFx.impact_frame(5, Color(1.0, 0.35, 0.4))
		cam_punch = 1.0
		hit_fov = -4.0
		vfx.burst(Vector3(wx, 1.4, -2.5), Color(0.9, 0.7, 0.45, 0.9), 50, 0.22, 50, 0.1, 0.004)
		vfx.shock_ring(Vector3(wx, 1.3, -1.8), Color(1.0, 0.3, 0.35, 0.9), 3.5, 26)
		audio.sfx("ko")
		echo_fx["lift_t"][ti] = 0.2
		echo_fx["tz_t"][ti] = -4.1
		for n in echo_extra.duplicate():
			if is_instance_valid(n) and n != echo_letter and n.has_meta("pulse"):
				n.queue_free()
				echo_extra.erase(n)
		if echo_letter != null:
			echo_letter.position = Vector3(sim.f[mi].x + float(sim.f[mi].facing) * 0.15, 0.95, -0.9)
			echo_letter.scale = Vector3.ONE * 0.5
	if echo_hit_ft >= 0:
		echo_fx["lift"][ti] = lerpf(float(echo_fx["lift"][ti]), 0.2, 0.2)
		echo_fx["tz"][ti] = lerpf(float(echo_fx["tz"][ti]), -4.1, 0.1)
		if echo_ft - echo_hit_ft > 170:
			_echo_finish()
	for i in 2:
		echo_fx["lift"][i] = lerpf(float(echo_fx["lift"][i]), float(echo_fx.get("lift_t", [0.0, 0.0])[i]), 0.12)
		echo_fx["tz"][i] = lerpf(float(echo_fx["tz"][i]), float(echo_fx.get("tz_t", [0.0, 0.0])[i]), 0.12)


## ---- Personalidade: provocações, reações e legendas (só apresentação; não altera a simulação) ----
func _personality_step() -> void:
	if say_cd > 0:
		say_cd -= 1
	if not subtitle.is_empty():
		subtitle["t"] = int(subtitle["t"]) - 1
		if int(subtitle["t"]) <= 0:
			subtitle = {}
	if echo != null or tutorial != null:
		return
	for i in 2:
		if taunt_cd[i] > 0:
			taunt_cd[i] -= 1
		if taunt_t[i] > 0:
			taunt_t[i] -= 1
			if sim.f[i].state != FighterLogic.S.IDLE or sim.winner != -1:
				taunt_t[i] = 0
		var act := "p%d_taunt" % (i + 1)
		if InputMap.has_action(act) and Input.is_action_just_pressed(act) and int(cpu_cfg[i]) < 0 \
				and taunt_t[i] == 0 and taunt_cd[i] == 0 and sim.winner == -1 and sim.f[i].state == FighterLogic.S.IDLE:
			taunt_t[i] = 75
			taunt_cd[i] = 240
			_say(i, "taunt", true)
		var fl = sim.f[i]
		if not low_said[i] and fl.hp > 0 and float(fl.hp) < 0.25 * float(fl.max_hp):
			low_said[i] = true
			_say(i, "low_hp")
		var cn: int = int(hud.combo[1 - i]["n"]) if hud.combo.size() > 1 else 0
		if cn >= 8 and not combo_said[1 - i]:
			combo_said[1 - i] = true
			_say(1 - i, "combo")
		elif cn < 2:
			combo_said[1 - i] = false


## Fala do lutador `side`: legenda + dublagem (se houver arquivo). `force` ignora o intervalo mínimo.
func _say(side: int, ev: String, force := false) -> void:
	if text_level < 1 or side < 0 or side > 1:
		return
	if say_cd > 0 and not force:
		return
	var cid := String(ids[side])
	var ln: Dictionary = Voice.pick(cid, ev, hash(cid + ev + str(match_seed) + str(age)))
	if ln.is_empty():
		return
	say_cd = 150
	subtitle = {"name": String(sim.f[side].data["name"]).to_upper(), "text": String(ln["text"]), "t": 170, "side": side}
	if ln["stream"] != null:
		if voice_player == null:
			voice_player = AudioStreamPlayer.new()
			add_child(voice_player)
		voice_player.stream = ln["stream"]
		voice_player.volume_db = audio.vol_voice
		voice_player.play()
