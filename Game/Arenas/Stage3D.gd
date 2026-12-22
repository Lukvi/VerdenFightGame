extends Node3D
## Cenários dos personagens (Caesar, Razor, Penélope): 9 arenas construídas por código com peças simples, no mesmo estilo do
## Cemitério. Mesma interface de Cemetery3D (key_light, fill_light, env, build). CRIAÇÃO ORIGINAL a partir do briefing do
## responsável [C] (nomes de lugares e elementos interativos); a arte final pode substituir as peças sem mudar a cena de luta.
## Interações são SÓ VISUAIS (não causam dano nem alteram a simulação): objetos que voam com golpes, portão/masmorra/deserto
## que se transformam nas ultimates, estátuas que golpeiam o chão com a luta longa, névoa que reage às conjurações.
const PostFx = preload("res://Game/Rendering/PostFx.gd")
const ArenaPolish = preload("res://Game/Arenas/ArenaPolish.gd")

const SKY := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 top : source_color;
uniform vec4 mid : source_color;
uniform vec4 low : source_color;
void fragment() {
	float y = 1.0 - UV.y;
	vec3 c = mix(low.rgb, mid.rgb, smoothstep(0.0, 0.45, y));
	c = mix(c, top.rgb, smoothstep(0.40, 1.0, y));
	ALBEDO = c;
}
"""
const WATER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 deep : source_color;
uniform vec4 foam : source_color;
uniform float speed = 0.6;
void fragment() {
	float w = sin(UV.x * 40.0 + TIME * speed * 3.0) * 0.5 + sin(UV.x * 17.0 - TIME * speed * 2.0 + UV.y * 9.0) * 0.5;
	float band = smoothstep(0.55, 0.95, w * 0.5 + 0.5 + UV.y * 0.3);
	ALBEDO = mix(deep.rgb, foam.rgb, band * (0.35 + 0.35 * (1.0 - UV.y)));
}
"""

const THEMES := {
	"jord": {"name": "Praia Real de Jord", "desc": "Ondas, areia clara e rochas. Caixas de mantimentos militares voam com os golpes e as ondas batem nas bordas.",
		"sky": [Color(0.30, 0.55, 0.85), Color(0.62, 0.78, 0.92), Color(0.98, 0.86, 0.66)], "floor": Color(0.82, 0.72, 0.52), "line": Color(0.72, 0.62, 0.44),
		"bg": Color(0.55, 0.75, 0.92), "amb": Color(0.80, 0.78, 0.72), "key": Color(1.0, 0.92, 0.75), "fill": Color(0.6, 0.75, 1.0), "fog": 0.0},
	"portao": {"name": "Portão Leste de Nagdaar", "desc": "Portão de ferro, poeira e fumaça vermelha. Na ultimate o portão cede e a luta segue na Praça Central de Hyjnottir.",
		"sky": [Color(0.20, 0.07, 0.07), Color(0.45, 0.16, 0.12), Color(0.80, 0.42, 0.25)], "floor": Color(0.36, 0.30, 0.28), "line": Color(0.22, 0.18, 0.17),
		"bg": Color(0.25, 0.09, 0.08), "amb": Color(0.62, 0.45, 0.42), "key": Color(1.0, 0.68, 0.5), "fill": Color(0.8, 0.4, 0.4), "fog": 0.012},
	"santuario": {"name": "Santuário do Vestígio", "desc": "Colunas escuras, névoa branca, seis estátuas ciclópicas e a cratera do Vestígio. Com a luta longa, as estátuas golpeiam o chão.",
		"sky": [Color(0.04, 0.03, 0.10), Color(0.16, 0.12, 0.30), Color(0.40, 0.45, 0.70)], "floor": Color(0.18, 0.17, 0.24), "line": Color(0.10, 0.09, 0.15),
		"bg": Color(0.04, 0.03, 0.10), "amb": Color(0.50, 0.52, 0.72), "key": Color(0.8, 0.85, 1.0), "fill": Color(0.5, 0.35, 0.9), "fog": 0.02},
	"taverna": {"name": "Taverna dos Aldiva", "desc": "Taverna destruída: garrafas quebradas, mesas viradas e marcas de projéteis. Copos e garrafas voam com os golpes.",
		"sky": [Color(0.10, 0.06, 0.04), Color(0.20, 0.12, 0.08), Color(0.35, 0.22, 0.12)], "floor": Color(0.32, 0.21, 0.12), "line": Color(0.20, 0.13, 0.07),
		"bg": Color(0.08, 0.05, 0.03), "amb": Color(0.72, 0.55, 0.40), "key": Color(1.0, 0.78, 0.5), "fill": Color(0.5, 0.4, 0.35), "fog": 0.0},
	"masmorra": {"name": "Masmorras dos Muros do Horror", "desc": "Corredor úmido, tochas fracas, celas de ferro e licantropos acorrentados. Na ultimate a parede cai e a luta vai à Sala do Trono de Kizaki.",
		"sky": [Color(0.03, 0.04, 0.05), Color(0.07, 0.09, 0.10), Color(0.14, 0.16, 0.16)], "floor": Color(0.17, 0.19, 0.19), "line": Color(0.09, 0.10, 0.10),
		"bg": Color(0.03, 0.04, 0.05), "amb": Color(0.45, 0.52, 0.52), "key": Color(0.8, 0.9, 0.85), "fill": Color(0.4, 0.55, 0.5), "fog": 0.01},
	"palacio": {"name": "Palácio de Casthiel", "desc": "Dimensão etérea de mármore dourado, seis estátuas ciclópicas e a cratera do Vestígio. Com a luta longa, as estátuas lançam feitiços arcanos.",
		"sky": [Color(0.12, 0.08, 0.24), Color(0.34, 0.24, 0.50), Color(0.92, 0.80, 0.58)], "floor": Color(0.80, 0.72, 0.52), "line": Color(0.56, 0.48, 0.30),
		"bg": Color(0.15, 0.10, 0.28), "amb": Color(0.88, 0.80, 0.78), "key": Color(1.0, 0.92, 0.72), "fill": Color(0.6, 0.5, 1.0), "fog": 0.008},
	"quartel": {"name": "Quartel Leste de Nagdaar", "desc": "Praça de armas diante do portão destruído, muralha com fissuras mágicas e destroços. Madeira e metal voam com os golpes.",
		"sky": [Color(0.14, 0.16, 0.26), Color(0.40, 0.36, 0.46), Color(0.85, 0.60, 0.48)], "floor": Color(0.42, 0.38, 0.35), "line": Color(0.28, 0.25, 0.23),
		"bg": Color(0.14, 0.15, 0.24), "amb": Color(0.66, 0.60, 0.66), "key": Color(1.0, 0.80, 0.65), "fill": Color(0.55, 0.5, 0.9), "fog": 0.006},
	"palusfor": {"name": "Pântano Palusfor", "desc": "Região gelada de águas rasas, vegetação retorcida e névoa constante, com reflexos etéreos no piso. A névoa reage às conjurações.",
		"sky": [Color(0.05, 0.12, 0.14), Color(0.16, 0.30, 0.30), Color(0.55, 0.72, 0.62)], "floor": Color(0.14, 0.24, 0.24), "line": Color(0.30, 0.55, 0.50),
		"bg": Color(0.07, 0.16, 0.17), "amb": Color(0.62, 0.78, 0.74), "key": Color(0.75, 1.0, 0.9), "fill": Color(1.0, 0.6, 0.85), "fog": 0.03},
	"camara_areia": {"name": "Beco da Câmara de Areia", "desc": "Beco de adobe ao lado da Câmara de Areia, no Distrito Real de Flerin, ao fim da tarde. A parede dos fundos pode ceder.",
		"sky": [Color(0.22, 0.13, 0.34), Color(0.78, 0.38, 0.30), Color(1.0, 0.72, 0.40)], "floor": Color(0.70, 0.52, 0.36), "line": Color(0.54, 0.39, 0.27),
		"bg": Color(0.36, 0.20, 0.30), "amb": Color(0.86, 0.66, 0.56), "key": Color(1.0, 0.66, 0.38), "fill": Color(0.55, 0.42, 0.78), "fog": 0.004},
	"karamarraw": {"name": "Karamarraw — Praia dos Esqueletos", "desc": "Praia de areia fina cercada por rochas escuras, mata de árvores colossais retorcidas e esqueletos de uma expedição perdida. Pôr do sol vermelho e arroxeado, sem nenhum ser vivo.",
		"sky": [Color(0.20, 0.08, 0.30), Color(0.62, 0.22, 0.36), Color(0.95, 0.48, 0.38)], "floor": Color(0.82, 0.72, 0.60), "line": Color(0.70, 0.60, 0.50),
		"bg": Color(0.30, 0.12, 0.30), "amb": Color(0.78, 0.60, 0.66), "key": Color(1.0, 0.56, 0.42), "fill": Color(0.62, 0.45, 0.85), "fog": 0.010,
		"module": "res://Game/Arenas/Karamarraw.gd", "no_grid": true},
	"selamento": {"name": "Karamarraw — Círculo de Selamento", "desc": "Planície sombria com um círculo perfeito de terra queimada, solo morto e ossadas antigas: o selo onde Razor ficou preso por mil anos. As runas do anel pulsam e reagem aos golpes fortes.",
		"sky": [Color(0.10, 0.03, 0.06), Color(0.34, 0.09, 0.12), Color(0.62, 0.20, 0.16)], "floor": Color(0.30, 0.22, 0.21), "line": Color(0.20, 0.14, 0.14),
		"bg": Color(0.14, 0.04, 0.07), "amb": Color(0.58, 0.42, 0.48), "key": Color(1.0, 0.44, 0.32), "fill": Color(0.55, 0.45, 0.85), "fog": 0.014,
		"module": "res://Game/Arenas/Selamento.gd", "no_grid": true},
	"camara_arenito": {"name": "Zigurate de Flerin — Câmara de Arenito", "desc": "Grande salão de adobe com pilares de runas antigas, tapeçarias, mesa oval do Alto Comando e tochas. Feixes de luz poeirenta; vasos de cerâmica tombam com golpes fortes.",
		"sky": [Color(0.12, 0.07, 0.06), Color(0.26, 0.15, 0.10), Color(0.50, 0.32, 0.20)], "floor": Color(0.74, 0.58, 0.42), "line": Color(0.50, 0.38, 0.28),
		"bg": Color(0.14, 0.08, 0.06), "amb": Color(0.72, 0.54, 0.42), "key": Color(1.0, 0.80, 0.56), "fill": Color(0.80, 0.55, 0.40), "fog": 0.004,
		"module": "res://Game/Arenas/CamaraArenito.gd", "no_grid": true},
	"praca_geerd": {"name": "Veroogh — Praça de Geerd ao Entardecer", "desc": "Povoado congelado do norte: praça com estátuas de mármore cobertas de neve, lanternas de chama viva e a estalagem O Porco Dourado. Neve caindo ao entardecer.",
		"sky": [Color(0.16, 0.14, 0.32), Color(0.62, 0.36, 0.50), Color(0.98, 0.66, 0.50)], "floor": Color(0.86, 0.88, 0.98), "line": Color(0.62, 0.64, 0.76),
		"bg": Color(0.26, 0.22, 0.40), "amb": Color(0.70, 0.72, 0.90), "key": Color(1.0, 0.62, 0.48), "fill": Color(0.55, 0.65, 1.0), "fog": 0.012,
		"module": "res://Game/Arenas/PracaGeerd.gd", "no_grid": true},
	"muros_horror": {"name": "Topo dos Muros do Horror", "desc": "Passarela molhada no alto da Fortaleza de Nagdaar, em noite de tempestade: relâmpagos, chuva, tochas de chama esverdeada e a lua encoberta.",
		"sky": [Color(0.02, 0.03, 0.08), Color(0.07, 0.09, 0.18), Color(0.20, 0.24, 0.36)], "floor": Color(0.14, 0.14, 0.18), "line": Color(0.08, 0.08, 0.10),
		"bg": Color(0.03, 0.04, 0.09), "amb": Color(0.30, 0.34, 0.46), "key": Color(0.62, 0.70, 0.95), "fill": Color(0.32, 0.62, 0.50), "fog": 0.012,
		"module": "res://Game/Arenas/MurosHorror.gd", "no_grid": true},
	"yettus": {"name": "Deserto Yettus — Minas de Flerin", "desc": "Dunas como ondas e rochas sedimentares sob o sol escaldante, com a mina colapsada e as muralhas de Flerin ao longe.",
		"sky": [Color(0.30, 0.52, 0.86), Color(0.72, 0.80, 0.90), Color(0.98, 0.86, 0.66)], "floor": Color(0.78, 0.64, 0.46), "line": Color(0.70, 0.56, 0.40),
		"bg": Color(0.72, 0.62, 0.50), "amb": Color(0.95, 0.85, 0.72), "key": Color(1.0, 0.93, 0.80), "fill": Color(0.70, 0.80, 1.0), "fog": 0.006,
		"module": "res://Game/Arenas/Yettus.gd", "no_grid": true},
	"gron": {"name": "Floresta Gron — Clareira dos Haddock", "desc": "Clareira noturna sob árvores imensas que formam um arco natural, com folhas de brilho suave e uma fogueira de chamas esverdeadas.",
		"sky": [Color(0.01, 0.03, 0.05), Color(0.03, 0.08, 0.10), Color(0.08, 0.16, 0.16)], "floor": Color(0.10, 0.16, 0.10), "line": Color(0.06, 0.10, 0.06),
		"bg": Color(0.02, 0.05, 0.06), "amb": Color(0.22, 0.38, 0.34), "key": Color(0.50, 0.68, 0.95), "fill": Color(0.30, 0.65, 0.50), "fog": 0.018,
		"module": "res://Game/Arenas/Gron.gd", "no_grid": true},
	"montainezz": {"name": "Templo Yak — Montainezz", "desc": "Salão de pedra com vitrais, fontes, runas que brilham e uma abertura para as montanhas nevadas ao amanhecer.",
		"sky": [Color(0.40, 0.52, 0.78), Color(0.85, 0.80, 0.82), Color(1.0, 0.82, 0.58)], "floor": Color(0.62, 0.60, 0.62), "line": Color(0.50, 0.48, 0.52),
		"bg": Color(0.50, 0.48, 0.55), "amb": Color(0.85, 0.82, 0.90), "key": Color(1.0, 0.82, 0.58), "fill": Color(0.70, 0.78, 1.0), "fog": 0.004,
		"module": "res://Game/Arenas/Montainezz.gd", "no_grid": true},
	"rodi": {"name": "Rodi — Canais ao Alvorecer", "desc": "Cidade sobre canais ao fim da madrugada: gôndolas em estacas, fachadas coloridas, lamparinas em varais de ferro e a taverna ainda acesa. O céu promete o alvorecer.",
		"sky": [Color(0.06, 0.09, 0.22), Color(0.26, 0.38, 0.62), Color(0.96, 0.66, 0.52)], "floor": Color(0.34, 0.33, 0.36), "line": Color(0.26, 0.25, 0.28),
		"bg": Color(0.10, 0.13, 0.26), "amb": Color(0.55, 0.60, 0.78), "key": Color(0.55, 0.65, 0.95), "fill": Color(0.55, 0.62, 0.95), "fog": 0.006,
		"module": "res://Game/Arenas/Rodi.gd", "no_grid": true},
	"flerin": {"name": "Muralhas de Flerin", "desc": "Muralhas no deserto ao pôr do sol, no Distrito de Khemi. Na ultimate a luta passa ao pátio da Estalagem Nishem.",
		"sky": [Color(0.35, 0.20, 0.38), Color(0.88, 0.45, 0.30), Color(1.0, 0.80, 0.45)], "floor": Color(0.78, 0.60, 0.40), "line": Color(0.62, 0.46, 0.30),
		"bg": Color(0.50, 0.28, 0.32), "amb": Color(0.90, 0.72, 0.60), "key": Color(1.0, 0.72, 0.42), "fill": Color(0.6, 0.45, 0.8), "fog": 0.0},
}

var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var env: Environment
var theme_id := "jord"
var th: Dictionary
var props: Array = []        # {n: Node3D, v: Vector3, home: Vector3, spin: float}
var torches: Array = []      # OmniLight3D
var statues: Array = []      # {n, base_y}
var swap_nodes: Array = []   # nós do "cenário B" (revelado na ultimate)
var gate_nodes: Array = []   # peças do cenário A que caem na ultimate
var mist: Array = []         # planos de névoa
var rng := RandomNumberGenerator.new()
var clock := 0.0
var fight_t := 0.0
var swapped := 0.0
var slam_t := 0.0
var slam_ring: MeshInstance3D
var water_mat: ShaderMaterial
var wall_bricks: Array = []   # tijolos da parede destrutível: {n, home, x, y}
var wall_broken := false
var wall_back: Array = []    # fatias do fundo da parede
var wall_hole: Node3D        # interior revelado quando a parede cede
var dust_boost := 0.0


static func theme_name(id: String) -> String:
	return String(THEMES.get(id, {}).get("name", id))


## Variantes de hora do dia/clima por arena. "th" sobrescreve a paleta do tema; o módulo recebe `variant` para os extras.
const VARIANTS := {
	"yettus": {"noite": {"label": "NOITE", "th": {
		"sky": [Color(0.02, 0.03, 0.10), Color(0.08, 0.11, 0.26), Color(0.22, 0.26, 0.46)], "floor": Color(0.30, 0.27, 0.26), "line": Color(0.22, 0.20, 0.20),
		"bg": Color(0.10, 0.12, 0.22), "amb": Color(0.45, 0.52, 0.80), "key": Color(0.60, 0.70, 1.0), "fill": Color(0.45, 0.55, 0.95), "fog": 0.008}}},
}

## Lista de variantes [{id, label}] — o primeiro é sempre a versão padrão ("DIA" ou o horário original).
static func variant_options(id: String) -> Array:
	var out := [{"id": "", "label": String(DEFAULT_LABEL.get(id, "PADRÃO"))}]
	if VARIANTS.has(id):
		for k in VARIANTS[id]:
			out.append({"id": String(k), "label": String(VARIANTS[id][k]["label"])})
	return out
const DEFAULT_LABEL := {"yettus": "DIA"}


## Primeira frase da descrição da arena (Arenas.json), para a legenda da intro.
static func arena_blurb(id: String) -> String:
	var f := FileAccess.open("res://Game/Data/Arenas.json", FileAccess.READ)
	if f == null:
		return ""
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for a in d.get("arenas", []):
			if String(a.get("id", "")) == id:
				var t := String(a.get("desc", ""))
				var i := t.find(". ")
				t = t if i < 0 else t.substr(0, i + 1)
				if t.length() > 92:   # legenda de uma linha: corta na última vírgula que cabe
					var c := t.substr(0, 92).rfind(",")
					t = (t.substr(0, c) + ".") if c > 30 else t.substr(0, 90) + "…"
				return t
	return ""


## Qualidade dos cenários 0/1/2: opção do jogador (user://verden.cfg) ou VERDEN_ARENAQ (capturas/testes).
static func load_quality() -> int:
	var e := OS.get_environment("VERDEN_ARENAQ")
	if e != "":
		return clampi(int(e), 0, 2)
	var c := ConfigFile.new()
	if c.load("user://verden.cfg") == OK:
		return clampi(int(c.get_value("opt", "arena_q", 2)), 0, 2)
	return 2


static func has_theme(id: String) -> bool:
	return THEMES.has(id)


func setup(id: String, var_id := "") -> void:
	theme_id = id
	th = THEMES[id]
	variant = var_id
	if var_id != "" and VARIANTS.has(id) and (VARIANTS[id] as Dictionary).has(var_id):
		th = th.duplicate()
		th.merge(VARIANTS[id][var_id]["th"], true)


# ------------------------------------------------------------------ peças
const SURF := """
shader_type spatial;
render_mode unshaded;
uniform vec4 base : source_color = vec4(0.5, 0.5, 0.5, 1.0);
varying vec3 wpos;
varying vec3 wnor;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 q = abs(wnor.z) > 0.5 ? wpos.xy : (abs(wnor.x) > 0.5 ? wpos.zy : wpos.xz);
	float n = vnoise(q * 1.3) * 0.6 + vnoise(q * 4.7) * 0.3 + vnoise(q * 13.0) * 0.1;
	vec3 c = base.rgb * (0.88 + 0.24 * n);
	float up = clamp(wnor.y, 0.0, 1.0);
	c *= 0.92 + 0.14 * up + 0.05 * wnor.x;                                   // luz de cima e leve direcional
	float ao = mix(0.70, 1.0, smoothstep(0.0, 2.2, wpos.y));                    // escurece o pé das paredes (oclusão falsa)
	c *= mix(ao, 1.0, up);
	ALBEDO = c;
}
"""
var _surf_shader: Shader


func _flat(c: Color) -> Material:
	if c.a < 0.99:
		var t := StandardMaterial3D.new()
		t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.albedo_color = c
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return t
	if _surf_shader == null:
		_surf_shader = Shader.new()
		_surf_shader.code = SURF
	var m := ShaderMaterial.new()
	m.shader = _surf_shader
	m.set_shader_parameter("base", c)
	return m


func _box(pos: Vector3, size: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _flat(c)
	mi.position = pos
	(parent if parent != null else self).add_child(mi)
	return mi


func _cyl(pos: Vector3, r: float, h: float, c: Color, seg := 12, parent: Node3D = null, r2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r if r2 < 0.0 else r2
	cy.bottom_radius = r
	cy.height = h
	cy.radial_segments = seg
	mi.mesh = cy
	mi.material_override = _flat(c)
	mi.position = pos + Vector3(0, h * 0.5, 0)
	(parent if parent != null else self).add_child(mi)
	return mi


func _disc(pos: Vector3, r: float, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := _cyl(pos, r, 0.03, c, 40, parent)
	mi.position = pos + Vector3(0, 0.015, 0)
	return mi


func _tri(pos: Vector3, r: float, h: float, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := _cyl(pos, r, h, c, 4, parent, 0.0)
	mi.rotation_degrees.y = 45
	return mi


func _prop(kind: String, pos: Vector3, size: Vector3, c: Color, spin := 4.0) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	match kind:
		"bottle":
			_cyl(Vector3.ZERO, size.x, size.y, c, 8, n)
			_cyl(Vector3(0, size.y, 0), size.x * 0.35, size.y * 0.45, c, 8, n)
		"cup":
			_cyl(Vector3.ZERO, size.x, size.y, c, 10, n, size.x * 1.3)
		_:
			_box(Vector3(0, size.y * 0.5, 0), size, c, n)
	props.append({"n": n, "v": Vector3.ZERO, "home": pos, "spin": spin, "w": 0.0})


## Chama de partículas (quads macios aditivos subindo e esvaziando). `w` = largura da base; `h` = altura aproximada.
func _flame(pos: Vector3, w := 0.2, h := 0.7, amount := 18) -> CPUParticles3D:
	var pt := CPUParticles3D.new()
	pt.position = pos
	pt.amount = amount
	pt.lifetime = 0.9
	pt.local_coords = false
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pt.emission_box_extents = Vector3(w * 0.5, 0.02, 0.05)
	pt.direction = Vector3(0, 1, 0)
	pt.spread = 10.0
	pt.gravity = Vector3(0, 0.2, 0)
	pt.initial_velocity_min = h * 0.55
	pt.initial_velocity_max = h * 0.95
	pt.scale_amount_min = w * 0.5 + 0.08
	pt.scale_amount_max = w * 0.8 + 0.14
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.7))
	sc.add_point(Vector2(0.35, 1.0))
	sc.add_point(Vector2(1, 0.1))
	pt.scale_amount_curve = sc
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.9, 0.5, 0.0), Color(1.0, 0.65, 0.18, 0.30), Color(0.95, 0.3, 0.05, 0.22), Color(0.4, 0.08, 0.02, 0.0)])
	pt.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_tex()
	m.no_depth_test = false
	q.material = m
	pt.mesh = q
	add_child(pt)
	return pt


func _torch(pos: Vector3, col := Color(1.0, 0.65, 0.3), e := 1.0) -> void:
	_box(pos, Vector3(0.12, 0.5, 0.12), Color(0.15, 0.10, 0.07))
	_flame(pos + Vector3(0, 0.5, 0.05), 0.1, 0.55, 14)
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.light_energy = e
	lt.omni_range = 5.0
	lt.position = pos + Vector3(0, 0.7, 0.4)
	add_child(lt)
	torches.append(lt)


func _statue(pos: Vector3, s: float, c: Color, weapon: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	_box(Vector3(0, 0.5 * s, 0), Vector3(1.6, 1.0, 1.2) * s, c, n)           # pedestal
	_box(Vector3(0, 2.1 * s, 0), Vector3(0.9, 2.2, 0.6) * s, c, n)           # corpo
	_box(Vector3(0, 3.5 * s, 0), Vector3(0.5, 0.55, 0.5) * s, c, n)          # cabeça
	var arm := Node3D.new()
	arm.position = Vector3(0.62 * s, 2.9 * s, 0)
	n.add_child(arm)
	_box(Vector3(0.12 * s, -0.5 * s, 0), Vector3(0.32, 1.1, 0.32) * s, c, arm)
	_box(Vector3(0.22 * s, -1.25 * s, 0), Vector3(0.14, 1.8, 0.1) * s, weapon, arm)   # arma antiga
	statues.append({"n": n, "arm": arm, "x": pos.x, "z": pos.z, "s": s})


func _crater(pos: Vector3, r: float) -> void:
	_disc(pos + Vector3(0, 0.01, 0), r, Color(0.10, 0.06, 0.20))
	_disc(pos + Vector3(0, 0.02, 0), r * 0.78, Color(0.20, 0.30, 0.78))
	_disc(pos + Vector3(0, 0.03, 0), r * 0.5, Color(0.55, 0.30, 0.85))
	_disc(pos + Vector3(0, 0.04, 0), r * 0.22, Color(0.85, 0.9, 1.0))


func _pillar(pos: Vector3, h: float, c: Color, cap: Color, w := 0.7) -> void:
	_box(pos + Vector3(0, 0.15, 0), Vector3(w * 1.5, 0.3, w * 1.5), cap)
	_cyl(pos + Vector3(0, 0.3, 0), w * 0.5, h, c, 10)
	_box(pos + Vector3(0, h + 0.4, 0), Vector3(w * 1.5, 0.25, w * 1.5), cap)


static var _soft: GradientTexture2D

static func _soft_tex() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


func _mist_plane(pos: Vector3, size: Vector2, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var mm := _flat(c)
	if mm is StandardMaterial3D:
		(mm as StandardMaterial3D).albedo_texture = _soft_tex()   # bordas suaves (antes eram retângulos duros)
	mi.material_override = mm
	mi.position = pos
	add_child(mi)
	mist.append({"n": mi, "x": pos.x, "a": c.a, "ph": rng.randf() * 6.0})


func _skyline(z: float, h0: float, c: Color, parent: Node3D = null, spread := 30.0, pyr := true) -> void:
	var x := -spread
	while x < spread:
		var h := rng.randf_range(h0 * 0.6, h0 * 1.4)
		var w := rng.randf_range(1.6, 3.4)
		_box(Vector3(x, h * 0.5, z), Vector3(w, h, 1.2), c, parent)
		if pyr:
			_tri(Vector3(x, h, z), w * 0.8, rng.randf_range(1.5, 3.5), c, parent)
		x += w + rng.randf_range(0.4, 2.2)


# ------------------------------------------------------------------ construção
func build() -> void:
	if th.is_empty():
		setup(theme_id)
	rng.seed = hash(theme_id)
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(160, 70)
	sky.mesh = q
	var sh := Shader.new()
	sh.code = SKY
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("top", th["sky"][0])
	sm.set_shader_parameter("mid", th["sky"][1])
	sm.set_shader_parameter("low", th["sky"][2])
	sky.material_override = sm
	sky.position = Vector3(0, 22, -40)
	add_child(sky)
	# chão
	var fc := _box(Vector3(0, -0.15, -0.5), Vector3(40, 0.3, 11), th["floor"])
	var lm := StandardMaterial3D.new()
	lm.albedo_color = th["floor"]
	lm.roughness = 0.9
	fc.material_override = lm
	for i in (range(-18, 19) if not th.get("no_grid", false) else []):
		_box(Vector3(float(i) * 1.1, 0.004, 1.2), Vector3(0.03, 0.01, 4.8), th["line"])
	for zz in ([-0.6, 0.8, 2.1, 3.2] if not th.get("no_grid", false) else []):
		_box(Vector3(0, 0.004, zz), Vector3(40, 0.01, 0.03), th["line"])
	_box(Vector3(0, -0.15, -22.0), Vector3(90, 0.3, 32), (th["floor"] as Color).darkened(0.45))
	if th.has("module"):
		_theme_module()
	else:
		call("_theme_" + theme_id)
	# luzes e ambiente
	key_light = DirectionalLight3D.new()
	key_light.light_color = th["key"]
	key_light.light_energy = 1.0
	key_light.rotation_degrees = Vector3(-32, 38, 0)
	add_child(key_light)
	fill_light = DirectionalLight3D.new()
	fill_light.light_color = th["fill"]
	fill_light.light_energy = 0.45
	fill_light.rotation_degrees = Vector3(-12, -140, 0)
	add_child(fill_light)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = th["bg"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = th["amb"]
	e.ambient_light_energy = 0.45
	if float(th["fog"]) > 0.0:
		e.fog_enabled = true
		e.fog_light_color = (th["sky"][2] as Color).lerp(th["amb"], 0.5)
		e.fog_density = float(th["fog"])
	we.environment = e
	env = e
	add_child(we)
	PostFx.install(self, e, key_light)
	if module != null:
		module.post_build(key_light, fill_light, e)
	ArenaPolish.apply(self, th, load_quality(), not th.has("module"))
	slam_ring = _cyl(Vector3(0, 0.05, 0.4), 0.5, 0.05, Color(1, 0.8, 0.5, 0.0), 32)
	slam_ring.visible = false
	for sw in swap_nodes:
		sw.visible = false


# -- temas ------------------------------------------------------------------
func _theme_jord() -> void:
	# mar com ondas animadas ao fundo + espuma nas bordas
	var wm := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(120, 14)
	wm.mesh = q
	var sh := Shader.new()
	sh.code = WATER
	water_mat = ShaderMaterial.new()
	water_mat.shader = sh
	water_mat.set_shader_parameter("deep", Color(0.10, 0.42, 0.62))
	water_mat.set_shader_parameter("foam", Color(0.95, 0.98, 1.0))
	wm.material_override = water_mat
	wm.position = Vector3(0, 3.2, -26)
	add_child(wm)
	_box(Vector3(0, -0.09, -21.0), Vector3(120, 0.2, 14), Color(0.16, 0.50, 0.66))   # mar raso até o horizonte (antes aparecia uma faixa marrom)
	_box(Vector3(0, -0.14, -9.0), Vector3(60, 0.3, 8), Color(0.88, 0.80, 0.62))
	_box(Vector3(0, -0.12, -13.5), Vector3(60, 0.25, 1.2), Color(0.95, 0.97, 1.0))   # linha de espuma
	for x in [-14.0, -8.5, 9.5, 15.0]:   # rochas
		_box(Vector3(x, 0.8, -6.0), Vector3(2.2, 1.6, 1.8), Color(0.38, 0.35, 0.36))
		_box(Vector3(x + 0.5, 1.7, -6.0), Vector3(1.3, 0.8, 1.2), Color(0.45, 0.42, 0.42))
	for i in 5:
		_prop("crate", Vector3(-6.0 + i * 3.1, 0.0, -2.2 - (i % 2) * 0.7), Vector3(0.7, 0.7, 0.7), Color(0.55, 0.38, 0.20), 3.0)
	for s in [-1.0, 1.0]:   # ondas nas bordas
		_box(Vector3(s * 12.5, 0.06, 0.4), Vector3(3.0, 0.12, 6.0), Color(0.78, 0.92, 0.98, 0.6))
	for i in 4:   # estandartes reais
		_box(Vector3(-11.0 + i * 7.3, 2.0, -5.0), Vector3(0.08, 4.0, 0.08), Color(0.30, 0.22, 0.14))
		_box(Vector3(-10.7 + i * 7.3, 3.3, -5.0), Vector3(0.7, 1.0, 0.03), Color(0.70, 0.12, 0.14))


func _theme_portao() -> void:
	_skyline(-16.0, 7.0, Color(0.20, 0.10, 0.10), null, 30.0)
	var iron := Color(0.07, 0.06, 0.07)
	# muralha + portão de ferro (cai na ultimate)
	_box(Vector3(-9.0, 3.0, -5.4), Vector3(14.0, 6.0, 1.2), Color(0.28, 0.22, 0.20))
	_box(Vector3(9.0, 3.0, -5.4), Vector3(14.0, 6.0, 1.2), Color(0.28, 0.22, 0.20))
	for i in 9:
		var g := _box(Vector3(-2.0 + float(i) * 0.5, 2.1, -5.4), Vector3(0.1, 4.2, 0.1), iron)
		gate_nodes.append(g)
	gate_nodes.append(_box(Vector3(0, 1.0, -5.4), Vector3(4.4, 0.12, 0.1), iron))
	gate_nodes.append(_box(Vector3(0, 3.4, -5.4), Vector3(4.4, 0.12, 0.1), iron))
	gate_nodes.append(_box(Vector3(0, 4.4, -5.4), Vector3(4.6, 0.5, 0.2), Color(0.20, 0.15, 0.14)))
	_torch(Vector3(-2.8, 2.0, -4.7), Color(1.0, 0.45, 0.30), 1.2)
	_torch(Vector3(2.8, 2.0, -4.7), Color(1.0, 0.45, 0.30), 1.2)
	for i in 3:
		_mist_plane(Vector3(-8.0 + i * 8.0, 1.6, -3.2 + i * 0.3), Vector2(9.0, 3.2), Color(0.75, 0.15, 0.12, 0.16))   # fumaça vermelha
	# Praça Central de Hyjnottir (revelada quando o portão cai)
	var sq := Node3D.new()
	add_child(sq)
	swap_nodes.append(sq)
	_skyline(-5.5, 6.0, Color(0.42, 0.34, 0.34), sq, 26.0, false)
	_box(Vector3(0, 0.6, -5.2), Vector3(5.0, 1.2, 1.4), Color(0.50, 0.42, 0.40), sq)
	_cyl(Vector3(0, 1.2, -5.2), 0.8, 1.6, Color(0.60, 0.52, 0.48), 14, sq)   # fonte
	for i in 4:
		_prop("crate", Vector3(-5.0 + i * 3.4, 0.0, -2.4), Vector3(0.6, 0.6, 0.6), Color(0.40, 0.28, 0.20), 3.0)


func _six_statues(col: Color, weapon: Color) -> void:
	var xs := [-12.5, -8.0, -3.6, 3.6, 8.0, 12.5]
	for i in 6:
		_statue(Vector3(xs[i], 0.0, -4.6 - float(i % 2) * 0.6), 1.0 if i % 2 == 0 else 0.9, col, weapon)


func _theme_santuario() -> void:
	var col := Color(0.12, 0.11, 0.18)
	for i in 8:
		_pillar(Vector3(-17.0 + i * 4.8, 0.0, -9.0), 7.0, Color(0.15, 0.14, 0.22), Color(0.10, 0.09, 0.14), 0.9)
	_six_statues(col, Color(0.28, 0.27, 0.38))
	_crater(Vector3(0, 0.0, 0.4), 2.2)
	for i in 4:
		_mist_plane(Vector3(-10.0 + i * 7.0, 1.0, -2.0 + (i % 2)), Vector2(10.0, 2.6), Color(0.88, 0.92, 1.0, 0.13))   # névoa branca
	for x in [-6.0, 6.0]:
		_prop("crate", Vector3(x, 0.0, -2.8), Vector3(0.4, 0.5, 0.4), Color(0.22, 0.2, 0.3), 2.0)


func _theme_taverna() -> void:
	var wood := Color(0.24, 0.15, 0.09)
	_box(Vector3(0, 3.0, -5.6), Vector3(40, 6.0, 0.5), Color(0.16, 0.10, 0.06))
	for i in 13:
		_box(Vector3(-18.0 + i * 3.0, 3.0, -5.3), Vector3(0.18, 6.0, 0.15), wood)
	_box(Vector3(0, 6.0, -5.2), Vector3(40, 0.35, 0.8), wood)
	# balcão com copos e prateleira de garrafas
	_box(Vector3(-9.0, 0.55, -4.6), Vector3(8.0, 1.1, 1.0), Color(0.30, 0.19, 0.10))
	_box(Vector3(-9.0, 2.4, -5.2), Vector3(8.0, 0.1, 0.5), wood)
	for i in 6:
		_prop("bottle", Vector3(-12.0 + i * 1.2, 2.45, -5.2), Vector3(0.07, 0.3, 0.07), Color(0.20, 0.45, 0.30), 6.0)
	for i in 5:
		_prop("cup", Vector3(-12.0 + i * 1.6, 1.1, -4.5), Vector3(0.09, 0.16, 0.09), Color(0.75, 0.62, 0.35), 6.0)
	# mesas viradas e cadeiras quebradas
	for x in [6.0, 10.5, 14.0]:
		_box(Vector3(x, 0.45, -3.6), Vector3(1.6, 0.1, 1.0), wood).rotation_degrees.z = 78.0 * (1.0 if x < 12.0 else -1.0)
		_box(Vector3(x + 0.8, 0.3, -3.0), Vector3(0.08, 0.6, 0.08), wood)
	_prop("crate", Vector3(3.5, 0.0, -3.4), Vector3(0.6, 0.6, 0.6), Color(0.35, 0.22, 0.12), 3.0)
	for i in 14:   # marcas de projéteis
		_box(Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(0.8, 4.5), -5.3), Vector3(0.07, 0.07, 0.03), Color(0.05, 0.03, 0.02))
	for x in [-2.9, 2.9, 12.0]:
		_torch(Vector3(x, 2.6, -5.0), Color(1.0, 0.7, 0.4), 1.0)
	_taverna_set()
	for i in 10:   # cacos de vidro
		_box(Vector3(rng.randf_range(-8.0, 8.0), 0.01, rng.randf_range(-2.0, 3.0)), Vector3(0.1, 0.01, 0.06), Color(0.6, 0.85, 0.7))

## Cenografia da área visível da Taverna: lareira acesa, janelas ao luar, prateleira, barris e lustre.
func _taverna_set() -> void:
	var stone := Color(0.30, 0.26, 0.24)
	var dark := Color(0.12, 0.08, 0.05)
	# lareira central
	_box(Vector3(0, 1.3, -5.15), Vector3(3.2, 2.6, 0.7), stone)
	_box(Vector3(0, 2.7, -5.0), Vector3(3.6, 0.2, 0.9), dark)   # manto
	_box(Vector3(0, 0.8, -4.78), Vector3(1.9, 1.4, 0.05), Color(0.05, 0.03, 0.02))
	_mist_plane(Vector3(0, 0.9, -4.66), Vector2(2.4, 1.6), Color(1.0, 0.5, 0.12, 0.45))   # brilho suave atrás das chamas
	_flame(Vector3(0, 0.2, -4.68), 1.3, 1.1, 30)
	_flame(Vector3(0.1, 0.2, -4.7), 0.8, 0.8, 16)
	_box(Vector3(0, 0.12, -4.72), Vector3(1.5, 0.12, 0.2), Color(0.20, 0.10, 0.05))   # lenha
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 1.6
	fire.omni_range = 7.0
	fire.position = Vector3(0, 1.0, -3.6)
	add_child(fire)
	torches.append(fire)
	# garrafas no manto
	for i in 5:
		_prop("bottle", Vector3(-1.2 + i * 0.6, 2.8, -4.75), Vector3(0.06, 0.28, 0.06), [Color(0.20, 0.45, 0.30), Color(0.45, 0.25, 0.12), Color(0.25, 0.30, 0.50)][i % 3], 6.0)
	# janelas ao luar
	for x in [-4.3, 4.3]:
		_box(Vector3(x, 3.0, -5.3), Vector3(1.2, 1.6, 0.08), Color(0.35, 0.45, 0.75))
		_box(Vector3(x, 3.0, -5.22), Vector3(0.07, 1.6, 0.08), dark)
		_box(Vector3(x, 3.0, -5.22), Vector3(1.2, 0.07, 0.08), dark)
		_box(Vector3(x, 2.15, -5.1), Vector3(1.5, 0.1, 0.35), dark)
		_box(Vector3(x, 3.9, -5.1), Vector3(1.5, 0.1, 0.35), dark)
	# barris
	for x in [-3.6, 3.6]:
		_cyl(Vector3(x, 0.0, -4.4), 0.55, 1.1, Color(0.33, 0.20, 0.10), 12, null, 0.47)
		for y in [0.25, 0.85]:
			_cyl(Vector3(x, y, -4.4), 0.57, 0.07, Color(0.12, 0.09, 0.07), 12)
	# lustre de ferro com velas
	var ch := Node3D.new()
	ch.position = Vector3(0, 4.9, -2.4)
	add_child(ch)
	_box(Vector3(0, 0.6, 0), Vector3(0.05, 1.4, 0.05), Color(0.10, 0.08, 0.07), ch)
	_cyl(Vector3.ZERO, 0.8, 0.08, Color(0.10, 0.08, 0.07), 14, ch)
	for i in 6:
		var a := float(i) / 6.0 * TAU
		_box(Vector3(cos(a) * 0.75, 0.15, sin(a) * 0.75), Vector3(0.06, 0.2, 0.06), Color(0.9, 0.85, 0.7), ch)
		_tri(Vector3(cos(a) * 0.75, 0.3, sin(a) * 0.75), 0.06, 0.14, Color(1.0, 0.85, 0.4), ch)
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.8, 0.5)
	cl.light_energy = 0.9
	cl.omni_range = 6.0
	cl.position = Vector3(0, 4.6, -2.4)
	add_child(cl)
	torches.append(cl)


func _theme_masmorra() -> void:
	var st := Color(0.14, 0.16, 0.16)
	_box(Vector3(0, 3.0, -5.8), Vector3(40, 6.0, 0.6), st)
	for i in 14:
		_box(Vector3(-18.5 + i * 2.85, 3.0, -5.45), Vector3(0.1, 6.0, 0.08), Color(0.09, 0.10, 0.10))
	_box(Vector3(0, 6.0, -3.0), Vector3(40, 0.5, 6.0), Color(0.08, 0.09, 0.09))   # teto
	# celas de ferro com licantropos acorrentados (silhuetas)
	for k in [-14.0, -7.0, 7.0, 14.0]:
		for i in 7:
			_box(Vector3(k - 2.1 + i * 0.7, 1.6, -5.0), Vector3(0.07, 3.2, 0.07), Color(0.06, 0.06, 0.07))
		_box(Vector3(k, 3.2, -5.0), Vector3(4.6, 0.08, 0.08), Color(0.06, 0.06, 0.07))
		var w := Node3D.new()
		w.position = Vector3(k, 0, -5.4)
		add_child(w)
		_box(Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 0.5), Color(0.04, 0.04, 0.05), w)
		_box(Vector3(0, 1.8, 0), Vector3(0.55, 0.6, 0.5), Color(0.04, 0.04, 0.05), w)
		_tri(Vector3(-0.2, 2.1, 0), 0.12, 0.3, Color(0.04, 0.04, 0.05), w)
		_tri(Vector3(0.2, 2.1, 0), 0.12, 0.3, Color(0.04, 0.04, 0.05), w)
		_box(Vector3(0.5, 2.2, 0.1), Vector3(0.04, 1.5, 0.04), Color(0.3, 0.3, 0.32), w)   # corrente
		torches.size()
	for x in [-10.5, -3.5, 3.5, 10.5]:
		_torch(Vector3(x, 2.4, -5.2), Color(1.0, 0.6, 0.3), 0.8)
	_masmorra_set()
	for i in 3:
		_mist_plane(Vector3(-8.0 + i * 8.0, 0.5, -2.0), Vector2(10.0, 1.4), Color(0.7, 0.8, 0.8, 0.10))
	# Sala do Trono de Kizaki (revelada na ultimate)
	var th2 := Node3D.new()
	add_child(th2)
	swap_nodes.append(th2)
	_box(Vector3(0, 3.2, -6.0), Vector3(40, 6.4, 0.5), Color(0.20, 0.06, 0.08), th2)
	for x in [-11.0, -6.0, 6.0, 11.0]:
		_pillar(Vector3(x, 0.0, -5.0), 5.0, Color(0.30, 0.12, 0.14), Color(0.14, 0.05, 0.06), 0.6)
	_box(Vector3(0, 0.45, -5.2), Vector3(4.0, 0.9, 2.0), Color(0.28, 0.08, 0.10), th2)
	_box(Vector3(0, 2.0, -5.7), Vector3(1.6, 3.2, 0.5), Color(0.12, 0.04, 0.05), th2)   # trono
	_box(Vector3(0, 0.01, 0.4), Vector3(3.0, 0.02, 7.0), Color(0.55, 0.10, 0.12, 0.9), th2).rotation_degrees.y = 90.0


## Cenografia visível da Masmorra: grande portão de ferro central em arco, correntes, ossos e uma mesa com vela.
func _masmorra_set() -> void:
	var iron := Color(0.07, 0.07, 0.08)
	var stone := Color(0.20, 0.21, 0.21)
	# arco de pedra e portão de grades
	_box(Vector3(-1.9, 2.0, -5.1), Vector3(0.6, 4.0, 0.7), stone)
	_box(Vector3(1.9, 2.0, -5.1), Vector3(0.6, 4.0, 0.7), stone)
	_box(Vector3(0, 4.1, -5.1), Vector3(4.4, 0.6, 0.7), stone)
	_box(Vector3(0, 3.75, -5.0), Vector3(3.2, 0.3, 0.6), stone)
	_box(Vector3(0, 2.0, -5.3), Vector3(3.2, 3.6, 0.05), Color(0.02, 0.02, 0.03))   # vão escuro
	for i in 9:
		_box(Vector3(-1.4 + i * 0.35, 1.9, -5.05), Vector3(0.06, 3.6, 0.06), iron)
	for y in [0.8, 1.9, 3.0]:
		_box(Vector3(0, y, -5.05), Vector3(3.2, 0.07, 0.07), iron)
	_box(Vector3(0, 1.0, -4.98), Vector3(0.35, 0.5, 0.1), Color(0.35, 0.3, 0.15))   # cadeado
	# correntes pendentes do teto
	for x in [-4.8, 4.8, -2.8, 2.8]:
		for l in 7:
			_box(Vector3(x + (l % 2) * 0.04, 5.8 - l * 0.28, -4.2), Vector3(0.1, 0.2, 0.06), Color(0.30, 0.30, 0.32))
	# ossos e crânios
	var bone := Color(0.78, 0.74, 0.64)
	for i in 6:
		var bx := -4.2 + i * 1.7 + rng.randf_range(-0.3, 0.3)
		var bz := -3.5 - rng.randf() * 0.8
		var bn := Node3D.new()   # osso longo: haste fina com duas extremidades arredondadas
		bn.position = Vector3(bx, 0.05, bz)
		bn.rotation_degrees.y = rng.randf_range(0, 180)
		add_child(bn)
		_cyl(Vector3(-0.15, 0, 0), 0.025, 0.3, bone, 6, bn).rotation_degrees.z = 90.0
		_cyl(Vector3(0.0, 0, 0), 0.025, 0.3, bone, 6, bn).rotation_degrees.z = 90.0
		_cyl(Vector3(-0.17, 0.0, 0.0), 0.05, 0.05, bone, 8, bn)
		_cyl(Vector3(0.17, 0.0, 0.0), 0.05, 0.05, bone, 8, bn)
		if i % 2 == 0:   # crânio: abóbada, mandíbula e órbitas escuras
			var sk := Node3D.new()
			sk.position = Vector3(bx + 0.25, 0.0, bz + 0.35)
			add_child(sk)
			_cyl(Vector3(0, 0.02, 0), 0.10, 0.16, bone, 10, sk, 0.08)
			_box(Vector3(0, 0.05, 0.0), Vector3(0.12, 0.05, 0.12), bone.darkened(0.08), sk)
			for ex in [-0.04, 0.04]:
				_box(Vector3(ex, 0.14, 0.085), Vector3(0.035, 0.04, 0.03), Color(0.04, 0.03, 0.03), sk)
	# mesa de tortura com vela
	_box(Vector3(-5.3, 0.55, -4.2), Vector3(1.8, 0.14, 0.9), Color(0.20, 0.13, 0.08))
	for dx in [-0.75, 0.75]:
		_box(Vector3(-5.3 + dx, 0.25, -4.2), Vector3(0.12, 0.5, 0.12), Color(0.16, 0.10, 0.06))
	_box(Vector3(-5.0, 0.8, -4.2), Vector3(0.08, 0.3, 0.08), Color(0.9, 0.85, 0.7))
	_tri(Vector3(-5.0, 1.0, -4.2), 0.07, 0.16, Color(1.0, 0.8, 0.4))
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.7, 0.4)
	cl.light_energy = 0.7
	cl.omni_range = 4.0
	cl.position = Vector3(-5.0, 1.3, -3.6)
	add_child(cl)
	torches.append(cl)
	# barril e grilhões
	_cyl(Vector3(5.4, 0.0, -4.3), 0.5, 1.0, Color(0.24, 0.16, 0.09), 12, null, 0.43)
	for y in [0.2, 0.75]:
		_cyl(Vector3(5.4, y, -4.3), 0.52, 0.06, Color(0.10, 0.09, 0.08), 12)


func _theme_palacio() -> void:
	var gold := Color(0.92, 0.78, 0.42)
	var marble := Color(0.86, 0.82, 0.78)
	for i in 8:
		_pillar(Vector3(-17.0 + i * 4.8, 0.0, -9.5), 8.0, marble, gold, 0.9)
	_six_statues(Color(0.78, 0.72, 0.60), gold)
	_crater(Vector3(0, 0.0, 0.4), 2.2)
	for i in 3:
		_mist_plane(Vector3(-8.0 + i * 8.0, 1.2, -2.5), Vector2(10.0, 2.4), Color(0.8, 0.75, 1.0, 0.10))
	for i in 12:   # fragmentos flutuantes da dimensão etérea
		_box(Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(4.0, 12.0), -14.0), Vector3(0.6, 0.6, 0.6), gold.darkened(0.25))


func _theme_quartel() -> void:
	var wall := Color(0.36, 0.32, 0.30)
	_box(Vector3(0, 3.5, -5.8), Vector3(40, 7.0, 1.2), wall)
	for i in 20:   # ameias
		_box(Vector3(-19.0 + i * 2.0, 7.3, -5.8), Vector3(1.0, 0.7, 1.2), wall)
	for x in [-9.0, -2.0, 6.0, 13.0]:   # fissuras mágicas
		var f := _box(Vector3(x, 3.0, -5.15), Vector3(0.09, 3.2, 0.04), Color(0.7, 0.45, 1.0))
		f.rotation_degrees.z = rng.randf_range(-14.0, 14.0)
		_box(Vector3(x + 0.1, 2.2, -5.14), Vector3(0.06, 1.2, 0.04), Color(0.9, 0.7, 1.0)).rotation_degrees.z = rng.randf_range(10.0, 30.0)
	# portão destruído
	_box(Vector3(-6.0, 2.3, -5.2), Vector3(0.6, 4.6, 0.8), Color(0.22, 0.20, 0.20))
	_box(Vector3(-2.5, 0.2, -4.4), Vector3(2.4, 0.4, 1.0), Color(0.18, 0.16, 0.16)).rotation_degrees.z = 14.0
	for i in 6:
		_prop("crate", Vector3(-1.5 + i * 2.4, 0.0, -3.0 - (i % 3) * 0.5), Vector3(0.5 + (i % 2) * 0.3, 0.3 + (i % 3) * 0.2, 0.5), Color(0.38, 0.26, 0.16) if i % 2 == 0 else Color(0.35, 0.36, 0.40), 5.0)   # madeira e metal
	for x in [-12.0, 10.0]:
		_box(Vector3(x, 1.3, -4.2), Vector3(0.1, 2.6, 0.1), Color(0.3, 0.22, 0.14))
		_box(Vector3(x + 0.5, 2.2, -4.2), Vector3(0.9, 0.8, 0.03), Color(0.62, 0.14, 0.18))   # estandartes
	for x in [-4.0, 4.0, 12.0]:
		_torch(Vector3(x, 1.4, -4.8), Color(1.0, 0.75, 0.5), 0.8)
	_quartel_set()


## Cenografia visível do Quartel: estandartes, rack de armas, carroça quebrada e fissuras mágicas na área central.
func _quartel_set() -> void:
	var wood := Color(0.30, 0.20, 0.12)
	var iron := Color(0.35, 0.36, 0.40)
	for x in [-3.6, 3.6]:   # estandartes rasgados
		_box(Vector3(x, 4.6, -5.1), Vector3(1.3, 0.1, 0.1), wood)
		_box(Vector3(x, 3.4, -5.08), Vector3(1.0, 2.4, 0.04), Color(0.55, 0.12, 0.16))
		_box(Vector3(x, 3.6, -5.05), Vector3(0.45, 0.45, 0.03), Color(0.85, 0.70, 0.30))
		_tri(Vector3(x, 2.0, -5.06), 0.5, 0.35, Color(0.55, 0.12, 0.16)).rotation_degrees.x = 180.0
	for x in [-1.0, 1.0]:   # fissuras mágicas na parede central
		var f := _box(Vector3(x, 2.8, -5.15), Vector3(0.09, 2.4, 0.04), Color(0.75, 0.5, 1.0))
		f.rotation_degrees.z = x * 9.0
	# rack de armas
	_box(Vector3(-5.2, 0.7, -4.4), Vector3(1.6, 0.08, 0.4), wood)
	_box(Vector3(-5.2, 1.6, -4.4), Vector3(1.6, 0.08, 0.4), wood)
	for dx in [-0.75, 0.75]:
		_box(Vector3(-5.2 + dx, 0.9, -4.4), Vector3(0.1, 1.8, 0.1), wood)
	for i in 5:
		_box(Vector3(-5.8 + i * 0.3, 1.15, -4.4), Vector3(0.05, 1.0, 0.05), iron).rotation_degrees.z = (i - 2) * 4.0
	# carroça quebrada
	_box(Vector3(5.4, 0.7, -4.2), Vector3(2.0, 0.15, 1.0), wood).rotation_degrees.z = -8.0
	_cyl(Vector3(4.6, 0.55, -3.65), 0.55, 0.12, Color(0.22, 0.15, 0.09), 14).rotation_degrees.x = 90.0
	_box(Vector3(6.4, 0.25, -4.2), Vector3(0.8, 0.5, 0.8), Color(0.38, 0.26, 0.16))


func _theme_palusfor() -> void:
	# águas rasas com reflexos etéreos no piso
	var wmat := _flat(Color(0.30, 0.62, 0.62, 0.55))
	var fl := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(40, 11)
	fl.mesh = q
	fl.material_override = wmat
	fl.rotation_degrees.x = -90
	fl.position = Vector3(0, 0.02, -0.5)
	add_child(fl)
	for i in 9:   # reflexos etéreos (rosa e verde)
		_box(Vector3(-14.0 + i * 3.6, 0.03, 0.6 + (i % 3)), Vector3(1.8, 0.01, 0.12), Color(1.0, 0.6, 0.85, 0.5) if i % 2 == 0 else Color(0.6, 1.0, 0.75, 0.5))
	for x in [-14.0, -7.0, 5.0, 12.0, 18.0]:   # árvores retorcidas
		_cyl(Vector3(x, 0.0, -5.0 - rng.randf() * 1.0), 0.25, 3.0, Color(0.10, 0.12, 0.12), 6, null, 0.14).rotation_degrees.z = rng.randf_range(-10.0, 10.0)
		for b in 3:
			var br := _box(Vector3(x + rng.randf_range(-0.8, 0.8), 3.0 + b * 0.5, -5.0), Vector3(1.4, 0.1, 0.1), Color(0.10, 0.12, 0.12))
			br.rotation_degrees.z = rng.randf_range(-40.0, 40.0)
	for i in 5:
		_mist_plane(Vector3(-12.0 + i * 6.0, 1.1, -1.0 + (i % 2) * 2.0), Vector2(9.0, 2.6), Color(0.85, 1.0, 0.95, 0.15))   # névoa constante
	for x in [-5.0, 3.0, 9.0]:
		_prop("crate", Vector3(x, 0.0, -3.4), Vector3(0.4, 0.15, 0.4), Color(0.18, 0.28, 0.26), 2.0)   # tufos de lodo
	# cogumelos luminosos e juncos nas bordas da área de luta
	var glow_cols := [Color(1.0, 0.55, 0.85), Color(0.5, 1.0, 0.8)]
	for i in 8:
		var gx := -6.5 + i * 1.9 + rng.randf_range(-0.4, 0.4)
		var gc: Color = glow_cols[i % 2]
		var gh := rng.randf_range(0.35, 0.8)
		_cyl(Vector3(gx, 0.0, -3.8 - rng.randf() * 0.8), 0.05, gh, Color(0.75, 0.85, 0.8), 6)
		_cyl(Vector3(gx, gh, -3.8), 0.26, 0.12, gc, 10, null, 0.05)
	for i in 2:
		var gl := OmniLight3D.new()
		gl.light_color = glow_cols[i]
		gl.light_energy = 0.9
		gl.omni_range = 6.0
		gl.position = Vector3(-3.0 + i * 6.0, 1.0, -3.0)
		add_child(gl)
	for i in 14:
		var rx := -8.0 + i * 1.2 + rng.randf_range(-0.3, 0.3)
		_box(Vector3(rx, 0.5, -2.6 - rng.randf() * 0.6), Vector3(0.04, 1.0 + rng.randf() * 0.5, 0.04), Color(0.14, 0.30, 0.26)).rotation_degrees.z = rng.randf_range(-8.0, 8.0)


func _theme_flerin() -> void:
	var sand := Color(0.88, 0.68, 0.42)
	_box(Vector3(0, -0.14, -9.0), Vector3(60, 0.3, 8), sand)
	for i in 6:   # dunas ao fundo
		_tri(Vector3(-24.0 + i * 9.0, -0.1, -18.0), 8.0, 4.0 + (i % 3), sand.darkened(0.12 + 0.05 * (i % 2)))
	_disc(Vector3(10.0, 12.0, -39.0), 5.0, Color(1.0, 0.86, 0.55))   # sol baixo
	var wall := Color(0.62, 0.42, 0.30)
	_box(Vector3(0, 3.0, -5.8), Vector3(40, 6.0, 1.4), wall)
	for i in 20:
		_box(Vector3(-19.0 + i * 2.0, 6.3, -5.8), Vector3(1.0, 0.6, 1.4), wall)
	for x in [-14.0, 0.0, 14.0]:
		_box(Vector3(x, 4.0, -5.0), Vector3(3.0, 8.0, 1.8), wall.lightened(0.08))
		_box(Vector3(x, 1.2, -4.05), Vector3(1.0, 2.4, 0.08), Color(0.2, 0.12, 0.10))
	for x in [-5.2, 5.2]:   # palmeiras e estandartes na área visível
		_cyl(Vector3(x, 0.0, -4.0), 0.22, 3.4, Color(0.38, 0.26, 0.16), 8, null, 0.13).rotation_degrees.z = x * 0.8
		for l in 6:
			var lf := _box(Vector3(x + cos(l * 1.05) * 0.9, 3.5 + 0.1 * (l % 2), -4.0 + sin(l * 1.05) * 0.9), Vector3(1.5, 0.06, 0.32), Color(0.20, 0.42, 0.22))
			lf.rotation_degrees = Vector3(0, -rad_to_deg(l * 1.05), -18.0)
	for x in [-2.6, 2.6]:
		_box(Vector3(x, 3.6, -4.0), Vector3(0.1, 0.1, 0.1), Color(0.2, 0.12, 0.10))
		_box(Vector3(x, 2.7, -3.98), Vector3(0.8, 1.7, 0.04), Color(0.62, 0.16, 0.14))
		_box(Vector3(x, 2.7, -3.95), Vector3(0.2, 1.7, 0.03), Color(0.85, 0.65, 0.25))
	for i in 3:
		_mist_plane(Vector3(-8.0 + i * 8.0, 0.8, -2.0), Vector2(10.0, 1.2), Color(1.0, 0.8, 0.5, 0.10))   # poeira de areia
	# pátio da Estalagem Nishem (revelado na ultimate)
	var inn := Node3D.new()
	add_child(inn)
	swap_nodes.append(inn)
	_box(Vector3(0, 2.4, -5.4), Vector3(40, 4.8, 0.8), Color(0.74, 0.60, 0.46), inn)
	for x in [-8.0, -2.0, 4.0, 10.0]:
		_box(Vector3(x, 1.5, -5.0), Vector3(1.6, 1.8, 0.1), Color(0.22, 0.14, 0.10), inn)
		_box(Vector3(x, 3.2, -4.9), Vector3(2.6, 0.6, 1.0), Color(0.62, 0.20, 0.16), inn)   # toldos
	_cyl(Vector3(0, 0.0, -2.8), 1.0, 0.5, Color(0.50, 0.42, 0.34), 16, inn)   # poço
	for x in [-5.0, 5.0]:
		_prop("crate", Vector3(x, 0.0, -2.5), Vector3(0.6, 0.6, 0.6), Color(0.45, 0.30, 0.18), 3.0)


func _theme_camara_areia() -> void:
	var adobe := Color(0.80, 0.58, 0.40)
	var adobe_d := Color(0.62, 0.43, 0.30)
	var sand := Color(0.84, 0.64, 0.42)
	_box(Vector3(0, -0.14, -9.0), Vector3(60, 0.3, 8), sand)
	_disc(Vector3(-9.0, 9.5, -39.0), 4.6, Color(1.0, 0.78, 0.45))     # sol baixo
	# a Câmara de Areia ao fundo: colunas jônicas e frontão (acima da parede do beco)
	var stone := Color(0.90, 0.78, 0.62)
	for x in [-9.0, -5.5, -2.0, 1.5, 5.0, 8.5]:
		_pillar(Vector3(x, 0.0, -9.5), 7.5, stone, stone.darkened(0.12), 0.9)
	_box(Vector3(-0.2, 8.6, -9.5), Vector3(22.0, 0.7, 1.6), stone.darkened(0.06))
	_box(Vector3(-0.2, 9.5, -9.5), Vector3(19.0, 0.9, 1.4), stone.darkened(0.14))
	# paredes laterais do beco (edifícios de adobe)
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * 11.0, 3.2, -1.2), Vector3(6.0, 6.4, 5.5), adobe)
		_box(Vector3(sx * 11.0, 6.7, -1.2), Vector3(6.4, 0.5, 5.9), adobe_d)
		_box(Vector3(sx * 8.1, 1.5, -0.2), Vector3(1.0, 3.0, 0.15), Color(0.20, 0.12, 0.10))      # porta
		_box(Vector3(sx * 8.1, 4.4, -0.2), Vector3(0.9, 0.9, 0.12), Color(0.95, 0.72, 0.35))     # janela acesa
	# parede dos fundos: tijolos de adobe (centro destrutível) sobre argamassa escura + laterais maciças
	for i in 26:   # argamassa / fundo da parede em fatias (as do buraco somem quando a parede cede)
		var bk := _box(Vector3(-12.5 + float(i), 2.9, -3.55), Vector3(1.0, 5.8, 0.3), Color(0.30, 0.19, 0.14))
		wall_back.append({"n": bk, "x": -12.5 + float(i)})
	var bw := 0.82
	var bh := 0.46
	var cols := 13
	var rows := 12
	for r in rows:
		for c in cols:
			var off := 0.0 if r % 2 == 0 else bw * 0.5
			var px := (float(c) - float(cols - 1) * 0.5) * bw + off
			var py := bh * 0.5 + float(r) * bh
			var shade := 0.74 + 0.30 * float((r * 7 + c * 13) % 6) / 5.0
			shade *= 1.0 - 0.18 * clampf(py / 5.5, 0.0, 1.0) * 0.0 + (0.0 if py < 3.4 else 0.06)
			var br := _box(Vector3(px, py, -3.2), Vector3(bw - 0.07, bh - 0.07, 0.7), adobe * shade)
			wall_bricks.append({"n": br, "home": br.position, "x": px, "y": py})
	_box(Vector3(-9.0, 2.8, -3.2), Vector3(6.0, 5.6, 0.7), adobe * 0.82)
	_box(Vector3(9.0, 2.8, -3.2), Vector3(6.0, 5.6, 0.7), adobe * 0.82)
	_box(Vector3(0, 5.75, -3.2), Vector3(24.0, 0.5, 0.9), adobe_d)    # coroamento
	_box(Vector3(0, 0.28, -2.78), Vector3(24.0, 0.56, 0.22), adobe_d * 0.8)   # rodapé de pedra
	_box(Vector3(0, 3.35, -2.82), Vector3(24.0, 0.16, 0.2), adobe_d * 0.9)    # friso
	# vigas de madeira, janelas acesas, estandartes e vasos (detalhes que dão profundidade ao beco)
	for i in 11:
		_box(Vector3(-11.0 + i * 2.2, 4.55, -2.7), Vector3(0.2, 0.2, 0.9), Color(0.34, 0.20, 0.12))
	for wx in [-6.4, 6.4, -1.9]:
		_box(Vector3(wx, 2.55, -2.8), Vector3(1.0, 1.5, 0.12), Color(0.16, 0.09, 0.08))        # moldura / arco
		_box(Vector3(wx, 2.45, -2.72), Vector3(0.72, 1.18, 0.08), Color(1.0, 0.78, 0.40))      # luz acesa
		_box(Vector3(wx, 2.45, -2.66), Vector3(0.05, 1.18, 0.06), Color(0.16, 0.09, 0.08))
		_box(Vector3(wx, 2.45, -2.66), Vector3(0.72, 0.05, 0.06), Color(0.16, 0.09, 0.08))
		_box(Vector3(wx, 1.8, -2.6), Vector3(1.2, 0.12, 0.35), adobe_d)                      # peitoril
	for bx in [-3.6, 2.6, 8.0, -8.2]:
		_box(Vector3(bx, 3.7, -2.7), Vector3(0.62, 1.7, 0.05), Color(0.62, 0.15, 0.14))        # estandarte
		_box(Vector3(bx, 3.7, -2.66), Vector3(0.1, 1.7, 0.05), Color(0.92, 0.74, 0.34))
		_tri(Vector3(bx, 2.78, -2.7), 0.32, -0.3, Color(0.62, 0.15, 0.14))
	for vx in [-7.6, 3.9, 7.4]:
		_cyl(Vector3(vx, 0.0, -2.4), 0.3, 0.55, Color(0.62, 0.36, 0.22), 10, null, 0.2)       # vasos de barro
	# interior da Câmara (aparece quando a parede cede): sombra, salão aceso e colunas em silhueta
	wall_hole = Node3D.new()
	add_child(wall_hole)
	_box(Vector3(0, 2.4, -4.9), Vector3(16.0, 5.0, 0.2), Color(0.14, 0.09, 0.09), wall_hole)
	_box(Vector3(0, 2.4, -4.75), Vector3(6.0, 4.2, 0.05), Color(1.0, 0.80, 0.50), wall_hole)       # luz do salão ao fundo
	for hx in [-2.4, -0.8, 0.8, 2.4]:
		_box(Vector3(hx, 2.2, -4.6), Vector3(0.45, 4.4, 0.3), Color(0.26, 0.17, 0.14), wall_hole)   # colunas em silhueta
	wall_hole.visible = false
	# tochas de fim de tarde, caixas e poeira
	_torch(Vector3(-6.2, 1.9, -2.7), Color(1.0, 0.62, 0.3), 1.1)
	_torch(Vector3(6.2, 1.9, -2.7), Color(1.0, 0.62, 0.3), 1.1)
	for pos in [Vector3(-5.2, 0, -2.2), Vector3(5.0, 0, -2.3), Vector3(-4.6, 0, -2.0)]:
		_prop("crate", pos, Vector3(0.6, 0.6, 0.6), Color(0.46, 0.30, 0.18), 3.0)
	_prop("bottle", Vector3(5.6, 0, -2.0), Vector3(0.12, 0.38, 0.12), Color(0.35, 0.55, 0.40), 5.0)
	for i in 3:
		_mist_plane(Vector3(-8.0 + i * 8.0, 0.9, -1.4), Vector2(10.0, 1.4), Color(1.0, 0.78, 0.5, 0.09))


var ambient: Node3D
var variant := ""   # "" = versão padrão; senão uma das VARIANTS da arena (hora do dia / clima)
var lod_acc := 0.0
var lod_flip := false
var module: Node3D   # arena modular (th["module"]): Karamarraw, Muros do Horror, ...


func _theme_module() -> void:
	# Carrega o módulo da arena; se o script não compilar (arquivos de patches fora de ordem, ou incompatibilidade
	# de versão da Godot) o erro vem CLARO no console em vez de deixar a arena vazia sem aviso.
	var path := String(th["module"])
	var scr = load(path)
	if scr == null or not (scr is GDScript) or not (scr as GDScript).can_instantiate():
		push_error("[ARENA] O módulo '%s' NÃO carregou (erro de script). Veja os erros em vermelho acima no Output/Debugger. A arena fica só com céu e chão." % path)
		_module_failed(path)
		return
	module = (scr as GDScript).new()
	module.quality = load_quality()
	if "variant" in module:
		module.variant = variant
	add_child(module)
	module.build(self)
	# áudio ambiente da arena (camadas sintetizadas; some em headless sem custo relevante)
	var ascr = load("res://Game/Arenas/AmbientBed.gd")
	if ascr is GDScript and (ascr as GDScript).can_instantiate():
		ambient = (ascr as GDScript).new()
		add_child(ambient)
		ambient.setup(theme_id, module, 0.0)
	else:
		push_error("[ARENA] AmbientBed.gd não carregou; a arena segue sem áudio ambiente.")


## Aviso visível na tela quando o módulo da arena falha (nunca falha em silêncio).
func _module_failed(path: String) -> void:
	var l := Label3D.new()
	l.text = "ARENA: módulo não carregou\n%s\n(veja o Output da Godot)" % path.get_file()
	l.font_size = 48
	l.pixel_size = 0.006
	l.modulate = Color(1.0, 0.45, 0.35)
	l.position = Vector3(0, 3.2, -4.0)
	l.no_depth_test = true
	add_child(l)


# ------------------------------------------------------------------ eventos e animação
## Golpe: empurra objetos próximos (caixas, garrafas, copos, destroços) para cima e para o lado do impacto.
func on_hit(x: float, heavy: bool, dir: int) -> void:
	if module != null:
		module.on_hit(x, heavy)
	if ambient != null:
		ambient.on_hit(heavy)
	for p in props:
		var n: Node3D = p["n"]
		var d: float = n.position.x - x
		if absf(d) < (2.4 if heavy else 1.5):
			var power := (1.0 if heavy else 0.55)
			p["v"] = Vector3(signf(d if absf(d) > 0.1 else float(dir)) * (2.0 + 2.5 * power), 3.0 + 3.5 * power, rng.randf_range(-0.6, 0.6))
			p["w"] = rng.randf_range(-1.0, 1.0) * float(p["spin"])


## Ultimate começa/termina: portão cai, parede da masmorra cai, deserto vira pátio; a névoa gira.
## Parede dos fundos cede no ponto x: os tijolos próximos voam para dentro, revelando o interior; levanta poeira.
func break_wall(x: float, radius := 2.5) -> void:
	if wall_broken or wall_bricks.is_empty():
		return
	wall_broken = true
	dust_boost = 1.0
	for b in wall_bricks:
		var n: Node3D = b["n"]
		var dx: float = float(b["x"]) - x
		var dy: float = float(b["y"]) - 1.4
		var d: float = sqrt(dx * dx + dy * dy * 0.6)
		if d < radius:
			var k: float = 1.0 - d / radius
			props.append({"n": n, "v": Vector3(dx * 1.4 + rng.randf_range(-0.8, 0.8), 1.5 + k * 4.5 + rng.randf_range(0, 2.0), -2.0 - k * 5.0 - rng.randf_range(0, 2.5)),
				"home": n.position, "spin": 5.0, "w": rng.randf_range(-6.0, 6.0)})
		elif d < radius + 0.8:
			var nn: Node3D = b["n"]
			nn.position.z += 0.05    # tijolos da borda deslocados
			nn.rotation.z = rng.randf_range(-0.12, 0.12)
	for bk in wall_back:
		if absf(float(bk["x"]) - x) < radius + 0.4:
			(bk["n"] as Node3D).visible = false
	if wall_hole != null:
		wall_hole.visible = true


func on_ult(start: bool) -> void:
	if module != null and module.has_method("on_ult"):
		module.on_ult(start)
	if start:
		swapped = 1.0
		for m in mist:
			m["ph"] += 2.0
	else:
		swapped = 1.0   # cenário B permanece revelado até o fim da partida


func tick(dt: float) -> void:
	clock += dt
	fight_t += dt
	if module != null:
		if module.quality == 0:   # LOD: qualidade baixa anima o cenário a metade da frequência
			lod_acc += dt
			lod_flip = not lod_flip
			if lod_flip:
				module.tick(lod_acc, fill_light)
				lod_acc = 0.0
		else:
			module.tick(dt, fill_light)
	for t in torches:
		t.light_energy = (0.8 + 0.25 * sin(clock * 11.0 + t.position.x) + 0.1 * sin(clock * 27.0)) * 1.0
	for m in mist:
		var n: MeshInstance3D = m["n"]
		n.position.x = float(m["x"]) + sin(clock * 0.18 + float(m["ph"])) * 1.6
		(n.material_override as StandardMaterial3D).albedo_color.a = float(m["a"]) * (0.75 + 0.25 * sin(clock * 0.5 + float(m["ph"])))
	for p in props:
		var n: Node3D = p["n"]
		var v: Vector3 = p["v"]
		if v != Vector3.ZERO or n.position.y > 0.001:
			v.y -= 14.0 * dt
			n.position += v * dt
			n.rotation.z += float(p["w"]) * dt
			if n.position.y <= 0.0:
				n.position.y = 0.0
				v.x *= 0.5
				v.z *= 0.5
				if v.y < -1.2:
					v.y = -v.y * 0.35
				else:
					v.y = 0.0
					v.x = move_toward(v.x, 0.0, 6.0 * dt)
					p["w"] = move_toward(float(p["w"]), 0.0, 8.0 * dt)
			n.position.x = clampf(n.position.x, -17.0, 17.0)
			p["v"] = v
	if water_mat != null:
		pass
	if dust_boost > 0.0:
		dust_boost = maxf(0.0, dust_boost - dt * 0.18)
		for m in mist:
			(m["n"].material_override as StandardMaterial3D).albedo_color.a = maxf(float(m["a"]) * 0.9, 0.3 * dust_boost)
	# portão / parede da masmorra caem; cenário B aparece
	if swapped > 0.0:
		for g in gate_nodes:
			g.rotation_degrees.x = move_toward(g.rotation_degrees.x, -88.0, 140.0 * dt)
			g.position.y = move_toward(g.position.y, 0.12, 2.4 * dt)
		for s in swap_nodes:
			s.visible = true
	# estátuas golpeiam o chão com a luta longa (só visual): braço desce, onda de choque no piso
	if not statues.is_empty() and fight_t > 20.0:
		slam_t += dt
		var cyc := fmod(slam_t, 7.0)
		var which := int(slam_t / 7.0) % statues.size()
		for i in statues.size():
			var arm: Node3D = statues[i]["arm"]
			var ang := 0.0
			if i == which:
				ang = -sin(clampf(cyc / 1.2, 0.0, 1.0) * PI) * 1.9
			arm.rotation.z = ang
		if cyc > 0.55 and cyc < 1.1:
			var st: Dictionary = statues[which]
			var k := (cyc - 0.55) / 0.55
			slam_ring.visible = true
			slam_ring.position = Vector3(clampf(float(st["x"]) * 0.45, -6.0, 6.0), 0.06, 0.4)
			var sc := 0.6 + k * 3.2
			slam_ring.scale = Vector3(sc, 1.0, sc * 0.4)
			var col := Color(1.0, 0.85, 0.6, 0.6 * (1.0 - k)) if theme_id == "palacio" else Color(0.5, 0.6, 1.0, 0.6 * (1.0 - k))
			(slam_ring.material_override as StandardMaterial3D).albedo_color = col
		else:
			slam_ring.visible = false
