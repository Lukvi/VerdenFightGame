extends Node2D
## Apresentação 2D de um lutador. Não contém regra de jogo: apenas lê o FighterLogic.
## Se existirem sprites em Assets/Characters/<id>/Sprites/<anim>/*.png eles são usados
## (ver Documentation/Sprite-Spec.md). Caso contrário, desenha o "DEV RIG" provisório.

const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")

const PPM := 190.0
const GROUND_Y := 600.0
const ANIMS := ["idle", "walk", "crouch", "jump", "light", "heavy", "low", "air", "grab", "block", "hit", "ko"]
const SPRITE_PX_PER_M := 190.0 ## escala usada ao exportar sprites (altura 1.8 m ~ 342 px)

var fl                      ## FighterLogic
var char_id := ""
var pal: Dictionary = {}
var frames := {}            ## anim -> Array[Texture2D]
var sprite: Sprite2D
var flash := 0


func setup(logic, id: String, palette: Dictionary) -> void:
	fl = logic
	char_id = id
	pal = palette
	for a in ANIMS:
		var arr := TexUtil.list_frames("res://Assets/Characters/%s/Sprites/%s" % [id, a])
		if arr.size() > 0:
			frames[a] = arr
	if frames.size() > 0:
		sprite = Sprite2D.new()
		sprite.centered = false
		add_child(sprite)


func has_sprites() -> bool:
	return frames.size() > 0


func _anim_for_state() -> String:
	match fl.state:
		FighterLogic.S.WALK: return "walk"
		FighterLogic.S.CROUCH: return "crouch"
		FighterLogic.S.JUMP: return "jump"
		FighterLogic.S.BLOCK, FighterLogic.S.BLOCKSTUN: return "block"
		FighterLogic.S.HITSTUN: return "hit"
		FighterLogic.S.KO: return "ko"
		FighterLogic.S.ATTACK: return fl.move_name
	return "crouch" if fl.crouching else "idle"


func _process(_d: float) -> void:
	position = Vector2(fl.x * PPM, GROUND_Y - fl.y * PPM)
	if flash > 0:
		flash -= 1
	if sprite != null:
		var a := _anim_for_state()
		if not frames.has(a):
			a = "idle" if frames.has("idle") else frames.keys()[0]
		var arr: Array = frames[a]
		var idx := 0
		if fl.state == FighterLogic.S.ATTACK:
			var total: int = int(fl.move["startup"]) + int(fl.move["active"]) + int(fl.move["recovery"])
			idx = clampi(int(float(fl.move_frame) / float(total) * arr.size()), 0, arr.size() - 1)
		else:
			idx = int(fl.state_frame / 6) % arr.size()
		var t: Texture2D = arr[idx]
		sprite.texture = t
		# pivot nos pés: centro-inferior da imagem
		sprite.offset = Vector2(-t.get_width() * 0.5, -t.get_height())
		sprite.scale = Vector2(float(fl.facing), 1.0)
		sprite.modulate = Color(1.6, 1.4, 1.4) if flash > 0 else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if sprite != null:
		return
	_draw_dev_rig()


# ---------------------------------------------------------------- DEV RIG
func _draw_dev_rig() -> void:
	var f: int = fl.facing
	var rot := 0.0
	var lean := 0.0
	var crouch: bool = fl.crouching and fl.is_grounded()
	var hit: bool = fl.state == FighterLogic.S.HITSTUN
	if fl.state == FighterLogic.S.KO:
		rot = 80.0 * float(f) * -1.0 * (PI / 180.0) * -1.0
	if hit:
		lean = -0.18
	draw_set_transform(Vector2.ZERO, rot, Vector2(float(f), 1.0))

	var skin := Color(0.95, 0.8, 0.7)
	var main: Color = pal["main"]
	var trim: Color = pal["trim"]
	var hair: Color = pal["hair"]
	if flash > 0 or hit:
		main = main.lightened(0.35)
	var hip_y := -100.0 if crouch else -150.0
	var sh_y := hip_y - 105.0
	var bob := sin(float(fl.state_frame) * 0.1) * 3.0 if fl.state == FighterLogic.S.IDLE else 0.0
	var sh := Vector2(lean * 120.0, sh_y + bob)
	var hip := Vector2(0, hip_y)

	if pal.has("wing"):
		var wc: Color = pal["wing"]
		draw_colored_polygon(PackedVector2Array([sh + Vector2(-10, 10), sh + Vector2(-95, -70), sh + Vector2(-60, -10),
			sh + Vector2(-105, 5), sh + Vector2(-55, 40), sh + Vector2(-20, 70)]), wc)

	var swing := sin(float(fl.state_frame) * 0.3) * 28.0 if fl.state == FighterLogic.S.WALK else 0.0
	var stride := 26.0 if crouch else 14.0
	if not fl.is_grounded():
		draw_line(hip, Vector2(24, -50), main.darkened(0.3), 16.0)
		draw_line(hip, Vector2(-18, -35), main.darkened(0.3), 16.0)
	else:
		draw_line(hip, Vector2(stride + swing, 0), main.darkened(0.3), 16.0)
		draw_line(hip, Vector2(-stride - swing, 0), main.darkened(0.3), 16.0)

	draw_line(hip, sh, main, 52.0)
	draw_line(hip + Vector2(0, -6), hip + Vector2(0, -6) + Vector2(0, -8), trim, 54.0)
	if pal.has("cape"):
		var cc: Color = pal["cape"]
		draw_colored_polygon(PackedVector2Array([sh + Vector2(-20, 0), sh + Vector2(-70 - swing, 90), hip + Vector2(-50, 70), hip + Vector2(-10, 0)]), cc)
	draw_circle(sh + Vector2(0, -36), 30.0, skin)
	draw_circle(sh + Vector2(-6, -44), 31.0, hair)
	draw_circle(sh + Vector2(12, -34), 3.5, Color(0.1, 0.1, 0.12))

	# braço / arma
	var pivot := sh + Vector2(10, 18)
	var blocking: bool = fl.state == FighterLogic.S.BLOCK or fl.state == FighterLogic.S.BLOCKSTUN
	if fl.state == FighterLogic.S.ATTACK:
		var mv: Dictionary = fl.move
		var st: int = int(mv["startup"])
		var ac: int = int(mv["active"])
		var rc: int = int(mv["recovery"])
		var mf: int = fl.move_frame
		var reach: float = float(mv["range"]) * PPM
		var a0 := -110.0
		var a1 := 15.0
		if fl.move_name == "low":
			pivot = hip + Vector2(10, -10)
			a0 = 40.0
			a1 = 5.0
		elif fl.move_name == "air":
			a0 = -70.0
			a1 = 70.0
		elif fl.move_name == "grab":
			a0 = -5.0
			a1 = -5.0
		var ang := a0
		if mf <= st:
			ang = lerpf(a0, a0 + 10.0, float(mf) / float(st))
		elif mf <= st + ac:
			ang = lerpf(a0 + 10.0, a1, float(mf - st) / float(ac))
		else:
			ang = lerpf(a1, 30.0, float(mf - st - ac) / float(maxi(1, rc)))
		var dir := Vector2.from_angle(deg_to_rad(ang))
		var blade_len := reach - 20.0
		if fl.move_name == "grab":
			blade_len = 70.0
		draw_line(pivot, pivot + dir * 40.0, skin, 14.0)
		if fl.move_name != "grab":
			draw_line(pivot + dir * 40.0, pivot + dir * blade_len, Color(0.85, 0.9, 1.0), 7.0)
			if fl.is_active():
				draw_arc(pivot, blade_len, deg_to_rad(a0 + 10.0), deg_to_rad(ang), 16, Color(1, 0.85, 0.5, 0.7), 10.0)
	elif blocking:
		draw_line(pivot, pivot + Vector2(40, -45), skin, 14.0)
		draw_line(pivot + Vector2(40, -45), pivot + Vector2(46, -110), Color(0.85, 0.9, 1.0), 6.0)
	else:
		draw_line(pivot, pivot + Vector2(26, 40), skin, 14.0)
		draw_line(pivot + Vector2(26, 40), pivot + Vector2(40, -30), Color(0.85, 0.9, 1.0, 0.8), 5.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(ThemeDB.fallback_font, Vector2(-40, 24), "DEV RIG", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.35))
	# sombra
	draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0))
