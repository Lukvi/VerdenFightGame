extends RefCounted
## Animações externas KinemIQ/Quaternius (CC0), retargetadas offline por Tools/Retarget/bake_kinemiq.py para os rigs de
## Trinity e Dan. Cada clipe guarda deltas globais por osso (contrato do PoseUtil). O sistema procedural antigo continua como fallback.
const DIR := "res://Assets/Animations/KinemIQ/"
const EXT_DIR := "res://Assets/Animations/Ext/"
static var _db := {}


static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		f = FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ)
	if f == null:
		return {}
	var j = JSON.parse_string(f.get_as_text())
	return j if typeof(j) == TYPE_DICTIONARY else {}


static func load_char(cid: String) -> Dictionary:
	if _db.has(cid):
		return _db[cid]
	var d := _read(DIR + cid + ".json")
	# pacotes adicionais (Motifect / Mixamo / KayKit): mesmos ossos e formato; prefixos K_, M_, X_
	var ext := _read(EXT_DIR + cid + ".json")
	if d.has("clips") and ext.has("clips"):
		for cn in ext["clips"]:
			d["clips"][cn] = ext["clips"][cn]
	_db[cid] = d
	return d


## converte quaternions em Basis só quando o clipe é usado (há ~100 clipes por personagem)
static func _ensure(c: Dictionary) -> void:
	if c.has("b"):
		return
	var fr := []
	for k in c["q"]:
		var row := []
		for q in k:
			row.append(Basis(Quaternion(q[0], q[1], q[2], q[3])))
		fr.append(row)
	c["b"] = fr


static func has(cid: String, clip: String) -> bool:
	var d := load_char(cid)
	return d.has("clips") and d["clips"].has(clip)


static func length(cid: String, clip: String) -> float:
	var c: Dictionary = load_char(cid)["clips"][clip]
	return float(c["n"] - 1) / float(c["fps"])


## Amostra o clipe no tempo `t` (s). loop: repete; senão trava no último quadro. Retorna {"deltas","offsets"} para PoseUtil.apply.
static func sample(cid: String, clip: String, t: float, loop := false) -> Dictionary:
	var d := load_char(cid)
	var c: Dictionary = d["clips"][clip]
	var n: int = c["n"]
	var fp := t * float(c["fps"])
	if loop:
		fp = fposmod(fp, float(n - 1)) if n > 1 else 0.0
	fp = clampf(fp, 0.0, float(n - 1))
	var i0 := int(floor(fp))
	var i1 := mini(i0 + 1, n - 1)
	var k := fp - float(i0)
	var bones: Array = d["bones"]
	var deltas := {}
	_ensure(c)
	var A: Array = c["b"][i0]
	var B: Array = c["b"][i1]
	for bi in bones.size():
		deltas[bones[bi]] = (A[bi] as Basis).slerp(B[bi], k) if k > 0.001 else A[bi]
	var h0: Array = c["hips"][i0]
	var h1: Array = c["hips"][i1]
	var off := Vector3(lerpf(h0[0], h1[0], k), lerpf(h0[1], h1[1], k), lerpf(h0[2], h1[2], k))
	return {"deltas": deltas, "offsets": {"Hips": off}}


## Liga os nomes canônicos de clipe (PresentationMap) aos clipes KinemIQ de cada personagem. Lacunas ficam no sistema
## procedural (fallback): ver Documentation/KinemIQ-Registro.md.
##  mode: "loop" (tempo livre), "prog" (progresso do golpe/estado), "hold" (tempo desde o início do estado, trava no fim)
##  imp: [início, fim] do impacto no clipe (fração) — alinha os quadros ativos do golpe com o impacto do clipe
const MAP := {
	"trinity": {
		"intro_0": {"clip": "M_sword_parry_and_riposte", "mode": "hold"},
		"intro_1": {"clip": "K_slice_h", "mode": "hold"},
		"intro_2": {"clip": "M_sword_thrust_forward", "mode": "hold"},
		"idle": {"clip": "Idle_with_a_sword", "mode": "loop"},
		"walk_fwd": {"clip": "K_run_a", "mode": "loop", "match": [0.6, 1.6], "upper": "Idle_with_a_sword"},
		"walk_back": {"clip": "K_run_a", "mode": "loop", "rev": true, "match": [0.6, 1.6], "upper": "Idle_with_a_sword"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"light": {"clip": "K_slice_h", "mode": "prog"},
		"medium": {"clip": "K_stab", "mode": "prog"},
		"heavy": {"clip": "M_sword_overhead_strike", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"sp_lunge": {"clip": "M_sword_thrust_forward", "mode": "prog"},
		"sp_riposte": {"clip": "M_sword_parry_and_riposte", "mode": "prog"},
		"block_stand": {"clip": "Block_with_the_sword", "mode": "block"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
	},
	"dan": {
		"intro_0": {"clip": "Punch_jab_left_2", "mode": "hold"},
		"intro_1": {"clip": "Punch_cross_right_2", "mode": "hold"},
		"intro_2": {"clip": "M_sweep_kick", "mode": "hold"},
		"idle": {"clip": "Idle_relaxed", "mode": "loop"},
		"walk_fwd": {"clip": "K_run_a", "mode": "loop", "match": [0.6, 1.6], "upper": "Idle_relaxed"},
		"walk_back": {"clip": "K_run_a", "mode": "loop", "rev": true, "match": [0.6, 1.6], "upper": "Idle_relaxed"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "M_dodge_back", "mode": "prog"},
		"low": {"clip": "M_sweep_kick", "mode": "prog"},
		"air": {"clip": "M_jump_kick", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
		"light": {"clip": "Punch_jab_left_2", "mode": "prog", "imp": [0.08, 0.18]},
		"medium": {"clip": "Punch_cross_right_2", "mode": "prog", "imp": [0.15, 0.22]},
		"heavy": {"clip": "Punch_hook_right_2", "mode": "prog", "imp": [0.40, 0.52]},
		"hit_light": {"clip": "M_hit_react_chest", "mode": "prog"},
		"hit_heavy": {"clip": "M_stagger_backward", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
	},
	"marie": {   # Dagnus (adaga) + névoa: golpes de lâmina curta e gestos de palma; ver Documentation/Novos-Personagens/Movesets.md
		"intro_0": {"clip": "K_slice_h", "mode": "hold"},
		"intro_1": {"clip": "K_stab", "mode": "hold"},
		"intro_2": {"clip": "M_sword_parry_and_riposte", "mode": "hold"},
		"win": {"clip": "K_stab", "mode": "hold"},
		"idle": {"clip": "Idle_with_a_sword", "mode": "loop"},
		"walk_fwd": {"clip": "K_run_a", "mode": "loop", "match": [0.6, 1.6], "upper": "Idle_with_a_sword"},
		"walk_back": {"clip": "K_run_a", "mode": "loop", "rev": true, "match": [0.6, 1.6], "upper": "Idle_with_a_sword"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"light": {"clip": "K_slice_h", "mode": "prog"},
		"medium": {"clip": "K_stab", "mode": "prog"},
		"heavy": {"clip": "Punch_hook_right_2", "mode": "prog", "imp": [0.40, 0.52]},
		"low": {"clip": "M_sweep_kick", "mode": "prog"},
		"low_m": {"clip": "K_slice_d", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_orb": {"clip": "M_cross_right", "mode": "prog"},
		"sp_mist_step": {"clip": "K_dodge_f", "mode": "prog"},
		"sp_chain": {"clip": "M_jab_left", "mode": "prog"},
		"sp_beam": {"clip": "Punch_cross_right_2", "mode": "prog", "imp": [0.15, 0.22]},
		"sp_orb_air": {"clip": "K_jump_chop", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
	},
	"lena": {   # varinha (ponta) + chi: golpes curtos e precisos, esquivas e leitura; ver Documentation/Novos-Personagens/Movesets.md
		"intro_0": {"clip": "M_sword_parry_and_riposte", "mode": "hold"},
		"intro_1": {"clip": "M_jab_right", "mode": "hold"},
		"intro_2": {"clip": "M_cross_left", "mode": "hold"},
		"win": {"clip": "M_sword_parry_and_riposte", "mode": "hold"},
		"idle": {"clip": "M_muay_guard", "mode": "loop"},
		"walk_fwd": {"clip": "K_run_a", "mode": "loop", "match": [0.6, 1.6], "upper": "M_muay_guard"},
		"walk_back": {"clip": "K_run_a", "mode": "loop", "rev": true, "match": [0.6, 1.6], "upper": "M_muay_guard"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
		"light": {"clip": "M_jab_right", "mode": "prog"},
		"medium": {"clip": "M_cross_left", "mode": "prog"},
		"heavy": {"clip": "M_sword_thrust_forward", "mode": "prog"},
		"low": {"clip": "K_slice_d", "mode": "prog"},
		"low_m": {"clip": "K_slice_d", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_light_beam": {"clip": "Punch_cross_right_2", "mode": "prog", "imp": [0.15, 0.22]},
		"sp_chi_step": {"clip": "M_roll_dodge_forward", "mode": "prog"},
		"sp_chi_read": {"clip": "M_muay_guard", "mode": "prog"},
		"sp_chi_riposte": {"clip": "M_sword_parry_and_riposte", "mode": "prog"},
		"sp_vines": {"clip": "M_jab_left", "mode": "prog"},
		"sp_light_air": {"clip": "K_jump_chop", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
	},
	"caesar": {   # Caesar Nagamura (forma humana): golpes rápidos, lançador, rasteira e bote; Movesets via Tools/Roster/gen_trio.py
		"intro_0": {"clip": "M_muay_guard", "mode": "hold"},
		"intro_1": {"clip": "M_jab_right", "mode": "hold"},
		"intro_2": {"clip": "M_jump_kick", "mode": "hold"},
		"win": {"clip": "M_cross_right", "mode": "hold"},
		"idle": {"clip": "M_muay_guard", "mode": "loop"},
		"walk_fwd": {"clip": "K_walk_a", "mode": "loop", "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"walk_back": {"clip": "K_walk_a", "mode": "loop", "rev": true, "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
		"light": {"clip": "M_jab_left", "mode": "prog"},
		"medium": {"clip": "M_cross_right", "mode": "prog"},
		"heavy": {"clip": "Punch_hook_right_2", "mode": "prog", "imp": [0.40, 0.52]},
		"low": {"clip": "M_sweep_kick", "mode": "prog"},
		"low_m": {"clip": "K_slice_d", "mode": "prog"},
		"air": {"clip": "M_jump_kick", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_vendaval": {"clip": "Punch_cross_right_2", "mode": "prog", "imp": [0.15, 0.22]},
		"sp_bote": {"clip": "M_roll_dodge_forward", "mode": "prog"},
		"sp_slide": {"clip": "M_sweep_kick", "mode": "prog"},
		"sp_sinal": {"clip": "M_block_mid", "mode": "prog"},
		"sp_sinal_r": {"clip": "M_roll_dodge_forward", "mode": "prog"},
		"sp_lancador": {"clip": "K_slice_d", "mode": "prog"},
		"sp_desespero": {"clip": "K_jump_chop", "mode": "prog"},
	},
	"razor": {   # Razor Kitsuji: zoner/marionetista — gestos de palma, projéteis e agarrão; ver gen_trio.py
		"intro_0": {"clip": "M_muay_guard", "mode": "hold"},
		"intro_1": {"clip": "M_cross_left", "mode": "hold"},
		"intro_2": {"clip": "M_choke_grab", "mode": "hold"},
		"win": {"clip": "M_cross_right", "mode": "hold"},
		"idle": {"clip": "M_muay_guard", "mode": "loop"},
		"walk_fwd": {"clip": "K_walk_a", "mode": "loop", "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"walk_back": {"clip": "K_walk_a", "mode": "loop", "rev": true, "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
		"light": {"clip": "M_jab_left", "mode": "prog"},
		"medium": {"clip": "M_cross_right", "mode": "prog"},
		"heavy": {"clip": "K_stab", "mode": "prog"},
		"low": {"clip": "M_sweep_kick", "mode": "prog"},
		"low_m": {"clip": "K_slice_d", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_ji": {"clip": "M_cross_left", "mode": "prog"},
		"sp_marionete": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_kan": {"clip": "Punch_cross_right_2", "mode": "prog", "imp": [0.15, 0.22]},
		"sp_sente": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_garra": {"clip": "K_slice_h", "mode": "prog"},
		"sp_ji_air": {"clip": "K_jump_chop", "mode": "prog"},
	},
	"penelope": {   # Penélope: médio alcance, correntes e névoa; ver gen_trio.py
		"intro_0": {"clip": "M_muay_guard", "mode": "hold"},
		"intro_1": {"clip": "M_cross_left", "mode": "hold"},
		"intro_2": {"clip": "M_sword_parry_and_riposte", "mode": "hold"},
		"win": {"clip": "M_cross_right", "mode": "hold"},
		"idle": {"clip": "M_muay_guard", "mode": "loop"},
		"walk_fwd": {"clip": "K_walk_a", "mode": "loop", "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"walk_back": {"clip": "K_walk_a", "mode": "loop", "rev": true, "match": [0.6, 1.5], "upper": "M_muay_guard"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"block_stand": {"clip": "M_block_mid", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
		"light": {"clip": "M_jab_left", "mode": "prog"},
		"medium": {"clip": "K_slice_h", "mode": "prog"},
		"heavy": {"clip": "Punch_hook_right_2", "mode": "prog", "imp": [0.40, 0.52]},
		"low": {"clip": "M_sweep_kick", "mode": "prog"},
		"low_m": {"clip": "K_slice_d", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_corrente": {"clip": "M_jab_right", "mode": "prog"},
		"sp_nevoa": {"clip": "M_cross_right", "mode": "prog"},
		"sp_toque": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_barreira": {"clip": "M_block_mid", "mode": "prog"},
		"sp_riposte_p": {"clip": "M_sword_parry_and_riposte", "mode": "prog"},
		"sp_corrente_air": {"clip": "K_jump_chop", "mode": "prog"},
	},
	"hethepheres": {   # espada A Virtuosa: cortes horizontais/diagonais, estocada, guarda firme; ver Documentation/Novos-Personagens/Movesets.md
		"intro_0": {"clip": "M_sword_draw_stance", "mode": "hold"},
		"intro_1": {"clip": "M_sword_slash_horizontal", "mode": "hold"},
		"intro_2": {"clip": "M_sword_overhead_strike", "mode": "hold"},
		"win": {"clip": "M_sword_draw_stance", "mode": "hold"},
		"idle": {"clip": "M_sword_draw_stance", "mode": "still", "at": 0.3},
		"walk_fwd": {"clip": "K_walk_a", "mode": "loop", "match": [0.6, 1.5], "upper": "Idle_with_a_sword"},
		"walk_back": {"clip": "K_walk_a", "mode": "loop", "rev": true, "match": [0.6, 1.5], "upper": "Idle_with_a_sword"},
		"crouch": {"clip": "Idle_crouching", "mode": "loop"},
		"jump_rise": {"clip": "Jump_take_off", "mode": "hold"},
		"jump_fall": {"clip": "Jump_in_the_air", "mode": "loop"},
		"dash_fwd": {"clip": "K_dodge_f", "mode": "prog"},
		"dash_back": {"clip": "K_dodge_b", "mode": "prog"},
		"hit_light": {"clip": "K_hit_a", "mode": "prog"},
		"hit_heavy": {"clip": "K_hit_b", "mode": "prog"},
		"grabbed": {"clip": "Hit_to_the_head", "mode": "prog"},
		"ko": {"clip": "Death_fall_backwards", "mode": "prog"},
		"down": {"clip": "Death_fall_backwards", "mode": "prog"},
		"getup": {"clip": "Move_get_up_from_the_ground", "mode": "prog"},
		"light": {"clip": "M_sword_slash_horizontal", "mode": "prog"},
		"medium": {"clip": "K_slice_h", "mode": "prog"},
		"heavy": {"clip": "M_sword_overhead_strike", "mode": "prog"},
		"low": {"clip": "K_slice_d", "mode": "prog"},
		"low_m": {"clip": "M_sword_combo_slash_thrust", "mode": "prog"},
		"air": {"clip": "K_jump_chop", "mode": "prog"},
		"grab": {"clip": "M_choke_grab", "mode": "prog"},
		"sp_diag": {"clip": "M_sword_slash_diagonal_down", "mode": "prog"},
		"sp_thrust": {"clip": "M_sword_thrust_forward", "mode": "prog"},
		"sp_guard": {"clip": "M_sword_block_high", "mode": "prog"},
		"sp_riposte_h": {"clip": "M_sword_parry_and_riposte", "mode": "prog"},
		"sp_absorb": {"clip": "M_sword_draw_stance", "mode": "prog"},
		"sp_air_cut": {"clip": "K_jump_chop", "mode": "prog"},
		"block_stand": {"clip": "M_sword_block_high", "mode": "block"},
		"block_crouch": {"clip": "M_block_low", "mode": "block"},
	},
}
static var enabled := true


## Retorna a pose KinemIQ para o clipe canônico ou {} (usar fallback procedural).
## info: {"s": fração de startup, "a": fração ativa} do golpe; elapsed: segundos no estado atual.
static func pose_for(cid: String, name: String, prog: float, phase_t: float, elapsed: float, info: Dictionary) -> Dictionary:
	var t := phase_t
	if not enabled or not MAP.has(cid):
		return {}
	if name == "aux_land":   # aterrissagem: clipe inteiro comprimido em 0,40 s
		return sample(cid, "Jump_landing", clampf(elapsed / 0.40, 0.0, 1.0) * length(cid, "Jump_landing"), false)
	if name == "aux_getup":  # recuperação após golpe pesado: trecho final de "levantar" em 0,45 s
		var gl := length(cid, "Move_get_up_from_the_ground")
		return sample(cid, "Move_get_up_from_the_ground", lerpf(0.45, 1.0, clampf(elapsed / 0.45, 0.0, 1.0)) * gl, false)
	if not MAP[cid].has(name):
		return {}
	var m: Dictionary = MAP[cid][name]
	var clip: String = m["clip"]
	if not has(cid, clip):
		return {}
	var len := length(cid, clip)
	match String(m["mode"]):
		"loop":
			var rate := float(m.get("rate", 1.0))
			if m.has("match"):
				rate = 1.0   # a fase (gait) já vem integrada com a cadência casada à velocidade real
			var tt := phase_t * rate
			if m.get("rev", false):
				tt = len - fposmod(tt, len)
			var res := sample(cid, clip, tt, true)
			if m.has("upper") and has(cid, m["upper"]):
				_upper_blend(cid, res, String(m["upper"]), elapsed, float(m.get("torso_mix", 0.6)))
			return res
		"still":   # pose fixa (fração `at` do clipe) com respiração leve: guarda sem movimento de passada
			var rs := sample(cid, clip, float(m.get("at", 0.3)) * len, false)
			if rs["offsets"].has("Hips"):
				rs["offsets"]["Hips"] = (rs["offsets"]["Hips"] as Vector3) + Vector3(0, sin(phase_t * 1.7) * 0.011, 0)
			return rs
		"hold":
			return sample(cid, clip, elapsed, false)
		"block":
			# entra na guarda e segura o quadro de maior defesa
			return sample(cid, clip, minf(elapsed, len * 0.55), false)
		_:
			var p := prog
			var cd: Dictionary = load_char(cid)["clips"][clip]
			var imp_any = m.get("imp", cd.get("imp", null))
			if imp_any != null and info.has("s"):
				var s: float = info["s"]
				var a: float = info["a"]
				var im: Array = imp_any
				if p < s:
					p = lerpf(0.0, im[0], p / maxf(s, 0.001))
				elif p < s + a:
					p = lerpf(im[0], im[1], (p - s) / maxf(a, 0.001))
				else:
					p = lerpf(im[1], 1.0, (p - s - a) / maxf(1.0 - s - a, 0.001))
			if m.get("rev", false):
				p = 1.0 - p
			return sample(cid, clip, p * len, false)


const UPPER_KEEP := ["Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
const UPPER_MIX := ["Spine", "Chest"]


## Locomoção em postura de luta: pernas/quadril vêm do clipe de corrida (casa com a velocidade de jogo), braços/cabeça da guarda (idle).
static func _upper_blend(cid: String, res: Dictionary, idle_clip: String, t: float, torso_mix: float) -> void:
	var u := sample(cid, idle_clip, t, true)
	var d: Dictionary = res["deltas"]
	var ud: Dictionary = u["deltas"]
	for b in UPPER_KEEP:
		if ud.has(b):
			d[b] = ud[b]
	for b in UPPER_MIX:
		if ud.has(b) and d.has(b):
			d[b] = (d[b] as Basis).slerp(ud[b], torso_mix)


## Golpes de captura de movimento dentro das ultimates: {cine_id: [[quadro_do_impacto, clipe], ...]}
## Janela: 9 quadros antes até 13 depois do impacto; peso sobe/desce suavemente.
const CINE_STRIKES := {
	"t3_luz": [[150, "Sword_slash"], [186, "Sword_slash"], [222, "Sword_slash"]],
	"t1_veredito": [[110, "Sword_slash"], [126, "Sword_slash"], [142, "Sword_slash"], [158, "Sword_slash"], [174, "Sword_slash"], [190, "Sword_slash"], [206, "Sword_slash"]],
	"t2_mare": [[150, "Sword_slash"], [190, "Sword_slash"], [230, "Sword_slash"]],
	"d2_arsenal": [[112, "Punch_cross_right_2"], [134, "Punch_hook_right_2"], [156, "Punch_cross_right_2"]],
	"l2_chi": [[100, "M_jab_right"], [114, "M_cross_right"], [128, "M_jab_right"], [142, "M_cross_right"], [156, "M_jab_right"], [170, "M_cross_right"], [184, "M_sword_thrust_forward"]],
	"h1_sentenca": [[150, "M_sword_slash_horizontal"], [174, "M_sword_slash_diagonal_down"], [198, "M_sword_slash_horizontal"], [222, "M_sword_slash_diagonal_down"], [246, "M_sword_thrust_forward"], [300, "M_sword_overhead_strike"]],
	"h2_virtude": [[120, "M_sword_slash_diagonal_down"], [156, "M_sword_slash_diagonal_down"], [192, "M_sword_slash_diagonal_down"], [240, "M_sword_slash_horizontal"], [270, "M_sword_slash_horizontal"], [360, "M_sword_overhead_strike"]],
	"h3_dever": [[130, "M_sword_slash_horizontal"], [170, "M_sword_slash_diagonal_down"], [210, "M_sword_thrust_forward"], [340, "M_sword_overhead_strike"]],
	"l1_feixes": [[250, "M_cross_right"], [280, "M_cross_right"]],
	"m1_veu": [[120, "K_slice_h"], [150, "K_stab"], [180, "K_slice_h"], [210, "K_stab"]],
	"m2_ruptura": [[110, "K_slice_h"], [134, "K_slice_h"], [158, "K_slice_h"], [205, "K_stab"]],
	"m3_diluvio": [[285, "M_cross_right"], [310, "M_cross_right"]],
	"d3_inabalavel": [[160, "Punch_jab_left_2"], [182, "Punch_cross_right_2"], [204, "Punch_hook_right_2"], [252, "Punch_cross_right_2"], [278, "Punch_jab_left_2"]],
}
const IMPACT := {"M_jab_right": 0.35, "M_sword_slash_horizontal": 0.45, "M_sword_slash_diagonal_down": 0.5, "M_sword_overhead_strike": 0.5, "M_sword_thrust_forward": 0.45, "K_slice_h": 0.45, "K_stab": 0.5, "M_cross_right": 0.4, "Sword_slash": 0.24, "Punch_jab_left_2": 0.13, "Punch_cross_right_2": 0.18, "Punch_hook_right_2": 0.46}


const STRIKE_PRE := 15.0     ## quadros de antecipação (recuo + armar o golpe)
const STRIKE_POST := 20.0    ## quadros de follow-through


## Golpe de captura de movimento mais próximo de `f`. Devolve {deltas, offsets, w, dt} (dt = quadros relativos ao impacto)
## ou {}. Janelas largas e sobrepostas (rajadas) escolhem o golpe de maior peso: a ultimate deixa de ser pose-a-pose.
static func cine_strike(cid: String, cine_id: String, f: float) -> Dictionary:
	if not enabled or not CINE_STRIKES.has(cine_id) or not MAP.has(cid):
		return {}
	var best := {}
	var bw := -1.0
	for e in CINE_STRIKES[cine_id]:
		var h: float = float(e[0])
		if f < h - STRIKE_PRE or f > h + STRIKE_POST:
			continue
		var clip: String = e[1]
		if not has(cid, clip):
			continue
		var im: float = IMPACT[clip]
		var w := minf(clampf((f - (h - STRIKE_PRE)) / 5.0, 0.0, 1.0), clampf(((h + STRIKE_POST) - f) / 8.0, 0.0, 1.0))
		w = w * w * (3.0 - 2.0 * w)
		if f >= h - 2.0 and f <= h + 6.0:
			w = 1.0
		if w > bw:
			bw = w
			var p := lerpf(0.0, im, (f - (h - STRIKE_PRE)) / STRIKE_PRE) if f < h else lerpf(im, 1.0, (f - h) / STRIKE_POST)
			var r := sample(cid, clip, p * length(cid, clip), false)
			r["w"] = w
			r["dt"] = f - h
			best = r
	return best


## Reação de vítima: clipe de dano a partir do quadro do golpe. hits = [{f, final}], devolve {} ou {deltas, offsets, w}.
static func cine_hurt(cid: String, hits: Array, f: float) -> Dictionary:
	if not enabled or not MAP.has(cid):
		return {}
	var pick := {}
	for h in hits:
		if float(h["f"]) <= f:
			pick = h
	if pick.is_empty():
		return {}
	var dt: float = f - float(pick["f"])
	var fin: bool = bool(pick.get("final", false))
	var clip := "Hit_knockback" if fin else ("Hit_to_the_chest" if int(pick["f"]) % 2 == 0 else "Hit_to_the_head")
	if not has(cid, clip):
		return {}
	var span := 46.0 if fin else 20.0
	if dt > span:
		return {}
	var w := minf(clampf(dt / 2.0 + 0.5, 0.0, 1.0), clampf((span - dt) / 8.0, 0.0, 1.0))
	var r := sample(cid, clip, minf(dt / 60.0, length(cid, clip)), false)
	r["w"] = w * (0.95 if fin else 0.8)
	return r
