extends SceneTree
## Captura real de uma ultimate: -- <p1> <p2> <pasta> <ult_id> <passo> <quadros> [inicio] [escolha 1|2|d|c]  (d = o alvo aperta um ataque, ex.: agarrar o Dan; c = o P2 ataca para disparar o contra-ataque do P1, ex.: Heth)
var scene
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1" and n >= 150 and n <= 153:
		d["ult"] = true
	if a.size() > 7 and a[7] == "c" and prefix == "p2" and n >= 157 and n <= 159:
		d["heavy"] = true   # contra-ataque: o P2 ataca o P1 (que está na ultimate de contra-ataque)
	if a.size() > 7 and a[7] == "m" and prefix == "p2" and n >= 296 and n <= 344 and n % 2 == 0:
		d["heavy"] = true   # o P2 foge da esfera negra (aperta botões repetidamente)
	if a.size() > 7 and a[7] == "g" and prefix == "p2" and n >= 157 and n <= 159:
		d["grab"] = true    # o P2 agarra o P1 (Trinity: Vindheed quebra-correntes)
	if a.size() > 7 and a[7] == "u" and prefix == "p2" and n >= 157 and n <= 159:
		d["ult"] = true     # o P2 usa a própria ultimate (Trinity: Resposta ao Estalo)
	if a.size() > 7 and a[7] == "d":
		if prefix == "p2" and n >= 410 and n <= 412 and scene.cpu[1] == null:
			d["light"] = true   # o alvo agarra o Dan invisível (janela f205-245)
	elif a.size() > 7 and n >= 320 and n <= 322:
		d["form_a" if a[7] == "1" else "form_b"] = true   # escolha em ultimates com ramos (Caesar)
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 5 and a.size() > 8:
		scene.text_level = int(a[8])   # Opções > Textos durante a luta (0 mínimo, 1 reduzido, 2 completo)
		scene.hud.text_level = int(a[8])
	if n == 140:
		if a.size() > 7 and a[7] in ["d", "c", "u", "g", "m"]:
			scene.set_cpu(1, false)   # o teclado "virtual" assume o P2
		scene.sim.f[0].x = -0.8; scene.sim.f[1].x = 0.8
		if a.size() > 7 and a[7] in ["c", "u", "g"]:
			scene.sim.f[0].x = -0.45; scene.sim.f[1].x = 0.45
		if a.size() > 7 and a[7] == "u":
			scene.sim.f[1].meter = 100.0
			scene.sim.f[1].ult_force = "ult_d1"
		scene.sim.f[0].meter = 100.0
		scene.sim.f[0].ult_force = a[3]
	var st := int(a[4])
	if n >= 150 + int(a[6]) and (n - 150) % st == 0 and n < 150 + int(a[5]):
		root.get_viewport().get_texture().get_image().save_png("%s/u_%03d.png" % [a[2], n - 150])
	return n > 150 + int(a[5])
