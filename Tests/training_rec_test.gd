extends SceneTree
## Treino: gravar/repetir a ação do boneco. godot --headless --path . -s Tests/training_rec_test.gd
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALHOU: ", m)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		f = FightScene.new()
		f.ids = ["trinity", "marie"]
		f.mode = "training"
		f.arena_id = "cemetery"
		root.add_child(f)
	if n == 5:
		f.cpu[1] = null
		f.train_panel = true
		f.train_sel = 10
		# gravar: seleção liga a gravação
		f.rec_mode = 0
		var items: Array = f.train_items()
		check(items.size() == 13, "painel tem 13 itens")
		check(String(items[11][1]) == "grave primeiro", "repetir indisponível sem gravação")
		f.rec_mode = 1
		for i in 3:
			f._pad("p2")
		check(f.rec_buf.size() == 3, "gravou 3 quadros: %d" % f.rec_buf.size())
		f.rec_buf = [{"left": true}, {"right": true}]
		f.rec_mode = 2
		f.rec_i = 0
		check(f._pad("p2").get("left", false) == true, "repete quadro 1")
		check(f._pad("p2").get("right", false) == true, "repete quadro 2")
		check(f._pad("p2").get("left", false) == true, "volta ao início (loop)")
		check(f._pad("p1").get("left", false) == false, "P1 não é afetado")
		print("TREINO REC: %d ok, %d falhas" % [ok, bad])
		return true
	return false
