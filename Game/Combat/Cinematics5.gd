extends RefCounted
## Ultimates de Caesar (c1_voo, c2_furia, c3_perola), Razor (r1_muralha, r2_cataclismo, r3_ascensao) e Penélope (p1_fio, p2_portao, p3_manto).
## GERADO a partir de Tools/Roster/cinematics5_template.gd + gen_trio.py (tabelas T). Mesma interface de Cinematics2/3/4.
## Nomes e falas = briefing do responsável [C]; montagem de câmera/efeitos = criação original [O]. Sem cut-in nem nome na tela.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["c1_voo", "c2_furia", "c3_perola", "r1_muralha", "r2_cataclismo", "r3_ascensao", "p1_fio", "p2_portao", "p3_manto", "c4_penas", "c5_presa", "r4_nada", "r5_carnificina", "p4_desconexao", "p5_correntes"]
const GOLD := Color(1.0, 0.86, 0.42, 0.9)
const BLOOD := Color(0.85, 0.08, 0.12, 0.95)
const BONE := Color(0.95, 0.93, 0.85, 0.95)
const SILVER := Color(0.82, 0.88, 1.0, 0.95)
const PINK := Color(1.0, 0.45, 0.75, 0.9)
const GREEN := Color(0.45, 1.0, 0.65, 0.9)
const CRYSTAL := Color(0.45, 0.85, 1.0, 0.95)
const VOID := Color(0.45, 0.25, 0.75, 0.9)
# Seis almas da Muralha de Almas (cada golpe = uma alma distinta, cor própria): Alric, Daria, Ethan, Lydia, Bronn, Lynce
const SOULS := [Color(0.55, 0.75, 1.0, 0.9), Color(1.0, 0.6, 0.7, 0.9), Color(0.6, 1.0, 0.7, 0.9), Color(1.0, 0.9, 0.55, 0.9), Color(0.85, 0.65, 1.0, 0.9), Color(1.0, 0.7, 0.45, 0.9)]

# Segmentos do atacante: [f0, f1, clipe, prog0, prog1, ox0, ox1, oy0, oy1, face]; vítima: [f0, f1, clipe, prog0, prog1, ox0, ox1, oy0, oy1]
const T := {
	"c1_voo": {
		"hits": [130, 160, 190, 220, 250, 330], "n": 380,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 110, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [110, 138, "air", 0.4, 1.0, 0.5, 0.6, 0.4, 0.4, 0], [138, 168, "air", 0.4, 1.0, 0.6, 0.7, 0.6, 0.6, 0], [168, 198, "air", 0.4, 1.0, 0.7, 0.8, 0.8, 0.8, 0], [198, 228, "air", 0.4, 1.0, 0.8, 0.9, 1.0, 1.0, 0], [228, 258, "air", 0.4, 1.0, 0.9, 1.0, 1.2, 1.2, 0], [258, 380, "heavy", 0.4, 1.0, 1.0, 1.1, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [110, 138, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.4, 0.4], [134, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.6, 0.6], [164, 198, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.8, 0.8], [194, 228, "hit_light", 0.45, 0.6, 0.0, 0.2, 1.0, 1.0], [224, 258, "hit_light", 0.45, 0.6, 0.0, 0.2, 1.2, 1.2], [254, 380, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [124, [1.6, 0.6, 3.2], [0.9, 1.3, 0], 28, 3, 1], [154, [-1.6, 1.5, 3.2], [0.9, 1.5, 0], 28, -3, 1], [184, [1.6, 2.4, 3.2], [0.9, 1.7, 0], 28, 3, 1], [214, [-1.6, 0.6, 3.2], [0.9, 1.9, 0], 28, -3, 1], [244, [1.6, 1.5, 3.2], [0.9, 2.1, 0], 28, 3, 1], [322, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [348, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.85, 0.35, 0.16), "dark": 0.3,
	},
	"c2_furia": {
		"hits": [120, 150, 180, 210, 240, 270, 350], "n": 400,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 100, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [100, 128, "heavy", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [128, 158, "light", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [158, 188, "medium", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [188, 218, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [218, 248, "light", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0], [248, 278, "heavy", 0.4, 1.0, 1.0, 1.1, 0.0, 0.0, 0], [278, 400, "heavy", 0.4, 1.0, 1.1, 1.2, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [100, 128, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [124, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 188, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [184, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 278, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [274, 400, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [114, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [144, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [174, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [204, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [234, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [264, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [342, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [368, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.55, 0.05, 0.1, 0.22), "dark": 0.62,
	},
	"c3_perola": {
		"hits": [150, 210, 330], "n": 380,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 130, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [130, 158, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [158, 218, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [218, 380, "heavy", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [130, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 380, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [144, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [204, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [322, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [348, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.8, 0.9, 0.16), "dark": 0.5,
	},
	"r1_muralha": {
		"hits": [120, 150, 180, 210, 240, 270, 360], "n": 400,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 100, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [100, 128, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [128, 158, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [158, 188, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [188, 218, "sp_aura_read", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [218, 248, "sp_aura_read", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0], [248, 278, "sp_aura_read", 0.4, 1.0, 1.0, 1.1, 0.0, 0.0, 0], [278, 400, "heavy", 0.4, 1.0, 1.1, 1.2, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [100, 128, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [124, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 188, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [184, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 278, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [274, 400, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [114, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [144, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [174, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [204, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [234, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [264, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [352, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [378, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.5, 0.45, 0.75, 0.2), "dark": 0.55,
	},
	"r2_cataclismo": {
		"hits": [150, 200, 250, 360], "n": 400,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 130, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [130, 158, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [158, 208, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [208, 258, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [258, 400, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [130, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 208, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [204, 258, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [254, 400, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [144, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [194, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [244, [0.8, 1.6, 6.2], [0.9, 1.4, 0], 32, 0, 1], [352, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [378, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.15, 0.1, 0.25, 0.26), "dark": 0.6,
	},
	"r3_ascensao": {
		"hits": [140, 190, 240, 330], "n": 380,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 120, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [120, 148, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [148, 198, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [198, 248, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [248, 380, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [120, 148, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [144, 198, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [194, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 380, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [134, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [184, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [234, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [322, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [348, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.35, 0.8, 1, 0.18), "dark": 0.65,
	},
	"p1_fio": {
		"hits": [130, 170, 210, 250, 340], "n": 380,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 110, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [110, 138, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [138, 178, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [178, 218, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [218, 258, "medium", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [258, 380, "heavy", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [110, 138, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [134, 178, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [174, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 258, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [254, 380, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [124, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [164, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [204, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [244, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [332, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [358, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.75, 0.82, 1, 0.18), "dark": 0.45,
	},
	"p2_portao": {
		"hits": [140, 200, 260, 360], "n": 400,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 120, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [120, 148, "heavy", 0.4, 1.0, 0.5, 0.6, 0.4, 0.4, 0], [148, 208, "medium", 0.4, 1.0, 0.6, 0.7, 0.6, 0.6, 0], [208, 268, "heavy", 0.4, 1.0, 0.7, 0.8, 0.8, 0.8, 0], [268, 400, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [120, 148, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.4, 0.4], [144, 208, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.6, 0.6], [204, 268, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.8, 0.8], [264, 400, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [134, [1.6, 0.6, 3.2], [0.9, 1.3, 0], 28, 3, 1], [194, [-1.6, 1.5, 3.2], [0.9, 1.5, 0], 28, -3, 1], [254, [1.6, 2.4, 3.2], [0.9, 1.7, 0], 28, 3, 1], [352, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [378, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.55, 0.45, 0.4, 0.18), "dark": 0.5,
	},
	"p3_manto": {
		"hits": [120, 160, 200, 240, 280, 360], "n": 400,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 100, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [100, 128, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [128, 168, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [168, 208, "medium", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [208, 248, "sp_aura_read", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [248, 288, "medium", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0], [288, 400, "heavy", 0.4, 1.0, 1.0, 1.1, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [100, 128, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [124, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [164, 208, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [204, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 288, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [284, 400, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [114, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [154, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [194, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [234, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [274, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [352, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [378, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.45, 0.75, 0.2), "dark": 0.6,
	},
	"c4_penas": {
		"hits": [80, 130, 180, 260], "n": 330,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 60, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [60, 88, "air", 0.4, 1.0, 0.5, 0.6, 0.4, 0.4, 0], [88, 138, "heavy", 0.4, 1.0, 0.6, 0.7, 0.6, 0.6, 0], [138, 188, "air", 0.4, 1.0, 0.7, 0.8, 0.8, 0.8, 0], [188, 330, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [60, 88, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.4, 0.4], [84, 138, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.6, 0.6], [134, 188, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.8, 0.8], [184, 330, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [74, [1.6, 0.6, 3.2], [0.9, 1.3, 0], 28, 3, 1], [124, [-1.6, 1.5, 3.2], [0.9, 1.5, 0], 28, -3, 1], [174, [1.6, 2.4, 3.2], [0.9, 1.7, 0], 28, 3, 1], [252, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [278, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.85, 0.4, 0.18), "dark": 0.55,
	},
	"c5_presa": {
		"hits": [100, 170, 260], "n": 330,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 80, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [80, 108, "heavy", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [108, 178, "heavy", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [178, 330, "heavy", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [80, 108, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [104, 178, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [174, 330, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [94, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [164, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [252, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [278, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.6, 0.1, 0.1, 0.24), "dark": 0.65,
	},
	"r4_nada": {
		"hits": [90, 150, 210, 290], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 158, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [158, 218, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [218, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [144, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [204, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.2, 0.1, 0.3, 0.28), "dark": 0.7,
	},
	"r5_carnificina": {
		"hits": [90, 140, 190, 240, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "medium", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 148, "heavy", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [148, 198, "medium", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [198, 248, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [248, 340, "heavy", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 148, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [144, 198, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [194, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [134, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [184, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [234, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.5, 0.8, 1, 0.2), "dark": 0.6,
	},
	"p4_desconexao": {
		"hits": [90, 160, 230, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 168, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [168, 238, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [238, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [164, 238, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [234, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [154, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [224, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.75, 0.82, 1, 0.2), "dark": 0.55,
	},
	"p5_correntes": {
		"hits": [100, 150, 200, 290], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 80, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [80, 108, "medium", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [108, 158, "heavy", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [158, 208, "medium", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [208, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [80, 108, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [104, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 208, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [204, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [94, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [144, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [194, [0.8, 1.6, 6.2], [0.9, 1.4, 0], 32, 0, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.45, 0.4, 0.4, 0.22), "dark": 0.65,
	},
}

static func _ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _r(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(0.001, b - a), 0.0, 1.0)


static func _seg(list: Array, f: float) -> Array:
	var last: Array = list[0]
	for s in list:
		if f >= float(s[0]):
			last = s
	return last


# Pose por golpe: nos instantes de golpe o clipe "prog" é reajustado para chegar ao pico exatamente no quadro do hit.
static func _prog(seg: Array, f: float, hits: Array, strike: bool) -> float:
	var p := lerpf(float(seg[3]), float(seg[4]), _r(f, float(seg[0]), float(seg[1])))
	if strike:
		for h in hits:
			if absf(f - float(h)) <= 12.0 and float(h) >= float(seg[0]) and float(h) <= float(seg[1]):
				p = clampf(0.5 + (f - float(h)) * 0.025, 0.1, 1.0)
				break
	return p


static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var tb: Dictionary = T[id]
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var face := 0
	var pose: Dictionary
	if role == "attacker":
		var s := _seg(tb["att"], f)
		pose = A.sample(String(s[2]), _prog(s, f, tb["hits"], String(s[2]) in ["light", "medium", "heavy"]), t, style, inf)
		var k := _ss(_r(f, float(s[0]), float(s[1])))
		off.x = dir * lerpf(float(s[5]), float(s[6]), k)
		off.y = lerpf(float(s[7]), float(s[8]), k)
		face = int(s[9]) * dir
		# transições suaves entre segmentos (levitação etc. já é contínua pelas tabelas)
	else:
		var s2 := _seg(tb["vic"], f)
		var strike := String(s2[2]).begins_with("hit")
		var pr := lerpf(float(s2[3]), float(s2[4]), _r(f, float(s2[0]), float(s2[1])))
		if strike:
			for h in tb["hits"]:
				if f >= float(h) and f < float(h) + 10.0:
					pr = 0.3 + (f - float(h)) * 0.03
		pose = A.sample(String(s2[2]), pr, t if f < 60 else 0.0, style, inf)
		var k2 := _ss(_r(f, float(s2[0]), float(s2[1])))
		off.x = dir * lerpf(float(s2[5]), float(s2[6]), k2)
		off.y = lerpf(float(s2[7]), float(s2[8]), k2)
		for h in tb["hits"]:
			if f >= float(h) and f < float(h) + 8.0 and f < float(tb["n"]) - 40.0:
				off.x += dir * 0.07 * (1.0 - (f - float(h)) / 8.0)   # tranco do golpe
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var keys: Array = T[id]["cam"]
	var mid := (a_x + d_x) * 0.5
	var d := float(dir)
	var i := 0
	for j in keys.size():
		if f >= float(keys[j][0]):
			i = j
	var k0: Array = keys[i]
	var k1: Array = keys[mini(i + 1, keys.size() - 1)]
	var u := 0.0
	if k1 != k0 and int(k1[5]) == 0:
		u = _ss(_r(f, float(k0[0]), float(k1[0])))
	elif k1 != k0:
		u = 0.0   # corte seco: mantém a tomada até o quadro da próxima
	var pa: Array = k0[1]
	var pb: Array = k1[1]
	var la: Array = k0[2]
	var lb: Array = k1[2]
	var pos := Vector3(mid + d * 0.6 * lerpf(float(pa[0]), float(pb[0]), u), lerpf(float(pa[1]), float(pb[1]), u), lerpf(float(pa[2]), float(pb[2]), u))
	var look := Vector3(mid + d * 0.35 * lerpf(float(la[0]), float(lb[0]), u), lerpf(float(la[1]), float(lb[1]), u), 0.0)
	return {"pos": pos, "look": look, "fov": lerpf(float(k0[3]), float(k1[3]), u), "roll": d * lerpf(float(k0[4]), float(k1[4]), u)}


## Janelas de Raio-X por ultimate: [frame inicial, frame final]; col = cor dos ossos/contornos, col2 = fundo.
const XRAY := {
	"c2_furia": {"w": [[106, 290]], "col": Color(0.6, 0.88, 1.0), "col2": Color(0.01, 0.04, 0.14)},
	"r3_ascensao": {"w": [[116, 300]], "col": Color(1.0, 0.78, 0.4), "col2": Color(0.10, 0.02, 0.18)},
	"p3_manto": {"w": [[40, 392]], "col": Color(1.0, 0.55, 0.85), "col2": Color(0.02, 0.14, 0.08)},
}


static func xray_amount(id: String, f: float) -> float:
	if not XRAY.has(id):
		return 0.0
	var a := 0.0
	for w in XRAY[id]["w"]:
		a = maxf(a, _ss(_r(f, float(w[0]), float(w[0]) + 10.0)) * (1.0 - _ss(_r(f, float(w[1]) - 10.0, float(w[1])))))
	return a


static func world(id: String, f: float) -> Dictionary:
	var tb: Dictionary = T[id]
	var n := float(tb["n"])
	var on := _ss(_r(f, 0, 40)) * (1.0 - _ss(_r(f, n - 28, n - 6)))
	var w := {"dark": float(tb["dark"]) * on, "flash": 0.0, "gold": 0.0, "sky": 0.0, "tint": Color(tb["tint"].r, tb["tint"].g, tb["tint"].b, tb["tint"].a * on)}
	var xa := xray_amount(id, f)
	if xa > 0.0:
		w["xray"] = xa
		w["xray_col"] = XRAY[id]["col"]
		w["xray_col2"] = XRAY[id]["col2"]
	var fin: float = float(tb["hits"][tb["hits"].size() - 1])
	if f >= fin and f < fin + 12.0:
		w["flash"] = 0.9 * (1.0 - _r(f, fin, fin + 12.0))
	return w


# ------------------------------------------------------------------ efeitos contínuos
## Transformações de Caesar DENTRO da cena: [frame inicial, frame final, forma] (1 = Pantera Dourada, 2 = Ave Dourada); fora das janelas ele é humano.
const MORPH := {
	"c1_voo": [[96, 338, 2]],
	"c2_furia": [[92, 358, 1]],
	"c3_perola": [[112, 206, 1], [206, 336, 2]],
	"c4_penas": [[58, 272, 2]],
	"c5_presa": [[66, 282, 1]],
}


static func morph(id: String, f: float) -> int:
	if MORPH.has(id):
		for w in MORPH[id]:
			if f >= float(w[0]) and f < float(w[1]):
				return int(w[2])
	return 0


## 0..1: pulso de impacto (corpo da fera avança no golpe) perto de cada hit da ultimate.
static func strike_pulse(id: String, f: float) -> float:
	var best := 0.0
	if T.has(id):
		for h in T[id]["hits"]:
			var x := (f - float(h) - 3.0) / 7.0
			best = maxf(best, exp(-x * x))
	return best


## Fumaça dourada + anel + clarão nas viradas (humano -> animal, animal -> humano, animal -> outro animal).
static func _morph_fx(id: String, f: int, vfx, a_x: float, dir: int) -> void:
	if not MORPH.has(id):
		return
	for w in MORPH[id]:
		var s0: int = int(w[0])
		var s1: int = int(w[1])
		if f >= s0 - 10 and f < s0 and f % 2 == 0:
			vfx.glow_fx(Vector3(a_x, 0.9 + 0.5 * float(f - (s0 - 10)) * 0.1, 0.3), "flare_01", GOLD, 0.35 + 0.05 * float(f - (s0 - 10)), 8, 1.1)   # luz se condensa
		for e in [s0, s1]:
			if f == e:
				vfx.puff(Vector3(a_x, 0.9, 0.3), Color(1.0, 0.85, 0.45, 0.55), 0.55, 1.2, 26, 0.01)
				vfx.puff(Vector3(a_x, 1.2, 0.2), Color(0.95, 0.9, 0.8, 0.45), 0.4, 1.0, 22, 0.01)
				vfx.ring(Vector3(a_x, 0.9, 0.3), GOLD, 0.3, 2.2, 14, true)
				vfx.glow_fx(Vector3(a_x, 1.1, 0.3), "flare_01", Color(1, 1, 0.9, 0.95), 1.6, 8, 1.1)
				for k in 5:
					vfx.glow_fx(Vector3(a_x + randf_range(-0.5, 0.5), 0.5 + randf() * 1.2, 0.3), "star_04", GOLD, 0.3, 18, 1.2)


static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	_morph_fx(id, f, vfx, a_x, dir)
	match id:
		"c1_voo":
			if f >= 40 and f < 330 and f % 4 == 0:
				vfx.speed_lines(Vector3(mid, 1.0 + randf() * 1.4, 0.2), Color(1.0, 0.95, 0.7, 0.8), 2, 2.4, 8, false)   # vento do voo
			if f >= 40 and f < 130 and f % 8 == 0:
				vfx.glow_fx(Vector3(a_x + d * 0.2, 0.3 + 0.012 * float(f - 40), 0.3), "star_04", GOLD, 0.5, 14, 1.2)
		"c2_furia":
			if f >= 40 and f < 350 and f % 6 == 0:
				vfx.puff(Vector3(a_x + randf_range(-0.3, 0.3), 0.3 + randf() * 1.2, 0.2), Color(0.35, 0.02, 0.06, 0.28), 0.16, 0.6, 22, 0.01)   # aura feral escura
			if f >= 100 and f < 280 and f % 10 == 0:
				vfx.ring(Vector3(d_x, 1.2, 0.3), BONE, 0.2, 1.0, 14, true)
		"c3_perola":
			if f >= 40 and f < 150 and f % 6 == 0:
				vfx.glow_fx(Vector3(a_x + d * 0.5, 1.1 + 0.2 * sin(float(f) * 0.3), 0.3), "flare_01", Color(1.0, 0.85, 0.95, 0.9), 0.5 + 0.004 * float(f), 12, 1.2)   # pérola carrega
			if f >= 210 and f < 330 and f % 3 == 0:
				vfx.speed_lines(Vector3(mid + d * 0.4, 1.3, 0.3), Color(1.0, 0.8, 0.9, 0.9), 3, 3.2, 8, false)
		"r1_muralha":
			if f >= 60 and f < 360:
				var k := clampi((f - 60) / 50, 0, 5)
				if f % 5 == 0:
					for i in k + 1:
						var ang := float(f) * 0.05 + float(i) * 1.047
						vfx.glow_fx(Vector3(d_x + cos(ang) * 0.9, 0.8 + 0.3 * sin(ang * 1.3), sin(ang) * 0.5 + 0.2), "star_04", SOULS[i], 0.35, 12, 1.2)   # almas orbitam, uma cor por alma
		"r2_cataclismo":
			if f >= 40 and f < 150 and f % 6 == 0:
				vfx.ring(Vector3(a_x + d * 0.6, 1.3, 0.2), VOID, 0.2, 1.4, 18, true)
			if f >= 150 and f < 360 and f % 8 == 0:
				vfx.puff(Vector3(d_x + randf_range(-0.6, 0.6), 0.1, 0.1), Color(0.1, 0.05, 0.2, 0.4), 0.3, 1.0, 26, 0.01)
		"r3_ascensao":
			if f >= 60 and f < 330 and f % 7 == 0:
				vfx.glow_fx(Vector3(a_x + d * 0.3, 1.2 + randf() * 0.3, 0.3), "star_04", CRYSTAL, 0.4, 14, 1.2)
		"p1_fio":
			# fio de prata: linha de brilho entre o corpo e a alma (alma recuada atrás da atacante)
			if f >= 40 and f < 340 and f % 2 == 0:
				var soul := Vector3(a_x - d * (0.5 + 0.2 * sin(float(f) * 0.1)), 1.5 + 0.1 * sin(float(f) * 0.15), 0.3)
				vfx.glow_fx(soul, "flare_01", SILVER, 0.5, 6, 1.1)
				vfx.speed_lines(Vector3(a_x - d * 0.25, 1.35, 0.3), SILVER, 1, 0.5, 5, false)
		"p2_portao":
			if f >= 100 and f < 360 and f % 6 == 0:
				vfx.puff(Vector3(d_x + randf_range(-1.0, 1.0), 1.5 + randf() * 1.5, 0.2), Color(0.5, 0.45, 0.4, 0.35), 0.25, 0.9, 26, 0.02)   # poeira do portão desabando
			if f >= 140 and f < 360 and f % 14 == 0:
				vfx.ring(Vector3(d_x, 0.05, 0.0), Color(0.7, 0.6, 0.5, 0.7), 0.3, 3.0, 20)
		"c4_penas":
			if f >= 40 and f < 280 and f % 3 == 0:
				vfx.speed_lines(Vector3(mid, 1.0 + randf() * 1.0, 0.2), GOLD, 2, 2.4, 8, false)   # chuva de penas douradas
				vfx.glow_fx(Vector3(d_x + randf_range(-0.8, 0.8), 2.2 - fmod(float(f) * 0.03, 2.0), 0.3), "star_04", GOLD, 0.25, 16, 1.2)
		"c5_presa":
			if f >= 40 and f < 260 and f % 8 == 0:
				vfx.puff(Vector3(d_x, 0.15, 0.2), Color(0.45, 0.04, 0.06, 0.4), 0.2, 0.8, 24, 0.01)   # fera: poeira e sangue escuro
		"r4_nada":
			if f >= 40 and f < 300 and f % 3 == 0:
				for k in 3:   # fios de marionete ligando as mãos de Razor à vítima
					vfx.speed_lines(Vector3(lerpf(a_x, d_x, 0.5), 1.0 + 0.3 * float(k), 0.3), Color(0.8, 0.7, 1.0, 0.85), 1, absf(d_x - a_x), 5, false)
		"r5_carnificina":
			if f >= 60 and f < 300 and f % 6 == 0:
				vfx.glow_fx(Vector3(d_x + randf_range(-0.4, 0.4), 0.8 + randf() * 1.0, 0.3), "star_04", CRYSTAL, 0.4, 16, 1.2)   # cacos translúcidos
		"p4_desconexao":
			if f >= 40 and f < 310 and f % 2 == 0:
				var soul2 := Vector3(d_x - d * (0.4 + 0.3 * sin(float(f) * 0.1)), 1.6 + 0.1 * sin(float(f) * 0.17), 0.3)
				vfx.glow_fx(soul2, "flare_01", SILVER, 0.5, 6, 1.1)   # consciência da vítima se soltando do corpo
				vfx.speed_lines(Vector3(d_x - d * 0.2, 1.4, 0.3), SILVER, 1, 0.5, 5, false)
		"p5_correntes":
			if f >= 60 and f < 300 and f % 5 == 0:
				vfx.speed_lines(Vector3(d_x + randf_range(-0.5, 0.5), 0.6 + randf() * 1.4, 0.3), Color(0.6, 0.6, 0.65, 0.9), 2, 1.8, 8, false)
		"p3_manto":
			if f >= 40 and f < 360 and f % 5 == 0:
				var ang := float(f) * 0.2
				vfx.glow_fx(Vector3(mid + cos(ang) * 1.1, 0.5 + fmod(float(f) * 0.01, 1.6), sin(ang) * 0.4 + 0.2), "star_04", PINK if (f / 5) % 2 == 0 else GREEN, 0.4, 14, 1.2)   # campo astral rosa/verde


# ------------------------------------------------------------------ efeitos por golpe
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	var who := "caesar" if id.begins_with("c") else ("razor" if id.begins_with("r") else "penelope")
	if fx.begins_with("soul"):
		var si := int(fx.substr(4))
		vfx.glow_fx(p, "flare_01", SOULS[si], 1.0, 14, 1.4)
		vfx.ring(p, SOULS[si], 0.2, 1.8, 18, true)
		vfx.speed_lines(Vector3(v_x - dir * 1.0 + float(si) * 0.1, 1.0 + 0.15 * float(si), 0.3), SOULS[si], 3, 2.6, 9, false)
		vfx.impact(p, "hit", dir, false, who)
		return
	match fx:
		"wind", "pearl", "thread", "ji", "kan":
			var col: Color = {"wind": GOLD, "pearl": Color(1.0, 0.8, 0.9, 0.95), "thread": SILVER, "ji": VOID, "kan": Color(0.9, 0.2, 0.5, 0.9)}[fx]
			vfx.slash_arc(p, col, float(((f / 7) * 53) % 140) - 70.0, 0.9, 16, dir)
			vfx.burst(p, col, 6, 0.1, 12, 0.05)
			vfx.impact(p, "hit", dir, false, who)
			if fx in ["pearl", "ji", "kan"]:
				vfx.ring(p, col, 0.3, 2.4, 20, true)
		"xray":
			# raio-X: clarão branco, estilhaços de osso/cristal e fissuras (silhueta do impacto)
			var col2: Color = BONE if id != "r3_ascensao" else CRYSTAL
			vfx.flare(p, Color(1.0, 1.0, 1.0, 1.0), 3.0, 8)
			vfx.burst(p, col2, 10, 0.16, 16, 0.07)
			vfx.ring(p, col2, 0.2, 2.2, 16, true)
			vfx.impact(p, "heavy", dir, true, who)
		"feather", "bite", "strings", "glass", "chains":
			var colf: Color = {"feather": GOLD, "bite": BLOOD, "strings": Color(0.8, 0.7, 1.0, 0.95), "glass": CRYSTAL, "chains": Color(0.6, 0.6, 0.65, 0.95)}[fx]
			vfx.slash_arc(p, colf, float(((f / 7) * 53) % 140) - 70.0, 1.0, 16, dir)
			vfx.burst(p, colf, 12 if fx != "feather" else 8, 0.16, 18, 0.07)
			vfx.ring(p, colf, 0.2, 2.0, 16, true)
			vfx.impact(p, "heavy", dir, true, who)
		"crush":
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(Vector3(v_x, 0.1, 0.1), Color(0.75, 0.62, 0.5, 0.9), 0.4, 6.0, 26)
			vfx.puff(Vector3(v_x, 1.8, 0.2), Color(0.5, 0.45, 0.4, 0.5), 0.5, 1.4, 30, 0.02)
		"astral":
			var col3: Color = PINK if (f / 40) % 2 == 0 else GREEN
			vfx.slash_arc(p, col3, float(((f / 7) * 53) % 140) - 70.0, 0.8, 16, dir)
			vfx.ring(p, col3, 0.2, 1.8, 18, true)
			vfx.impact(p, "hit", dir, false, who)
		_:
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(p, Color(1.0, 1.0, 1.0, 0.9), 0.3, 7.0, 24, true)
			vfx.ring(Vector3(v_x, 0.1, 0.1), SILVER, 0.4, 9.0, 32)
			vfx.flare(p, Color(1.0, 0.97, 0.9, 1.0), 4.0, 14)
