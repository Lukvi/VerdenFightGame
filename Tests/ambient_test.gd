extends SceneTree
## Teste ESTRUTURAL do áudio ambiente (não valida como soa: ninguém ouviu).
const AB = preload("res://Game/Arenas/AmbientBed.gd")
var ok := 0
var bad := 0
func chk(c: bool, m: String) -> void:
	if c:
		ok += 1
		print("  ok   ", m)
	else:
		bad += 1
		print("  FALHA ", m)

class FakeMod extends Node3D:
	signal arena_event(name: String)

var fr := 0
func _process(_dt: float) -> bool:
	fr += 1
	if fr == 3:
		_run()
	return false

func _run() -> void:
	var kinds := ["wind", "desert", "rain", "surf", "fire", "water", "crickets", "thunder", "rumble", "chime", "crackle"]
	var t0 := Time.get_ticks_msec()
	for k in kinds:
		var loop: bool = not (k in ["thunder", "rumble", "chime", "crackle"])
		var st: AudioStreamWAV = AB._stream(k, loop)
		var n: int = st.data.size() / 2
		var peak := 0
		for i in range(0, n, 7):
			peak = maxi(peak, absi(st.data.decode_s16(i * 2)))
		chk(n > 4000 and peak > 3000 and peak <= 30000, "%s: %d amostras, pico %d" % [k, n, peak])
		if loop:
			var a := st.data.decode_s16(0)
			var b := st.data.decode_s16((n - 1) * 2)
			chk(abs(a - b) < 9000 and st.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s: laço sem salto (%d→%d)" % [k, b, a])
	print("  síntese total ", Time.get_ticks_msec() - t0, " ms")
	for id in AB.PROFILES:
		var bed = AB.new()
		var fm := FakeMod.new()
		root.add_child(fm)
		root.add_child(bed)
		bed.setup(id, fm, 0.0)
		chk(bed.layers.size() == AB.PROFILES[id].size(), "%s: %d camadas" % [id, bed.layers.size()])
		for ev in AB.REACT[id]:
			fm.arena_event.emit(ev)
		var sw := 0
		for l in bed.layers:
			if float(l["swell"]) > 0.0: sw += 1
		var has_swell := false
		for ev in AB.REACT[id]:
			if AB.REACT[id][ev].has("swell"): has_swell = true
		chk(sw > 0 or not has_swell, "%s: eventos reagem" % id)
		bed.on_hit(true)
		bed._process(0.1)
		var mx := -999.0
		for l in bed.layers:
			mx = maxf(mx, (l["p"] as AudioStreamPlayer3D).volume_db)
		chk(mx <= -8.0, "%s: camada mais alta %.1f dB (não cobre SFX)" % [id, mx])
		bed.base_vol = -30.0
		bed.set_volume(-30.0)
		bed._process(0.1)
		chk((bed.layers[0]["p"] as AudioStreamPlayer3D).volume_db <= -79.0, "%s: mudo em -30 dB" % id)
	chk(not AB.PROFILES.has("karamarraw") or not "crickets" in str(AB.PROFILES["karamarraw"]), "Karamarraw sem grilos/pássaros (canon: nenhum ser vivo)")
	print("RESULTADO: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
