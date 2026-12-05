extends RefCounted
## Game feel dos golpes comuns: classifica o impacto em 4 níveis (0 leve .. 3 devastador) e devolve os parâmetros de
## hitstop, tremor, soco de câmera, vibração da vítima e tom do som. Só apresentação (não altera a simulação).
const HEAVY_MOVES := ["heavy", "grab", "sp_lunge", "sp_riposte", "sp_steam_proj", "sp_wing_dash", "fwd_h", "air_h", "sweep"]
const HITSTOP := [3, 5, 8, 12]
const SHAKE := [0.03, 0.06, 0.11, 0.20]
const PULSE := [0.25, 0.45, 0.75, 1.0]
const PUNCH := [0.0, 0.10, 0.22, 0.40]     ## aproximação da câmera (unidades), decai rápido
const PUSH := [0.0, 0.04, 0.09, 0.16]      ## empurrão lateral da câmera na direção do golpe
const FOV := [0.0, -0.3, -0.7, -1.4]
const JITTER := [0.0, 0.008, 0.018, 0.03]  ## vibração da vítima durante o hitstop
const FLASH := [0.35, 0.55, 0.8, 1.0]       ## clarão branco na vítima
const SQUASH := [0.0, 0.03, 0.06, 0.10]    ## achatamento da vítima no impacto
const SPARKS := [4, 7, 11, 16]
const SLOW := [0, 0, 0, 12]                ## quadros de câmera lenta curta (só nível 3)
const PITCH := [1.06, 1.0, 0.94, 0.86]


static func tier(move: String, damage: int) -> int:
	var t := 0
	if damage >= 90:
		t = 3
	elif damage >= 60:
		t = 2
	elif damage >= 32:
		t = 1
	if move in HEAVY_MOVES:
		t = maxi(t, 2)
	return t


## Parâmetros para um evento de acerto. kind: hit | block | parry | armor | absorb
static func params(kind: String, move: String, damage: int, combo_hits := 0) -> Dictionary:
	var t := tier(move, damage)
	match kind:
		"block":
			return {"tier": 0, "hitstop": 3, "shake": 0.0, "pulse": 0.0, "punch": 0.0, "push": 0.0, "fov": 0.0, "jitter": 0.0, "pitch": 1.0, "flash": 0.0, "squash": 0.0, "sparks": 3, "slow": 0}
		"parry":
			return {"tier": 2, "hitstop": 10, "shake": 0.05, "pulse": 0.6, "punch": 0.15, "push": 0.0, "fov": -0.5, "jitter": 0.0, "pitch": 1.0, "flash": 0.0, "squash": 0.0, "sparks": 3, "slow": 0}
		"armor", "absorb":
			t = clampi(t, 0, 2)
	# combos longos "assentam": o impacto sobe um nível a partir do 6º golpe e não passa de 3
	if combo_hits >= 6 and kind == "hit":
		t = mini(t + 1, 3)
	return {"tier": t, "hitstop": HITSTOP[t], "shake": SHAKE[t], "pulse": PULSE[t], "punch": PUNCH[t], "push": PUSH[t],
		"fov": FOV[t], "jitter": JITTER[t], "pitch": PITCH[t], "flash": FLASH[t], "squash": SQUASH[t], "sparks": SPARKS[t], "slow": SLOW[t]}
