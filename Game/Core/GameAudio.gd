extends Node
## Áudio do jogo: SFX gerados por Tools/Audio/synth.py; músicas (Assets/Music/*.mp3) fornecidas pelo autor do jogo.
## Carrega os WAV direto do disco (sem depender do importador do editor). Uso: GameAudio.get_inst(tree).sfx("hit_light")
const SFX_DIR := "res://Assets/Audio/sfx/"
const MUSIC_DIR := "res://Assets/Music/"
static var inst: Node = null
var cache := {}
var pool: Array = []
var mus: AudioStreamPlayer
var cur_music := ""
var vol_sfx := 0.0   ## dB
var vol_voice := 0.0 ## dB (falas/dublagem)
var vol_music := -8.0
var vol_ambient := 0.0 ## dB (áudio ambiente das arenas; <= -30 = mudo)
var tune_pitch := 1.0     ## música dinâmica: andamento e volume alvo (suavizados em _process)
var tune_db := 0.0
var duck_db := 0.0   ## abaixa a música temporariamente (pausa, finalização); definido por quem toca e suavizado aqui


## host: nó que hospeda o player de áudio se ainda não existir uma instância (o App cria uma persistente).
static func get_inst(host: Node) -> Node:
	if inst == null or not is_instance_valid(inst):
		inst = load("res://Game/Core/GameAudio.gd").new()
		host.add_child(inst)
	return inst


func _init() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	mus = AudioStreamPlayer.new()
	add_child(mus)


func _load(path: String, loop: bool) -> AudioStreamWAV:
	if cache.has(path):
		return cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var b := f.get_buffer(f.get_length())
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.stereo = false
	s.mix_rate = b.decode_u32(24)
	s.data = b.slice(44)
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
	cache[path] = s
	return s


func sfx(name: String, db := 0.0, pitch := 1.0) -> void:
	var s := _load(SFX_DIR + name + ".wav", false)
	if s == null:
		return
	for p in pool:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_sfx + db
			p.pitch_scale = pitch
			p.play()
			return


func music(name: String) -> void:
	if name == cur_music:
		return
	cur_music = name
	if name == "":
		mus.stop()
		return
	var s: AudioStream = _load_music(name)
	if s == null:
		return
	mus.stream = s
	mus.volume_db = -60.0
	mus.play()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(mus, "volume_db", vol_music, 1.2)


var _fade: Tween
const FIGHT_TRACKS := ["fight_1"]


## Música por nome: "fight" sorteia entre as faixas de luta disponíveis. Carrega MP3 direto do disco (sem importador).
func _load_music(name: String) -> AudioStream:
	var real := name
	if name == "fight":
		real = FIGHT_TRACKS[randi() % FIGHT_TRACKS.size()]
	var path := MUSIC_DIR + real + ".mp3"
	if cache.has(path):
		return cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var m := AudioStreamMP3.new()
	m.data = f.get_buffer(f.get_length())
	m.loop = true
	cache[path] = m
	return m


func tune(pitch: float, db_off: float) -> void:
	tune_pitch = pitch
	tune_db = db_off


func _process(_dt: float) -> void:
	if mus == null or not mus.playing:
		return
	mus.pitch_scale = lerpf(mus.pitch_scale, tune_pitch, 0.04)
	if _fade == null or not _fade.is_running():
		mus.volume_db = lerpf(mus.volume_db, vol_music + tune_db + duck_db, 0.06)


func set_music_volume(db: float) -> void:
	vol_music = db
	if _fade == null or not _fade.is_running():
		mus.volume_db = db
