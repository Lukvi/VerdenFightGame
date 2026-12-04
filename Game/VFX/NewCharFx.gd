extends RefCounted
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
		"light_beam", "light_vines":
			v.glow_fx(p, "star_04", Color(1.0, 0.9, 0.5), 0.6, 8, 1.3)
			v.spark_fx(p, Color(1.0, 0.93, 0.65), 4, 0.18, 10, facing)
