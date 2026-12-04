extends RefCounted
## Poses exclusivas dos golpes de kit (médio, especiais, ultimates) de Trinity (espada) e Dan (punhos).
## Mesmo formato de AnimLibrary._attack_poses: {wind, strike} em Euler global (graus).
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")

const NAMES := ["medium", "low_m", "sp_vindheed", "sp_lunge", "sp_aura_read", "sp_riposte", "sp_blade_zone", "sp_water_air",
	"ult_t3", "sp_darts", "sp_wing_dash", "sp_hold", "sp_steam", "sp_dive", "ult_d1", "cine", "ult_t1", "ult_t2", "ult_d2", "ult_d3"]


static func V(x: float, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func poses(name: String, style: String) -> Dictionary:
	var st := AnimLibrary.stance(style)
	var w = AnimLibrary._with
	var sw := style == "sword"
	match name:
		"medium":
			if sw:  # corte horizontal cruzando o corpo
				return {"wind": w.call(st, {"Hips": V(-6, -64, 0), "Chest": V(-4, -48, 0), "RightUpperArm": V(-40, -30, 40), "RightLowerArm": V(-70, 0, 10), "RightHand": V(-20, 0, 0), "_off": V(0, -0.16, -0.08)}),
					"strike": w.call(st, {"Hips": V(-4, 10, 0), "Chest": V(2, 30, 0), "Head": V(0, 0, 0), "RightUpperArm": V(-84, 30, -10), "RightLowerArm": V(-10, 0, 0), "RightHand": V(-4, 0, 0),
						"LeftUpperLeg": V(-46, 10, -8), "LeftLowerLeg": V(34, 10, -4), "_off": V(0, -0.24, 0.30)})}
			return {"wind": w.call(st, {"Hips": V(-6, -60, 0), "Chest": V(-4, -44, 0), "RightUpperArm": V(-30, -20, 50), "RightLowerArm": V(-100, 0, 20), "_off": V(0, -0.15, -0.06)}),
				"strike": w.call(st, {"Hips": V(-4, 14, 0), "Chest": V(2, 30, 0), "RightUpperArm": V(-84, 40, 0), "RightLowerArm": V(-70, 20, 0), "RightHand": V(-90, 0, 0),
					"LeftUpperLeg": V(-44, 10, -8), "LeftLowerLeg": V(34, 10, -4), "_off": V(0, -0.22, 0.28)})}
		"low_m":
			if sw:
				return {"wind": w.call(st, {"Hips": V(10, -50, 0), "Chest": V(16, -34, 0), "RightUpperArm": V(-10, -20, 30), "RightLowerArm": V(-60, 0, 4), "RightHand": V(-10, 0, 0),
						"LeftUpperLeg": V(-82, 10, -8), "LeftLowerLeg": V(104, 10, -4), "RightUpperLeg": V(-30, -14, 8), "RightLowerLeg": V(110, -14, 4), "_off": V(0, -0.54, -0.04)}),
					"strike": w.call(st, {"Hips": V(10, 30, 0), "Chest": V(22, 40, 0), "RightUpperArm": V(-60, 40, -10), "RightLowerArm": V(-6, 0, 0), "RightHand": V(10, 0, 0),
						"LeftUpperLeg": V(-90, 10, -8), "LeftLowerLeg": V(100, 10, -4), "RightUpperLeg": V(40, -14, 8), "RightLowerLeg": V(40, -14, 4), "_off": V(0, -0.54, 0.24)})}
			return {"wind": w.call(st, {"Hips": V(10, -30, 0), "Chest": V(14, -20, 0), "RightUpperArm": V(10, 0, 20), "RightLowerArm": V(-120, 0, 20),
					"LeftUpperLeg": V(-82, 10, -8), "LeftLowerLeg": V(104, 10, -4), "RightUpperLeg": V(-30, -14, 8), "RightLowerLeg": V(110, -14, 4), "_off": V(0, -0.52, -0.02)}),
				"strike": w.call(st, {"Hips": V(8, -10, 0), "Chest": V(18, 0, 0), "RightUpperArm": V(-160, 0, 16), "RightLowerArm": V(-20, 0, 6), "RightHand": V(-90, 0, 0),
					"LeftUpperLeg": V(-90, 10, -8), "LeftLowerLeg": V(100, 10, -4), "RightUpperLeg": V(30, -14, 8), "_off": V(0, -0.50, 0.22)})}
		"sp_vindheed":  # espada de baixo para cima: crescente do vento
			return {"wind": w.call(st, {"Hips": V(8, -34, 0), "Chest": V(14, -20, 0), "RightUpperArm": V(10, -10, 20), "RightLowerArm": V(-50, 0, 6), "RightHand": V(10, 0, 0),
					"LeftUpperArm": V(-20, 10, -30), "_off": V(0, -0.34, -0.06)}),
				"strike": w.call(st, {"Hips": V(-6, -6, 0), "Chest": V(-10, 4, 0), "Head": V(-6, 12, 0), "RightUpperArm": V(-150, -4, 14), "RightLowerArm": V(-12, 0, 2), "RightHand": V(-30, 0, 0),
					"LeftUpperArm": V(-80, 10, -30), "LeftLowerLeg": V(30, 6, -4), "LeftUpperLeg": V(-40, 6, -6), "_off": V(0, -0.20, 0.22)})}
		"sp_lunge":  # estocada longa
			return {"wind": w.call(st, {"Hips": V(0, -40, 0), "Chest": V(-6, -26, 0), "RightUpperArm": V(-12, -10, 14), "RightLowerArm": V(-110, -6, 4), "RightHand": V(-40, 0, 0),
					"LeftUpperLeg": V(-20, 10, -8), "RightUpperLeg": V(30, -14, 8), "_off": V(0, -0.22, -0.12)}),
				"strike": w.call(st, {"Hips": V(14, -8, 0), "Spine": V(10, 0, 0), "Chest": V(24, 4, 0), "Head": V(6, 8, 0), "RightUpperArm": V(-92, -2, 6), "RightLowerArm": V(-2, 0, 0), "RightHand": V(-4, 0, 0),
					"LeftUpperArm": V(20, 10, -50), "LeftLowerArm": V(-20, 10, -8), "LeftUpperLeg": V(-76, 6, -6), "LeftLowerLeg": V(20, 6, -4), "RightUpperLeg": V(40, -14, 8), "RightLowerLeg": V(8, -14, 4), "_off": V(0, -0.40, 0.55)})}
		"sp_aura_read":  # mão à têmpora (Clarividência), espada baixa
			var rd = w.call(st, {"Hips": V(-4, -24, 0), "Chest": V(-6, -10, 0), "Head": V(-8, 20, 0), "RightUpperArm": V(-20, -6, 14), "RightLowerArm": V(-60, -4, 4), "RightHand": V(-10, 0, 0),
				"LeftUpperArm": V(-120, 10, -10), "LeftLowerArm": V(-120, 10, -10), "LeftHand": V(-40, 0, 0), "_off": V(0, -0.16, -0.04)})
			return {"wind": rd, "strike": rd}
		"sp_riposte":  # passo e estocada de contra-ataque
			return {"wind": w.call(st, {"Hips": V(-6, -70, 0), "Chest": V(-4, -52, 0), "RightUpperArm": V(-20, -20, 30), "RightLowerArm": V(-70, 0, 6), "_off": V(0, -0.20, -0.14)}),
				"strike": w.call(st, {"Hips": V(10, 0, 0), "Chest": V(20, 10, 0), "RightUpperArm": V(-90, 6, 6), "RightLowerArm": V(-2, 0, 0), "RightHand": V(-4, 0, 0),
					"LeftUpperLeg": V(-70, 6, -6), "LeftLowerLeg": V(30, 6, -4), "_off": V(0, -0.34, 0.50)})}
		"sp_blade_zone":  # espada cravada no chão, mão aberta
			return {"wind": w.call(st, {"Hips": V(8, -20, 0), "Chest": V(16, -10, 0), "RightUpperArm": V(-100, -4, 14), "RightLowerArm": V(-50, 0, 4), "RightHand": V(-50, 0, 0), "_off": V(0, -0.34, 0.04)}),
				"strike": w.call(st, {"Hips": V(14, -10, 0), "Chest": V(30, 0, 0), "Head": V(10, 14, 0), "RightUpperArm": V(-30, -4, 10), "RightLowerArm": V(-6, 0, 2), "RightHand": V(70, 0, 0),
					"LeftUpperArm": V(-70, 10, -20), "LeftLowerArm": V(-10, 10, -8), "LeftUpperLeg": V(-82, 8, -8), "LeftLowerLeg": V(102, 8, -4), "RightUpperLeg": V(-40, -10, 8), "RightLowerLeg": V(110, -10, 4), "_off": V(0, -0.50, 0.10)})}
		"sp_water_air":  # no ar: palma esquerda à frente lança o jato
			return {"wind": w.call(st, {"Hips": V(-8, -30, 0), "LeftUpperArm": V(-20, 10, -30), "RightUpperArm": V(-90, -4, 20), "LeftUpperLeg": V(-54, 10, -8), "LeftLowerLeg": V(76, 10, -4),
					"RightUpperLeg": V(-18, -14, 8), "RightLowerLeg": V(66, -14, 4), "_off": V(0, -0.10, -0.02)}),
				"strike": w.call(st, {"Hips": V(4, -14, 0), "Chest": V(14, 0, 0), "LeftUpperArm": V(-90, 6, -10), "LeftLowerArm": V(-6, 6, -4), "LeftHand": V(-20, 0, 0),
					"RightUpperArm": V(-30, -4, 30), "LeftUpperLeg": V(-40, 10, -8), "LeftLowerLeg": V(60, 10, -4), "RightUpperLeg": V(-10, -14, 8), "RightLowerLeg": V(70, -14, 4), "_off": V(0, -0.10, 0.10)})}
		"sp_darts":  # punho esquerdo estendido: dardos
			return {"wind": w.call(st, {"Hips": V(-4, -22, 0), "Chest": V(-4, -10, 0), "LeftUpperArm": V(-70, 10, -24), "LeftLowerArm": V(-120, 10, -8), "_off": V(0, -0.14, -0.02)}),
				"strike": w.call(st, {"Hips": V(4, 10, 0), "Chest": V(8, 16, 0), "LeftUpperArm": V(-90, 6, -10), "LeftLowerArm": V(-4, 6, -4), "LeftHand": V(-90, 0, 0),
					"RightUpperArm": V(-40, 0, 20), "LeftUpperLeg": V(-40, 6, -6), "LeftLowerLeg": V(30, 6, -4), "_off": V(0, -0.20, 0.20)})}
		"sp_wing_dash":  # inclinado, braços para trás, cilindros disparam
			return {"wind": w.call(st, {"Hips": V(-8, -20, 0), "Chest": V(-10, -8, 0), "_off": V(0, -0.30, -0.10)}),
				"strike": w.call(st, {"Hips": V(26, -8, 0), "Spine": V(14, 0, 0), "Chest": V(24, 0, 0), "Head": V(-14, 14, 0), "RightUpperArm": V(30, 0, 24), "LeftUpperArm": V(30, 10, -26),
					"RightLowerArm": V(-20, 0, 10), "LeftLowerArm": V(-20, 10, -10), "LeftUpperLeg": V(-20, 10, -8), "RightUpperLeg": V(30, -14, 8), "RightLowerLeg": V(70, -14, 4), "_off": V(0, -0.28, 0.40)})}
		"sp_hold":  # mãos à frente segurando a energia
			var hd = w.call(st, {"Hips": V(-2, -14, 0), "Chest": V(6, -4, 0), "RightUpperArm": V(-88, 0, 8), "RightLowerArm": V(-30, 0, 6), "RightHand": V(-90, 0, 0),
				"LeftUpperArm": V(-88, 10, -10), "LeftLowerArm": V(-30, 10, -6), "LeftHand": V(-90, 0, 0), "LeftUpperLeg": V(-34, 10, -8), "LeftLowerLeg": V(40, 10, -4), "_off": V(0, -0.26, 0.10)})
			return {"wind": hd, "strike": hd}
		"sp_steam":  # pisada + cilindros liberam vapor
			return {"wind": w.call(st, {"Hips": V(-6, -24, 0), "Chest": V(-8, -10, 0), "LeftUpperLeg": V(-90, 10, -8), "LeftLowerLeg": V(70, 10, -4), "RightUpperArm": V(-20, 0, 30), "LeftUpperArm": V(-20, 10, -30), "_off": V(0, -0.30, -0.02)}),
				"strike": w.call(st, {"Hips": V(10, -10, 0), "Chest": V(18, 0, 0), "LeftUpperLeg": V(-60, 10, -8), "LeftLowerLeg": V(10, 10, -4), "LeftFoot": V(-30, 10, 0),
					"RightUpperArm": V(-30, 0, 60), "LeftUpperArm": V(-30, 10, -60), "RightLowerArm": V(-30, 0, 10), "LeftLowerArm": V(-30, 10, -10), "_off": V(0, -0.40, 0.10)})}
		"sp_dive":  # no ar: mergulho de chute descendente
			return {"wind": w.call(st, {"Hips": V(-10, -26, 0), "LeftUpperLeg": V(-60, 10, -8), "LeftLowerLeg": V(96, 10, -4), "RightUpperLeg": V(-40, -14, 8), "RightLowerLeg": V(100, -14, 4), "_off": V(0, -0.10, -0.02)}),
				"strike": w.call(st, {"Hips": V(24, -20, 0), "Chest": V(20, -6, 0), "RightUpperLeg": V(-20, -10, 8), "RightLowerLeg": V(0, -10, 4), "LeftUpperLeg": V(-30, 10, -8), "LeftLowerLeg": V(30, 10, -4),
					"RightUpperArm": V(-20, 0, 40), "LeftUpperArm": V(-20, 10, -40), "_root": V(24, 0, 0), "_off": V(0, -0.10, 0.20)})}
		"ult_t3", "ult_d1", "cine", "ult_t1", "ult_t2", "ult_d2":  # base da cinemática: pose de concentração com braços abertos
			var u = w.call(st, {"Hips": V(-4, -16, 0), "Chest": V(-8, -6, 0), "Head": V(-10, 14, 0), "RightUpperArm": V(-40, 0, 70), "LeftUpperArm": V(-40, 10, -70),
				"RightLowerArm": V(-30, 0, 20), "LeftLowerArm": V(-30, 10, -20), "_off": V(0, -0.16, 0.04)})
			return {"wind": w.call(st, {"_off": V(0, -0.18, 0.0)}), "strike": u}
		"ult_d3":  # postura de resistência: pés plantados, mãos à frente
			var r = w.call(st, {"Hips": V(0, -10, 0), "Chest": V(4, -8, 0), "Head": V(-6, 8, 0), "RightUpperArm": V(-84, -6, 12), "RightLowerArm": V(-12, 0, 6),
				"LeftUpperArm": V(-84, 6, -12), "LeftLowerArm": V(-12, 0, -6), "RightUpperLeg": V(-14, -10, 8), "RightLowerLeg": V(24, -10, 4),
				"LeftUpperLeg": V(18, 10, -8), "LeftLowerLeg": V(30, 10, -4), "_off": V(0, -0.20, 0.0)})
			return {"wind": r, "strike": r}
	return {"wind": st, "strike": st}
