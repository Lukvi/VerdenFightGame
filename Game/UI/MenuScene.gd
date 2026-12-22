extends Node3D
const Stage3D = preload("res://Game/Arenas/Stage3D.gd")
## Menu 3D reformulado: principal, modos, seleção, arena/configuração, versus, galeria e opções (kit visual: MenuKit.gd).
## Fundo: a própria arena 3D com os lutadores em pose de apresentação (modelos reais do jogo).
const UiFit = preload("res://Game/UI/UiFit.gd")
signal start_fight(cfg: Dictionary)
signal start_tower(player_id: String)
signal start_survival(player_id: String)
signal start_tournament(cfg: Dictionary)
signal quit_game

const Cemetery3D = preload("res://Game/Arenas/Cemetery3D.gd")
const PostFx = preload("res://Game/Rendering/PostFx.gd")
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const InputSetup = preload("res://Game/Core/InputSetup.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
const PresentationMap = preload("res://Game/Combat/PresentationMap.gd")
const GameAudio = preload("res://Game/Core/GameAudio.gd")
const GOLD := Color(0.86, 0.70, 0.36)
const MenuKit = preload("res://Game/UI/MenuKit.gd")

var screen := "main"
var origin_hub := "main"      ## de qual hub o modo foi aberto (para o Voltar)
var hero_t := 9.0             ## tempo desde que o herói do menu trocou
var cards_cur := 0
var title_go := false
var pending := ""
const WIN_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
var _win_applied := -1   # último tamanho de janela aplicado (não briga com redimensionamento manual)
var trans := 0.0
var tt := 0.0
var idx := {}                 # índice por tela
var mode := "cpu"             # cpu | versus | training | watch
var phase := 0                # seleção: 0=P1, 1=P2
var team_on := false          ## duplas (Tag) ligadas na seleção
var pick2: Array = [-1, -1]   ## parceiros escolhidos
var partner_pick := false     ## etapa extra: escolher os parceiros (phase 0 = P1, 1 = P2)
var cur := 0
var pick := [-1, -1]
var arena_cur := 0
var arena_var := {}   # id da arena -> índice da variante escolhida (hora do dia/clima)
const ARENA_PER := 8   # cartões por linha na seleção de arena
var cpu_level := 1
var roster: Array = []
var locked_slots := 4
var arenas: Array = []
var arena_locked := 5
var shows := {}               # "id_side" -> ShowFighter(Node3D)
var cam: Camera3D
var fov_d := 32.0
var arena
var ui: Control
var audio
var gal_clip := 0
var gal_spin := 0.0
var gal_freeze := false
var gal_prog := -1.0
var welcome := false         ## aviso de primeiro acesso (uma vez): tutorial ou direto ao menu
var welcome_sel := 0
var rects: Array = []         # {r:Rect2, act:String}
var portraits := {}
var settings := {"music": -8.0, "sfx": 0.0, "voice": 0.0, "ambient": 0.0, "fullscreen": false, "win_size": 0, "post": 2, "arena_q": 2, "cpu_default": 1, "tips": true, "shake": 1.0, "flash": 1.0, "fight_text": 1, "colorblind": false}

## Menu principal em 6 categorias + SAIR (faixa inferior). "items": o que existe dentro; "hero": lutador em 3D da categoria.
const HUB := [
	{"name": "JOGAR", "act": "play", "icon": "swords", "hero": "trinity", "tag": "Duelos",
	 "txt": "Escolha como lutar: contra a CPU, com dificuldade ajustável, ou em combate local para dois jogadores.",
	 "items": ["Combate contra a CPU", "Combate local para dois jogadores"]},
	{"name": "AVENTURAS", "act": "adv", "icon": "tower", "hero": "marie", "tag": "Modos de jornada",
	 "txt": "Reviva batalhas dos livros, suba a Torre, dispute o Torneio dos Reinos e encare o desafio de cada dia.",
	 "items": ["Ecos de Verden", "Torre", "Torneio dos Reinos", "Desafio diário"]},
	{"name": "TREINO", "act": "train", "icon": "dummy", "hero": "dan", "tag": "Aprendizado e prática",
	 "txt": "Aprenda do zero, afine seus combos no boneco de treino ou assista dois lutadores da IA se enfrentarem.",
	 "items": ["Tutorial", "Treinamento", "CPU x CPU"]},
	{"name": "PERFIL", "act": "profile", "icon": "crown", "hero": "lena", "tag": "Sua trajetória",
	 "txt": "Seu nível, estatísticas, conquistas e as últimas partidas.",
	 "items": ["Nível e título", "Conquistas", "Últimas partidas"]},
	{"name": "GALERIA", "act": "gallery", "icon": "frame", "hero": "penelope", "tag": "Arquivo do jogo",
	 "txt": "Veja os personagens em 3D, suas animações, os cenários e as artes do jogo.",
	 "items": ["Personagens", "Animações", "Cenários", "Artes"]},
	{"name": "OPÇÕES", "act": "options", "icon": "gear", "hero": "razor", "tag": "Ajustes",
	 "txt": "Áudio, vídeo, controles, jogabilidade e acessibilidade.",
	 "items": ["Áudio", "Vídeo", "Controles", "Jogabilidade", "Acessibilidade"]},
	{"name": "SAIR", "act": "quit", "icon": "door", "hero": "caesar", "tag": "Fechar o jogo",
	 "txt": "Fechar o jogo e voltar para o sistema.", "items": []},
]
## Sub-telas de cartões (Aventuras e Treino)
const CARDS := {
	"adv": {"title": "AVENTURAS", "sub": "ESCOLHA SUA JORNADA", "cards": [
		{"name": "ECOS DE VERDEN", "tag": "Batalhas dos livros", "act": "play_echoes", "hero": "marie",
		 "txt": "Reviva batalhas que aconteceram nos livros, com cena, falas e objetivos históricos. Jogue qualquer um dos lados."},
		{"name": "TORRE", "tag": "Sete lutas seguidas", "act": "play_tower", "hero": "caesar",
		 "txt": "Sete lutas contra a CPU, com dificuldade crescente, e um final para cada lutador."},
		{"name": "SOBREVIVÊNCIA", "tag": "Quantas você aguenta?", "act": "play_survival", "hero": "dan",
		 "txt": "Lutas seguidas sem fim, com uma vida só. Você recupera um pouco de vida entre lutas e a CPU fica mais forte a cada vitória. Bata seu recorde."},
		{"name": "TORNEIO", "tag": "Torneio dos Reinos", "act": "play_tournament", "hero": "hethepheres",
		 "txt": "Chave de 4 ou 8 lutadores, com lutas CPU x CPU simuladas de verdade e salão dos campeões."},
		{"name": "DESAFIO DIÁRIO", "tag": "Novo todo dia", "act": "play_daily", "hero": "razor",
		 "txt": "Um desafio por dia, igual para todos: adversário, arena e dois modificadores sorteados pela data. Mantenha a sequência."}]},
	"train": {"title": "TREINO", "sub": "APRENDA E PRATIQUE", "cards": [
		{"name": "TUTORIAL", "tag": "Do zero", "act": "play_tutorial", "hero": "lena",
		 "txt": "Lições jogáveis de movimento, defesa, golpes aéreos, combos, especial e ultimate."},
		{"name": "DESAFIOS DE COMBO", "tag": "Domine seu lutador", "act": "play_trials", "hero": "marie",
		 "txt": "Sequências de combo feitas para o lutador que você escolher, geradas a partir dos cancelamentos dos golpes dele."},
		{"name": "TREINAMENTO", "tag": "Boneco de treino", "act": "play_training", "hero": "dan",
		 "txt": "Boneco com vida e medidor que se recuperam. F9 abre as ferramentas de teste."},
		{"name": "CPU x CPU", "tag": "Assista e aprenda", "act": "play_watch", "hero": "penelope",
		 "txt": "Assista dois lutadores controlados pela IA e estude como eles jogam."}]},
}
const CLIP_LIST: Array = PresentationMap.CLIPS


class ShowFighter extends Node3D:
	var cm
	var style := "sword"
	var clip := "idle"
	var t := 0.0
	var cid := ""
	var moves: Dictionary = {}
	func setup(id: String, data: Dictionary) -> void:
		cid = id
		moves = data.get("moves", {})
		style = data.get("style", "sword")
		cm = load("res://Game/Characters/CharacterModel.gd").new()
		add_child(cm)
		cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [id, id])
	func tick(d: float, prog := 0.0) -> void:
		t += d
		var lib = load("res://Game/Characters/AnimLibrary.gd")
		# 1) animações externas (KinemIQ) quando o clipe tem mapeamento para o personagem — igual à luta
		var kin = load("res://Game/Characters/KinemIQ.gd")
		var kp: Dictionary = kin.pose_for(cid, clip, prog, t, t, {"s": 0.3, "a": 0.3, "speed": 0.0})
		if not kp.is_empty():
			cm.pose(kp["deltas"], kp["offsets"])
			return
		# 2) ultimates: cena cinematográfica do atacante (clipe ult_* de personagens novos não existe no AnimLibrary)
		if clip.begins_with("ult_") and moves.has(clip) and (moves[clip] as Dictionary).has("cinematic"):
			var cin: Dictionary = moves[clip]["cinematic"]
			var Cin = load("res://Game/Combat/Cinematics.gd")
			var fr := float(cin.get("frames", 300)) * clampf(prog, 0.0, 0.999)
			var r: Dictionary = Cin.fighter(String(cin["id"]), "attacker", fr, t, style, 1)
			var apc: Dictionary = lib.to_apply(r["pose"], t, 0.0, cm.bone_names)
			cm.pose(apc["deltas"], apc["offsets"])
			return
		var pose: Dictionary = lib.sample(clip, prog, t, style, {})
		var ap: Dictionary = lib.to_apply(pose, t, 0.0, cm.bone_names)
		cm.pose(ap["deltas"], ap["offsets"])


# ---------------------------------------------------------------- estado extra da nova interface
const MUSIC := {"title": "menu", "cards_adv": "menu", "cards_train": "menu", "echoes": "menu_2", "daily": "menu_2", "tournament": "menu_2", "profile": "menu_3", "main": "menu", "modes": "menu", "select": "menu_2", "arena": "menu_2", "versus": "menu_2", "gallery": "menu_3", "options": "menu_3", "controls": "menu_3"}
const GAL_TABS := ["PERSONAGENS", "ANIMAÇÕES", "CENÁRIOS", "ARTES"]
const OPT_TABS := ["ÁUDIO", "VÍDEO", "CONTROLES", "JOGABILIDADE", "ACESSIBILIDADE", "CRÉDITOS"]
const STAT_LABEL := {"Ataque": "FORÇA", "Defesa": "DEFESA", "Alcance": "ALCANCE", "Mobilidade": "VELOCIDADE"}
const MODE_NAMES := {"cpu": "CONTRA A CPU", "versus": "VERSUS LOCAL", "training": "TREINAMENTO", "watch": "CPU x CPU", "tower": "TORRE", "survival": "SOBREVIVÊNCIA", "tutorial": "TUTORIAL", "trials": "DESAFIOS DE COMBO", "daily": "DESAFIO DIÁRIO", "tournament": "TORNEIO DOS REINOS"}
const VERSION_TAG := "PROTÓTIPO · 2026.11"
const EchoRun = preload("res://Game/Modes/EchoRun.gd")
const MenuIcons = preload("res://Game/UI/MenuIcons.gd")
const MenuBackdrop = preload("res://Game/UI/MenuBackdrop.gd")
const ProfileDB = preload("res://Game/Core/Profile.gd")
const DailyChallenge = preload("res://Game/Modes/DailyChallenge.gd")
const Mutators = preload("res://Game/Combat/Mutators.gd")
var prof = null
var prof_scroll := 0
var daily_ch := {}
var echo_list: Array = []
var echo_cur := 0
var tour_row := 0             # 0 participantes, 1 dificuldade, 2 jogadores, 3 começar
var tour_size := 8
var tour_level := 1
var tour_players := 1
var echo_row := 0            # 0 lado, 1 versão, 2 dificuldade, 3 começar
var echo_side := 0
var echo_alt := false
var echo_save := {}
var scr_t := 0.0              # tempo desde que a tela atual abriu (entradas escalonadas)
var react := 0.0              # reação dos lutadores ao trocar de opção (decai)
var react_side := 1.0
var desc_t := 0.0             # fade da descrição contextual
var conf_t := 9.0             # tempo desde a última confirmação na seleção (explosão dourada)
var conf_side := 0
var hover_kick := 0.0         # "empurrão" de câmera ao trocar de card
var anim := {}                # animações suaves de foco: chave -> 0..1
var modes_cur := 0
var gal_tab := 0
var art_cur := 0
var arts: Array = []          # {tex, label}
var opt_tab := 0
var opt_row := 0
var rm_row := 0          ## Controles: linha selecionada (12 ações + restaurar)
var rm_col := 0          ## 0 = Jogador 1, 1 = Jogador 2, 2 = Controle (P1)
var rm_wait := false     ## aguardando a próxima tecla
var rm_block := -1       ## quadro em que a tecla capturada não deve virar navegação
var rm_msg := ""
var drag_opt := -1
var pad_on := false
var slot_hit := -1


func _fa(key: String, target: float, d: float, speed := 10.0) -> float:
	var v: float = anim.get(key, 0.0)
	v = move_toward(v, target, d * speed)
	anim[key] = v
	return v


func _ready() -> void:
	InputSetup.setup()
	audio = GameAudio.get_inst(self)
	_load_settings()
	cpu_level = clampi(int(settings["cpu_default"]), 0, 2)
	var f := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text())
	roster = j["fighters"]
	locked_slots = int(j["locked_slots"])
	var f2 := FileAccess.open("res://Game/Data/Arenas.json", FileAccess.READ)
	var j2 = JSON.parse_string(f2.get_as_text())
	arenas = []
	for ar in j2["arenas"]:
		if not bool(ar.get("echo_only", false)):   # arenas exclusivas dos Ecos não entram na seleção normal
			arenas.append(ar)
	arena_locked = int(j2["locked_slots"])
	for r in roster:
		portraits[r["id"]] = TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % r["id"])
		arts.append({"tex": portraits[r["id"]], "label": "Retrato — %s" % r["name"]})
		var cp := "res://Assets/Characters/%s/Concept/%s-concept.jpg" % [r["id"], r["id"]]
		if FileAccess.file_exists(ProjectSettings.globalize_path(cp)):
			var ct := TexUtil.load_tex(cp)
			if ct != null:
				arts.append({"tex": ct, "label": "Arte conceitual — %s" % r["name"]})
	for a in arenas:
		portraits["arena_" + a["id"]] = TexUtil.load_tex("res://Assets/Arenas/%s_preview.png" % a["id"])
	arena = Cemetery3D.new()
	add_child(arena)
	arena.build()
	for r in roster:
		for side in 2:
			var sf := ShowFighter.new()
			add_child(sf)
			sf.setup(r["id"], CharacterDB.load_character(r["id"]))
			sf.visible = false
			shows["%s_%d" % [r["id"], side]] = sf
	cam = Camera3D.new()
	cam.fov = 32
	fov_d = 32.0
	add_child(cam)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	ui = Control.new()
	ui.size = Vector2(1280, 720)
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.gui_input.connect(_gui)
	ui.draw.connect(_draw_ui)
	cl.add_child(ui)
	trans = 1.0   # abre com fade + partículas douradas
	_enter(screen)
	_apply_settings()
	_layout3d(true)


func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://verden.cfg") == OK:
		for k in settings:
			settings[k] = c.get_value("opt", k, settings[k])


func _save_settings() -> void:
	var c := ConfigFile.new()
	for k in settings:
		c.set_value("opt", k, settings[k])
	c.save("user://verden.cfg")


func _reinstall_post() -> void:
	if arena == null:
		return
	OS.set_environment("VERDEN_POST", str(int(settings["post"])))
	PostFx.install(arena, arena.env, arena.key_light)


func _apply_settings() -> void:
	audio.set_music_volume(float(settings["music"]))
	audio.vol_sfx = float(settings["sfx"])
	audio.vol_voice = float(settings["voice"])
	audio.vol_ambient = float(settings["ambient"])
	if DisplayServer.get_name() != "headless":
		# só troca de modo quando o pedido difere do atual: antes, voltar ao menu forçava WINDOWED e a janela era minimizada/reposicionada
		var cur_mode := DisplayServer.window_get_mode()
		var is_fs := cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if bool(settings["fullscreen"]) and not is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not bool(settings["fullscreen"]) and is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var ws := clampi(int(settings["win_size"]), 0, WIN_SIZES.size() - 1)
		if ws != _win_applied and not bool(settings["fullscreen"]):
			if _win_applied >= 0 or ws != 0:   # na primeira aplicação, o tamanho 1280×720 padrão não mexe na janela
				var scr := DisplayServer.screen_get_size()
				var sz: Vector2i = WIN_SIZES[ws]
				if sz.x > scr.x or sz.y > scr.y:
					sz = Vector2i(mini(sz.x, scr.x), mini(sz.y, scr.y))
				DisplayServer.window_set_size(sz)
				DisplayServer.window_set_position(DisplayServer.screen_get_position() + (scr - sz) / 2)
			_win_applied = ws


func go(s: String) -> void:
	pending = s


func _process(d: float) -> void:
	tt += d
	scr_t += d
	react = maxf(0.0, react - d * 1.6)
	hover_kick = maxf(0.0, hover_kick - d * 2.2)
	desc_t += d
	conf_t += d
	hero_t += d
	if Input.get_connected_joypads().size() > 0:
		pad_on = true
	if pending != "":
		trans += d * 3.2
		if trans >= 1.0:
			screen = pending
			pending = ""
			_enter(screen)
	elif trans > 0.0:
		trans = maxf(0.0, trans - d * 2.6)
	if pending == "" and tt > 0.4:
		_input_nav()
	_layout3d(false)
	for k in shows:
		var sf = shows[k]
		if sf.visible:
			sf.tick(d, (gal_prog if gal_prog >= 0.0 else fmod(tt * 0.5, 1.0)) if (screen == "gallery" and gal_tab == 1) else 0.0)
	ui.queue_redraw()


func _enter(s: String) -> void:
	idx[s] = idx.get(s, 0)
	scr_t = 0.0
	desc_t = 0.0
	if s == "main" and not _welcomed():
		welcome = true
		welcome_sel = 0
	anim.clear()
	audio.music(String(MUSIC.get(s, "menu")))
	if s == "select":
		phase = 0
		cur = 0
		pick = [-1, -1]
		pick2 = [-1, -1]
		partner_pick = false
		conf_t = 9.0
	if s == "gallery":
		cur = 0
		gal_clip = 0
		art_cur = 0
	if s == "options":
		opt_row = 0
	if s == "modes":
		modes_cur = 0
	if s == "main":
		hero_t = 0.0
		prof = ProfileDB.open()
	if s in ["cards_adv", "cards_train"]:
		hero_t = 0.0
	if s == "profile":
		prof = ProfileDB.open()
		prof_scroll = 0
	if s == "daily":
		prof = ProfileDB.open()
		daily_ch = _daily_today()
	if s == "tournament":
		prof = ProfileDB.open()
		tour_row = 0
	if s == "echoes":
		echo_row = 0
		if echo_list.is_empty():
			echo_list = EchoRun.load_data().get("echoes", [])
		echo_save = EchoRun.load_save()


static func _welcomed() -> bool:
	if DisplayServer.get_name() == "headless":
		return true   # testes automáticos nunca recebem o aviso
	var c := ConfigFile.new()
	return c.load("user://verden.cfg") == OK and bool(c.get_value("meta", "welcomed", false))


static func mark_welcomed() -> void:
	var c := ConfigFile.new()
	c.load("user://verden.cfg")
	c.set_value("meta", "welcomed", true)
	c.save("user://verden.cfg")


func _fighter_count() -> int:
	return roster.size()


func _slot_total() -> int:
	return roster.size() + locked_slots


# ---------------------------------------------------------------- navegação
func _input_nav() -> void:
	var up := Input.is_action_just_pressed("nav_up")
	var down := Input.is_action_just_pressed("nav_down")
	var left := Input.is_action_just_pressed("nav_left")
	var right := Input.is_action_just_pressed("nav_right")
	var ok := Input.is_action_just_pressed("nav_ok")
	var back := Input.is_action_just_pressed("nav_back")
	var alt := Input.is_action_just_pressed("nav_alt")
	if screen == "options" and opt_tab == 2 and not welcome:
		if rm_wait or Engine.get_process_frames() == rm_block:
			return
		if _remap_nav(up, down, left, right, ok, back, alt):
			return
	if welcome:
		if left or right or up or down:
			welcome_sel = 1 - welcome_sel
			audio.sfx("ui_move")
		if ok:
			_act("welcome_tut" if welcome_sel == 0 else "welcome_skip")
		elif back:
			_act("welcome_skip")
		return
	match screen:
		"title":
			if ok or back or up or down or left or right:
				_title_go()
		"main":
			if left or right or up or down:
				var fwd := right or down
				idx["main"] = (idx.get("main", 0) + (1 if fwd else HUB.size() - 1)) % HUB.size()
				_main_changed()
			if ok:
				_act(String(HUB[idx.get("main", 0)]["act"]))
		"cards_adv", "cards_train":
			var cs: Array = CARDS[screen.substr(6)]["cards"]
			if left or right:
				cards_cur = (cards_cur + (1 if right else cs.size() - 1)) % cs.size()
				audio.sfx("ui_move")
				hero_t = 0.0
			if ok:
				_act(String(cs[cards_cur]["act"]))
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"profile":
			if up:
				prof_scroll = maxi(0, prof_scroll - 1)
			if down:
				prof_scroll = mini(maxi(0, prof.ach_defs.size() - 7), prof_scroll + 1)
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"daily":
			if ok:
				mode = "daily"
				go("select")
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"tournament":
			if up or down:
				tour_row = (tour_row + (1 if down else 3)) % 4
				audio.sfx("ui_move")
			if (left or right) and tour_row < 3:
				_tour_toggle(right)
			if ok:
				if tour_row == 3:
					mode = "tournament"
					go("select")
				else:
					_tour_toggle(true)
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"echoes":
			if up or down:
				echo_row = (echo_row + (1 if down else 3)) % 4
				audio.sfx("ui_move")
			if left or right:
				match echo_row:
					0:
						echo_side = 1 - echo_side
					1:
						echo_alt = not echo_alt
					2:
						cpu_level = (cpu_level + (1 if right else 2)) % 3
				if echo_row < 3:
					audio.sfx("ui_move")
					hover_kick = 1.0
			if ok:
				if echo_row == 3 and not echo_list.is_empty():
					_launch_echo()
				elif echo_row < 3:
					_input_echo_toggle()
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"modes":
			if left or right:
				modes_cur = 1 - modes_cur
				audio.sfx("ui_move")
				hover_kick = 1.0
				react = 1.0
			if modes_cur == 0 and (up or down):
				cpu_level = (cpu_level + (1 if down else 2)) % 3
				audio.sfx("ui_move")
			if ok:
				audio.sfx("ui_select")
				mode = "cpu" if modes_cur == 0 else "versus"
				go("select")
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"select":
			var n := _slot_total()
			if left or right:
				cur = (cur + (1 if right else n - 1)) % n
				audio.sfx("ui_move")
				hover_kick = 1.0
			if alt and mode in ["cpu", "versus"] and phase == 0 and pick[0] < 0 and not partner_pick:
				team_on = not team_on
				audio.sfx("ui_move")
				hover_kick = 1.0
			if ok:
				_select_confirm()
			if back:
				audio.sfx("ui_back")
				if partner_pick:
					if phase == 1:
						phase = 0
						pick2[0] = -1
					else:
						partner_pick = false
						phase = 1
						cur = pick[1]
						pick[1] = -1
				elif phase == 1:
					phase = 0
					cur = pick[0]
					pick[0] = -1
				else:
					go(_back_to())
		"arena":
			var n_ar := arenas.size() + arena_locked
			var r: int = idx.get("arena_row", 0)
			if r == 0:
				if left or right:
					arena_cur = (arena_cur + (1 if right else n_ar - 1)) % n_ar
					audio.sfx("ui_move")
				if down:
					if arena_cur + ARENA_PER < n_ar:
						arena_cur += ARENA_PER
						audio.sfx("ui_move")
					elif _has_cpu():
						idx["arena_row"] = 1
						audio.sfx("ui_move")
				if up and arena_cur >= ARENA_PER:
					arena_cur -= ARENA_PER
					audio.sfx("ui_move")
			else:
				if left or right:
					cpu_level = (cpu_level + (1 if right else 2)) % 3
					audio.sfx("ui_move")
				if up:
					idx["arena_row"] = 0
					audio.sfx("ui_move")
			if alt and arena_cur < arenas.size():   # alterna hora do dia/clima da arena selecionada
				var vo: Array = Stage3D.variant_options(String(arenas[arena_cur]["id"]))
				if vo.size() > 1:
					var aid := String(arenas[arena_cur]["id"])
					arena_var[aid] = (int(arena_var.get(aid, 0)) + 1) % vo.size()
					audio.sfx("ui_move")
			if ok:
				if arena_cur < arenas.size():
					audio.sfx("ui_select")
					go("versus")
				else:
					audio.sfx("ui_back")
			if back:
				audio.sfx("ui_back")
				go("select")
				phase = 1
		"versus":
			if ok:
				_launch()
			if back:
				audio.sfx("ui_back")
				go("arena")
		"gallery":
			if alt:
				_gal_tab_set((gal_tab + 1) % GAL_TABS.size())
			match gal_tab:
				0, 1:
					if left or right:
						cur = (cur + (1 if right else roster.size() - 1)) % roster.size()
						audio.sfx("ui_move")
					if gal_tab == 1 and (up or down):
						gal_clip = (gal_clip + (1 if down else CLIP_LIST.size() - 1)) % CLIP_LIST.size()
						audio.sfx("ui_move")
				2:
					if left or right:
						art_cur = (art_cur + (1 if right else arenas.size() - 1)) % arenas.size()
						audio.sfx("ui_move")
				3:
					if left or right:
						art_cur = (art_cur + (1 if right else arts.size() - 1)) % arts.size()
						audio.sfx("ui_move")
			if back:
				audio.sfx("ui_back")
				go(_back_to())
		"options":
			var rows2 := _opt_rows(opt_tab)
			if alt:
				_opt_tab_set((opt_tab + 1) % OPT_TABS.size())
			if rows2.size() > 0:
				if up or down:
					opt_row = (opt_row + (1 if down else rows2.size() - 1)) % rows2.size()
					audio.sfx("ui_move")
				if left or right or ok:
					_option_change(opt_tab, opt_row, 1 if (right or ok) else -1, -1.0)
			else:
				if left:
					_opt_tab_set((opt_tab + OPT_TABS.size() - 1) % OPT_TABS.size())
				if right:
					_opt_tab_set((opt_tab + 1) % OPT_TABS.size())
			if back:
				audio.sfx("ui_back")
				go(_back_to())


func _title_go() -> void:
	if title_go:
		return
	title_go = true
	audio.sfx("ui_select")
	go(_back_to())


## Navegação da aba Controles: cursor entre ações/jogadores, OK captura a próxima tecla. true = tratou o comando.
func _remap_nav(up: bool, down: bool, left: bool, right: bool, ok: bool, back: bool, alt: bool) -> bool:
	var n := InputSetup.BINDABLE.size()
	if up or down:
		rm_row = (rm_row + (1 if down else n)) % (n + 1)
		rm_msg = ""
		audio.sfx("ui_move")
		return true
	if (left or right) and rm_row < n:
		rm_col = (rm_col + (1 if right else 2)) % 3
		audio.sfx("ui_move")
		return true
	if ok:
		if rm_row == n:
			InputSetup.reset_keys()
			InputSetup.reset_pad()
			rm_msg = "Teclas e botões restaurados para o padrão."
			audio.sfx("ui_select")
		elif rm_col == 2 and not (String(InputSetup.BINDABLE[rm_row][0]) in InputSetup.PAD_BINDABLE):
			rm_msg = "Esta ação não é remapeável no controle (movimento usa o direcional/analógico)."
			audio.sfx("ui_back")
		else:
			rm_wait = true
			rm_msg = ""
			audio.sfx("ui_select")
		return true
	return false   # alt (Tab) troca de categoria e voltar sai, pelo fluxo normal


func _unhandled_input(ev: InputEvent) -> void:
	if rm_wait and rm_col == 2:
		var pcode := -1
		if ev is InputEventJoypadButton and ev.pressed:
			pcode = int((ev as InputEventJoypadButton).button_index)
		elif ev is InputEventJoypadMotion and int((ev as InputEventJoypadMotion).axis) in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and absf((ev as InputEventJoypadMotion).axis_value) > 0.7:
			pcode = 1000 + int((ev as InputEventJoypadMotion).axis)
		var cancel: bool = ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).physical_keycode == KEY_ESCAPE
		if pcode >= 0 or cancel:
			get_viewport().set_input_as_handled()
			rm_wait = false
			rm_block = Engine.get_process_frames()
			if cancel:
				rm_msg = "Cancelado."
			elif InputSetup.pad_rebind("p1_" + String(InputSetup.BINDABLE[rm_row][0]), pcode):
				rm_msg = "%s = %s (controle)" % [String(InputSetup.BINDABLE[rm_row][1]), InputSetup.pad_label(pcode)]
				audio.sfx("ui_select")
			else:
				rm_msg = "Esse botão é reservado (Start pausa; direcional move). Escolha outro."
		return
	if rm_wait and ev is InputEventKey and ev.pressed and not ev.echo:
		get_viewport().set_input_as_handled()
		rm_wait = false
		rm_block = Engine.get_process_frames()
		var kc: int = (ev as InputEventKey).physical_keycode
		if kc == KEY_ESCAPE:
			rm_msg = "Cancelado."
			return
		if kc in [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12, KEY_ENTER, KEY_TAB]:
			rm_msg = "Essa tecla é reservada. Escolha outra."
			return
		var act := ("p1_" if rm_col == 0 else "p2_") + String(InputSetup.BINDABLE[rm_row][0])
		InputSetup.rebind(act, kc)
		rm_msg = "%s = %s" % [String(InputSetup.BINDABLE[rm_row][1]), InputSetup.key_label(kc)]
		audio.sfx("ui_select")
		return
	if screen == "title" and pending == "" and tt > 0.6:
		if (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed):
			_title_go()


## Para onde o "Voltar" leva: modos abertos de um hub voltam ao hub; seleção de CPU/local volta a "modes".
func _back_to() -> String:
	if screen in ["echoes", "daily", "tournament", "select"]:
		if screen == "select" and mode in ["cpu", "versus"]:
			return "modes"
		return origin_hub
	return "main"


func _main_changed() -> void:
	hero_t = 0.0
	audio.sfx("ui_move")
	react = 1.0
	react_side = -react_side
	desc_t = 0.0


func _gal_tab_set(t: int) -> void:
	gal_tab = t
	art_cur = 0
	audio.sfx("ui_move")
	scr_t = 0.0


func _opt_tab_set(t: int) -> void:
	opt_tab = t
	opt_row = 0
	audio.sfx("ui_move")
	scr_t = 0.2


func _has_cpu() -> bool:
	return mode in ["cpu", "watch"]


func _act(a: String) -> void:
	audio.sfx("ui_select")
	if a in ["welcome_tut", "welcome_skip"]:
		welcome = false
		mark_welcomed()
		if a == "welcome_tut":
			_act("play_tutorial")
		return
	if a in ["play_echoes", "play_tower", "play_survival", "play_tournament", "play_daily"]:
		origin_hub = "cards_adv"
	elif a in ["play_tutorial", "play_trials", "play_training", "play_watch"]:
		origin_hub = "cards_train"
	else:
		origin_hub = "main"
	match a:
		"adv":
			cards_cur = 0
			go("cards_adv")
		"train":
			cards_cur = 0
			go("cards_train")
		"play":
			go("modes")
		"play_echoes":
			go("echoes")
		"play_daily":
			go("daily")
		"play_tournament":
			go("tournament")
		"profile":
			go("profile")
		"play_tower":
			mode = "tower"
			go("select")
		"play_survival":
			mode = "survival"
			go("select")
		"play_tutorial":
			mode = "tutorial"
			go("select")
		"play_trials":
			mode = "trials"
			go("select")
		"play_versus":
			mode = "versus"
			go("select")
		"play_training":
			mode = "training"
			go("select")
		"play_watch":
			mode = "watch"
			go("select")
		"gallery":
			go("gallery")
		"options":
			go("options")
		"quit":
			quit_game.emit()


func _select_confirm() -> void:
	if cur >= roster.size():
		audio.sfx("ui_back")
		return
	if partner_pick:
		_partner_confirm()
		return
	audio.sfx("ui_select")
	conf_t = 0.0
	conf_side = phase
	pick[phase] = cur
	if mode == "tower":
		start_tower.emit(String(roster[cur]["id"]))
		return
	if mode == "survival":
		start_survival.emit(String(roster[cur]["id"]))
		return
	if mode == "daily":
		var mine := String(roster[cur]["id"])
		var rids: Array = []
		for r in roster:
			rids.append(String(r["id"]))
		var ch := daily_ch if not daily_ch.is_empty() else _daily_today()
		start_fight.emit({"ids": [mine, DailyChallenge.opponent_for(ch, mine, rids)], "mode": "versus", "arena": String(ch["arena"]),
			"cpu": [-1, int(ch["cpu_level"])], "ui_mode": "daily", "pick": [cur, cur], "arena_idx": 0, "cpu_level": int(ch["cpu_level"]),
			"mutators": ch["mutators"], "daily": ch})
		return
	if mode == "tournament":
		if tour_players == 2 and phase == 0:
			phase = 1
			cur = mini(cur, roster.size() - 1)
			return
		if tour_players == 2 and pick[0] == pick[1]:
			audio.sfx("ui_back")   # os dois jogadores precisam de lutadores diferentes
			return
		var hs: Array = [String(roster[pick[0]]["id"])]
		if tour_players == 2:
			hs.append(String(roster[pick[1]]["id"]))
		var pool: Array = []
		for r in roster:
			pool.append(String(r["id"]))
		start_tournament.emit({"pool": pool, "humans": hs, "size": tour_size, "level": tour_level,
			"seed": int(Time.get_unix_time_from_system()) % 100000, "pick": [pick[0], pick[1]]})
		return
	if mode == "trials":
		var me2 := String(roster[cur]["id"])
		start_fight.emit({"ids": [me2, "dan" if me2 == "hethepheres" else "hethepheres"], "mode": "training", "arena": "cemetery", "cpu": [-1, -1],
			"ui_mode": "tutorial", "pick": [cur, cur], "arena_idx": 0, "cpu_level": cpu_level, "tutorial": true, "trials": true})
		return
	if mode == "tutorial":
		var me := String(roster[cur]["id"])
		start_fight.emit({"ids": [me, "dan" if me == "hethepheres" else "hethepheres"], "mode": "training", "arena": "cemetery", "cpu": [-1, -1],
			"ui_mode": "tutorial", "pick": [cur, cur], "arena_idx": 0, "cpu_level": cpu_level, "tutorial": true})
		return
	if phase == 0:
		phase = 1
		cur = mini(cur, roster.size() - 1)
	elif team_on and mode in ["cpu", "versus"]:
		partner_pick = true
		phase = 0
		cur = _first_free()
	else:
		idx["arena_row"] = 0
		go("arena")


## Primeiro lutador ainda não escolhido (para o cursor da etapa de parceiros).
func _first_free() -> int:
	for i in roster.size():
		if i != pick[0] and i != pick[1] and i != pick2[0] and i != pick2[1]:
			return i
	return 0


func _partner_confirm() -> void:
	var taken := [pick[0], pick[1], pick2[0], pick2[1]]
	if cur in taken:
		audio.sfx("ui_back")   # cada lutador só pode aparecer uma vez
		return
	audio.sfx("ui_select")
	conf_t = 0.0
	conf_side = phase
	pick2[phase] = cur
	if phase == 0 and mode == "versus":
		phase = 1
		cur = _first_free()
		return
	if mode == "cpu":
		var free: Array = []
		for i in roster.size():
			if not (i in [pick[0], pick[1], pick2[0]]):
				free.append(i)
		pick2[1] = int(free[randi() % free.size()])
	partner_pick = false
	phase = 1
	idx["arena_row"] = 0
	go("arena")


func _tour_toggle(fwd: bool) -> void:
	match tour_row:
		0:
			tour_size = 4 if tour_size == 8 else 8
		1:
			tour_level = (tour_level + (1 if fwd else 2)) % 3
		2:
			tour_players = 3 - tour_players
	audio.sfx("ui_move")
	hover_kick = 1.0


func _input_echo_toggle() -> void:
	match echo_row:
		0:
			echo_side = 1 - echo_side
		1:
			echo_alt = not echo_alt
		2:
			cpu_level = (cpu_level + 1) % 3
	audio.sfx("ui_move")


func _launch_echo() -> void:
	var e: Dictionary = echo_list[echo_cur]
	var f: Array = e["fighters"]
	var cfg := {
		"ids": [f[echo_side], f[1 - echo_side]],
		"mode": "versus",
		"arena": String(e["arena"]),
		"arena_name": String(e.get("place", "")).get_slice(" · ", 0),
		"cpu": [-1, cpu_level],
		"ui_mode": "cpu",
		"cpu_level": cpu_level,
		"echo": String(e["id"]),
		"echo_alt": echo_alt,
	}
	audio.sfx("ui_select")
	start_fight.emit(cfg)


func _variant_id(aid: String) -> String:
	var vo: Array = Stage3D.variant_options(aid)
	return String(vo[clampi(int(arena_var.get(aid, 0)), 0, vo.size() - 1)]["id"])


func _launch() -> void:
	var cfg := {
		"ids": [roster[pick[0]]["id"], roster[pick[1]]["id"]],
		"mode": "training" if mode == "training" else "versus",
		"arena": arenas[arena_cur]["id"],
		"arena_variant": _variant_id(String(arenas[arena_cur]["id"])),
		"cpu": [-1, -1],
		"ui_mode": mode,
		"pick": [pick[0], pick[1]],
		"arena_idx": arena_cur,
		"cpu_level": cpu_level,
	}
	if team_on and mode in ["cpu", "versus"] and pick2[0] >= 0 and pick2[1] >= 0:
		cfg["partners"] = [roster[pick2[0]]["id"], roster[pick2[1]]["id"]]
	match mode:
		"cpu":
			cfg["cpu"] = [-1, cpu_level]
		"watch":
			cfg["cpu"] = [cpu_level, cpu_level]
	audio.sfx("ui_select")
	start_fight.emit(cfg)


# ---------------------------------------------------------------- opções (dados)
func _pct(v: float, lo: float) -> float:
	return clampf((v - lo) / (0.0 - lo), 0.0, 1.0)


## Linhas da categoria de opções. kind: slider | toggle | choice. Só entram opções que de fato funcionam.
func _opt_rows(tab: int) -> Array:
	match tab:
		0:
			return [
				{"label": "Volume da música", "kind": "slider", "v": _pct(float(settings["music"]), -40.0), "text": "%d%%" % int(_pct(float(settings["music"]), -40.0) * 100.0), "desc": "Volume das trilhas de menu e de luta."},
				{"label": "Volume dos efeitos", "kind": "slider", "v": _pct(float(settings["sfx"]), -20.0), "text": "%d%%" % int(_pct(float(settings["sfx"]), -20.0) * 100.0), "desc": "Golpes, bloqueios, ultimates e sons de interface."},
				{"label": "Volume das vozes", "kind": "slider", "v": _pct(float(settings["voice"]), -30.0), "text": "%d%%" % int(_pct(float(settings["voice"]), -30.0) * 100.0), "desc": "Falas e dublagem dos lutadores (arquivos em Audio/Voice)."},
				{"label": "Volume do ambiente", "kind": "slider", "v": _pct(float(settings["ambient"]), -30.0), "text": ("MUDO" if float(settings["ambient"]) <= -30.0 else "%d%%" % int(_pct(float(settings["ambient"]), -30.0) * 100.0)), "desc": "Vento, chuva, mar e fogo das arenas. No mínimo, desliga."},
			]
		1:
			return [
				{"label": "Tela cheia", "kind": "toggle", "v": 1.0 if settings["fullscreen"] else 0.0, "text": "LIGADA" if settings["fullscreen"] else "DESLIGADA", "desc": "Alterna entre janela e tela cheia."},
				{"label": "Pós-processamento", "kind": "choice", "text": String(PostFx.NAMES[clampi(int(settings["post"]), 0, 2)]), "desc": "Brilho, cor e profundidade. Reduza em máquinas fracas."},
				{"label": "Qualidade dos cenários", "kind": "choice", "text": ["BAIXA", "MÉDIA", "ALTA"][clampi(int(settings["arena_q"]), 0, 2)], "desc": "Partículas e animação das arenas. Vale na próxima luta."},
				{"label": "Tamanho da janela", "kind": "choice", "text": "%d × %d" % [WIN_SIZES[clampi(int(settings["win_size"]), 0, WIN_SIZES.size() - 1)].x, WIN_SIZES[clampi(int(settings["win_size"]), 0, WIN_SIZES.size() - 1)].y], "desc": "Só no modo janela. Limitado ao tamanho da tela."},
			]
		3:
			return [
				{"label": "Dificuldade padrão da CPU", "kind": "choice", "text": String(FighterAI.LEVEL_NAMES[clampi(int(settings["cpu_default"]), 0, 2)]), "desc": "Nível inicial da IA ao escolher lutas contra a CPU."},
				{"label": "Dicas ao carregar", "kind": "toggle", "v": 1.0 if settings["tips"] else 0.0, "text": "LIGADAS" if settings["tips"] else "DESLIGADAS", "desc": "Mostra uma dica de jogo enquanto a luta carrega."},
				{"label": "Textos durante a luta", "kind": "choice", "text": _fight_text_name(), "desc": "MÍNIMO: só o essencial. REDUZIDO (padrão). COMPLETO: tudo."},
			]
		4:
			return [
				{"label": "Tremor de câmera", "kind": "choice", "text": _shake_name(), "desc": "Intensidade do tremor ao receber golpes e nas ultimates."},
				{"label": "Flashes de tela", "kind": "choice", "text": _flash_name(), "desc": "Intensidade dos clarões brancos em ultimates e golpes finais."},
				{"label": "Cores da barra de vida", "kind": "toggle", "v": 1.0 if settings["colorblind"] else 0.0, "text": "DALTONISMO" if settings["colorblind"] else "PADRÃO", "desc": "Azul, amarelo e magenta no lugar de verde e vermelho."},
			]
	return []


func _fight_text_name() -> String:
	return ["MÍNIMO", "REDUZIDO", "COMPLETO"][clampi(int(settings["fight_text"]), 0, 2)]


func _shake_name() -> String:
	var v := float(settings["shake"])
	return "DESLIGADO" if v <= 0.01 else ("REDUZIDO" if v < 0.99 else "NORMAL")


func _flash_name() -> String:
	var v := float(settings["flash"])
	return "DESLIGADOS" if v <= 0.01 else ("REDUZIDOS" if v < 0.99 else "NORMAIS")


func _cycle3(v: float, dir: int) -> float:
	var steps := [0.0, 0.5, 1.0]
	var k := 0
	for i in 3:
		if absf(float(steps[i]) - v) < 0.26:
			k = i
	return float(steps[(k + 3 + dir) % 3])


## frac >= 0: valor absoluto do slider (mouse); senão passo por `dir`.
func _option_change(tab: int, row: int, dir: int, frac: float) -> void:
	match tab:
		0:
			if row == 0:
				settings["music"] = -40.0 + 40.0 * frac if frac >= 0.0 else clampf(float(settings["music"]) + 4.0 * dir, -40.0, 0.0)
			elif row == 1:
				settings["sfx"] = -20.0 + 20.0 * frac if frac >= 0.0 else clampf(float(settings["sfx"]) + 2.0 * dir, -20.0, 0.0)
			elif row == 2:
				settings["voice"] = -30.0 + 30.0 * frac if frac >= 0.0 else clampf(float(settings["voice"]) + 3.0 * dir, -30.0, 0.0)
			else:
				settings["ambient"] = -30.0 + 30.0 * frac if frac >= 0.0 else clampf(float(settings["ambient"]) + 3.0 * dir, -30.0, 0.0)
		1:
			if row == 0:
				settings["fullscreen"] = not settings["fullscreen"]
			elif row == 2:
				settings["arena_q"] = (int(settings["arena_q"]) + 3 + dir) % 3
			elif row == 3:
				settings["win_size"] = (int(settings["win_size"]) + WIN_SIZES.size() + dir) % WIN_SIZES.size()
			else:
				settings["post"] = (int(settings["post"]) + 3 + dir) % 3
				if arena != null and arena.has_node("PostFx"):
					var old: Node = arena.get_node("PostFx")
					arena.remove_child(old)
					old.free()
				_reinstall_post()
		3:
			if row == 0:
				settings["cpu_default"] = (int(settings["cpu_default"]) + 3 + dir) % 3
				cpu_level = int(settings["cpu_default"])
			elif row == 1:
				settings["tips"] = not settings["tips"]
			else:
				settings["fight_text"] = (int(settings["fight_text"]) + 3 + dir) % 3
		4:
			if row == 0:
				settings["shake"] = _cycle3(float(settings["shake"]), dir)
			elif row == 1:
				settings["flash"] = _cycle3(float(settings["flash"]), dir)
			else:
				settings["colorblind"] = not settings["colorblind"]
	if frac < 0.0 or int(frac * 100.0) % 4 == 0:
		audio.sfx("ui_move")
	_apply_settings()
	_save_settings()


# ---------------------------------------------------------------- mouse
func _gui(ev: InputEvent) -> void:
	if pending != "":
		return
	var pos := Vector2.ZERO
	if ev is InputEventMouseMotion or ev is InputEventMouseButton:
		pos = ev.position - UiFit.offset(ui.get_viewport_rect().size)
	if ev is InputEventMouseButton and not ev.pressed:
		drag_opt = -1
	if ev is InputEventMouseMotion and drag_opt >= 0 and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		for h in rects:
			if String(h["act"]) == "optv:%d" % drag_opt:
				_option_change(opt_tab, drag_opt, 0, clampf((pos.x - (h["r"] as Rect2).position.x - 8.0) / maxf((h["r"] as Rect2).size.x - 16.0, 1.0), 0.0, 1.0))
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var wd := 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if screen == "select":
			cur = (cur + wd + _slot_total()) % _slot_total()
		return
	if ev is InputEventMouseMotion or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		for h in rects:
			if (h["r"] as Rect2).has_point(pos):
				var click: bool = ev is InputEventMouseButton
				_mouse_hit(String(h["act"]), click, pos, h["r"])
				return


func _mouse_hit(act: String, click: bool, pos: Vector2, r: Rect2) -> void:
	var p := act.split(":")
	match p[0]:
		"main":
			var i := int(p[1])
			if idx.get("main", 0) != i:
				idx["main"] = i
				_main_changed()
			if click:
				_act(String(HUB[i]["act"]))
		"card":
			var ci := int(p[1])
			if cards_cur != ci:
				cards_cur = ci
				hero_t = 0.0
				audio.sfx("ui_move")
			if click:
				_act(String(CARDS[screen.substr(6)]["cards"][ci]["act"]))
		"tour_row":
			var tr := int(p[1])
			if tour_row != tr:
				tour_row = tr
				audio.sfx("ui_move")
			if click:
				if tr == 3:
					mode = "tournament"
					go("select")
				else:
					_tour_toggle(true)
		"echo_row":
			var er := int(p[1])
			if echo_row != er:
				echo_row = er
				audio.sfx("ui_move")
			if click:
				if er == 3 and not echo_list.is_empty():
					_launch_echo()
				else:
					_input_echo_toggle()
		"mode":
			var i := int(p[1])
			if modes_cur != i:
				modes_cur = i
				audio.sfx("ui_move")
				hover_kick = 1.0
			if click:
				audio.sfx("ui_select")
				mode = "cpu" if i == 0 else "versus"
				go("select")
		"lvl":
			if click:
				cpu_level = int(p[1])
				audio.sfx("ui_move")
		"slot":
			var i := int(p[1])
			if cur != i:
				cur = i
				audio.sfx("ui_move")
				hover_kick = 1.0
			if click:
				_select_confirm()
		"arena":
			var i := int(p[1])
			arena_cur = i
			idx["arena_row"] = 0
			if click and i < arenas.size():
				audio.sfx("ui_select")
				go("versus")
		"fight":
			if click:
				_launch()
		"galtab":
			if click and gal_tab != int(p[1]):
				_gal_tab_set(int(p[1]))
		"gal":
			if click:
				cur = int(p[1])
				audio.sfx("ui_move")
		"clip":
			if click:
				gal_clip = int(p[1])
				audio.sfx("ui_move")
		"art":
			if click:
				art_cur = int(p[1])
				audio.sfx("ui_move")
		"cat":
			if click and opt_tab != int(p[1]):
				_opt_tab_set(int(p[1]))
		"opt":
			var i := int(p[1])
			opt_row = i
			if click:
				_option_change(opt_tab, i, 1, -1.0)
		"optv":
			var i := int(p[1])
			opt_row = i
			if click:
				drag_opt = i
				_option_change(opt_tab, i, 0, clampf((pos.x - r.position.x - 8.0) / maxf(r.size.x - 16.0, 1.0), 0.0, 1.0))
		"welcome_tut", "welcome_skip":
			if welcome:
				welcome_sel = 0 if String(p[0]) == "welcome_tut" else 1
				if click:
					_act(String(p[0]))
		"back":
			if click and not welcome:
				audio.sfx("ui_back")
				match screen:
					"select":
						go(_back_to())
					"arena":
						go("select")
					"versus":
						go("arena")
					"modes":
						go(_back_to())
					_:
						go(_back_to())


# ---------------------------------------------------------------- 3D
func _show(id: String, side: int, pos: Vector3, face: int, clip := "idle", scale := 1.0) -> void:
	var sf = shows["%s_%d" % [id, side]]
	sf.visible = true
	sf.position = pos
	sf.scale = Vector3.ONE * scale
	sf.cm.face(face)
	sf.clip = clip


func _rid(id: String, fallback: int) -> String:
	for r in roster:
		if r["id"] == id:
			return id
	return String(roster[clampi(fallback, 0, roster.size() - 1)]["id"])


const FLAT_SCREENS := ["title", "main", "cards_adv", "cards_train", "options", "profile", "daily", "echoes", "tournament"]


func _layout3d(snap: bool) -> void:
	for k in shows:
		shows[k].visible = false
	if arena != null:
		arena.visible = not (screen in FLAT_SCREENS)
	var tgt_pos := Vector3(0, 1.5, 7.5)
	var tgt_look := Vector3(0, 1.4, 0)
	var fov := 32.0
	match screen:
		"title", "main", "cards_adv", "cards_train", "options", "profile", "daily", "echoes", "tournament":
			pass   # fundo 2D procedural (MenuBackdrop): sem personagens nem cenário 3D
		"modes":
			var ida := _rid("trinity", 0)
			var idb := _rid("hethepheres", roster.size() - 1)
			var sel: int = idx.get("main", 0)
			_show(ida, 0, Vector3(-1.5, 0, 0), 1, "idle")
			_show(idb, 1, Vector3(1.5, 0, 0), -1, "idle")
			# reação discreta ao trocar de opção: os dois lutadores giram o tronco para o lado da escolha
			shows["%s_0" % ida].rotation.y = sin(react * PI) * 0.22 * react_side
			shows["%s_1" % idb].rotation.y = -sin(react * PI) * 0.22 * react_side
			var a := tt * 0.15
			tgt_pos = Vector3(sin(a) * 1.4, 1.5 + sin(a * 0.7) * 0.1, 7.2 - react * 0.25)
			tgt_look = Vector3(0, 1.3, 0)
			if screen == "main":
				tgt_look.x = -1.0 + float(sel - 3) * 0.05
				tgt_pos.x -= 1.0
			else:
				tgt_pos = Vector3(sin(a) * 0.8, 1.35, 6.0)
				tgt_look = Vector3(0, 1.25, 0)
				fov = 30.0
		"select":
			var a0: int = pick[0] if pick[0] >= 0 else (cur if phase == 0 else 0)
			var a1: int = pick[1] if pick[1] >= 0 else (cur if phase == 1 else -1)
			var pv0: bool = pick[0] >= 0
			var pv1: bool = pick[1] >= 0
			if partner_pick:   # na etapa de parceiros o modelo mostrado é o candidato sob o cursor
				if phase == 0:
					a0 = cur
					pv0 = false
				else:
					a1 = cur
					pv1 = false
			if a0 >= 0 and a0 < roster.size():
				_show(roster[a0]["id"], 0, Vector3(-0.85, 0, 0), 1, "intro" if pv0 else "idle")
			if a1 >= 0 and a1 < roster.size():
				_show(roster[a1]["id"], 1, Vector3(0.85, 0, 0), -1, "intro" if pv1 else "idle")
			var kick := hover_kick * 0.35
			var pcx := (-0.35 if phase == 0 else 0.35) * (1.0 if pick[1 - phase] < 0 else 0.5)
			tgt_pos = Vector3(sin(tt * 0.2) * 0.4 + pcx, 1.25, 5.1 - kick - (0.5 if conf_t < 0.9 else 0.0))
			tgt_look = Vector3(pcx * 0.6, 0.82, 0)
			fov = 34.0
		"arena":
			tgt_pos = Vector3(sin(tt * 0.25) * 2.5, 2.2, 10.5)
			tgt_look = Vector3(0, 1.8, 0)
			fov = 40.0
		"versus":
			var va: int = pick[0]
			var vb: int = pick[1]
			var k := MenuKit.ease_out(scr_t / 1.4)
			if va >= 0 and vb >= 0:
				_show(roster[va]["id"], 0, Vector3(-1.25 - (1.0 - k) * 1.6, 0, 0), 1, "intro")
				_show(roster[vb]["id"], 1, Vector3(1.25 + (1.0 - k) * 1.6, 0, 0), -1, "intro")
			tgt_pos = Vector3(sin(scr_t * 0.45) * 0.6, 0.85 + (1.0 - k) * 0.5, 5.2 - k * 0.5)
			tgt_look = Vector3(0, 1.15, 0)
			fov = 36.0
		"gallery":
			if gal_tab <= 1:
				var id: String = roster[cur]["id"]
				if not gal_freeze:
					gal_spin += get_process_delta_time() * 0.35
				_show(id, 0, Vector3(0.0, 0, 0), 1, CLIP_LIST[gal_clip] if gal_tab == 1 else "idle")
				var sf = shows["%s_0" % id]
				sf.rotation.y = (sin(gal_spin) * 0.9) if not gal_freeze else gal_spin
				tgt_pos = Vector3(0, 1.4, 4.4)
				tgt_look = Vector3(0, 1.15, 0)
				fov = 34.0
			else:
				tgt_pos = Vector3(sin(tt * 0.2) * 2.0, 2.0, 10.0)
				tgt_look = Vector3(0, 1.6, 0)
				fov = 40.0
	for k in shows:
		if screen not in ["gallery", "main", "modes"]:
			shows[k].rotation.y = 0.0
	if snap:
		cam.position = tgt_pos
	cam.position = cam.position.lerp(tgt_pos, 0.06 if screen != "versus" else 0.04)
	fov_d = lerpf(fov_d, fov - hover_kick * 1.6, 0.08)
	cam.fov = UiFit.fit_fov(fov_d, get_viewport().get_visible_rect().size) if is_inside_tree() else fov_d
	cam.look_at(tgt_look, Vector3.UP)


# ---------------------------------------------------------------- 2D: base
func _panel(r: Rect2, sel := false, a := 0.86, accent := GOLD) -> void:
	MenuKit.panel(ui, r, sel, a, accent)


func _keycap(label: String, p: Vector2, col := Color(1, 0.95, 0.8)) -> float:
	return MenuKit.keycap(ui, label, p, col)


func _text_fit(s: String, p: Vector2, size: int, col: Color, w: float, al := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, min_size := 16) -> void:
	MenuKit.text_fit(ui, s, p, size, col, w, al, font, min_size)


func _text(s: String, p: Vector2, size: int, col := Color(1, 1, 1), w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> void:
	MenuKit.text(ui, s, p, size, col, w, al, font)


func _hints(items: Array) -> void:
	MenuKit.hints(ui, items, pad_on)


func _back_button(k: float) -> void:
	var a := clampf(k, 0.0, 1.0)
	var r := Rect2(40, 666, 150, 38)
	rects.append({"r": r, "act": "back"})
	var hot := _fa("back_hot", 1.0 if r.has_point(ui.get_local_mouse_position() - UiFit.offset(ui.get_viewport_rect().size)) else 0.0, get_process_delta_time(), 8.0)
	_text("◄", Vector2(44, 694), 22, Color(MenuKit.GOLD, a), 24, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text("VOLTAR", Vector2(72, 694), 20, Color(1, 0.95, 0.8, (0.55 + 0.4 * hot) * a), 120, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))


func _draw_welcome() -> void:
	ui.draw_rect(MenuKit.FULLR, Color(0.01, 0.0, 0.03, 0.78))
	var r := Rect2(300, 190, 680, 340)
	MenuKit.panel(ui, r, true, 0.98)
	MenuKit.spaced(ui, "BEM-VINDO A VERDEN", Vector2(340, 248), 17, MenuKit.GOLD, 3.0, Fonts.label(true))
	ui.draw_string(Fonts.title(800), Vector2(338, 312), "Primeira vez por aqui?", HORIZONTAL_ALIGNMENT_LEFT, 600, 44, Color(1, 0.96, 0.85))
	ui.draw_string(Fonts.label(), Vector2(340, 352), "O tutorial leva poucos minutos e ensina movimento, bloqueio,", HORIZONTAL_ALIGNMENT_LEFT, 600, 20, Color(0.82, 0.8, 0.88))
	ui.draw_string(Fonts.label(), Vector2(340, 378), "esquiva e ultimate com um boneco de treino.", HORIZONTAL_ALIGNMENT_LEFT, 600, 20, Color(0.82, 0.8, 0.88))
	var labels := ["FAZER O TUTORIAL", "IR AO MENU"]
	for i in 2:
		var br := Rect2(340 + i * 300, 430, 280, 54)
		if i == welcome_sel:
			MenuKit.plate(ui, br, 1.0)
		else:
			ui.draw_rect(br, Color(0.06, 0.05, 0.1, 0.8))
			ui.draw_rect(br, Color(MenuKit.GOLD, 0.3), false, 1.0)
		ui.draw_string(Fonts.title(700), Vector2(br.position.x, br.position.y + 35), labels[i], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 20, Color(1, 0.95, 0.8) if i == welcome_sel else Color(0.72, 0.7, 0.78))
		rects.append({"r": br, "act": "welcome_tut" if i == 0 else "welcome_skip"})


func _draw_ui() -> void:
	rects.clear()
	if welcome:
		_draw_ui_inner()
		rects.clear()
		_draw_welcome()
		return
	_draw_ui_inner()


func _draw_ui_inner() -> void:
	if ui.is_inside_tree():
		ui.draw_set_transform(UiFit.offset(ui.get_viewport_rect().size), 0.0, Vector2.ONE)
	match screen:
		"title":
			_draw_title()
		"main":
			_draw_main()
		"cards_adv", "cards_train":
			_draw_cards()
		"modes":
			_draw_modes()
		"echoes":
			_draw_echoes()
		"daily":
			_draw_daily()
		"tournament":
			_draw_tournament()
		"profile":
			_draw_profile()
		"select":
			_draw_select()
		"arena":
			_draw_arena()
		"versus":
			_draw_versus()
		"gallery":
			_draw_gallery()
		"options":
			_draw_options()
	MenuKit.embers(ui, tt, Rect2(-200, 0, 1680, 720), 34 if screen in ["title", "main", "modes", "options", "cards_adv", "cards_train"] else 18, 1.0)
	_draw_status_bar()
	MenuKit.sweep(ui, trans, tt, pending == "")


## Relógio, versão e atalhos globais (secundários).
func _draw_status_bar() -> void:
	var t := Time.get_time_dict_from_system()
	var clock := "%02d:%02d" % [t["hour"], t["minute"]]
	var a := 0.7 * clampf(scr_t * 2.0, 0.0, 1.0)
	var blink := clock if int(tt * 1.0) % 2 == 0 else clock.replace(":", " ")
	_text(blink, Vector2(0, 38), 22, Color(MenuKit.GOLD, a), 1252, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	_text(VERSION_TAG, Vector2(0, 58), 14, Color(0.8, 0.78, 0.86, a * 0.8), 1252, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label())


# ---------------------------------------------------------------- 2D: menu principal
func _draw_title() -> void:
	var dt := get_process_delta_time()
	MenuBackdrop.draw(ui, tt, Color(0.85, 0.25, 0.32), "", 0.0, Vector2(640, 215), 1.15, 0.85)
	for gi in 20:   # sombra de baixo para cima: o logo e o convite ficam legíveis sobre a cena
		var gy := 720.0 - gi * 20.0
		ui.draw_rect(Rect2(-4000, gy, 9280, 20), Color(0.02, 0.01, 0.05, 0.52 * pow(1.0 - float(gi) / 20.0, 1.6)))
	MenuKit.vignette(ui, 0.8)
	var lt: Texture2D = MenuKit.tex("res://Assets/UI/logo_verden.png")
	var la := MenuKit.ease_out(scr_t * 0.8)
	if lt != null:
		var w := 720.0 * (0.94 + 0.06 * la)
		var h := w * float(lt.get_height()) / float(lt.get_width())
		var r := Rect2(640.0 - w * 0.5, 190.0 - h * 0.5 - (1.0 - la) * 16.0, w, h)
		var br := 0.93 + 0.07 * sin(tt * 1.3)
		ui.draw_texture_rect(lt, r, false, Color(br, br, br, la))
		var sw := fmod(tt * 0.3, 2.4) - 0.7
		if sw > 0.0 and sw < 1.0:
			ui.draw_rect(Rect2(r.position.x + r.size.x * sw - 22.0, r.position.y + r.size.y * 0.3, 44.0, r.size.y * 0.35), Color(MenuKit.GOLD_HI, 0.05 * la * sin(sw * PI)))
	else:
		MenuKit.logo(ui, Vector2(300, 220), 150, tt, la)
	var pa := clampf(scr_t - 1.0, 0.0, 1.0)
	var pulse := 0.55 + 0.45 * sin(tt * 3.2)
	MenuKit.divider(ui, 640, 536, 260.0 * pa, pa)
	MenuKit.spaced(ui, "PRESSIONE QUALQUER TECLA", Vector2(0, 584), 22, Color(MenuKit.GOLD_HI, pa * pulse), 4.0, Fonts.label(true), 1280.0)
	MenuKit.divider(ui, 640, 604, 260.0 * pa, pa)
	_text(VERSION_TAG, Vector2(0, 700), 14, Color(0.8, 0.78, 0.86, 0.6 * pa), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
	rects.append({"r": Rect2(-4000, -4000, 9280, 8720), "act": "title"})


# ---------------------------------------------------------------- 2D: menu principal (hub)
func _draw_main() -> void:
	var dt := get_process_delta_time()
	var sel: int = idx.get("main", 0)
	var cat: Dictionary = HUB[sel]
	var acc := MenuKit.accent(String(cat["hero"]))
	MenuBackdrop.draw(ui, tt, acc, String(cat["icon"]) if String(cat["icon"]) != "door" else "", maxf(0.0, 1.0 - hero_t * 1.6), Vector2(930, 300), 0.9)
	for gi in 28:   # sombra à esquerda (texto) e embaixo (faixa de categorias)
		ui.draw_rect(Rect2(-4000, -4000, 4000 + 30 + gi * 20.0, 8720), Color(0.02, 0.01, 0.05, 0.62 * pow(1.0 - float(gi) / 28.0, 2.0)))
	for gi in 12:
		ui.draw_rect(Rect2(-4000, 560.0 + gi * 13.0, 9280, 13), Color(0.02, 0.01, 0.05, 0.12 + 0.05 * gi))
	MenuKit.vignette(ui, 0.55)
	var la := MenuKit.ease_out(scr_t * 1.4)
	# marca pequena no canto
	var lt: Texture2D = MenuKit.tex("res://Assets/UI/logo_verden.png")
	if lt != null:
		var lw := 210.0
		ui.draw_texture_rect(lt, Rect2(48, 26 - (1.0 - la) * 14.0, lw, lw * float(lt.get_height()) / float(lt.get_width())), false, Color(1, 1, 1, la))
	# bloco de texto da categoria (reanima ao trocar)
	var ck := MenuKit.ease_out(clampf(hero_t * 2.6, 0.0, 1.0))
	var tx := 64.0 - (1.0 - ck) * 36.0
	MenuKit.spaced(ui, "%02d / %02d  ·  %s" % [sel + 1, HUB.size(), String(cat["tag"]).to_upper()], Vector2(tx, 170), 17, Color(acc, 0.95 * ck), 2.5, Fonts.label(true))
	_text_fit(String(cat["name"]), Vector2(tx - 2, 252), 84, Color(1, 0.95, 0.8, ck), 560, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(900), 44)
	ui.draw_rect(Rect2(tx, 272, 300.0 * ck, 3), Color(acc, ck))
	ui.draw_rect(Rect2(tx + 300.0 * ck, 272, 10, 3), Color(1, 1, 1, ck * 0.8))
	MenuKit.para(ui, String(cat["txt"]), Vector2(tx, 316), 470, 20, Color(0.92, 0.9, 0.96, 0.95 * ck), 26.0, Fonts.label(), 4)
	var items: Array = cat["items"]
	for i in items.size():
		var ik := MenuKit.stagger(hero_t - 0.15, i, 0.06, 0.35)
		var iy := 412.0 + i * 30.0
		var dx := tx + 4.0 - (1.0 - ik) * 20.0
		ui.draw_colored_polygon(PackedVector2Array([Vector2(dx, iy - 6), Vector2(dx + 6, iy - 12), Vector2(dx + 12, iy - 6), Vector2(dx + 6, iy)]), Color(acc, 0.9 * ik))
		_text(String(items[i]), Vector2(dx + 24, iy), 21, Color(0.96, 0.94, 0.9, ik), 440, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	# faixa de categorias
	var n := HUB.size()
	for i in n:
		var quit_tab := i == n - 1
		var tw := 108.0 if quit_tab else 166.0
		var tx0 := 64.0 + i * 174.0
		var k := MenuKit.stagger(scr_t - 0.2, i, 0.06, 0.5)
		var f := _fa("t%d" % i, 1.0 if i == sel else 0.0, dt, 9.0)
		var ty := 612.0 + (1.0 - k) * 40.0 - f * 8.0
		var r := Rect2(tx0, ty, tw, 58.0)
		rects.append({"r": Rect2(tx0, 604.0, tw, 66.0), "act": "main:%d" % i})
		var ac := MenuKit.accent(String(HUB[i]["hero"]))
		ui.draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.35 * k))
		ui.draw_rect(r, Color(0.05, 0.03, 0.09, (0.82 + 0.1 * f) * k))
		ui.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y)), Color(ac, 0.22 * f * k))
		ui.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0 + f * 2.0), Color(ac if i == sel else MenuKit.GOLD, (0.95 if i == sel else 0.35) * k))
		ui.draw_rect(r, Color(MenuKit.GOLD, (0.25 + 0.6 * f) * k), false, 1.0)
		var icol := Color(1, 0.92, 0.7).lerp(Color(0.7, 0.66, 0.74), 1.0 - f)
		icol.a = k
		MenuIcons.draw(ui, String(HUB[i]["icon"]), Vector2(r.position.x + 25, r.position.y + 30), 24.0 + f * 3.0, icol, 2.0)
		var lcol := Color(1, 0.95, 0.8).lerp(Color(0.74, 0.7, 0.78), 1.0 - f)
		lcol.a = k
		_text_fit(String(HUB[i]["name"]), Vector2(r.position.x + 48, r.position.y + 37), 19, lcol, tw - 54, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800), 12)
	# chip do perfil
	if prof != null:
		var lp: Array = prof.level_progress()
		var pk := clampf(scr_t * 2.0 - 0.5, 0.0, 1.0)
		var cr := Rect2(1018, 74, 214, 40)
		ui.draw_rect(cr, Color(0.03, 0.02, 0.07, 0.75 * pk))
		ui.draw_rect(cr, Color(MenuKit.GOLD, 0.45 * pk), false, 1.0)
		_text("NÍVEL %d  ·  %s" % [prof.level(), String(prof.title()).to_upper()], Vector2(cr.position.x + 10, cr.position.y + 19), 15, Color(1, 0.95, 0.8, pk), cr.size.x - 16, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		ui.draw_rect(Rect2(cr.position.x + 10, cr.position.y + 27, cr.size.x - 20, 5), Color(0.2, 0.16, 0.26, pk))
		ui.draw_rect(Rect2(cr.position.x + 10, cr.position.y + 27, (cr.size.x - 20) * float(lp[0]) / maxf(1.0, float(lp[1])), 5), Color(MenuKit.GOLD, pk))
	_hints([["◄ ►", "categoria", "D-pad"], ["Enter", "entrar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- 2D: sub-telas de cartões (Aventuras / Treino)
func _draw_cards() -> void:
	var dt := get_process_delta_time()
	var set: Dictionary = CARDS[screen.substr(6)]
	var cards: Array = set["cards"]
	var cur_hero := String(cards[cards_cur]["hero"])
	MenuBackdrop.draw(ui, tt, MenuKit.accent(cur_hero), "tower" if screen == "cards_adv" else "dummy", maxf(0.0, 1.0 - hero_t * 1.6), Vector2(640, 330), 0.95, 0.6)
	MenuKit.vignette(ui, 0.6)
	MenuKit.header(ui, String(set["title"]), String(set["sub"]), MenuKit.ease_out(scr_t * 2.0))
	_back_button(scr_t * 2.0)
	var n := cards.size()
	var cw := 268.0 if n == 4 else 330.0
	var gap := 22.0 if n == 4 else 30.0
	var x0 := (1280.0 - (n * cw + (n - 1) * gap)) * 0.5
	for i in n:
		var c: Dictionary = cards[i]
		var k := MenuKit.stagger(scr_t - 0.1, i, 0.09, 0.5)
		var f := _fa("cd%d" % i, 1.0 if i == cards_cur else 0.0, dt, 8.0)
		var r := Rect2(x0 + i * (cw + gap) - f * 6.0, 150.0 + (1.0 - k) * 60.0 - f * 12.0, cw + f * 12.0, 430.0 + f * 12.0)
		rects.append({"r": Rect2(x0 + i * (cw + gap), 150.0, cw, 430.0), "act": "card:%d" % i})
		var ac := MenuKit.accent(String(c["hero"]))
		var ay := MenuKit.art_card(ui, r, portraits.get(String(c["hero"])), ac, k * (0.7 + 0.3 * f), 230.0)
		_text_fit(String(c["name"]), Vector2(r.position.x + 20, ay + 40), 27, Color(1, 0.95, 0.8, k), r.size.x - 36, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800), 17)
		_text(String(c["tag"]).to_upper(), Vector2(r.position.x + 22, ay + 64), 15, Color(ac, k), r.size.x - 36, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		MenuKit.para(ui, String(c["txt"]), Vector2(r.position.x + 22, ay + 94), r.size.x - 44, 17, Color(0.88, 0.86, 0.92, k), 21.0, Fonts.label(), 5)
		if i == cards_cur:
			_text("ENTER ►", Vector2(r.position.x, r.end.y - 20), 17, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), r.size.x - 22, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	_hints([["◄ ►", "escolher", "D-pad"], ["Enter", "entrar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- 2D: modos (JOGAR)
func _draw_modes() -> void:
	MenuKit.vignette(ui, 0.55)
	ui.draw_rect(MenuKit.FULLR, Color(0.02, 0.01, 0.05, 0.38))
	MenuKit.header(ui, "ESCOLHA O COMBATE", "JOGAR", MenuKit.ease_out(scr_t * 2.0))
	_back_button(scr_t * 2.0)
	var dt := get_process_delta_time()
	var cards := [
		{"title": "CONTRA A CPU", "sub": "Desafie a inteligência artificial", "txt": "Enfrente um adversário controlado pela IA. Escolha a dificuldade: o jogo lê seus golpes e reage ao seu estilo.", "keys": "Jogador 1: teclado ou controle"},
		{"title": "COMBATE LOCAL", "sub": "Dois jogadores", "txt": "Duelo no mesmo teclado ou com controle. Cada jogador tem seu próprio conjunto de comandos e medidor de Vestígio.", "keys": "P1: WASD + J K L I U O   ·   P2: setas + , . / ; ' ]"},
	]
	for i in 2:
		var k := MenuKit.stagger(scr_t - 0.15, i, 0.12, 0.55)
		var f := _fa("c%d" % i, 1.0 if modes_cur == i else 0.0, dt, 8.0)
		var w := 460.0 + f * 16.0
		var h := 400.0 + f * 12.0
		var x := 160.0 + i * 500.0 - f * 8.0
		var y := 170.0 + (1.0 - k) * 60.0 - f * 6.0
		var r := Rect2(x, y, w, h)
		rects.append({"r": Rect2(160.0 + i * 500.0, 170, 460, 400), "act": "mode:%d" % i})
		_panel(r, modes_cur == i, 0.94 * k)
		# composição visual: cenário + retratos dos lutadores
		var img := Rect2(r.position.x + 8, r.position.y + 8, w - 16, 170)
		var pv: Texture2D = portraits.get("arena_cemetery")
		if pv != null:
			ui.draw_texture_rect(pv, img, false, Color(1, 1, 1, (0.55 + 0.35 * f) * k))
		ui.draw_rect(Rect2(img.position.x, img.end.y - 60, img.size.x, 60), Color(0.03, 0.02, 0.06, 0.65 * k))
		var ida := _rid("trinity", 0)
		var idb := _rid("hethepheres", roster.size() - 1) if i == 0 else _rid("dan", 1)
		var ta: Texture2D = portraits.get(ida)
		var tb: Texture2D = portraits.get(idb)
		if ta != null:
			ui.draw_texture_rect(ta, Rect2(img.position.x + 24, img.position.y + 12, 120, 146), false, Color(1, 1, 1, k))
		if tb != null:
			ui.draw_texture_rect(tb, Rect2(img.end.x - 144, img.position.y + 12, 120, 146), false, Color(1, 1, 1, k * (0.55 if i == 0 else 1.0)))
		if i == 0:
			_text("CPU", Vector2(img.end.x - 144, img.position.y + 90), 34, Color(0.9, 0.3, 0.3, 0.85 * k), 120, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
		_text("VS", Vector2(img.position.x, img.position.y + 110), 40, Color(MenuKit.GOLD, k), img.size.x, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
		_text(String(cards[i]["title"]), Vector2(r.position.x + 24, r.position.y + 214), 32, Color(1, 0.95, 0.8, k), w - 48, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
		_text(String(cards[i]["sub"]), Vector2(r.position.x + 26, r.position.y + 240), 17, Color(MenuKit.GOLD, k), w - 48, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		MenuKit.para(ui, String(cards[i]["txt"]), Vector2(r.position.x + 26, r.position.y + 272), w - 52, 18, Color(0.88, 0.86, 0.92, k), 22.0)
		if i == 0:
			var lvx := r.position.x + 26.0
			_text("DIFICULDADE", Vector2(lvx, r.position.y + 346), 14, Color(0.7, 0.66, 0.8, k), 160, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			for lv in 3:
				var cr := Rect2(lvx + 110.0 + lv * 96.0, r.position.y + 328, 88, 26)
				rects.append({"r": Rect2(160.0 + 136.0 + lv * 96.0, 170 + 328, 88, 26), "act": "lvl:%d" % lv})
				var on := cpu_level == lv
				ui.draw_rect(cr, Color(MenuKit.GOLD, (0.9 if on else 0.12) * k))
				ui.draw_rect(cr, Color(MenuKit.GOLD, 0.7 * k), false, 1.0)
				_text(String(FighterAI.LEVEL_NAMES[lv]), Vector2(cr.position.x, cr.position.y + 19), 16, Color(0.08, 0.05, 0.1, k) if on else Color(0.9, 0.86, 0.8, k), cr.size.x, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		else:
			_text(String(cards[i]["keys"]), Vector2(r.position.x + 26, r.position.y + 346), 15, Color(0.75, 0.72, 0.85, k), w - 52, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		if modes_cur == i:
			_text("ENTER ►", Vector2(r.position.x, r.end.y - 22), 18, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), w - 24, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	_hints([["◄ ►", "escolher", "D-pad"], ["↑↓", "dificuldade", "D-pad"], ["Enter", "confirmar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- 2D: seleção
func _stat_bar(x: float, y: float, label: String, v: int, accent: Color, k: float) -> void:
	_text(String(STAT_LABEL.get(label, label.to_upper())), Vector2(x, y), 15, Color(0.85, 0.82, 0.9, k), 110, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	for i in 5:
		var r := Rect2(x + 98 + i * 36.0, y - 13, 32, 12)
		var fill := clampf(k * 5.0 - float(i) * 0.6, 0.0, 1.0)
		ui.draw_rect(r, Color(0.16, 0.14, 0.2, 0.9 * k))
		if i < v:
			ui.draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), accent)
			ui.draw_rect(Rect2(r.position, Vector2(r.size.x * fill, 3)), Color(1, 1, 1, 0.3))


func _info_panel(x: float, ri: int, who: String, k: float, side: int, ytop := 112.0, show_conf := true) -> void:
	var r: Dictionary = roster[ri]
	var ac: Color = MenuKit.accent(String(r["id"]))
	var slide := (1.0 - MenuKit.ease_out(k)) * (-120.0 if side == 0 else 120.0)
	var pw := 340.0
	var rr := Rect2(x + slide, ytop, pw, 378)
	_panel(rr, show_conf and pick[side] >= 0, 0.88 * k, ac)
	var cx := rr.position.x + 22.0
	_text(who, Vector2(cx, rr.position.y + 30), 15, Color(ac, k), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	if show_conf and pick[side] >= 0:
		_text("CONFIRMADO", Vector2(rr.position.x, rr.position.y + 30), 15, Color(0.5, 1.0, 0.6, k), pw - 22, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	_text_fit(String(r["name"]).to_upper(), Vector2(cx, rr.position.y + 78), 42, Color(1, 0.96, 0.85, k), pw - 44, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(900), 24)
	ui.draw_rect(Rect2(cx, rr.position.y + 88, 80, 2), Color(ac, k))
	_text(String(r["tag"]), Vector2(cx, rr.position.y + 114), 17, Color(0.82, 0.74, 0.95, k), pw - 44, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var yy := rr.position.y + 138.0
	if r.has("faction"):
		_text("FACÇÃO: " + String(r["faction"]).to_upper(), Vector2(cx, yy), 14, Color(ac, k), pw - 44, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		yy += 20.0
	yy = MenuKit.para(ui, String(r["style"]), Vector2(cx, yy), pw - 44, 16, Color(0.88, 0.86, 0.92, k), 20.0, null, 4)
	if r.has("feature"):
		yy = MenuKit.para(ui, "★ " + String(r["feature"]), Vector2(cx, yy + 2), pw - 44, 15, Color(ac.lightened(0.2), k), 19.0, Fonts.label(true), 3)
	var sy := rr.end.y - 100.0
	for st in r["stats"]:
		_stat_bar(cx, sy, String(st), int(r["stats"][st]), ac, k)
		sy += 22.0
	_text("DIFICULDADE", Vector2(cx, rr.end.y - 6), 13, Color(0.7, 0.66, 0.8, k), 120, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	for i in 5:
		MenuKit._diamond(ui, Vector2(cx + 110 + i * 16.0, rr.end.y - 11), 4.5, Color(ac, k) if i < int(r.get("difficulty", 3)) else Color(0.22, 0.2, 0.28, k))


func _draw_select() -> void:
	MenuKit.top_shade(ui, 170.0, 0.75)
	MenuKit.vignette(ui, 0.55)
	var hk := MenuKit.ease_out(scr_t * 2.2)
	var who := ["JOGADOR 1" if (mode not in ["tower", "survival", "tutorial", "trials", "tournament"] or (mode == "tournament" and tour_players == 2)) else "SEU LUTADOR", "JOGADOR 2" if (mode == "versus" or (mode == "tournament" and tour_players == 2)) else ("OPONENTE (CPU)" if mode in ["cpu", "watch"] else "BONECO DE TREINO")]
	if mode == "watch":
		who[0] = "CPU 1"
	MenuKit.header(ui, "ESCOLHA O PARCEIRO" if partner_pick else "ESCOLHA O LUTADOR", String(MODE_NAMES.get(mode, "")) + ("  ·  DUPLAS" if team_on and mode in ["cpu", "versus"] else "") + "  ·  " + String(who[phase]) + (" · PARCEIRO" if partner_pick else ""), hk)
	_back_button(hk)
	var shown0: int = pick[0] if pick[0] >= 0 else (cur if phase == 0 and cur < roster.size() else -1)
	var shown1: int = pick[1] if pick[1] >= 0 else (cur if phase == 1 and cur < roster.size() else -1)
	var conf0 := true
	var conf1 := true
	var who0: String = who[0]
	var who1: String = who[1]
	if partner_pick:
		# na etapa de parceiros cada lado mostra: o parceiro já escolhido, ou o candidato sob o cursor, ou o titular
		for sd in 2:
			var sh: int = pick[sd]
			var cf := false
			var lbl: String = who[sd]
			if pick2[sd] >= 0:
				sh = pick2[sd]
				cf = true
				lbl = String(who[sd]) + " · PARCEIRO"
			elif phase == sd and cur < roster.size():
				sh = cur
				lbl = String(who[sd]) + " · PARCEIRO?"
			if sd == 0:
				shown0 = sh
				conf0 = cf
				who0 = lbl
			else:
				shown1 = sh
				conf1 = cf
				who1 = lbl
	var pk := MenuKit.ease_out((scr_t - 0.15) * 2.0)
	if shown0 >= 0:
		_info_panel(26, shown0, who0, pk, 0, 112.0, conf0)
	if shown1 >= 0:
		_info_panel(914, shown1, who1, pk, 1, 112.0, conf1)
	# explosão dourada ao confirmar
	if conf_t < 0.9:
		var cxp := 640.0 + (-185.0 if conf_side == 0 else 185.0)
		var ck := conf_t / 0.9
		var ac2: Color = MenuKit.accent(String(roster[pick[conf_side]]["id"])) if pick[conf_side] >= 0 else MenuKit.GOLD
		ui.draw_rect(MenuKit.FULLR, Color(1, 0.95, 0.8, 0.28 * (1.0 - ck) * (1.0 - ck)))
		for i in 28:
			var ang := float(i) / 28.0 * TAU
			var r0 := 40.0 + ck * 120.0
			var r1 := 80.0 + ck * 360.0
			ui.draw_line(Vector2(cxp, 330) + Vector2(cos(ang), sin(ang)) * r0, Vector2(cxp, 330) + Vector2(cos(ang), sin(ang)) * r1, Color(ac2, (1.0 - ck) * 0.8), 2.0)
		ui.draw_arc(Vector2(cxp, 330), 60.0 + ck * 280.0, 0, TAU, 48, Color(1, 0.9, 0.6, (1.0 - ck)), 3.0)
	# grade de retratos
	var n := _slot_total()
	var cw := 118.0
	var gap := 10.0
	var x0 := 640.0 - (n * (cw + gap) - gap) * 0.5
	for i in n:
		var kk := MenuKit.stagger(scr_t - 0.2, i, 0.04, 0.4)
		var r := Rect2(x0 + i * (cw + gap), 520.0 + (1.0 - kk) * 80.0, cw, 150)
		rects.append({"r": Rect2(x0 + i * (cw + gap), 520, cw, 150), "act": "slot:%d" % i})
		var s := i == cur
		var f := _fa("s%d" % i, 1.0 if s else 0.0, get_process_delta_time(), 10.0)
		r.position.y -= f * 10.0
		var acs: Color = MenuKit.accent(String(roster[i]["id"])) if i < roster.size() else MenuKit.GOLD
		_panel(r, s, 0.92 * kk, acs)
		if i < roster.size():
			var tex: Texture2D = portraits.get(roster[i]["id"])
			if tex != null:
				ui.draw_texture_rect(tex, Rect2(r.position.x + 4, r.position.y + 4, cw - 8, 110), false, Color(1, 1, 1, (0.6 + 0.4 * f) * kk))
			var cname := String(roster[i]["name"]).to_upper()
			if cname.length() > 10 and cname.contains(" "):
				cname = cname.split(" ")[0]  ## nome completo aparece no painel; o cartão mostra só o primeiro
			_text(cname, Vector2(r.position.x, r.position.y + 138), (19 if cname.length() < 9 else 16), Color(1, 0.95, 0.8, kk), cw, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_text("?", Vector2(r.position.x, r.position.y + 90), 64, Color(0.35, 0.3, 0.4, kk), cw, HORIZONTAL_ALIGNMENT_CENTER)
			_text("EM BREVE", Vector2(r.position.x, r.position.y + 138), 15, Color(0.5, 0.46, 0.56, kk), cw, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		for p in 2:
			if pick[p] == i:
				ui.draw_rect(Rect2(r.position.x, r.position.y - 7, cw, 5), Color(0.4, 0.8, 1.0) if p == 0 else Color(1.0, 0.5, 0.4))
				_text("P%d" % (p + 1), Vector2(r.position.x + 6, r.position.y + 22), 16, Color(0.4, 0.8, 1.0) if p == 0 else Color(1.0, 0.5, 0.4), 30, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			if pick2[p] == i:
				ui.draw_rect(Rect2(r.position.x, r.position.y - 7, cw, 5), Color(0.4, 0.8, 1.0, 0.6) if p == 0 else Color(1.0, 0.5, 0.4, 0.6))
				_text("P%d +" % (p + 1), Vector2(r.position.x + 6, r.position.y + 22), 16, Color(0.4, 0.8, 1.0) if p == 0 else Color(1.0, 0.5, 0.4), 50, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	if mode in ["cpu", "versus"] and phase == 0 and pick[0] < 0 and not partner_pick:
		_hints([["◄ ►", "escolher", "D-pad"], ["Enter", "confirmar", "A"], ["Tab", "duplas: " + ("LIGADAS" if team_on else "desligadas"), "Y"], ["Esc", "voltar", "B"]], )
	else:
		_hints([["◄ ►", "escolher", "D-pad"], ["Enter", "confirmar", "A"], ["Esc", "voltar", "B"]], )


# ---------------------------------------------------------------- 2D: arena + configuração (treino / CPU)
func _draw_arena() -> void:
	MenuKit.top_shade(ui, 170.0, 0.75)
	MenuKit.vignette(ui, 0.55)
	var hk := MenuKit.ease_out(scr_t * 2.2)
	MenuKit.header(ui, "ARENA E CONFIGURAÇÃO", String(MODE_NAMES.get(mode, "")), hk)
	_back_button(hk)
	var n := arenas.size() + arena_locked
	var cw := 140.0
	var ch := 92.0
	var per := ARENA_PER
	var row: int = idx.get("arena_row", 0)
	var gx0 := 640.0 - (per * (cw + 10.0) - 10.0) * 0.5
	for i in n:
		var kk := MenuKit.stagger(scr_t - 0.15, i, 0.04, 0.4)
		var cx := gx0 + (i % per) * (cw + 10.0)
		var cy := 392.0 + (i / per) * (ch + 22.0)
		var r := Rect2(cx, cy + (1.0 - kk) * 50.0, cw, ch)
		rects.append({"r": Rect2(cx, cy, cw, ch), "act": "arena:%d" % i})
		_panel(r, i == arena_cur and row == 0, 0.92 * kk)
		if i < arenas.size():
			var prev: Texture2D = portraits.get("arena_" + arenas[i]["id"])
			if prev != null:
				ui.draw_texture_rect(prev, Rect2(r.position.x + 3, r.position.y + 3, cw - 6, ch - 28), false, Color(1, 1, 1, kk))
			var short: String = String(arenas[i]["name"]).split(" — ")[0]
			_text(short, Vector2(r.position.x + 2, r.position.y + ch - 8), 12 if short.length() <= 18 else 10, Color(1, 0.95, 0.8, kk), cw - 4, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		else:
			_text("?", Vector2(r.position.x, r.position.y + 60), 44, Color(0.35, 0.3, 0.4, kk), cw, HORIZONTAL_ALIGNMENT_CENTER)
	var pk := MenuKit.ease_out((scr_t - 0.1) * 2.0)
	if arena_cur < arenas.size():
		var a: Dictionary = arenas[arena_cur]
		_panel(Rect2(80, 126 - (1.0 - pk) * 40.0, 540, 190), false, 0.9 * pk)
		var parts: PackedStringArray = String(a["name"]).split(" — ")
		_text(parts[0].to_upper(), Vector2(104, 170), 28, Color(1, 0.95, 0.8, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
		var vopt: Array = Stage3D.variant_options(String(a["id"]))
		if vopt.size() > 1:   # chip da variante (hora do dia/clima)
			var vl := String(vopt[clampi(int(arena_var.get(String(a["id"]), 0)), 0, vopt.size() - 1)]["label"])
			_text("◐ %s   [ALT] alternar" % vl, Vector2(104, 292), 13, Color(MenuKit.GOLD, pk), 480, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		var dy := 204.0
		if parts.size() > 1:
			_text(parts[1].to_upper(), Vector2(104, 196), 14, Color(MenuKit.GOLD, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			dy = 220.0
		MenuKit.para(ui, String(a["desc"]), Vector2(104, dy), 492, 17, Color(0.88, 0.86, 0.92, pk), 21.0, null, 5 if parts.size() < 2 else 4)
	else:
		_panel(Rect2(80, 126, 540, 100), false, 0.9 * pk)
		_text("ARENA BLOQUEADA — em breve", Vector2(104, 184), 24, Color(0.6, 0.55, 0.7, pk), 500)
	# painel do modo
	var mp := Rect2(660, 126 - (1.0 - pk) * 40.0, 540, 190 + (150.0 if mode == "training" else 0.0))
	_panel(mp, row == 1, 0.9 * pk)
	_text(String(MODE_NAMES.get(mode, "")), Vector2(684, 168), 26, Color(MenuKit.GOLD, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	match mode:
		"cpu", "watch":
			var lab := "Seu adversário será controlado pela IA." if mode == "cpu" else "Os dois lutadores serão controlados pela IA. Você assiste."
			MenuKit.para(ui, lab, Vector2(684, 198), 492, 17, Color(0.88, 0.86, 0.92, pk), 21.0, null, 2)
			_text("DIFICULDADE DA IA", Vector2(684, 252), 14, Color(0.7, 0.66, 0.8, pk), 200, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			for lv in 3:
				var cr := Rect2(684.0 + lv * 164.0, 264, 154, 38)
				rects.append({"r": cr, "act": "lvl:%d" % lv})
				var on := cpu_level == lv
				ui.draw_rect(cr, Color(MenuKit.GOLD, (0.9 if on else 0.10) * pk))
				ui.draw_rect(cr, Color(MenuKit.GOLD, (0.95 if (on and row == 1) else 0.6) * pk), false, 1.5 if row == 1 else 1.0)
				_text(String(FighterAI.LEVEL_NAMES[lv]), Vector2(cr.position.x, cr.position.y + 27), 21, Color(0.08, 0.05, 0.1, pk) if on else Color(0.9, 0.86, 0.8, pk), cr.size.x, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		"versus":
			MenuKit.para(ui, "Dois jogadores no mesmo teclado ou com controle. Sem IA: cada jogador comanda o seu lutador.", Vector2(684, 198), 492, 17, Color(0.88, 0.86, 0.92, pk), 21.0, null, 3)
			_text("P1: WASD + J K L I U O", Vector2(684, 280), 17, Color(0.4, 0.8, 1.0, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			_text("P2: setas + , . / ; ' ]", Vector2(684, 304), 17, Color(1.0, 0.55, 0.45, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		"training":
			MenuKit.para(ui, "Boneco de treino: vida e medidor se recuperam. Dentro da luta, F9 abre as ferramentas abaixo.", Vector2(684, 198), 492, 17, Color(0.88, 0.86, 0.92, pk), 21.0, null, 3)
			var tools := ["Resetar posições e restaurar vida", "Encher ou zerar medidor e recursos", "Escolher e disparar a ultimate de cada lutador", "Ligar a CPU no oponente (testar contra IA)"]
			for ti in tools.size():
				var ty := 262.0 + ti * 30.0
				MenuKit._diamond(ui, Vector2(692, ty - 6), 4.0, Color(MenuKit.GOLD, pk))
				_text(tools[ti], Vector2(708, ty), 17, Color(0.92, 0.9, 0.96, pk), 470, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			_text("Esc na ferramenta fecha o painel · reiniciar: ferramenta 'Resetar'", Vector2(684, 400), 14, Color(0.7, 0.66, 0.8, pk), 500, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	_hints([["◄ ►", "arena", "D-pad"], ["↑↓", "opções", "D-pad"], ["Alt", "hora/clima", "Y"], ["Enter", "avançar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- 2D: tela VERSUS
func _draw_versus() -> void:
	MenuKit.vignette(ui, 0.7)
	var bars := MenuKit.ease_out(scr_t * 2.0)
	if pick[0] < 0 or pick[1] < 0:
		return
	var ra: Dictionary = roster[pick[0]]
	var rb: Dictionary = roster[pick[1]]
	var ca: Color = Color(0.4, 0.8, 1.0)
	var cb: Color = Color(1.0, 0.45, 0.4)
	var k := MenuKit.ease_out(scr_t / 0.9)
	# faixas diagonais laterais com nome
	var ya := 108.0
	var slide := (1.0 - k) * 700.0
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-4000 - slide, ya), Vector2(560 - slide, ya), Vector2(500 - slide, ya + 92), Vector2(-4000 - slide, ya + 92)]), Color(0.03, 0.04, 0.10, 0.88))
	ui.draw_line(Vector2(560 - slide, ya), Vector2(500 - slide, ya + 92), ca, 4.0)
	ui.draw_rect(Rect2(-4000 - slide, ya + 92, 4500, 3), Color(ca, 0.9))
	ui.draw_colored_polygon(PackedVector2Array([Vector2(720 + slide, ya), Vector2(5280 + slide, ya), Vector2(5280 + slide, ya + 92), Vector2(780 + slide, ya + 92)]), Color(0.10, 0.03, 0.04, 0.88))
	ui.draw_line(Vector2(720 + slide, ya), Vector2(780 + slide, ya + 92), cb, 4.0)
	ui.draw_rect(Rect2(780 + slide, ya + 92, 4500, 3), Color(cb, 0.9))
	var pa: Texture2D = portraits.get(ra["id"])
	var pb: Texture2D = portraits.get(rb["id"])
	if pa != null:
		ui.draw_texture_rect(pa, Rect2(40 - slide, ya + 4, 84, 84), false)
	if pb != null:
		ui.draw_texture_rect(pb, Rect2(1156 + slide, ya + 4, 84, 84), false)
	_text("JOGADOR 1" if mode != "watch" else "CPU 1", Vector2(140 - slide, ya + 28), 15, ca, 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text_fit(String(ra["name"]).to_upper(), Vector2(140 - slide, ya + 70), 40, Color(1, 0.96, 0.88), 400, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(900), 22)
	var opp := "JOGADOR 2" if (mode == "versus" or (mode == "tournament" and tour_players == 2)) else ("CPU — " + String(FighterAI.LEVEL_NAMES[cpu_level]) if mode in ["cpu", "watch"] else "BONECO DE TREINO")
	_text(opp, Vector2(1140 + slide, ya + 28), 15, cb, 300, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	_text_fit(String(rb["name"]).to_upper(), Vector2(740 + slide, ya + 70), 40, Color(1, 0.96, 0.88), 400, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.title(900), 22)
	# tagline de cada um
	_text(String(ra["tag"]), Vector2(40 - slide, ya + 126), 16, Color(0.8, 0.74, 0.95), 420, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text(String(rb["tag"]), Vector2(820 + slide, ya + 126), 16, Color(0.8, 0.74, 0.95), 420, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
	# emblema VS e rachadura central
	var vk := MenuKit.ease_back((scr_t - 0.35) / 0.6)
	var cx := 640.0
	var cy := 330.0
	var seed := int(tt * 12.0)
	var pts := PackedVector2Array()
	for i in 9:
		var yy2 := 130.0 + float(i) * 52.0
		var jit := float(((i * 7919 + seed * 31) % 17) - 8) * 1.6
		pts.append(Vector2(cx + jit * vk, yy2))
	if vk > 0.05:
		ui.draw_polyline(pts, Color(1, 0.9, 0.55, 0.28 * vk), 7.0)
		ui.draw_polyline(pts, Color(1, 0.95, 0.75, 0.85 * vk), 2.0)
		ui.draw_circle(Vector2(cx, cy), 64.0 * vk + sin(tt * 3.0) * 2.0, Color(MenuKit.GOLD, 0.10))
		ui.draw_circle(Vector2(cx, cy), 48.0 * vk, Color(0.04, 0.02, 0.06, 0.92))
		ui.draw_arc(Vector2(cx, cy), 48.0 * vk, 0, TAU, 40, MenuKit.GOLD, 3.0)
		ui.draw_arc(Vector2(cx, cy), 56.0 * vk, 0, TAU, 40, Color(MenuKit.CRIMSON.lightened(0.3), 0.8), 1.5)
		_text("VS", Vector2(cx - 50, cy + 18), int(54 * vk), Color(1, 0.93, 0.7), 100, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
	# arena e confirmação
	var aname := String(arenas[arena_cur]["name"]) if arena_cur < arenas.size() else ""
	var bk := MenuKit.ease_out((scr_t - 0.6) / 0.5)
	MenuKit.divider(ui, 640, 618, 640.0 * bk, bk)
	_text(String(MODE_NAMES.get(mode, "")) + "  ·  " + aname, Vector2(0, 648), 18, Color(0.88, 0.84, 0.95, bk), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	var br := Rect2(480, 662, 320, 38)
	rects.append({"r": br, "act": "fight"})
	var pulse := 0.65 + 0.35 * sin(tt * 4.0)
	ui.draw_rect(br, Color(MenuKit.GOLD, 0.18 * bk * pulse))
	ui.draw_rect(br, Color(MenuKit.GOLD, 0.9 * bk), false, 2.0)
	_text("LUTAR!  (Enter)" if not pad_on else "LUTAR!  (A)", Vector2(br.position.x, br.position.y + 28), 24, Color(MenuKit.GOLD_HI, bk), br.size.x, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	_back_button(bars)


# ---------------------------------------------------------------- 2D: galeria
func _draw_gallery() -> void:
	MenuKit.top_shade(ui, 170.0, 0.75)
	MenuKit.vignette(ui, 0.5)
	var hk := MenuKit.ease_out(scr_t * 2.2)
	MenuKit.header(ui, "GALERIA", "Recursos reais do jogo", hk)
	_back_button(hk)
	# abas
	var tw := 190.0
	var tx0 := 1226.0 - (GAL_TABS.size() * (tw + 8.0) - 8.0)
	for i in GAL_TABS.size():
		var r := Rect2(tx0 + i * (tw + 8.0), 82, tw, 34)
		rects.append({"r": r, "act": "galtab:%d" % i})
		var on := gal_tab == i
		var f := _fa("gt%d" % i, 1.0 if on else 0.0, get_process_delta_time(), 9.0)
		ui.draw_rect(r, Color(MenuKit.GOLD, 0.10 + 0.8 * f * 0.55))
		ui.draw_rect(r, Color(MenuKit.GOLD, 0.35 + 0.6 * f), false, 1.0 + f)
		_text(String(GAL_TABS[i]), Vector2(r.position.x, r.position.y + 25), 17, Color(0.08, 0.05, 0.1) if on else Color(0.9, 0.86, 0.8), tw, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	var pk := MenuKit.ease_out(scr_t * 2.0)
	match gal_tab:
		0, 1:
			var ri: int = cur
			_info_panel(26, ri, "PERSONAGEM %d / %d" % [cur + 1, roster.size()], pk, 0, 168.0, false)
			_panel(Rect2(894 + (1.0 - pk) * 120.0, 168, 360, 440), false, 0.88 * pk)
			if gal_tab == 0:
				_text("LUTADORES", Vector2(916 + (1.0 - pk) * 120.0, 192), 15, Color(MenuKit.GOLD, pk), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
				for i in roster.size():
					var yy := 222.0 + i * 44.0
					var s := i == cur
					rects.append({"r": Rect2(906, yy - 28, 336, 40), "act": "gal:%d" % i})
					if s:
						ui.draw_rect(Rect2(906 + (1.0 - pk) * 120.0, yy - 28, 336, 40), Color(MenuKit.GOLD, 0.16))
					var tx: Texture2D = portraits.get(roster[i]["id"])
					if tx != null:
						ui.draw_texture_rect(tx, Rect2(912 + (1.0 - pk) * 120.0, yy - 26, 36, 36), false, Color(1, 1, 1, 1.0 if s else 0.6))
					_text(String(roster[i]["name"]).to_upper(), Vector2(958 + (1.0 - pk) * 120.0, yy), 19, Color(1, 0.95, 0.8) if s else Color(0.7, 0.68, 0.76), 270, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			else:
				_text("ANIMAÇÃO", Vector2(916 + (1.0 - pk) * 120.0, 192), 15, Color(MenuKit.GOLD, pk), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
				var first := clampi(gal_clip - 8, 0, maxi(0, CLIP_LIST.size() - 16))
				for i in range(first, mini(CLIP_LIST.size(), first + 16)):
					var yy2 := 222.0 + (i - first) * 24.0
					var s2 := i == gal_clip
					rects.append({"r": Rect2(906, yy2 - 18, 336, 24), "act": "clip:%d" % i})
					if s2:
						ui.draw_rect(Rect2(906 + (1.0 - pk) * 120.0, yy2 - 18, 336, 24), Color(MenuKit.GOLD, 0.16))
					_text(("› " if s2 else "  ") + String(CLIP_LIST[i]), Vector2(916 + (1.0 - pk) * 120.0, yy2), 18, Color(1, 0.95, 0.8) if s2 else Color(0.7, 0.68, 0.76), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			_hints([["◄ ►", "personagem", "D-pad"], ["↑↓", "animação", "D-pad"], ["Tab", "categoria", "Y"], ["Esc", "voltar", "B"]])
		2:
			var rr := Rect2(190, 168, 900, 430)
			_panel(rr, false, 0.9 * pk)
			var a: Dictionary = arenas[clampi(art_cur, 0, arenas.size() - 1)]
			var prev: Texture2D = portraits.get("arena_" + String(a["id"]))
			if prev != null:
				var ar := float(prev.get_width()) / float(prev.get_height())
				var ih := 340.0
				var iw := minf(ih * ar, 880.0)
				ui.draw_texture_rect(prev, Rect2(rr.position.x + (rr.size.x - iw) * 0.5, rr.position.y + 10, iw, ih), false, Color(1, 1, 1, pk))
			_text(String(a["name"]).to_upper(), Vector2(rr.position.x + 24, rr.end.y - 52), 26, Color(1, 0.95, 0.8, pk), 800, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
			MenuKit.para(ui, String(a["desc"]), Vector2(rr.position.x + 24, rr.end.y - 26), 850, 16, Color(0.85, 0.83, 0.9, pk), 20.0, null, 1)
			_text("%d / %d cenários" % [clampi(art_cur, 0, arenas.size() - 1) + 1, arenas.size()], Vector2(0, 626), 15, Color(0.75, 0.72, 0.85, pk), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
			_hints([["◄ ►", "cenário", "D-pad"], ["Tab", "categoria", "Y"], ["Esc", "voltar", "B"]])
		3:
			var rr2 := Rect2(190, 160, 900, 400)
			_panel(rr2, false, 0.9 * pk)
			if arts.size() > 0:
				var ar2: Dictionary = arts[art_cur]
				var tx2: Texture2D = ar2["tex"]
				if tx2 != null:
					var ar3 := float(tx2.get_width()) / float(tx2.get_height())
					var ih2 := 380.0
					var iw2 := minf(ih2 * ar3, 880.0)
					if iw2 >= 880.0:
						ih2 = 880.0 / ar3
					ui.draw_texture_rect(tx2, Rect2(rr2.position.x + (rr2.size.x - iw2) * 0.5, rr2.position.y + (rr2.size.y - ih2) * 0.5, iw2, ih2), false, Color(1, 1, 1, pk))
				_text(String(ar2["label"]).to_upper(), Vector2(0, 584), 22, Color(1, 0.95, 0.8, pk), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(700))
				_text("%d / %d" % [art_cur + 1, arts.size()], Vector2(0, 606), 15, Color(MenuKit.GOLD, pk), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
				# miniaturas
				var tn := mini(arts.size(), 15)
				var first2 := clampi(art_cur - 7, 0, maxi(0, arts.size() - tn))
				var thx := 640.0 - (tn * 52.0) * 0.5
				for i in tn:
					var ai := first2 + i
					var tr := Rect2(thx + i * 52.0, 620, 46, 46)
					rects.append({"r": tr, "act": "art:%d" % ai})
					var tt2: Texture2D = arts[ai]["tex"]
					if tt2 != null:
						ui.draw_texture_rect(tt2, tr, false, Color(1, 1, 1, 1.0 if ai == art_cur else 0.5))
					ui.draw_rect(tr, Color(MenuKit.GOLD, 0.95 if ai == art_cur else 0.3), false, 2.0 if ai == art_cur else 1.0)
			_hints([["◄ ►", "obra", "D-pad"], ["Tab", "categoria", "Y"], ["Esc", "voltar", "B"]], )


# ---------------------------------------------------------------- 2D: opções
func _flat_bg(hero: String, icon := "") -> void:
	MenuBackdrop.draw(ui, tt, MenuKit.accent(hero), icon, 0.0, Vector2(1000, 330), 0.9, 0.6)
	ui.draw_rect(MenuKit.FULLR, Color(0.02, 0.01, 0.05, 0.55))


func _draw_options() -> void:
	_flat_bg("razor", "gear")
	MenuKit.vignette(ui, 0.55)
	var hk := MenuKit.ease_out(scr_t * 2.2)
	MenuKit.header(ui, "OPÇÕES", "As alterações são salvas automaticamente", hk)
	_back_button(hk)
	var pk := MenuKit.ease_out(scr_t * 2.0)
	var dt := get_process_delta_time()
	# coluna de categorias
	_panel(Rect2(70 - (1.0 - pk) * 100.0, 140, 270, 400), false, 0.9 * pk)
	for i in OPT_TABS.size():
		var r := Rect2(82 - (1.0 - pk) * 100.0, 156 + i * 62.0, 246, 52)
		rects.append({"r": Rect2(82, 156 + i * 62.0, 246, 52), "act": "cat:%d" % i})
		var on := opt_tab == i
		var f := _fa("cat%d" % i, 1.0 if on else 0.0, dt, 9.0)
		MenuKit.plate(ui, r, f)
		_text(String(OPT_TABS[i]), Vector2(r.position.x + 22 + f * 8.0, r.position.y + 34), 21, Color(1, 0.95, 0.8).lerp(Color(0.72, 0.68, 0.76), 1.0 - f), 220, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(700))
	# painel de conteúdo
	var cp := Rect2(370 + (1.0 - pk) * 100.0, 140, 840, 548 if opt_tab == 2 else (470 if opt_tab == 5 else 150.0 + 74.0 * _opt_rows(opt_tab).size()))
	_panel(cp, false, 0.9 * pk)
	_text(String(OPT_TABS[opt_tab]), Vector2(cp.position.x + 28, cp.position.y + 44), 26, Color(MenuKit.GOLD, pk), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	MenuKit.divider(ui, cp.position.x + cp.size.x * 0.5, cp.position.y + 58, cp.size.x - 56.0, pk)
	if opt_tab == 2:
		_draw_controls_panel(cp, pk)
	elif opt_tab == 5:
		_draw_credits_panel(cp, pk)
	else:
		var rows := _opt_rows(opt_tab)
		for i in rows.size():
			var kk := MenuKit.stagger(scr_t - 0.1, i, 0.08, 0.45)
			var rw := rows[i] as Dictionary
			var ry := cp.position.y + 90.0 + i * 74.0
			var rr := Rect2(cp.position.x + 20, ry, cp.size.x - 40, 62)
			rects.append({"r": rr, "act": "opt:%d" % i})
			var s := i == opt_row
			var f2 := _fa("or%d" % i, 1.0 if s else 0.0, dt, 9.0)
			ui.draw_rect(Rect2(rr.position.x + (1.0 - kk) * 60.0, rr.position.y, rr.size.x, rr.size.y), Color(0.20, 0.10, 0.22, (0.15 + 0.4 * f2) * kk))
			ui.draw_rect(Rect2(rr.position.x + (1.0 - kk) * 60.0, rr.position.y, 4, rr.size.y), Color(MenuKit.GOLD, f2 * kk))
			var ox := (1.0 - kk) * 60.0
			_text(String(rw["label"]), Vector2(rr.position.x + 22 + ox, ry + 28), 22, Color(1, 0.95, 0.8, kk) if s else Color(0.82, 0.8, 0.86, kk), 340, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(600))
			_text(String(rw["desc"]), Vector2(rr.position.x + 22 + ox, ry + 50), 14, Color(0.72, 0.7, 0.8, kk * (0.5 + 0.5 * f2)), 380, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
			var vx := rr.position.x + 430.0 + ox
			match String(rw["kind"]):
				"slider":
					var tr := Rect2(vx, ry + 8, 240, 44)
					var hit := MenuKit.slider(ui, tr, float(rw["v"]), s, tt)
					rects.append({"r": Rect2(vx - 6, ry + 4, 252, 52), "act": "optv:%d" % i})
					_text(String(rw["text"]), Vector2(vx + 250, ry + 38), 22, Color(MenuKit.GOLD, kk), 80, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
				"toggle":
					var kv := _fa("tg%d_%d" % [opt_tab, i], float(rw["v"]), dt, 7.0)
					MenuKit.toggle(ui, Rect2(vx, ry + 14, 64, 32), kv, s)
					_text(String(rw["text"]), Vector2(vx + 80, ry + 38), 21, Color(MenuKit.GOLD, kk), 200, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
				"choice":
					_text("◄", Vector2(vx, ry + 38), 24, Color(MenuKit.GOLD, kk * (0.5 + 0.5 * f2)), 30, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
					_text(String(rw["text"]), Vector2(vx + 30, ry + 38), 22, Color(1, 0.95, 0.8, kk), 260, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
					_text("►", Vector2(vx + 300, ry + 38), 24, Color(MenuKit.GOLD, kk * (0.5 + 0.5 * f2)), 30, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_hints([["↑↓", "opção", "D-pad"], ["◄ ►", "alterar", "D-pad"], ["Tab", "categoria", "Y"], ["Esc", "voltar", "B"]])


func _credits_sections() -> Array:
	var out: Array = []
	var f := FileAccess.open("res://Game/Data/Credits.json", FileAccess.READ)
	if f != null:
		var j = JSON.parse_string(f.get_as_text())
		if typeof(j) == TYPE_DICTIONARY:
			for sec in j.get("sections", []):
				var lines: Array = []
				for l in sec.get("lines", []):
					if String(l).strip_edges() != "":
						lines.append(String(l))
				if not lines.is_empty():
					out.append({"title": String(sec.get("title", "")), "lines": lines})
	return out


func _draw_credits_panel(cp: Rect2, pk: float) -> void:
	var y := cp.position.y + 92.0
	for sec in _credits_sections():
		_text(String(sec["title"]), Vector2(cp.position.x + 30, y), 17, Color(MenuKit.GOLD, pk), 700, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(700))
		y += 22.0
		for l in sec["lines"]:
			_text(String(l), Vector2(cp.position.x + 46, y), 15, Color(0.88, 0.86, 0.94, pk), cp.size.x - 80, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			y += 19.0
		y += 8.0


func _keycap_small(label: String, p: Vector2) -> void:
	var f := Fonts.label(true)
	var tw: float = maxf(28.0, f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0)
	var r := Rect2(p + Vector2(0, -17), Vector2(tw, 21))
	ui.draw_rect(r, Color(0.16, 0.13, 0.22, 0.98))
	ui.draw_rect(r, Color(0.7, 0.56, 0.3), false, 1.2)
	ui.draw_string(f, p + Vector2(0, -1), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, Color(1, 0.95, 0.8))


func _draw_controls_panel(cp: Rect2, pk: float) -> void:
	var cols := [cp.position.x + 320.0, cp.position.x + 480.0, cp.position.x + 640.0]
	_text("JOGADOR 1", Vector2(cols[0], cp.position.y + 88), 16, Color(0.4, 0.8, 1.0, pk), 150, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text("JOGADOR 2", Vector2(cols[1], cp.position.y + 88), 16, Color(1.0, 0.55, 0.45, pk), 150, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text("CONTROLE (P1)", Vector2(cols[2], cp.position.y + 88), 16, Color(0.6, 1.0, 0.7, pk), 170, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var n := InputSetup.BINDABLE.size()
	for i in n:
		var y := cp.position.y + 112.0 + i * 24.0
		var sel_row := rm_row == i
		if sel_row:
			ui.draw_rect(Rect2(cp.position.x + 14, y - 19, cp.size.x - 28, 25), Color(MenuKit.GOLD.r, MenuKit.GOLD.g, MenuKit.GOLD.b, 0.10 * pk))
		elif i % 2 == 0:
			ui.draw_rect(Rect2(cp.position.x + 14, y - 19, cp.size.x - 28, 25), Color(1, 1, 1, 0.03 * pk))
		var act := String(InputSetup.BINDABLE[i][0])
		_text(String(InputSetup.BINDABLE[i][1]), Vector2(cp.position.x + 30, y), 16, Color(0.95, 0.9, 0.8, pk) if sel_row else Color(0.9, 0.88, 0.94, pk), 280, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		for c in 3:
			var x: float = cols[c]
			var active := sel_row and rm_col == c
			var lab := ""
			if c < 2:
				lab = InputSetup.key_label(InputSetup.get_key(("p1_" if c == 0 else "p2_") + act))
			elif act in InputSetup.PAD_BINDABLE:
				lab = InputSetup.pad_label(InputSetup.pad_get("p1_" + act))
			else:
				lab = "—"
			if active:
				ui.draw_rect(Rect2(x - 6, y - 19, 150, 25), Color(MenuKit.GOLD.r, MenuKit.GOLD.g, MenuKit.GOLD.b, 0.28 * pk))
			if active and rm_wait:
				_text("pressione…", Vector2(x, y), 15, Color(1, 0.85, 0.4, pk), 140, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			elif lab == "—":
				_text("—", Vector2(x + 6, y), 16, Color(0.6, 0.58, 0.68, pk), 140, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
			else:
				_keycap_small(lab, Vector2(x, y))
	var ry := cp.position.y + 112.0 + n * 24.0 + 6.0
	var rsel := rm_row == n
	if rsel:
		ui.draw_rect(Rect2(cp.position.x + 14, ry - 19, cp.size.x - 28, 25), Color(MenuKit.GOLD.r, MenuKit.GOLD.g, MenuKit.GOLD.b, 0.12 * pk))
	_text("Restaurar teclas e botões padrão", Vector2(cp.position.x + 30, ry), 17, Color(1, 0.9, 0.7, pk) if rsel else Color(0.75, 0.72, 0.84, pk), 380, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text("Dash: toque duas vezes para a frente ou para trás.  Menus: setas/WASD, Enter, Esc.  Controle: direcional/analógico move, Start pausa.", Vector2(cp.position.x + 30, cp.end.y - 62), 14, Color(0.82, 0.8, 0.9, pk), cp.size.x - 60, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var msg := rm_msg if rm_msg != "" else ("Pressione a nova tecla ou botão (Esc cancela)" if rm_wait else "↑↓ ação · ◄► coluna · Enter muda · Tab troca de categoria")
	_text(msg, Vector2(cp.position.x + 30, cp.end.y - 16), 15, Color(1, 0.82, 0.5, pk), cp.size.x - 60, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))


# ---------------------------------------------------------------- 2D: Ecos de Verden
func _draw_echoes() -> void:
	_flat_bg("hethepheres", "frame")
	MenuKit.vignette(ui, 0.6)
	var k := MenuKit.ease_out(scr_t * 2.0)
	MenuKit.header(ui, "ECOS DE VERDEN", "BATALHAS QUE ACONTECERAM NOS LIVROS", k)
	_back_button(scr_t * 2.0)
	if echo_list.is_empty():
		_text("Nenhum eco disponível.", Vector2(0, 360), 24, Color(0.8, 0.8, 0.8), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
		return
	var e: Dictionary = echo_list[echo_cur]
	var fl: Array = e["fighters"]
	var sv: Dictionary = echo_save.get(String(e["id"]), {})
	# cartão do eco (esquerda)
	var cr := Rect2(60, 150, 640, 500)
	MenuKit.panel(ui, cr, false, 0.9 * k, MenuKit.GOLD)
	_text(String(e["title"]), Vector2(84, 196), 34, Color(1, 0.94, 0.8, k), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	_text(String(e["place"]), Vector2(84, 224), 17, Color(0.8, 0.75, 0.7, k), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var y := 252.0
	for c in e["context"]:
		y = MenuKit.para(ui, String(c["text"]), Vector2(84, y), 590, 17, Color(0.9, 0.88, 0.85, k), 23.0, Fonts.label()) + 8.0
	_text("Fonte: " + String(e["source"]), Vector2(84, 628), 14, Color(0.6, 0.58, 0.55, k), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	# retratos
	for i in 2:
		var id := String(fl[i])
		var pr := Rect2(740 + i * 250, 150, 230, 200)
		var mine: bool = i == echo_side
		MenuKit.panel(ui, pr, mine, 0.9 * k, MenuKit.accent(id))
		var tex := MenuKit.tex("res://Assets/Characters/%s/Portrait/portrait.png" % id)
		if tex != null:
			ui.draw_texture_rect(tex, pr.grow(-6), false, Color(1, 1, 1, (1.0 if mine else 0.55) * k))
		_text(id.to_upper(), Vector2(pr.position.x, pr.position.y + 192), 22, Color(MenuKit.accent(id), k), 230, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	_text("×", Vector2(940, 270), 36, Color(1, 0.9, 0.7, k), 100, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	# opções
	var rows := [
		["VOCÊ JOGA COM", String(fl[echo_side]).to_upper()],
		["VERSÃO", "REALIDADE ALTERNATIVA" if echo_alt else "HISTÓRICA"],
		["IA DO ADVERSÁRIO", ["FÁCIL", "NORMAL", "DIFÍCIL"][cpu_level]],
		["COMEÇAR", ""],
	]
	for i in rows.size():
		var rr := Rect2(740, 380 + i * 52, 480, 44)
		var sel: bool = i == echo_row
		MenuKit.plate(ui, rr, 1.0 if sel else 0.0, MenuKit.GOLD)
		_text(String(rows[i][0]), Vector2(rr.position.x + 18, rr.position.y + 30), 20, Color(1, 0.95, 0.8) if sel else Color(0.75, 0.72, 0.74), 260, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(700))
		if String(rows[i][1]) != "":
			_text("◄ " + String(rows[i][1]) + " ►" if sel else String(rows[i][1]), Vector2(rr.position.x + 200, rr.position.y + 30), 18, Color(0.85, 0.92, 1.0), 270, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
		rects.append({"r": rr, "act": "echo_row:%d" % i})
	var note := "Histórica: o resultado segue o livro; cumpra os objetivos." if not echo_alt else "Realidade alternativa: o resultado é livre; o desfecho ainda precisa ser definido (não é canônico)."
	_text(note, Vector2(740, 612), 15, Color(0.8, 0.78, 0.74, k), 480, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	var prog := "Histórico: %s   ·   Alternativa: %s" % ["CONCLUÍDO" if bool(sv.get("canon_done", false)) else "—", "VISTO" if bool(sv.get("alt_done", false)) else "—"]
	_text(prog, Vector2(740, 640), 15, Color(0.55, 0.9, 0.6, k), 480, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_hints([["↑↓", "opção", "D-pad"], ["◄►", "alterar", "D-pad"], ["Enter", "confirmar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- Torneio dos Reinos
func _draw_tournament() -> void:
	_flat_bg("caesar", "crown")
	MenuKit.vignette(ui, 0.6)
	var k := MenuKit.ease_out(scr_t * 2.0)
	MenuKit.header(ui, "TORNEIO DOS REINOS", "CHAVE DE ELIMINAÇÃO · CPU x CPU SIMULADO DE VERDADE", k)
	_back_button(scr_t * 2.0)
	if prof == null:
		prof = ProfileDB.open()
	# opções
	var x := 70.0
	var rows := [
		["PARTICIPANTES", "%d LUTADORES" % tour_size],
		["IA DOS ADVERSÁRIOS", ["FÁCIL", "NORMAL", "DIFÍCIL"][tour_level]],
		["JOGADORES", "%d JOGADOR%s" % [tour_players, "" if tour_players == 1 else "ES"]],
		["ESCOLHER LUTADOR E COMEÇAR", ""],
	]
	for i in rows.size():
		var rr := Rect2(x, 170 + i * 58, 520, 48)
		var sel: bool = i == tour_row
		MenuKit.plate(ui, rr, 1.0 if sel else 0.0, MenuKit.GOLD)
		_text(String(rows[i][0]), Vector2(rr.position.x + 18, rr.position.y + 32), 20, Color(1, 0.95, 0.8) if sel else Color(0.75, 0.72, 0.74), 360, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(700))
		if String(rows[i][1]) != "":
			_text("◄ " + String(rows[i][1]) + " ►" if sel else String(rows[i][1]), Vector2(rr.position.x + 230, rr.position.y + 32), 18, Color(0.85, 0.92, 1.0), 270, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
		rects.append({"r": rr, "act": "tour_row:%d" % i})
	var y := MenuKit.para(ui, "A chave é sorteada. Com 2 jogadores, eles ficam em metades opostas e só se enfrentam na final. Lutas entre CPUs são resolvidas por simulação de combate real, melhor de 3 rounds. Perdeu, está fora: você ainda pode simular o resto do torneio.", Vector2(x, 424), 520, 17, Color(0.86, 0.84, 0.82, k), 24.0, Fonts.label())
	_text("Prêmios: XP por vitória e pelo título; conquistas de torneio no Perfil.", Vector2(x, y + 14), 16, Color(0.9, 0.78, 0.45, k), 520, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	# salão dos campeões
	var pr := Rect2(660, 150, 560, 500)
	MenuKit.panel(ui, pr, false, 0.9 * k, MenuKit.GOLD)
	_text("SALÃO DOS CAMPEÕES", Vector2(684, 190), 26, MenuKit.GOLD, 520, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	var list: Array = prof.tournaments()
	if list.is_empty():
		_text("Nenhum torneio disputado ainda.", Vector2(684, 240), 18, Color(0.75, 0.72, 0.7, k), 520, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	var yy := 232.0
	for i in mini(7, list.size()):
		var h: Dictionary = list[list.size() - 1 - i]
		var champ := String(h.get("champion", ""))
		var won := champ == String(h.get("hero", ""))
		var cx := 684.0
		var tex := MenuKit.tex("res://Assets/Characters/%s/Portrait/portrait.png" % champ)
		if tex != null:
			ui.draw_texture_rect(tex, Rect2(cx, yy - 20, 48, 48), false, Color(1, 1, 1, k))
		_text("%s  ·  %d lutadores" % [champ.capitalize(), int(h.get("size", 8))], Vector2(cx + 60, yy + 2), 19, Color(1, 0.95, 0.82, k), 440, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		_text("%s com %s  ·  %s  ·  %s" % ["Você" if won else "Seu resultado", String(h.get("hero", "")).capitalize(), String(h.get("placement", "")).capitalize(), String(h.get("date", ""))], Vector2(cx + 60, yy + 24), 14, Color(0.7, 0.9, 0.7, k) if won else Color(0.75, 0.72, 0.78, k), 460, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
		yy += 58.0
	_text("Títulos: %d   ·   Torneios: %d" % [prof.stat("tournaments_won"), prof.stat("tournaments_played")], Vector2(684, 634), 16, Color(0.85, 0.8, 0.6, k), 520, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_hints([["↑↓", "opção", "D-pad"], ["◄►", "alterar", "D-pad"], ["Enter", "confirmar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- Desafio Diário
func _arena_ids_menu() -> Array:
	var out := []
	for a in arenas:
		out.append(String(a["id"]))
	return out


func _daily_today() -> Dictionary:
	var rids: Array = []
	for r in roster:
		rids.append(String(r["id"]))
	return DailyChallenge.for_date(DailyChallenge.today(), rids, _arena_ids_menu())


func _draw_daily() -> void:
	_flat_bg("penelope", "star")
	MenuKit.vignette(ui, 0.6)
	var k := MenuKit.ease_out(scr_t * 2.0)
	var ch := daily_ch if not daily_ch.is_empty() else _daily_today()
	MenuKit.header(ui, "DESAFIO DIÁRIO", String(ch["date"]).replace("-", " · "), k)
	_back_button(scr_t * 2.0)
	var best: int = prof.daily_best(String(ch["date"])) if prof != null else 0
	var streak: int = int(prof.d["streak"]) if prof != null else 0
	# adversário
	var pr := Rect2(70, 150, 300, 340)
	var oid := String(ch["opponent"])
	MenuKit.panel(ui, pr, true, 0.9 * k, MenuKit.accent(oid))
	var tex := MenuKit.tex("res://Assets/Characters/%s/Portrait/portrait.png" % oid)
	if tex != null:
		ui.draw_texture_rect(tex, pr.grow(-6), false, Color(1, 1, 1, k))
	_text("ADVERSÁRIO DO DIA", Vector2(70, 520), 16, Color(0.8, 0.75, 0.7, k), 300, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	var oname := oid.to_upper()
	for r in roster:
		if String(r["id"]) == oid:
			oname = String(r.get("name", oid)).to_upper()
	_text(oname, Vector2(70, 556), 28, Color(MenuKit.accent(oid), k), 300, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	# regras do dia
	var x := 420.0
	_text("REGRAS DE HOJE", Vector2(x, 176), 18, MenuKit.GOLD, 400, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	var arena_name := String(ch["arena"])
	for a in arenas:
		if String(a["id"]) == arena_name:
			arena_name = String(a.get("name", arena_name))
	var lv_name: String = ["FÁCIL", "NORMAL", "DIFÍCIL"][int(ch["cpu_level"])]
	_text("Arena: %s   ·   IA: %s" % [arena_name, lv_name], Vector2(x, 210), 20, Color(0.92, 0.9, 0.86, k), 780, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	var y := 252.0
	for mid in ch["mutators"]:
		var m := Mutators.find(String(mid))
		var rr := Rect2(x, y, 760, 74)
		MenuKit.panel(ui, rr, false, 0.85 * k, MenuKit.GOLD)
		MenuIcons.draw(ui, "bolt", Vector2(x + 38, y + 37), 26.0, Color(1.0, 0.85, 0.45, k), 2.5)
		_text(String(m.get("name", mid)).to_upper(), Vector2(x + 76, y + 32), 24, Color(1, 0.92, 0.7, k), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
		_text(String(m.get("desc", "")), Vector2(x + 76, y + 58), 17, Color(0.85, 0.83, 0.8, k), 660, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
		y += 88.0
	# recorde e sequência
	var br := Rect2(x, 440, 760, 110)
	MenuKit.panel(ui, br, false, 0.85 * k, MenuKit.GOLD)
	_text("MELHOR DE HOJE", Vector2(x + 24, 474), 16, Color(0.75, 0.72, 0.8, k), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text(str(best) if best > 0 else "—", Vector2(x + 24, 522), 42, Color(1, 1, 1, k), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	_text("SEQUÊNCIA", Vector2(x + 420, 474), 16, Color(0.75, 0.72, 0.8, k), 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	_text("%d DIA%s" % [streak, "" if streak == 1 else "S"], Vector2(x + 420, 522), 42, Color(1.0, 0.85, 0.45, k), 330, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	var go_r := Rect2(x, 580, 760, 56)
	MenuKit.plate(ui, go_r, 1.0, MenuKit.GOLD)
	_text("ESCOLHER LUTADOR E COMEÇAR", Vector2(x, 616), 24, Color(1, 0.95, 0.8, k), 760, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(700))
	_hints([["Enter", "começar", "A"], ["Esc", "voltar", "B"]])


# ---------------------------------------------------------------- Perfil
func _draw_profile() -> void:
	_flat_bg("lena", "crown")
	MenuKit.vignette(ui, 0.6)
	var k := MenuKit.ease_out(scr_t * 2.0)
	MenuKit.header(ui, "PERFIL", "NÍVEL, ESTATÍSTICAS E CONQUISTAS", k)
	_back_button(scr_t * 2.0)
	if prof == null:
		prof = ProfileDB.open()
	var cr := Rect2(60, 140, 420, 520)
	MenuKit.panel(ui, cr, false, 0.9 * k, MenuKit.GOLD)
	var lv: int = prof.level()
	_text(prof.title().to_upper(), Vector2(84, 186), 30, Color(1, 0.94, 0.8, k), 380, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	_text("NÍVEL %d" % lv, Vector2(84, 216), 20, Color(1.0, 0.85, 0.45, k), 380, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var pg: Array = prof.level_progress()
	var bar := Rect2(84, 230, 372, 14)
	ui.draw_rect(bar, Color(0.08, 0.06, 0.1, k))
	ui.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(pg[0]) / float(pg[1]), bar.size.y)), Color(0.86, 0.7, 0.36, k))
	ui.draw_rect(bar, Color(0.5, 0.42, 0.25, k), false, 1.0)
	_text("%d / %d XP" % [pg[0], pg[1]], Vector2(84, 266), 15, Color(0.75, 0.72, 0.7, k), 372, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label())
	var m: int = prof.stat("matches")
	var w: int = prof.stat("wins")
	var rows := [
		["Partidas", str(m)], ["Vitórias", "%d%s" % [w, ("  (%d%%)" % int(round(100.0 * w / maxf(1.0, m)))) if m > 0 else ""]],
		["Esquivas perfeitas", str(prof.stat("perfect_dodge"))], ["Clashes", str(prof.stat("clash") + prof.stat("ult_clash"))],
		["Prensas na parede", str(prof.stat("wall_splat"))], ["Finalizações", str(prof.stat("finishers"))],
		["Maior combo", str(prof.stat("max_combo"))], ["Desafios diários", str(prof.stat("daily_done"))],
		["Melhor sequência", "%d dias" % int(prof.d["best_streak"])],
	]
	var y := 300.0
	for r in rows:
		_text(String(r[0]), Vector2(84, y), 18, Color(0.8, 0.77, 0.74, k), 240, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
		_text(String(r[1]), Vector2(84, y), 18, Color(1, 1, 1, k), 372, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
		y += 27.0
	_text("ÚLTIMAS PARTIDAS", Vector2(84, y + 20), 16, MenuKit.GOLD, 300, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	y += 44.0
	var hist: Array = prof.d["history"]
	for i in mini(3, hist.size()):
		var h: Dictionary = hist[i]
		var line := "%s  ×  %s" % [String(h["char"]).capitalize(), String(h["opp"]).capitalize()]
		_text(line, Vector2(84, y), 16, Color(0.85, 0.83, 0.8, k), 250, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
		_text("VITÓRIA" if bool(h["win"]) else "DERROTA", Vector2(84, y), 16, Color(0.55, 0.9, 0.6, k) if bool(h["win"]) else Color(1.0, 0.5, 0.45, k), 372, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
		y += 24.0
	if hist.is_empty():
		_text("Nenhuma partida registrada ainda.", Vector2(84, y), 16, Color(0.6, 0.58, 0.55, k), 372, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
	# conquistas
	var ar := Rect2(510, 140, 710, 520)
	MenuKit.panel(ui, ar, false, 0.9 * k, MenuKit.GOLD)
	_text("CONQUISTAS  %d / %d" % [prof.unlocked_count(), prof.ach_defs.size()], Vector2(534, 186), 24, Color(1, 0.94, 0.8, k), 600, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	var defs: Array = prof.ach_defs
	var yy := 214.0
	for i in range(prof_scroll, mini(defs.size(), prof_scroll + 7)):
		var a: Dictionary = defs[i]
		var done: bool = prof.is_unlocked(String(a["id"]))
		var rr := Rect2(530, yy, 670, 50)
		ui.draw_rect(rr, Color(0.10, 0.07, 0.14, 0.85 * k) if done else Color(0.05, 0.04, 0.08, 0.7 * k))
		ui.draw_rect(Rect2(rr.position, Vector2(4, rr.size.y)), Color(0.86, 0.7, 0.36, k) if done else Color(0.3, 0.27, 0.3, k))
		_text(("★ " if done else "☆ ") + String(a["name"]), Vector2(546, yy + 22), 19, Color(1, 0.92, 0.65, k) if done else Color(0.7, 0.68, 0.7, k), 400, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(700))
		_text(String(a["desc"]), Vector2(546, yy + 42), 14, Color(0.78, 0.76, 0.74, k), 460, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
		var pgr: Array = prof.progress_of(a)
		_text("CONCLUÍDA" if done else "%d / %d" % [pgr[0], pgr[1]], Vector2(900, yy + 30), 16, Color(0.55, 0.9, 0.6, k) if done else Color(0.85, 0.83, 0.8, k), 290, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label(true))
		yy += 56.0
	if defs.size() > 7:
		_text("↑↓ para rolar  (%d–%d de %d)" % [prof_scroll + 1, mini(defs.size(), prof_scroll + 7), defs.size()], Vector2(510, 640), 14, Color(0.65, 0.63, 0.6, k), 710, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
	_hints([["↑↓", "rolar", "D-pad"], ["Esc", "voltar", "B"]])
