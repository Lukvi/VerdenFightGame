extends RefCounted
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
## Efeitos exclusivos dos personagens novos (Marie, Lena, Hethephéres). Usa só os auxiliares de Vfx3D (nenhuma alteração
## nos efeitos de Trinity e Dan). Paletas: ADAPTAÇÃO visual a partir do modelo e do livro.
##   Marie: névoa carmesim (livro: névoa/esfera escarlate). Lena: luz dourada de varinha + fumaça branca do chi.
##   Hethephéres: aço prateado e runas douradas da espada A Virtuosa.
const PAL := {
	"marie": {"main": Color(0.95, 0.10, 0.20), "glow": Color(1.0, 0.38, 0.45), "dark": Color(0.38, 0.03, 0.10, 0.4), "slash": "orange", "spark": Color(1.0, 0.4, 0.42)},
	"lena": {"main": Color(1.0, 0.88, 0.50), "glow": Color(1.0, 0.95, 0.75), "dark": Color(0.9, 0.9, 0.95, 0.35), "slash": "gold", "spark": Color(1.0, 0.93, 0.65)},
	"hethepheres": {"main": Color(0.86, 0.90, 1.0), "glow": Color(1.0, 0.82, 0.45), "dark": Color(0.45, 0.45, 0.5, 0.35), "slash": "blue", "spark": Color(1.0, 0.85, 0.55)},
}
const SLASH_TINT := {"marie": Color(1.0, 0.16, 0.24), "lena": Color(1.0, 1.0, 1.0), "hethepheres": Color(0.95, 0.97, 1.0)}


static func has(who: String) -> bool:
	return PAL.has(who)


static func impact(v, pos: Vector3, kind: String, dir: int, strong: bool, who: String) -> void:
	var p: Dictionary = PAL[who]
	var main: Color = p["main"]
	var glow: Color = p["glow"]
	match kind:
		"block":
			v.ring(pos, Color(0.55, 0.78, 1.0, 0.9), 0.1, 0.7, 10, true)
			v.spark_fx(pos, Color(0.75, 0.88, 1.0), 4, 0.22, 10, -dir)
		"parry":
			v.ring(pos, glow, 0.1, 1.1, 14, true)
			v.flare(pos, glow, 1.6, 12)
			v.flip_fx(pos, "star_explosion", glow, 1.2, 14, {"energy": 1.3})
			v.spark_fx(pos, glow, 8, 0.28, 14, dir)
		"absorb":
			v.ring(pos, main, 0.9, 0.1, 14, true)
			v.puff(pos, p["dark"], 0.2, 0.7, 20)
		"armor":
			v.ring(pos, Color(1.0, 0.55, 0.2, 0.9), 0.1, 0.8, 12, true)
			v.spark_fx(pos, Color(1.0, 0.6, 0.25), 6, 0.25, 12, dir)
		_:
			var rot := -20.0 if dir > 0 else 20.0
			v.slash_fx(pos, String(p["slash"]), 1 if strong else 2, 0.95 if strong else 0.65, dir, rot, 12, SLASH_TINT[who])
			v.glow_fx(pos, "flare_01" if not strong else "star_06", main, 0.5 if not strong else 0.85, 8 if not strong else 11, 1.2)
			v.spark_fx(pos, p["spark"], 7 if strong else 3, 0.3 if strong else 0.2, 16 if strong else 10, dir)
			if strong:
				v.flip_fx(pos, "impact_white", main, 1.3, 12, {"energy": 1.0, "alpha_mul": 0.8})
				v.ring(pos, main, 0.15, 1.3, 12, true)
	if kind == "hit" or kind == "heavy":
		v.dust_fx(Vector3(pos.x, 0.1, 0.3), Color(0.62, 0.58, 0.6, 0.5), 0.45 if not strong else 0.7, 2 if not strong else 3, 0.4, 24)


## Aparência dos projéteis dos kits novos (kind vem de FighterLogic: orb, chain, beam, light_beam, light_vines)
static func build_projectile(v, root: Node3D, kind: String, dir: int) -> void:
	match kind:
		"orb":
			var core := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.2; s.height = 0.4; core.mesh = s
			core.material_override = v.mat(Color(1.0, 0.75, 0.78, 0.95)); root.add_child(core)
			var halo := MeshInstance3D.new(); var s2 := SphereMesh.new(); s2.radius = 0.38; s2.height = 0.76; halo.mesh = s2
			halo.material_override = v.mat(Color(0.95, 0.1, 0.2, 0.40)); root.add_child(halo)
		"beam":
			var mi := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.07; c.height = 1.1; mi.mesh = c; mi.rotation_degrees.z = 90.0
			mi.material_override = v.mat(Color(1.0, 0.25, 0.32, 0.85)); root.add_child(mi)
			var m2 := MeshInstance3D.new(); var c2 := CapsuleMesh.new(); c2.radius = 0.03; c2.height = 1.2; m2.mesh = c2; m2.rotation_degrees.z = 90.0
			m2.material_override = v.mat(Color(1.0, 0.9, 0.9, 0.95)); root.add_child(m2)
		"light_beam":
			var mi := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.06; c.height = 1.0; mi.mesh = c; mi.rotation_degrees.z = 90.0
			mi.material_override = v.mat(Color(1.0, 0.85, 0.4, 0.85)); root.add_child(mi)
			var m2 := MeshInstance3D.new(); var c2 := CapsuleMesh.new(); c2.radius = 0.025; c2.height = 1.1; m2.mesh = c2; m2.rotation_degrees.z = 90.0
			m2.material_override = v.mat(Color(1.0, 1.0, 0.9, 0.95)); root.add_child(m2)
		"chain":
			for k in 6:
				var mi := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.05; t.outer_radius = 0.11; mi.mesh = t
				mi.position = Vector3(-dir * k * 0.17, 0.0, 0.0); mi.rotation_degrees = Vector3(90.0 * (k % 2), 0.0, 90.0 * ((k + 1) % 2))
				mi.material_override = v.mat(Color(0.95, 0.12, 0.22, 0.85)); root.add_child(mi)
		"rubrum_lance":   # Varhen: lança de chamas escarlates (Fulgor Rubrum) — cone afilado com núcleo claro e cauda de brasas
			var sg := -90.0 * dir
			var outer := MeshInstance3D.new(); var c1 := CylinderMesh.new(); c1.top_radius = 0.0; c1.bottom_radius = 0.17; c1.height = 1.15; outer.mesh = c1
			outer.rotation_degrees.z = sg; outer.position.x = dir * 0.12; outer.material_override = v.mat(Color(0.95, 0.12, 0.10, 0.55)); root.add_child(outer)
			var inner := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = 0.0; c2.bottom_radius = 0.07; c2.height = 1.0; inner.mesh = c2
			inner.rotation_degrees.z = sg; inner.position.x = dir * 0.12; inner.material_override = v.mat(Color(1.0, 0.75, 0.45, 0.95)); root.add_child(inner)
			for k in 4:
				var em := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.07 - 0.012 * k; sp.height = sp.radius * 2.0; em.mesh = sp
				em.position = Vector3(-dir * (0.55 + 0.2 * k), 0.07 * (1 if k % 2 == 0 else -1), 0.0); em.material_override = v.mat(Color(1.0, 0.45, 0.2, 0.8 - 0.15 * k)); root.add_child(em)
		"verdun_wave":   # Varhen: onda de força esverdeada (Fulgor Verdun) — parede de luz curva com rastros
			var wall := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.5; sp.height = 1.0; wall.mesh = sp
			wall.scale = Vector3(0.22, 1.35, 0.7); wall.material_override = v.mat(Color(0.35, 1.0, 0.5, 0.55)); root.add_child(wall)
			var core := MeshInstance3D.new(); var sp2 := SphereMesh.new(); sp2.radius = 0.5; sp2.height = 1.0; core.mesh = sp2
			core.scale = Vector3(0.10, 1.05, 0.4); core.material_override = v.mat(Color(0.9, 1.0, 0.92, 0.95)); root.add_child(core)
			for k in 4:
				var st := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.55 - 0.08 * k, 0.025, 0.02); st.mesh = b
				st.position = Vector3(-dir * (0.3 + 0.12 * k), (k - 1.5) * 0.28, 0.0); st.material_override = v.mat(Color(0.6, 1.0, 0.7, 0.7)); root.add_child(st)
		"specters":      # Varhen: cinco guerreiros espectrais — manto afilado, cabeça e lâmina etérea, em diagonal
			for k in 5:
				var base := Vector3(-dir * (k % 3) * 0.4, 0.0, (k - 2) * 0.2)
				var cloak := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.14; c.bottom_radius = 0.0; c.height = 1.3; cloak.mesh = c
				cloak.position = base + Vector3(0.0, -0.05, 0.0); cloak.material_override = v.mat(Color(0.55, 0.68, 1.0, 0.30)); root.add_child(cloak)
				var head := MeshInstance3D.new(); var h := SphereMesh.new(); h.radius = 0.11; h.height = 0.22; head.mesh = h
				head.position = base + Vector3(0.0, 0.72, 0.0); head.material_override = v.mat(Color(0.85, 0.92, 1.0, 0.65)); root.add_child(head)
				var blade := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.6, 0.035, 0.02); blade.mesh = b
				blade.position = base + Vector3(dir * 0.40, 0.30, 0.0); blade.rotation_degrees.z = 28.0 * dir
				blade.material_override = v.mat(Color(0.9, 0.96, 1.0, 0.9)); root.add_child(blade)
		"light_vines":
			for k in 6:
				var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.12, 0.9 + 0.15 * (k % 3), 0.05); mi.mesh = pm
				mi.position = Vector3((k - 2.5) * 0.22, 0.45, 0.02 * k); mi.rotation_degrees.z = (k - 2.5) * 7.0
				mi.material_override = v.mat(Color(1.0, 0.88, 0.45, 0.8)); root.add_child(mi)


## Nascimento do projétil (evento "spawn" da cena): luz/névoa na mão
static func spawn_fx(v, kind: String, p: Vector3, facing: int) -> void:
	match kind:
		"orb", "beam", "chain":
			v.puff(p, Color(0.7, 0.04, 0.12, 0.45), 0.12, 0.6, 16)
			v.glow_fx(p, "flare_01", Color(1.0, 0.25, 0.35), 0.55, 8, 1.2)
			v.spark_fx(p, Color(1.0, 0.4, 0.45), 3, 0.18, 9, facing)
		"rubrum_lance":
			v.glow_fx(p, "flare_01", Color(1.0, 0.45, 0.25), 0.6, 8, 1.2)
			v.spark_fx(p, Color(1.0, 0.6, 0.3), 4, 0.18, 9, facing)
		"verdun_wave":
			v.glow_fx(p, "magic_02", Color(0.45, 1.0, 0.55), 0.7, 9, 1.3)
			v.spark_fx(p, Color(0.7, 1.0, 0.75), 5, 0.2, 10, facing)
		"specters":
			v.puff(p, Color(0.05, 0.04, 0.1, 0.45), 0.1, 0.5, 18)   # vórtice negro de onde saem
			v.glow_fx(p, "circle_05", Color(0.7, 0.8, 1.0), 0.8, 12, 1.2)
		"light_beam", "light_vines":
			v.glow_fx(p, "star_04", Color(1.0, 0.9, 0.5), 0.6, 8, 1.3)
			v.spark_fx(p, Color(1.0, 0.93, 0.65), 4, 0.18, 10, facing)


## ---- Identidade de golpe do elenco original restante (Caesar, Razor, Penélope) — antes usavam o visual genérico do Dan.
## Cores = o acento do lutador (IntroCut.ACCENT); a FORMA do efeito vem do estilo descrito em Roster.json. [A] adaptação visual, sem canon novo.
##   Caesar (rushdown de Lumina): corte dourado curto + rastro de luz. Razor (marionetista do nada): sombra violeta + estilhaços.
##   Penélope (fio de prata): fios finos que se cruzam + brilho prateado-rosa.
const ID_PAL := {
	"caesar": {"main": Color(1.0, 0.78, 0.30), "glow": Color(1.0, 0.92, 0.6), "slash": "gold", "tint": Color(1.0, 0.9, 0.6)},
	"razor": {"main": Color(0.62, 0.42, 1.0), "glow": Color(0.8, 0.65, 1.0), "slash": "blue", "tint": Color(1.0, 0.5, 1.0)},
	"penelope": {"main": Color(1.0, 0.55, 0.80), "glow": Color(0.92, 0.9, 1.0), "slash": "blue", "tint": Color(1.0, 0.7, 0.9)},
}


static func id_pal(who: String) -> Dictionary:
	if ID_PAL.has(who):
		return ID_PAL[who]
	return CharIdentity.hit(who)


static func has_identity(who: String) -> bool:
	return ID_PAL.has(who) or not CharIdentity.hit(who).is_empty()


## Golpe comum/pesado com a assinatura do lutador. v = Vfx3D.
static func identity_hit(v, pos: Vector3, dir: int, strong: bool, who: String) -> void:
	var p: Dictionary = id_pal(who)
	var main: Color = p["main"]
	var glow: Color = p["glow"]
	var tint: Color = p["tint"]
	var rot := -20.0 if dir > 0 else 20.0
	match String(p.get("style", who)):
		"caesar":
			v.slash_fx(pos, "gold", 2 if not strong else 1, 0.6 if not strong else 1.0, dir, rot, 9, tint)
			v.glow_fx(pos, "trace_01", main, 0.7 if not strong else 1.1, 8, 1.4)
			v.spark_fx(pos, glow, 4 if not strong else 8, 0.2, 10, dir)
			if strong:
				v.flip_fx(pos, "lightstreaks", main, 1.2, 10, {"energy": 1.2, "alpha_mul": 0.9})
				v.ring(pos, main, 0.12, 0.7, 10, true, 0.014)
		"razor":
			v.puff(pos, Color(0.18, 0.08, 0.3, 0.55), 0.15, 0.6 if not strong else 0.95, 20, 0.004, Vector3(dir * 0.01, 0, 0))
			v.slash_fx(pos, "blue", 3 if not strong else 1, 0.7 if not strong else 1.1, dir, rot, 12, tint)
			v.glow_fx(pos, "magic_02", main, 0.5 if not strong else 0.9, 10, 1.3)
			v.shards(pos, Color(0.45, 0.25, 0.8), 4 if not strong else 9, 0.07, 18, 0.08, 0.004, Vector3(dir * 0.04, 0, 0), true)
			if strong:
				v.ring(pos, main, 0.10, 0.7, 14, true, 0.016)
		"penelope":
			v.slash_fx(pos, "blue", 5 if not strong else 4, 0.8 if not strong else 1.15, dir, rot, 11, tint)
			v.slash_fx(pos, "blue", 5, 0.6 if not strong else 0.95, dir, -rot, 11, Color(0.92, 0.9, 1.0))   # segundo fio cruzando
			v.glow_fx(pos, "star_04", glow, 0.45 if not strong else 0.8, 10, 1.3)
			v.spark_fx(pos, glow, 3 if not strong else 7, 0.18, 12, dir)
			if strong:
				v.glow_fx(pos, "star_04", main, 1.1, 12, 1.4)
				v.ring(pos, main, 0.10, 0.65, 12, true, 0.012)
		_:
			# estilo "arcane" (padrão dos lutadores novos): estalo de feitiço — corte tingido, brilho de varinha, centelhas
			v.slash_fx(pos, String(p.get("slash", "blue")), 3 if not strong else 1, 0.75 if not strong else 1.1, dir, rot, 11, tint)
			v.glow_fx(pos, "magic_02", main, 0.5 if not strong else 0.9, 10, 1.3)
			v.spark_fx(pos, glow, 4 if not strong else 8, 0.2, 11, dir)
			if strong:
				v.glow_fx(pos, "star_04", glow, 1.0, 12, 1.3)
				v.ring(pos, main, 0.10, 0.7, 12, true, 0.014)
	v.dust_fx(Vector3(pos.x, 0.1, 0.3), Color(0.62, 0.58, 0.6, 0.5), 0.45 if not strong else 0.7, 2 if not strong else 3, 0.4, 24)
