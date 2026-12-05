extends RefCounted
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
## Camada de apresentação das ultimates (só visual/áudio/câmera — nunca altera FightSim/FighterLogic):
## cut-in de abertura com congelamento, quadros de impacto, onda de choque, linhas radiais, kick de câmera,
## hitstop proporcional, reação da vítima, partículas estilizadas por personagem e números de dano.
const PostFx = preload("res://Game/Rendering/PostFx.gd")

## Paleta de apresentação por personagem: [principal, secundária (estilhaços/tinta)]. Escolha visual, sem relação com cânone.
const PAL := {
	"trinity": [Color(1.0, 0.86, 0.50), Color(1.0, 1.0, 0.92)],
	"dan": [Color(1.0, 0.58, 0.22), Color(0.22, 0.20, 0.26)],
	"marie": [Color(1.0, 0.20, 0.32), Color(0.10, 0.02, 0.06)],
	"lena": [Color(1.0, 0.90, 0.50), Color(0.62, 0.40, 1.0)],
	"hethepheres": [Color(0.78, 0.90, 1.0), Color(0.35, 0.50, 0.95)],
	"caesar": [Color(1.0, 0.82, 0.38), Color(0.55, 0.08, 0.12)],
	"razor": [Color(0.55, 0.35, 0.95), Color(0.08, 0.04, 0.16)],
	"penelope": [Color(1.0, 0.50, 0.78), Color(0.45, 1.0, 0.65)],
}
const NAMES := {
	"t3_luz": "Luz que Rompe a Escuridão", "t3_resposta": "Resposta ao Estalo", "t1_veredito": "Veredito da Clarividência", "t1_correntes": "Vindheed Quebra-Correntes", "t2_mare": "Maré de Lumina", "t2_sangue": "Sangue e Água",
	"d1_asas": "Asas de Mubarak", "d1_invisivel": "Invisível: a Poção do Príncipe", "d2_arsenal": "Arsenal do Príncipe", "d2_vento": "Escudo de Vento", "d3_inabalavel": "Inabalável", "d3_asas": "Asas de Mubarak",
	"m1_veu": "Véu Escarlate", "m1_figuras": "Figuras de Névoa", "m2_ruptura": "Dagnus: Ruptura", "m2_racha": "A Lâmina que Racha", "m3_diluvio": "Dilúvio Carmesim", "m3_esfera": "Esfera Negra",
	"l1_feixes": "Feixes da Princesa", "l1_coroas": "Todas as Coroas", "l2_chi": "Chi Desacelerado", "l3_heresia": "Última Heresia", "l3_adaga": "Adaga Lançada por Magia",
	"h1_sentenca": "Sentença do Marechal", "h1_runa": "Runa da Fúria", "h2_virtude": "A Virtude da Espada", "h2_executa": "Você Apenas Executa", "h3_dever": "Último Dever",
	"c1_voo": "Impulso de Lumina: Voo dos Céus", "c1_queda": "Queda da Muralha: o Medo e a Coragem", "c2_furia": "Fúria Feral de Mørke", "c2_golpes": "Golpes Aleatórios", "c3_perola": "A Pérola do Altar e o Tiro de Redenção", "c3_escudo": "Eu Não Vou Fugir Mais",
	"r1_muralha": "Muralha de Almas", "r1_intocavel": "Não Consegue Me Tocar", "r2_cataclismo": "O Nada Absoluto: Cataclismo de Ji & Kan", "r3_ascensao": "Ascensão do Deus: O Coração do Vestígio", "r3_estalo": "O Estalo",
	"p1_fio": "Desconexão Astral: O Fio de Prata", "p2_portao": "Ruína do Portão Leste", "p2_vinculo": "Correntes que Reaparecem", "p3_manto": "Arrancada do Manto Astral de Dores",
}
const CUT_LEN := 40      ## quadros de congelamento no cut-in


static func pal(cid: String) -> Array:
	return CharIdentity.ult_pair(cid, PAL.get(cid, [Color(1, 0.9, 0.6), Color(1, 1, 1)]))


static func _uv(scene, p: Vector3) -> Vector2:
	var vs: Vector2 = scene.get_viewport().get_visible_rect().size
	var q: Vector2 = scene.cam.unproject_position(p)
	return Vector2(q.x / maxf(vs.x, 1.0), q.y / maxf(vs.y, 1.0))


static func start(scene, ai: int, cid: String, uid: String) -> void:
	var name: String = NAMES.get(uid, "Ultimate")
	var col: Color = pal(cid)[0]
	var a = scene.sim.f[ai]
	scene.cut_in = {}   # sem cut-in/nome na tela: a ultimate entra direto
	scene.fov_kick = -7.0
	PostFx.ult_grade(1.0)
	PostFx.impact_frame(4, col)
	PostFx.burst_rays(1.0, 0.8)
	PostFx.pulse(1.0)
	scene.vfx.starburst(Vector3(a.x, 1.3, 0.6), col, 1.8, 24, 14)
	scene.vfx.starburst(Vector3(a.x, 1.3, 0.5), Color(pal(cid)[1], 0.85), 1.3, 20, 10, false)


static func finish(scene) -> void:
	PostFx.ult_grade(0.0)
	scene.cut_in = {}


## ev: evento ult_hit. a/d: lutadores da simulação (atacante/defensor). cid: personagem atacante.
static func hit(scene, ev: Dictionary, a, d, cid: String, cine_id: String) -> void:
	var final: bool = String(ev["move"]) == "final"
	var dir: int = a.facing
	var col: Color = pal(cid)[0]
	var col2: Color = pal(cid)[1]
	var p := Vector3(d.x, 1.15 + randf_range(-0.12, 0.18), 0.55)
	var vfx = scene.vfx
	# --- ritmo: congela o quadro (peso) + quadro de impacto
	scene.hitstop = 16 if final else 6
	PostFx.impact_frame(5 if final else 2, col)
	PostFx.shockwave(_uv(scene, p))
	PostFx.burst_rays(1.0 if final else 0.65, 1.0 if final else 0.55)
	PostFx.pulse(1.0 if final else 0.7)
	# --- câmera: soco de FOV, rolagem e tremor
	scene.fov_kick = -11.0 if final else -4.5
	scene.roll_kick = float(dir) * (4.0 if final else 2.2) * (1.0 if randf() > 0.5 else -1.0)
	scene.shake = 0.42 if final else 0.15
	# --- reação da vítima
	var vi: int = int(ev["defender"])
	if vi >= 0 and vi < scene.views.size():
		scene.views[vi].hit_react(dir, 0.75 if final else 0.2)
	# --- partículas estilizadas
	vfx.starburst(p + Vector3(0, 0, 0.1), Color(col2.r, col2.g, col2.b, 0.9), 2.6 if final else 1.5, 16 if final else 10, 12, false)
	vfx.starburst(p + Vector3(0, 0, 0.2), col, 2.2 if final else 1.25, 14 if final else 9, 14)
	vfx.starburst(p + Vector3(0, 0, 0.3), Color(1, 1, 1, 0.95), 1.0 if final else 0.6, 8, 8)
	vfx.shards(p, col, 30 if final else 12, 0.10 if final else 0.07, 40, 0.11, 0.005, Vector3(dir * 0.04, 0.0, 0), true)
	vfx.shards(p, col2, 18 if final else 7, 0.09 if final else 0.06, 46, 0.09, 0.006, Vector3(dir * 0.03, 0.01, 0), false)
	vfx.spark_fx(p, col, 14 if final else 6, 0.36, 14, dir)
	vfx.ring(p, Color(col, 0.9), 0.15, 3.4 if final else 1.7, 16 if final else 12, true)
	vfx.shock_ring(Vector3(d.x, 0, 0.3), Color(col.r, col.g, col.b, 0.8), 4.0 if final else 2.0, 26 if final else 18)
	if final:
		vfx.crack(Vector3(d.x, 0, 0.3), col, 3.6, 70, 12)
		vfx.speed_lines(p, Color(col, 0.7), 14, 1.6, 14, false)
		vfx.flare(p, Color(1, 1, 1, 1), 4.0, 12)
	# --- número de dano (flutua na tela)
	var dmg: int = int(ev.get("damage", 0))
	if dmg > 0:
		scene.ult_pops.append({"p": p, "n": dmg, "t": 0, "col": col, "big": final})


static func step(scene) -> void:
	if not scene.cut_in.is_empty():
		scene.cut_in["t"] = int(scene.cut_in["t"]) + 1
	for k in scene.ult_pops:
		k["t"] = int(k["t"]) + 1
	scene.ult_pops = scene.ult_pops.filter(func(k): return int(k["t"]) < 70)
	scene.fov_kick = lerpf(scene.fov_kick, 0.0, 0.14)
	scene.roll_kick = lerpf(scene.roll_kick, 0.0, 0.16)
