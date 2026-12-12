extends Node3D
## Áudio ambiente por arena (PARTE 13): camadas contínuas SINTETIZADAS EM CÓDIGO (sem arquivos), espacializadas
## (AudioStreamPlayer3D) e reagindo aos eventos da arena (sinal arena_event do módulo) e a golpes fortes.
## - Volume geral: GameAudio.vol_ambient (opção "Volume do ambiente"); -30 dB ou menos = mudo.
## - Não cobre SFX/voz: as camadas ficam bem abaixo (-16 a -30 dB) e recuam ~4 dB num golpe forte.
## - Sem som onde o canon não tem: Karamarraw NÃO tem grilos/pássaros ("nenhum ser vivo" [C]) — só mar e vento.
## [O] Os sons são originais sintetizados; nada vem de obra existente.
const RATE := 16000
static var _cache := {}   ## kind -> AudioStreamWAV

## Perfis por arena: camadas {kind, db, pos}. db relativo ao volume do ambiente.
const PROFILES := {
	"karamarraw": [
		{"kind": "surf", "db": -17.0, "pos": Vector3(0, 0.5, -12)},
		{"kind": "wind", "db": -27.0, "pos": Vector3(0, 3.0, -4)},
	],
	"camara_arenito": [
		{"kind": "fire", "db": -25.0, "pos": Vector3(-3.0, 3.3, -9.2)},
		{"kind": "fire", "db": -25.0, "pos": Vector3(3.0, 3.3, -9.2)},
		{"kind": "wind", "db": -34.0, "pos": Vector3(0, 8.0, -8)},
	],
	"praca_geerd": [
		{"kind": "wind", "db": -22.0, "pos": Vector3(0, 4.0, -6)},
		{"kind": "fire", "db": -29.0, "pos": Vector3(3.2, 2.7, -4.2)},
	],
	"selamento": [
		{"kind": "wind", "db": -22.0, "pos": Vector3(0, 3.0, -6)},
		{"kind": "desert", "db": -31.0, "pos": Vector3(0, 1.0, -8)},
	],
	"muros_horror": [
		{"kind": "rain", "db": -20.0, "pos": Vector3(0, 4.0, -3)},
		{"kind": "wind", "db": -24.0, "pos": Vector3(0, 3.0, -5)},
		{"kind": "fire", "db": -27.0, "pos": Vector3(-3.0, 1.2, -3.4)},
		{"kind": "fire", "db": -27.0, "pos": Vector3(3.0, 1.2, -3.4)},
	],
	"yettus": [
		{"kind": "desert", "db": -21.0, "pos": Vector3(0, 2.0, -6)},
	],
	"gron": [
		{"kind": "crickets", "db": -27.0, "pos": Vector3(-3, 1.0, -8)},
		{"kind": "wind", "db": -29.0, "pos": Vector3(0, 5.0, -6)},
		{"kind": "fire", "db": -23.0, "pos": Vector3(3.2, 0.6, -3.3)},
	],
	"rodi": [
		{"kind": "water", "db": -27.0, "pos": Vector3(0, 0.1, -6.0)},
		{"kind": "wind", "db": -32.0, "pos": Vector3(0, 4.0, -8)},
		{"kind": "fire", "db": -30.0, "pos": Vector3(3.0, 1.5, -9.0)},
	],
	"montainezz": [
		{"kind": "water", "db": -23.0, "pos": Vector3(-4.4, 0.6, -3.9)},
		{"kind": "water", "db": -23.0, "pos": Vector3(4.4, 0.6, -3.9)},
		{"kind": "wind", "db": -31.0, "pos": Vector3(0, 4.0, -8)},
	],
}
## Evento da arena -> reação: "swell" (camada, ganho dB, duração) e/ou "shot" (som avulso, dB, posição).
const REACT := {
	"karamarraw": {"rajada": {"swell": "wind", "gain": 9.0, "dur": 3.2}, "onda": {"swell": "surf", "gain": 7.0, "dur": 2.8}},
	"camara_arenito": {"tochas": {"shot": "crackle", "db": -14.0}, "poeira": {"swell": "wind", "gain": 4.0, "dur": 3.0}},
	"praca_geerd": {"neve": {"swell": "wind", "gain": 8.0, "dur": 3.0}, "lanternas": {"shot": "crackle", "db": -16.0}},
	"selamento": {"cinzas": {"swell": "wind", "gain": 9.0, "dur": 3.0}, "pulso": {"shot": "chime", "db": -20.0}},
	"muros_horror": {"raio": {"shot": "thunder", "db": -9.0}, "tempestade": {"swell": "rain", "gain": 6.0, "dur": 6.0}, "chamas": {"swell": "wind", "gain": 8.0, "dur": 2.0}, "bandeira": {"swell": "wind", "gain": 6.0, "dur": 2.0}},
	"yettus": {"tempestade_areia": {"swell": "desert", "gain": 9.0, "dur": 6.0}, "rajada": {"swell": "desert", "gain": 6.0, "dur": 2.5}, "desabamento": {"shot": "rumble", "db": -8.0}, "redemoinho": {"swell": "desert", "gain": 4.0, "dur": 3.0}},
	"gron": {"vento": {"swell": "wind", "gain": 8.0, "dur": 3.0}, "fogueira": {"shot": "crackle", "db": -14.0}, "brilho": {"shot": "chime", "db": -22.0}},
	"rodi": {"brisa": {"swell": "wind", "gain": 7.0, "dur": 3.0}, "taverna": {"shot": "crackle", "db": -18.0}, "alvorecer": {"swell": "wind", "gain": 3.0, "dur": 5.0}},
	"montainezz": {"vitrais": {"shot": "chime", "db": -20.0}, "runas": {"shot": "chime", "db": -18.0}, "neve": {"swell": "wind", "gain": 8.0, "dur": 3.0}},
}

var arena_id := ""
var layers: Array = []     ## {kind, db, p: AudioStreamPlayer3D, swell: float, swell_gain, swell_dur}
var duck := 0.0
var base_vol := 0.0         ## dB (opção do jogador)
var shot_pool: Array = []
var started := false


func setup(id: String, module: Node, vol_db: float) -> void:
	arena_id = id
	base_vol = vol_db
	if not PROFILES.has(id):
		return
	for d in PROFILES[id]:
		var p := AudioStreamPlayer3D.new()
		p.stream = _stream(String(d["kind"]), true)
		p.unit_size = 10.0
		p.max_distance = 80.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.panning_strength = 1.0
		p.position = d["pos"]
		p.volume_db = -80.0
		add_child(p)
		layers.append({"kind": d["kind"], "db": float(d["db"]), "p": p, "swell": 0.0, "swell_gain": 0.0, "swell_dur": 1.0})
	for i in 3:
		var sp := AudioStreamPlayer3D.new()
		sp.unit_size = 10.0
		sp.max_distance = 80.0
		add_child(sp)
		shot_pool.append(sp)
	if module != null and module.has_signal("arena_event"):
		module.arena_event.connect(on_event)


func set_volume(vol_db: float) -> void:
	base_vol = vol_db


func on_event(ev: String) -> void:
	var r: Dictionary = REACT.get(arena_id, {})
	if not r.has(ev):
		return
	var d: Dictionary = r[ev]
	if d.has("swell"):
		for l in layers:
			if l["kind"] == d["swell"]:
				l["swell"] = 1.0
				l["swell_gain"] = float(d["gain"])
				l["swell_dur"] = float(d["dur"])
	if d.has("shot"):
		var x := randf_range(-4.0, 4.0)
		_shot(String(d["shot"]), float(d["db"]), Vector3(x, 3.0, -8.0))


func on_hit(heavy: bool) -> void:
	if heavy:
		duck = 1.0


func _shot(kind: String, db: float, pos: Vector3) -> void:
	if base_vol <= -30.0:
		return
	for sp in shot_pool:
		var p: AudioStreamPlayer3D = sp
		if not p.playing:
			p.stream = _stream(kind, false)
			p.position = pos
			p.volume_db = base_vol + db
			p.play()
			return


func _process(dt: float) -> void:
	var ga = load("res://Game/Core/GameAudio.gd").inst   # volume do jogador, lido ao vivo (opção muda no menu)
	if ga != null and is_instance_valid(ga):
		base_vol = float(ga.vol_ambient)
	duck = maxf(0.0, duck - dt * 3.5)
	if not started and is_inside_tree():
		started = true   # só toca depois de entrar na árvore (a arena é construída antes de ser adicionada)
		for l in layers:
			(l["p"] as AudioStreamPlayer3D).play(randf() * 2.0)
	var muted := base_vol <= -30.0
	for l in layers:
		var sw: float = l["swell"]
		if sw > 0.0:
			l["swell"] = maxf(0.0, sw - dt / float(l["swell_dur"]))
		# o swell sobe rápido e desce suave (sin^0.5 do restante)
		var env: float = sin(clampf(float(l["swell"]), 0.0, 1.0) * PI * 0.5)
		var db: float = base_vol + float(l["db"]) + float(l["swell_gain"]) * env - 4.0 * duck
		(l["p"] as AudioStreamPlayer3D).volume_db = -80.0 if muted else db


# ---------------------------------------------------------------- síntese
static func _stream(kind: String, loop: bool) -> AudioStreamWAV:
	var key := kind + ("_L" if loop else "_S")
	if _cache.has(key):
		return _cache[key]
	var smp: PackedFloat32Array = _synth(kind)
	var n := smp.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(smp[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.stereo = false
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
	_cache[key] = s
	return s


## Faz o trecho gerado (n + xf amostras) virar um laço sem emenda (mistura a cauda com o começo).
static func _seamless(src: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var xf := src.size() - n
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = src[i]
	for i in xf:
		var t := float(i) / float(xf)
		out[i] = src[i] * t + src[n + i] * (1.0 - t)
	return out


static func _normalize(a: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0001
	for v in a:
		m = maxf(m, absf(v))
	var k := peak / m
	for i in a.size():
		a[i] *= k
	return a


static func _synth(kind: String) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var secs := 4.0
	match kind:
		"wind": secs = 6.0
		"desert": secs = 6.0
		"surf": secs = 9.0
		"crickets": secs = 4.8
		"thunder": secs = 3.6
		"rumble": secs = 2.4
		"chime": secs = 2.2
		"crackle": secs = 0.9
	var n := int(secs * RATE)
	var xf := int(0.5 * RATE)
	var is_loop := not (kind in ["thunder", "rumble", "chime", "crackle"])
	var total := n + (xf if is_loop else 0)
	var s := PackedFloat32Array()
	s.resize(total)
	var y := 0.0
	var y2 := 0.0
	var tw := TAU
	for i in total:
		var t := float(i) / float(RATE)
		var ph := float(i % n) / float(n)   # fase periódica no laço
		var w := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		match kind:
			"wind":
				y += 0.05 * (w - y)
				var e := 0.55 + 0.25 * sin(tw * 2.0 * ph) + 0.2 * sin(tw * 3.0 * ph + 1.3)
				v = y * e
			"desert":
				y += 0.09 * (w - y)
				y2 += 0.01 * (w - y2)
				var e2 := 0.5 + 0.3 * sin(tw * 2.0 * ph + 0.4) + 0.2 * sin(tw * 5.0 * ph)
				v = (y * 0.7 + y2 * 1.5) * e2
			"rain":
				y += 0.35 * (w - y)
				y2 += 0.02 * (w - y2)
				v = (w - y) * 0.55 + y2 * 0.9
			"surf":
				y += 0.03 * (w - y)
				y2 += 0.2 * (w - y2)
				var sw := 0.5 - 0.5 * cos(tw * ph)
				v = y * (0.25 + 0.75 * sw * sw) * 1.4 + (y2 - y) * 0.25 * sw * sw * sw
			"fire":
				y += 0.02 * (w - y)
				v = y * 0.5
				y2 *= 0.9985
				if rng.randf() < 0.0012:
					y2 = rng.randf_range(0.4, 1.0)
				v += w * y2 * 0.7
			"water":
				y += 0.30 * (w - y)
				y2 += 0.05 * (w - y2)
				v = (y - y2) * (0.8 + 0.2 * sin(tw * 7.0 * t))
				if rng.randf() < 0.0003:
					y += rng.randf_range(0.3, 0.9)   # borbulho
			"crickets":
				var a := 0.0
				for cr in [[4100.0, 0.6], [4450.0, 0.8]]:
					var per: float = cr[1]
					var tt := fmod(t, per)
					for k in 3:
						var d := tt - float(k) * 0.07
						if d >= 0.0 and d < 0.04:
							a += sin(tw * float(cr[0]) * t) * sin(PI * d / 0.04) * 0.5
				v = a + w * 0.01
			"thunder":
				y += 0.015 * (w - y)
				y2 += 0.08 * (w - y2)
				var env := minf(t / 0.04, 1.0) * exp(-t * 1.1)
				v = (y * 3.0 + y2 * exp(-t * 6.0)) * env
			"rumble":
				y += 0.02 * (w - y)
				v = y * 3.0 * minf(t / 0.05, 1.0) * exp(-t * 1.6)
			"chime":
				var env2 := exp(-t * 2.2)
				v = (sin(tw * 880.0 * t) + 0.5 * sin(tw * 1320.0 * t) + 0.25 * sin(tw * 1760.0 * t)) * env2 * minf(t / 0.01, 1.0) * 0.4
			"crackle":
				y2 *= 0.995
				if rng.randf() < 0.004:
					y2 = rng.randf_range(0.3, 1.0)
				v = w * y2
		s[i] = v
	if is_loop:
		s = _seamless(s, n)
	return _normalize(s, 0.8 if is_loop else 0.9)
