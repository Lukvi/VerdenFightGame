extends RefCounted
## Paleta de som por personagem (substitui os sons genéricos quando existir). Sons: Assets/Audio/sfx/<prefixo>_*.wav,
## convertidos de Spell & Steel Lite (Rasterloom) e Covenant Free Sampler por Tools/Audio/import_char_sfx.sh. Créditos em Documentation/ASSET_CREDITS.md.
## Cada entrada: nome do arquivo (sem .wav), ganho dB. Retorna {} para personagens sem paleta (usam o áudio genérico).
const PAL := {
	"marie": {
		"hit_light": ["mar_hit", 0.0], "hit_heavy": ["mar_hit", 2.0], "block": ["het_parry", -3.0],
		"swing": ["mar_swing", -2.0], "swing_big": ["mar_swing", 0.0],
		"ult_charge": ["mar_ult_charge", 0.0], "ult_hit": ["mar_ult_hit", 0.0], "ult_boom": ["mar_ult_boom", 0.0],
		"move": {"sp_orb": ["mar_orb", 0.0], "sp_orb_air": ["mar_orb", 0.0], "sp_beam": ["mar_beam", 0.0],
			"sp_mist_step": ["mar_mist", 0.0], "sp_chain": ["mar_mist", 2.0]},
		"spawn": {"orb": ["mar_orb", 0.0], "beam": ["mar_beam", 0.0], "chain": ["mar_mist", 0.0]},
		"proj_hit": ["mar_orb_hit", 0.0],
	},
	"lena": {
		"hit_light": ["len_hit", 0.0], "hit_heavy": ["len_hit", 3.0], "block": ["len_cast", 0.0],
		"swing": ["len_cast", -4.0], "swing_big": ["len_cast", 0.0],
		"ult_charge": ["len_ult_charge", 0.0], "ult_hit": ["len_ult_hit", 0.0], "ult_boom": ["len_ult_boom", 0.0],
		"move": {"sp_light_beam": ["len_beam", 0.0], "sp_light_air": ["len_beam", 0.0], "sp_chi_step": ["len_chi", 0.0],
			"sp_chi_read": ["len_chi", 0.0], "sp_vines": ["len_vines", 0.0]},
		"spawn": {"light_beam": ["len_beam", 0.0], "light_vines": ["len_vines", 0.0]},
		"proj_hit": ["len_hit", 0.0],
	},
	"hethepheres": {
		"hit_light": ["het_hit", 0.0], "hit_heavy": ["het_hit", 3.0], "block": ["het_clash", 0.0],
		"swing": ["het_swing", 0.0], "swing_big": ["het_swing_h", 0.0],
		"ult_charge": ["het_ult_charge", 0.0], "ult_hit": ["het_ult_hit", 0.0], "ult_boom": ["het_ult_boom", 0.0],
		"move": {"sp_guard": ["het_clash", -4.0], "sp_absorb": ["het_rune", 0.0], "sp_thrust": ["het_swing_h", 0.0]},
		"spawn": {},
		"proj_hit": ["het_hit", 0.0],
	},
	"razor": {
		"hit_light": ["raz_hit", -2.0], "hit_heavy": ["raz_hit", 2.0], "block": ["raz_string", -4.0],
		"swing": ["raz_swing", -2.0], "swing_big": ["raz_swing", 1.0],
		"ult_charge": ["raz_ult_charge", 0.0], "ult_hit": ["raz_ult_hit", 0.0], "ult_boom": ["raz_ult_boom", 0.0],
		"move": {"sp_ji": ["raz_string", 0.0], "sp_ji_air": ["raz_string", 0.0], "sp_kan": ["raz_string", 0.0], "sp_garra": ["raz_puppet", -2.0],
			"sp_sente": ["raz_puppet", 0.0], "sp_marionete": ["raz_puppet", 2.0]},
		"spawn": {}, "proj_hit": ["raz_hit", -3.0],
	},
	"penelope": {
		"hit_light": ["pen_hit", 0.0], "hit_heavy": ["pen_hit", 3.0], "block": ["pen_chain", -4.0],
		"swing": ["pen_swing", -1.0], "swing_big": ["pen_swing", 1.0],
		"ult_charge": ["pen_ult_charge", 0.0], "ult_hit": ["pen_ult_hit", 0.0], "ult_boom": ["pen_ult_boom", 0.0],
		"move": {"sp_corrente": ["pen_chain", 0.0], "sp_corrente_air": ["pen_chain", 0.0], "sp_nevoa": ["pen_mist", 0.0],
			"sp_toque": ["pen_astral", 0.0], "sp_barreira": ["pen_chain", -2.0], "sp_riposte_p": ["cae_growl", 2.0]},
		"spawn": {"corrente": ["pen_chain", 0.0], "nevoa": ["pen_mist", 0.0]}, "proj_hit": ["pen_hit", -2.0],
	},
	"varhen": {
		"hit_light": ["var_hit", 0.0], "hit_heavy": ["var_hit", 3.0], "block": ["het_parry", -3.0],
		"swing": ["var_swing", -1.0], "swing_big": ["var_swing", 1.0],
		"ult_charge": ["var_ult_charge", 0.0], "ult_hit": ["var_ult_hit", 0.0], "ult_boom": ["var_ult_boom", 0.0],
		"move": {"sp_rubrum": ["var_rubrum", 0.0], "sp_rubrum_air": ["var_rubrum", 0.0], "sp_verdun": ["var_verdun", 0.0],
			"sp_passo": ["var_fold", 0.0], "sp_espectros": ["var_specters", 0.0], "purge": ["var_purge", 0.0], "grab": ["var_drain", 0.0]},
		"spawn": {}, "proj_hit": ["var_hit", -2.0],
	},
	"caesar": {
		"hit_light": ["cae_hit", 0.0], "hit_heavy": ["cae_hit", 3.0], "block": ["block", 0.0],
		"swing": ["cae_swing", -1.0], "swing_big": ["cae_swing", 1.0],
		"ult_charge": ["cae_ult_charge", 0.0], "ult_hit": ["cae_ult_hit", 0.0], "ult_boom": ["cae_ult_boom", 0.0],
		"move": {"sp_bote": ["cae_growl", 0.0], "sp_bote_l": ["cae_growl", 0.0], "sp_slide": ["cae_swing", 1.0], "sp_sinal": ["cae_growl", -4.0],
			"sp_sinal_r": ["cae_growl", 2.0], "sp_vendaval": ["flap", 0.0], "sp_vendaval_f": ["flap", 0.0], "sp_vendaval_d": ["flap", 0.0]},
		"spawn": {}, "proj_hit": ["cae_hit", -2.0],
	},
}


static func get_sound(cid: String, key: String, sub := "") -> Array:
	var p: Dictionary = PAL.get(cid, {})
	if p.is_empty():
		return []
	if sub != "":
		var d: Dictionary = p.get(key, {})
		return d.get(sub, [])
	return p.get(key, [])
