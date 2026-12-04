extends Node2D
## Cena de combate 2D HD. Orquestra: simulação (60 ticks/s), câmera, arena, lutadores, HUD,
## rounds (melhor de 3), hitstop e faíscas. Regras de combate ficam em FightSim/FighterLogic.

const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const FighterView2D = preload("res://Game/Combat/FighterView2D.gd")
const CemeteryDev = preload("res://Game/Arenas/CemeteryDev.gd")
const HudDraw = preload("res://Game/UI/HudDraw.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const InputSetup = preload("res://Game/Core/InputSetup.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")

const PPM := 190.0
const GROUND_Y := 600.0
const INTRO_FRAMES := 120
const END_FRAMES := 150

const PALETTES := {
	"trinity": {"main": Color(0.62, 0.5, 0.3), "trim": Color(0.75, 0.12, 0.15), "hair": Color(0.55, 0.33, 0.27), "cape": Color(0.75, 0.1, 0.15)},
	"dan": {"main": Color(0.1, 0.1, 0.13), "trim": Color(0.8, 0.62, 0.2), "hair": Color(0.92, 0.94, 0.98), "wing": Color(0.62, 0.66, 0.72)},
}

var ids := ["trinity", "dan"]
var sim
var views: Array = []
var layers: Array = []
var cam: Camera2D
var hud
var fx: Node2D
var wins := [0, 0]
var round_no := 1
var intro := 0
var after := 0
var hitstop := 0
var shake := 0.0
var sparks: Array = []
var match_over := false


func _ready() -> void:
	InputSetup.setup()
	_build_world()
	_build_hud()
	_new_round()


func _build_world() -> void:
	var factors := [0.92, 0.7, 0.4, 1.0]
	for i in 4:
		var l := CemeteryDev.new()
		l.layer = i
		l.factor = factors[i]
		add_child(l)
		layers.append(l)
	for i in 2:
		var v := FighterView2D.new()
		add_child(v)
		views.append(v)
	fx = Node2D.new()
	fx.draw.connect(_draw_fx)
	add_child(fx)
	cam = Camera2D.new()
	cam.position = Vector2(0, 360)
	add_child(cam)


func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = HudDraw.new()
	cl.add_child(hud)
	hud.set_portraits(TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % ids[0]),
		TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % ids[1]))


func _new_round() -> void:
	sim = FightSim.new(CharacterDB.load_character(ids[0]), CharacterDB.load_character(ids[1]))
	for i in 2:
		views[i].setup(sim.f[i], ids[i], PALETTES[ids[i]])
	hud.sim = sim
	hud.wins = wins
	intro = INTRO_FRAMES
	after = 0
	hitstop = 0
	sparks.clear()
	hud.combo = [{"n": 0, "t": 0}, {"n": 0, "t": 0}]


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		wins = [0, 0]
		round_no = 1
		match_over = false
		_new_round()
	_update_banner()
	if intro > 0:
		intro -= 1
	elif hitstop > 0:
		hitstop -= 1
	else:
		sim.tick([InputSetup.read("p1"), InputSetup.read("p2")])
		_handle_events()
		if sim.winner != -1:
			after += 1
			if after == END_FRAMES and not match_over:
				_end_round()
	_update_camera()
	fx.queue_redraw()


func _handle_events() -> void:
	for ev in sim.last_events:
		var a = sim.f[ev["attacker"]]
		var d = sim.f[ev["defender"]]
		var blocked: bool = ev["type"] == "block"
		var heavy: bool = ev["move"] in ["heavy", "grab"]
		hitstop = (3 if not heavy else 7) if not blocked else 3
		shake = 0.0 if blocked else (4.0 if not heavy else 10.0)
		var pos := Vector2(d.x * PPM - a.facing * 30.0, GROUND_Y - (d.y + 1.2) * PPM)
		sparks.append({"pos": pos, "t": 0, "block": blocked, "big": heavy, "dir": a.facing})
		if not blocked:
			views[ev["defender"]].flash = 5
			hud.combo[ev["attacker"]] = {"n": d.combo_hits, "t": 90}
			hud.combo[ev["defender"]] = {"n": 0, "t": 0}


func _end_round() -> void:
	if sim.winner < 2:
		wins[sim.winner] += 1
	if wins[0] >= 2 or wins[1] >= 2:
		match_over = true
		hud.banner = "%s VENCE" % sim.f[0 if wins[0] >= 2 else 1].data["name"].to_upper()
		hud.sub_banner = "Pressione R para uma nova partida"
		return
	round_no += 1
	_new_round()


func _update_banner() -> void:
	if match_over:
		return
	if intro > 0:
		hud.banner = "ROUND %d" % round_no if intro > 50 else "LUTE!"
		hud.sub_banner = ""
	elif sim.winner != -1:
		hud.banner = "EMPATE" if sim.winner == 2 else ("K.O." if sim.f[0].hp <= 0 or sim.f[1].hp <= 0 else "TEMPO")
		hud.sub_banner = ""
	else:
		hud.banner = ""
		hud.sub_banner = ""


func _update_camera() -> void:
	var a = sim.f[0]
	var b = sim.f[1]
	var dist: float = absf(a.x - b.x)
	var z: float = lerpf(1.0, 0.72, clampf((dist - 3.5) / 3.5, 0.0, 1.0))
	cam.zoom = cam.zoom.lerp(Vector2(z, z), 0.12)
	var half_view: float = 640.0 / cam.zoom.x
	var mid: float = (a.x + b.x) * 0.5 * PPM
	var limit: float = maxf(0.0, 7.0 * PPM + 120.0 - half_view)
	var target_x: float = clampf(mid, -limit, limit)
	cam.position.x = lerpf(cam.position.x, target_x, 0.2)
	var off := Vector2.ZERO
	if shake > 0.1:
		off = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		shake *= 0.8
	cam.offset = off
	# a posição Y fica fixa e o zoom ancora o chão: compensa para manter os pés visíveis
	cam.position.y = 360.0 + (1.0 - cam.zoom.x) * 120.0
	for l in layers:
		l.cam_x = cam.position.x


func _draw_fx() -> void:
	var keep: Array = []
	for s in sparks:
		s["t"] += 1
		if s["t"] > 12:
			continue
		keep.append(s)
		var k: float = float(s["t"]) / 12.0
		var col := Color(0.5, 0.75, 1.0, 1.0 - k) if s["block"] else Color(1.0, 0.85, 0.5, 1.0 - k)
		var n := 10 if s["big"] else 7
		var r0: float = 10.0 + k * (70.0 if s["big"] else 45.0)
		for i in n:
			var ang := TAU * float(i) / float(n) + float(s["t"]) * 0.05
			var dir := Vector2.from_angle(ang)
			fx.draw_line(s["pos"] + dir * r0 * 0.5, s["pos"] + dir * r0, col, 4.0 * (1.0 - k) + 1.0)
		fx.draw_circle(s["pos"], 18.0 * (1.0 - k), Color(1, 1, 1, 0.8 * (1.0 - k)))
	sparks = keep
