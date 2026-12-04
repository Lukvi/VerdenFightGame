extends RefCounted
## Finalizações (Brutality/Fatality) de Trinity, Dan, Marie, Lena e Hethephéres. GERADO por Tools/Roster/gen_fin_old.py.
## GERADO a partir de Tools/Roster/cinematics5_template.gd + gen_trio.py (tabelas T). Mesma interface de Cinematics2/3/4.
## Nomes e falas = briefing do responsável [C]; montagem de câmera/efeitos = criação original [O]. Sem cut-in nem nome na tela.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["t4_mare_silente", "t5_aurora", "d4_pressao", "d5_chuva", "m4_esquecimento", "m5_cortes", "l4_colapso", "l5_sentenca", "h4_esmagadora", "h5_dever"]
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
	"t4_mare_silente": {
		"hits": [90, 160, 230, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 168, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [168, 238, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [238, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [164, 238, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [234, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [154, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [224, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.25, 0.55, 0.9, 0.2), "dark": 0.6,
	},
	"t5_aurora": {
		"hits": [90, 150, 210, 290], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "heavy", 0.4, 1.0, 0.5, 0.6, 0.4, 0.4, 0], [98, 158, "air", 0.4, 1.0, 0.6, 0.7, 0.6, 0.6, 0], [158, 218, "heavy", 0.4, 1.0, 0.7, 0.8, 0.8, 0.8, 0], [218, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.4, 0.4], [94, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.6, 0.6], [154, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.8, 0.8], [214, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [1.6, 0.6, 3.2], [0.9, 1.3, 0], 28, 3, 1], [144, [-1.6, 1.5, 3.2], [0.9, 1.5, 0], 28, -3, 1], [204, [1.6, 2.4, 3.2], [0.9, 1.7, 0], 28, 3, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.85, 0.4, 0.2), "dark": 0.5,
	},
	"d4_pressao": {
		"hits": [80, 130, 180, 240, 290], "n": 330,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 60, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [60, 88, "light", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [88, 138, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [138, 188, "light", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [188, 248, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [248, 330, "heavy", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [60, 88, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [84, 138, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [134, 188, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [184, 248, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [244, 330, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [74, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [124, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [174, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [234, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.8, 0.85, 1, 0.05), "dark": 0.35,
	},
	"d5_chuva": {
		"hits": [90, 130, 170, 210, 290], "n": 330,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "air", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 138, "air", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [138, 178, "air", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [178, 218, "air", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [218, 330, "heavy", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 138, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [134, 178, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [174, 218, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [214, 330, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [124, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [164, [0.8, 1.6, 6.2], [0.9, 1.4, 0], 32, 0, 1], [204, [-0.8, 1.6, 6.5], [0.9, 1.4, 0], 32, 0, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(1, 0.7, 0.35, 0.18), "dark": 0.55,
	},
	"m4_esquecimento": {
		"hits": [90, 160, 230, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 168, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [168, 238, "medium", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [238, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [164, 238, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [234, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [154, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [224, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.7, 0.55, 0.95, 0.22), "dark": 0.65,
	},
	"m5_cortes": {
		"hits": [80, 115, 150, 185, 220, 295], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 60, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [60, 88, "light", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [88, 123, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [123, 158, "light", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [158, 193, "medium", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0], [193, 228, "light", 0.4, 1.0, 0.9, 1.0, 0.0, 0.0, 0], [228, 340, "heavy", 0.4, 1.0, 1.0, 1.1, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [60, 88, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [84, 123, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [119, 158, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [154, 193, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [189, 228, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [224, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [74, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [109, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [144, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [179, [-0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [214, [0.3, 1.3, 2.2], [0.9, 1.3, 0], 20, 0, 1], [287, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [313, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.8, 0.85, 1, 0.18), "dark": 0.55,
	},
	"l4_colapso": {
		"hits": [100, 170, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 80, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [80, 108, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [108, 178, "sp_aura_read", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [178, 340, "heavy", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [80, 108, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [104, 178, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [174, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [94, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [164, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.4, 1, 0.8, 0.2), "dark": 0.55,
	},
	"l5_sentenca": {
		"hits": [90, 140, 190, 290], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 70, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [70, 98, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [98, 148, "medium", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [148, 198, "sp_aura_read", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0], [198, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [70, 98, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [94, 148, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [144, 198, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [194, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [84, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [134, [-2.2, 1.7, 3.6], [0.9, 1.4, 0], 28, -2, 1], [184, [2.2, 1.5, 3.6], [0.9, 1.4, 0], 28, 2, 1], [282, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [308, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.85, 0.5, 1, 0.2), "dark": 0.6,
	},
	"h4_esmagadora": {
		"hits": [110, 190, 300], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 90, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [90, 118, "heavy", 0.4, 1.0, 0.5, 0.6, 0.0, 0.0, 0], [118, 198, "heavy", 0.4, 1.0, 0.6, 0.7, 0.0, 0.0, 0], [198, 340, "heavy", 0.4, 1.0, 0.7, 0.8, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [90, 118, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [114, 198, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.0, 0.0], [194, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [104, [0.8, 1.6, 5.6], [0.9, 1.4, 0], 32, 0, 1], [184, [-0.8, 1.6, 5.9], [0.9, 1.4, 0], 32, 0, 1], [292, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [318, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.95, 0.85, 0.55, 0.2), "dark": 0.55,
	},
	"h5_dever": {
		"hits": [100, 160, 220, 295], "n": 340,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 80, "sp_aura_read", 0.2, 0.7, 0, 0.5, 0, 0.0, 0], [80, 108, "sp_aura_read", 0.4, 1.0, 0.5, 0.6, 0.4, 0.4, 0], [108, 168, "heavy", 0.4, 1.0, 0.6, 0.7, 0.6, 0.6, 0], [168, 228, "medium", 0.4, 1.0, 0.7, 0.8, 0.8, 0.8, 0], [228, 340, "heavy", 0.4, 1.0, 0.8, 0.9, 0.0, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [80, 108, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.4, 0.4], [104, 168, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.6, 0.6], [164, 228, "hit_light", 0.45, 0.6, 0.0, 0.2, 0.8, 0.8], [224, 340, "hit_heavy", 0.45, 1.0, 0.0, 3.0, 0.0, 0.0]],
		"cam": [[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [94, [1.6, 0.6, 3.2], [0.9, 1.3, 0], 28, 3, 1], [154, [-1.6, 1.5, 3.2], [0.9, 1.5, 0], 28, -3, 1], [214, [1.6, 2.4, 3.2], [0.9, 1.7, 0], 28, 3, 1], [287, [0.8, 1.5, 3.4], [1.1, 1.5, 0], 24, 0, 1], [313, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.95, 0.75, 0.35, 0.2), "dark": 0.6,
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
const WATER := Color(0.35, 0.65, 1.0, 0.9)
const STEAM := Color(0.8, 0.85, 0.95, 0.16)
const MIST := Color(0.75, 0.6, 0.98, 0.8)
const CHI := Color(0.4, 1.0, 0.8, 0.9)
const ARCANE := Color(0.88, 0.5, 1.0, 0.9)
const RUNE := Color(1.0, 0.8, 0.35, 0.9)


static func morph(_id: String, _f: float) -> int:
	return 0


static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, _vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	match id:
		"t4_mare_silente":
			if f >= 40 and f < 320 and f % 4 == 0:
				vfx.glow_fx(Vector3(d_x + randf_range(-0.5, 0.5), 0.2 + fmod(float(f) * 0.012, 1.8), 0.3), "star_04", WATER, 0.3, 18, 1.2)   # bolhas subindo
			if f >= 60 and f < 300 and f % 12 == 0:
				vfx.ring(Vector3(d_x, 1.1, 0.3), WATER, 0.3, 1.8, 18, true)   # esfera de água fecha em volta da vítima
		"t5_aurora":
			if f >= 40 and f < 300 and f % 5 == 0:
				vfx.speed_lines(Vector3(d_x + randf_range(-0.6, 0.6), 1.2, 0.3), RUNE, 2, 2.6, 8, true)   # raios de aurora
			if f >= 60 and f < 300 and f % 9 == 0:
				vfx.glow_fx(Vector3(a_x + d * 0.4, 1.3 + randf() * 0.5, 0.3), "flare_01", GOLD, 0.5, 12, 1.2)
		"d4_pressao":
			if f >= 40 and f < 300 and f % 8 == 0:
				vfx.puff(Vector3(a_x + d * 0.3 + randf_range(-0.2, 0.2), 0.9 + randf() * 0.8, 0.2), STEAM, 0.1, 0.4, 18, 0.01)   # vapor sob pressão
			if f >= 60 and f < 290 and f % 10 == 0:
				vfx.ring(Vector3(d_x, 1.2, 0.3), STEAM, 0.2, 1.4, 12, true)
		"d5_chuva":
			if f >= 40 and f < 280 and f % 2 == 0:
				var x := d_x + randf_range(-0.9, 0.9)
				vfx.speed_lines(Vector3(x, 2.4 - fmod(float(f) * 0.05, 2.2), 0.3), Color(1.0, 0.85, 0.5, 0.9), 1, 1.2, 6, true)   # dardos caindo
		"m4_esquecimento":
			if f >= 40 and f < 320 and f % 4 == 0:
				vfx.puff(Vector3(d_x + randf_range(-0.7, 0.7), 0.3 + randf() * 1.4, 0.25), Color(0.6, 0.45, 0.9, 0.4), 0.3, 1.0, 30, 0.01)   # névoa engole a vítima
			if f >= 80 and f < 300 and f % 14 == 0:
				vfx.ring(Vector3(d_x, 0.1, 0.0), MIST, 0.4, 3.0, 22)
		"m5_cortes":
			if f >= 60 and f < 270 and f % 3 == 0:
				vfx.slash_arc(Vector3(d_x + randf_range(-0.2, 0.2), 0.7 + randf() * 1.0, 0.5), Color(0.85, 0.9, 1.0, 0.95), randf_range(-70.0, 70.0), 0.8, 8, dir)   # lâminas em enxame
		"l4_colapso":
			if f >= 40 and f < 280 and f % 3 == 0:
				var ang := float(f) * 0.35
				var r := maxf(0.2, 1.6 - float(f - 40) * 0.006)
				vfx.glow_fx(Vector3(d_x + cos(ang) * r, 1.2 + sin(ang) * r * 0.6, 0.3), "star_04", CHI, 0.3, 12, 1.2)   # chi em espiral para o centro
		"l5_sentenca":
			if f >= 40 and f < 300 and f % 6 == 0:
				vfx.ring(Vector3(a_x + d * 0.8, 1.4, 0.2), ARCANE, 0.15, 1.2, 14, true)
			if f >= 60 and f < 300 and f % 8 == 0:
				vfx.glow_fx(Vector3(d_x + randf_range(-0.6, 0.6), 1.0 + randf() * 1.0, 0.3), "flare_01", ARCANE, 0.4, 12, 1.2)
		"h4_esmagadora":
			if f >= 60 and f < 320 and f % 9 == 0:
				vfx.puff(Vector3(d_x + randf_range(-0.8, 0.8), 0.1, 0.1), Color(0.5, 0.45, 0.4, 0.4), 0.3, 1.1, 28, 0.02)   # poeira
		"h5_dever":
			if f >= 40 and f < 300 and f % 5 == 0:
				var a2 := float(f) * 0.25
				vfx.glow_fx(Vector3(d_x + cos(a2) * 0.8, 0.5 + fmod(float(f) * 0.012, 1.7), sin(a2) * 0.4 + 0.2), "star_04", RUNE, 0.35, 14, 1.2)   # runas orbitam e sobem
	if mid == 1e9:
		pass


# ------------------------------------------------------------------ efeitos por golpe
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	var who := id.substr(0, 1)
	match fx:
		"water":
			vfx.slash_arc(p, WATER, float(((f / 7) * 53) % 140) - 70.0, 1.0, 16, dir)
			vfx.ring(p, WATER, 0.2, 2.2, 18, true)
			vfx.burst(p, WATER, 12, 0.14, 18, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		"dawn":
			vfx.slash_arc(p, RUNE, float(((f / 7) * 53) % 140) - 70.0, 1.3, 16, dir)
			vfx.flare(p, Color(1.0, 0.95, 0.75, 1.0), 2.8, 10)
			vfx.burst(p, GOLD, 10, 0.16, 16, 0.07)
			vfx.impact(p, "heavy", dir, true, who)
		"steam":
			vfx.puff(p, STEAM, 0.15, 0.6, 14, 0.02)
			vfx.burst(p, Color(1.0, 1.0, 1.0, 0.9), 8, 0.14, 12, 0.05)
			vfx.ring(p, STEAM, 0.2, 1.8, 14, true)
			vfx.impact(p, "heavy", dir, true, who)
		"dart":
			vfx.speed_lines(Vector3(v_x, 1.3 + vic_y, 0.4), Color(1.0, 0.85, 0.5, 0.95), 4, 1.6, 8, true)
			vfx.burst(p, Color(1.0, 0.8, 0.4, 0.9), 6, 0.12, 12, 0.05)
			vfx.impact(p, "hit", dir, false, who)
		"mist":
			vfx.puff(p, Color(0.65, 0.5, 0.95, 0.5), 0.3, 1.3, 26, 0.02)
			vfx.ring(p, MIST, 0.2, 2.0, 18, true)
			vfx.slash_arc(p, Color(0.9, 0.85, 1.0, 0.95), float(((f / 7) * 53) % 140) - 70.0, 1.0, 14, dir)
			vfx.impact(p, "heavy", dir, true, who)
		"blade":
			vfx.slash_arc(p, Color(0.88, 0.92, 1.0, 0.95), float(((f / 5) * 61) % 160) - 80.0, 0.9, 10, dir)
			vfx.burst(p, Color(0.85, 0.9, 1.0, 0.9), 5, 0.1, 10, 0.05)
			vfx.impact(p, "hit", dir, false, who)
		"chi":
			vfx.ring(p, CHI, 0.2, 2.4, 20, true)
			vfx.glow_fx(p, "flare_01", CHI, 1.1, 14, 1.4)
			vfx.burst(p, CHI, 10, 0.15, 16, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		"arcane":
			vfx.slash_arc(p, ARCANE, float(((f / 7) * 53) % 140) - 70.0, 0.9, 14, dir)
			vfx.ring(p, ARCANE, 0.2, 2.0, 18, true)
			vfx.impact(p, "heavy", dir, true, who)
		"crush":
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(Vector3(v_x, 0.1, 0.1), Color(0.75, 0.62, 0.5, 0.9), 0.4, 6.0, 26)
			vfx.puff(Vector3(v_x, 1.4, 0.2), Color(0.5, 0.45, 0.4, 0.5), 0.5, 1.4, 30, 0.02)
		"rune":
			vfx.ring(p, RUNE, 0.2, 2.0, 18, true)
			vfx.slash_arc(p, RUNE, float(((f / 7) * 53) % 140) - 70.0, 1.1, 16, dir)
			vfx.burst(p, RUNE, 10, 0.15, 16, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		_:
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(p, Color(1.0, 1.0, 1.0, 0.9), 0.3, 7.0, 24, true)
			vfx.ring(Vector3(v_x, 0.1, 0.1), SILVER, 0.4, 9.0, 32)
			vfx.flare(p, Color(1.0, 0.97, 0.9, 1.0), 4.0, 14)
