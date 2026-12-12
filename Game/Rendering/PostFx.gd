extends Node
## Pós-processamento do jogo (Etapa de acabamento visual). Instalado pela arena (Cemetery3D.build), por isso vale para
## luta, menu, galeria e capturas. Qualidade em user://verden.cfg [opt] post: 0 = desligado, 1 = médio, 2 = alto.
## Variável de ambiente VERDEN_POST=0/1/2 força o nível (capturas "antes/depois").
## Tudo aqui é apresentação: não toca em FightSim/FighterLogic.
##   - Environment: tonemap, ajustes, névoa de profundidade; Forward+ extra: glow (bloom), SSAO, SSIL.
##   - Luz principal com sombras (contornos não projetam sombra).
##   - Passe de tela (post_screen.gdshader) abaixo do HUD: grading, vignette, aberração, grão, pulso de impacto.

const SCREEN := preload("res://Game/Rendering/post_screen.gdshader")
const NAMES := ["DESLIGADO", "MÉDIO", "ALTO"]

static var instance: Node = null
static var arena_hint := ""   ## id da arena em luta (a cena de luta define antes de montar a arena); "" = gradação padrão (menu, galeria)

## Gradação de cor por arena [A]: tons derivados da ambientação descrita em Arenas.json (hora do dia, clima, luz). s = sombras, l = luzes,
## sat/con = saturação/contraste, vig = vinheta, mix = força do tom dividido. Só apresentação.
const GRADES := {
	"cemetery": {"s": Color(0.90, 0.94, 1.10), "l": Color(1.0, 0.98, 0.95), "sat": 1.05, "mix": 0.65},
	"jord": {"s": Color(0.95, 0.97, 1.06), "l": Color(1.07, 1.0, 0.90), "sat": 1.10},
	"portao": {"s": Color(1.0, 0.90, 0.95), "l": Color(1.08, 0.95, 0.88), "sat": 1.06, "vig": 0.34},
	"santuario": {"s": Color(0.92, 0.95, 1.06), "l": Color(1.02, 1.0, 0.98), "sat": 0.98},
	"taverna": {"s": Color(0.98, 0.93, 0.92), "l": Color(1.10, 1.0, 0.86), "sat": 1.08, "vig": 0.36},
	"masmorra": {"s": Color(0.88, 0.98, 1.0), "l": Color(1.04, 0.98, 0.9), "sat": 0.92, "vig": 0.42, "mix": 0.7},
	"palacio": {"s": Color(1.0, 0.96, 0.9), "l": Color(1.08, 1.02, 0.9), "sat": 1.04, "vig": 0.22},
	"quartel": {"s": Color(0.94, 0.95, 1.04), "l": Color(1.05, 1.0, 0.92), "sat": 1.0},
	"palusfor": {"s": Color(0.88, 0.97, 1.12), "l": Color(0.96, 1.0, 1.07), "sat": 0.94, "con": 1.04},
	"flerin": {"s": Color(1.0, 0.92, 0.96), "l": Color(1.12, 0.98, 0.82), "sat": 1.16, "vig": 0.3},
	"camara_areia": {"s": Color(1.0, 0.92, 0.94), "l": Color(1.12, 0.98, 0.84), "sat": 1.12, "vig": 0.34},
	"karamarraw": {"s": Color(0.98, 0.88, 1.08), "l": Color(1.10, 0.94, 0.90), "sat": 1.12, "vig": 0.36, "mix": 0.7},
	"camara_arenito": {"s": Color(1.0, 0.92, 0.94), "l": Color(1.12, 0.98, 0.84), "sat": 1.10, "vig": 0.34, "mix": 0.7},
	"praca_geerd": {"s": Color(0.92, 0.95, 1.08), "l": Color(1.10, 0.98, 0.90), "sat": 1.10, "vig": 0.30, "mix": 0.7},
	"selamento": {"s": Color(0.96, 0.88, 1.06), "l": Color(1.10, 0.94, 0.90), "sat": 1.08, "vig": 0.40, "mix": 0.7},
	"muros_horror": {"s": Color(0.86, 0.94, 1.06), "l": Color(0.98, 1.02, 0.98), "sat": 0.90, "con": 1.12, "vig": 0.42, "mix": 0.7},
	"yettus": {"s": Color(1.0, 0.94, 0.9), "l": Color(1.12, 1.02, 0.86), "sat": 1.10, "con": 1.08, "vig": 0.26},
	"gron": {"s": Color(0.88, 1.02, 0.96), "l": Color(1.0, 1.05, 0.90), "sat": 1.06, "vig": 0.40, "mix": 0.7},
	"montainezz": {"s": Color(0.96, 0.97, 1.06), "l": Color(1.07, 1.01, 0.94), "sat": 1.12, "vig": 0.20},
	"rodi": {"s": Color(0.94, 0.94, 1.06), "l": Color(1.09, 1.0, 0.88), "sat": 1.12, "vig": 0.32},
}

var level := 2
var env: Environment
var key: DirectionalLight3D
var layer: CanvasLayer
var rect: ColorRect
var mat: ShaderMaterial
var punch := 0.0
var impact := 0.0
var shock := -1.0
var shock_c := Vector2(0.5, 0.5)
var rays := 0.0
var zoomb := 0.0
var ult := 0.0
var ult_target := 0.0
var accent := Color(1.0, 0.85, 0.5)
var t := 0.0


static func load_level() -> int:
	var e := OS.get_environment("VERDEN_POST")
	if e != "":
		return clampi(int(e), 0, 2)
	var c := ConfigFile.new()
	if c.load("user://verden.cfg") == OK:
		return clampi(int(c.get_value("opt", "post", 2)), 0, 2)
	return 2


## Instala o pós-processamento sob `host`. Devolve o nó (ou null se desligado e sem nada a fazer).
static func install(host: Node, e: Environment, key_light: DirectionalLight3D) -> Node:
	var p: Node = (load("res://Game/Rendering/PostFx.gd") as GDScript).new()
	p.name = "PostFx"
	p.level = load_level()
	p.env = e
	p.key = key_light
	host.add_child(p)
	instance = p
	p.apply_level()
	return p


## Pulso de impacto (0..1) — chamado pela cena de luta em golpes fortes/KO/ultimate.
static func pulse(strength: float) -> void:
	if instance != null and is_instance_valid(instance):
		instance.punch = maxf(instance.punch, clampf(strength, 0.0, 1.0))


## Quadro de impacto (inversão estilizada) por `frames` quadros de 60 Hz.
static func impact_frame(frames: int, col: Color) -> void:
	if instance != null and is_instance_valid(instance):
		instance.impact = float(frames) / 60.0 + 0.0001
		instance.accent = col


static func shockwave(uv: Vector2) -> void:
	if instance != null and is_instance_valid(instance):
		instance.shock = 0.0
		instance.shock_c = uv


static func burst_rays(s: float, zoom := 0.0) -> void:
	if instance != null and is_instance_valid(instance):
		instance.rays = maxf(instance.rays, s)
		instance.zoomb = maxf(instance.zoomb, zoom)


## Grade de cena de ultimate (0 desliga).
static func ult_grade(v: float) -> void:
	if instance != null and is_instance_valid(instance):
		instance.ult_target = v


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	# serrilhado/pontilhado nas bordas dos modelos: MSAA 3D (funciona no Compatibility e no Forward+)
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED if level == 0 else (Viewport.MSAA_2X if level == 1 else Viewport.MSAA_4X)
		vp.use_taa = false


func apply_level() -> void:
	_env_profile()
	_shadows()
	_screen()


func _env_profile() -> void:
	if env == null:
		return
	if level == 0:
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.fog_enabled = false
		env.glow_enabled = false
		env.adjustment_enabled = false
		env.ssao_enabled = false
		return
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.tonemap_white = 5.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.10
	# névoa de profundidade: afasta a catedral e cria camadas (cor = baixo do céu, roxo-rosado)
	env.fog_enabled = true
	env.fog_light_color = Color(0.40, 0.26, 0.42)
	env.fog_density = 0.0045 if level == 1 else 0.0065
	env.fog_sky_affect = 0.0
	# Forward+/Mobile: bloom e oclusão ambiente (no Compatibility 4.3 estes campos são ignorados)
	env.glow_enabled = true
	env.glow_intensity = 0.55 if level == 1 else 0.85
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set("glow_levels/2", 1.0)
	env.set("glow_levels/4", 1.0)
	env.set("glow_levels/5", 0.6)
	env.ssao_enabled = false   # SSAO de meia resolução gerava quadrados em modelos toon (relato do usuário no Forward+)
	env.ssil_enabled = false
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.6
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.25


func _shadows() -> void:
	if key == null:
		return
	key.shadow_enabled = level > 0
	key.shadow_bias = 0.04
	key.shadow_normal_bias = 1.2
	key.shadow_blur = 1.6
	key.shadow_opacity = 0.85
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 16.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_shadow_atlas_set_size(4096, true)   # mais texels por personagem: sem sombra em blocos
	key.directional_shadow_fade_start = 0.85


func _screen() -> void:
	if level == 0:
		return
	layer = CanvasLayer.new()
	layer.layer = 1            # acima do 3D, abaixo do HUD (5 e 10)
	layer.name = "PostLayer"
	add_child(layer)
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SCREEN
	if level == 1:
		mat.set_shader_parameter("grain", 0.0)
		mat.set_shader_parameter("chroma", 0.0003)
	if GRADES.has(arena_hint):
		var g: Dictionary = GRADES[arena_hint]
		mat.set_shader_parameter("shadow_tone", Vector3(g["s"].r, g["s"].g, g["s"].b))
		mat.set_shader_parameter("light_tone", Vector3(g["l"].r, g["l"].g, g["l"].b))
		mat.set_shader_parameter("saturation", float(g.get("sat", 1.08)))
		mat.set_shader_parameter("contrast", float(g.get("con", 1.06)))
		mat.set_shader_parameter("vignette", float(g.get("vig", 0.28)))
		mat.set_shader_parameter("tone_mix", float(g.get("mix", 0.55)))
	rect.material = mat
	layer.add_child(rect)


func _process(d: float) -> void:
	t += d
	if mat == null:
		return
	punch = maxf(0.0, punch - d * 4.5)
	mat.set_shader_parameter("punch", punch)
	impact = maxf(0.0, impact - d)
	if shock >= 0.0:
		shock += d * 1.6
		if shock > 1.0:
			shock = -1.0
	rays = maxf(0.0, rays - d * 3.5)
	zoomb = maxf(0.0, zoomb - d * 4.0)
	ult = move_toward(ult, ult_target, d * 3.0)
	mat.set_shader_parameter("impact", 1.0 if impact > 0.0 else 0.0)
	mat.set_shader_parameter("accent", Vector3(accent.r, accent.g, accent.b))
	mat.set_shader_parameter("shock_t", shock)
	mat.set_shader_parameter("shock_c", shock_c)
	mat.set_shader_parameter("rays", rays)
	mat.set_shader_parameter("zoomblur", zoomb)
	mat.set_shader_parameter("ult", ult)
	mat.set_shader_parameter("seed", fmod(t * 37.0, 100.0))
