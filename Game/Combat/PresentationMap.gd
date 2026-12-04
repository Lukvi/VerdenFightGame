extends RefCounted
## Traduz o estado da simulação em "qual animação, em que ponto". Função pura, sem nós.
## Qualquer apresentação (3D, 2D, modelos externos) usa este contrato: ver Documentation/Contrato-Animacao.md.

const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")

## Nomes canônicos de clipe. "run" está reservado (corrida futura) e ainda não é usado.
## Normais direcionais reutilizam a animação do golpe-base de cada personagem (cada um já tem a sua).
const ATTACK_ALIAS := {"air_m": "air", "air_h": "air", "fwd_m": "medium", "fwd_h": "heavy", "sweep": "low_m"}
const CLIPS := [
	"idle", "walk_fwd", "walk_back", "crouch", "jump_rise", "jump_fall",
	"dash_fwd", "dash_back",
	"light", "heavy", "low", "air", "grab",
	"block_stand", "block_crouch", "hit_light", "hit_heavy", "grabbed",
	"ko", "win", "intro", "down", "getup",
	"medium", "low_m", "air_m", "air_h", "fwd_m", "fwd_h", "sweep", "sp_vindheed", "sp_lunge", "sp_aura_read", "sp_riposte", "sp_blade_zone", "sp_water_air", "ult_t3",
	"sp_darts", "sp_wing_dash", "sp_hold", "sp_steam", "sp_dive", "ult_d1", "cine", "ult_t1", "ult_t2", "ult_d2", "ult_d3",
	"sp_orb", "sp_mist_step", "sp_chain", "sp_beam", "sp_orb_air", "ult_m1", "ult_m2", "ult_m3",
	"sp_light_beam", "sp_chi_step", "sp_chi_read", "sp_chi_riposte", "sp_vines", "sp_light_air", "ult_l1", "ult_l2", "ult_l3",
	"sp_diag", "sp_thrust", "sp_guard", "sp_riposte_h", "sp_absorb", "sp_air_cut", "ult_h1", "ult_h2", "ult_h3",
]
const RESERVED := ["run"]


## Retorna {clip: String, progress: float(0..1), sampled: bool}
## sampled=true: o clipe é amostrado por progress (sincronia exata com os quadros do golpe).
## sampled=false: o clipe toca em loop livre.
static func clip_for(fl) -> Dictionary:
	var S = FighterLogic.S
	match fl.state:
		S.IDLE:
			return _c("idle", 0.0, false)
		S.WALK:
			return _c("walk_fwd" if float(fl.vx) * float(fl.facing) >= 0.0 else "walk_back", 0.0, false)
		S.BLOCK:
			if fl.crouching:
				return _c("crouch", 0.0, false)
			return _c("walk_back" if absf(fl.vx) > 0.0 else "idle", 0.0, false)
		S.CROUCH:
			return _c("crouch", 0.0, false)
		S.JUMP:
			return _c("jump_rise" if fl.vy > 0.0 else "jump_fall", 0.0, false)
		S.ATTACK:
			var mv: Dictionary = fl.move
			var total: int = int(mv["startup"]) + int(mv["active"]) + int(mv["recovery"])
			return _c(ATTACK_ALIAS.get(str(fl.move_name), fl.move_name), clampf(float(fl.move_frame) / float(total), 0.0, 1.0), true)
		S.DASH:
			var p: Dictionary = fl._dash_params(fl.dash_kind)
			var tot: int = int(p["active"]) + int(p["recovery"])
			return _c("dash_fwd" if fl.dash_kind == "forward" else "dash_back", clampf(float(fl.dash_frame) / float(tot), 0.0, 1.0), true)
		S.BLOCKSTUN:
			return _c("block_crouch" if fl.crouching else "block_stand", _stun_progress(fl), true)
		S.HITSTUN:
			var name := "hit_light"
			if fl.last_hit_name == "grab":
				name = "grabbed"
			elif fl.last_hit_name == "heavy":
				name = "hit_heavy"
			return _c(name, _stun_progress(fl), true)
		S.CINE:
			var cid: String = str(fl.move_name) if fl.move_name in ["ult_t3", "ult_d1"] else "cine"
			return _c(cid, clampf(float(fl.state_frame) / 240.0, 0.0, 1.0), true)
		S.DOWN:
			return _c("down", clampf(float(fl.state_frame) / float(FighterLogic.DOWN_FRAMES), 0.0, 1.0), true)
		S.GETUP:
			return _c("getup", clampf(float(fl.state_frame) / float(FighterLogic.GETUP_FRAMES), 0.0, 1.0), true)
		S.KO:
			return _c("ko", clampf(float(fl.state_frame) / 60.0, 0.0, 1.0), true)
	return _c("idle", 0.0, false)


static func _stun_progress(fl) -> float:
	var total := float(fl.state_frame + fl.stun_left)
	return clampf(float(fl.state_frame) / maxf(1.0, total), 0.0, 1.0)


static func _c(clip: String, progress: float, sampled: bool) -> Dictionary:
	return {"clip": clip, "progress": progress, "sampled": sampled}
