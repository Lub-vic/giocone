extends "res://scripts/casellante_mosse.gd"
## LA TRASFORMAZIONE del Casellante, rifatta il 24 dicembre. Riscrive SOLO la mossa "trasforma" (con la ferraglia che gli
## corre addosso e i lampi di saldatura) dentro casellante.tscn, e la timeline "Regia" di cutscene.tscn: camera, bianco e
## nero, suoni. I suoni sono i marcatori della timeline: "suono <nome> <n>" e "botto <n>" (il contraccolpo della camera).
## Uso: godot --headless --path . --script res://scripts/casellante_trasforma.gd   (-- --solocamera: tocca solo la regia)
## ATTENZIONE: rilanciarlo cancella i ritocchi fatti nell'editor a queste due animazioni.

const CUT := "res://scenes/casellante/cutscene.tscn"
const DURATA := 17.4
const T_CANNONE := 10.0
const GAMBE := {"cd": [24.0, 0.9, 0.0], "sd": [24.0, 0.9, 0.0], "cs": [24.0, 0.9, 0.0], "ss": [24.0, 0.9, 0.0]}
const FERRI := 26
const CAPPELLO := Vector3(-0.1, 0.9, 0)      # calcato sulla testa di ferro

## i momenti in cui qualcosa si salda: [tempo, dove, punto]
const SALDA := [[2.92, "/Collo/Testa", Vector3(0.7, 0.3, -0.9)], [5.0, "", Vector3(-0.9, 1.1, -0.9)], [5.42, "", Vector3(-0.9, 1.6, -0.9)], [5.76, "", Vector3(-0.7, 2.0, -0.9)],
	[7.02, "", Vector3(0.9, 0.0, -1.1)], [8.8, "", Vector3(1.1, 0.6, -0.7)], [10.02, "/BraccioS/Avambraccio", Vector3(0.6, -0.4, -0.8)], [10.42, "/BraccioS/Avambraccio", Vector3(0.6, -1.0, -0.8)],
	[10.86, "/BraccioS/Avambraccio", Vector3(0.6, -1.5, -0.8)], [11.22, "/BraccioS/Avambraccio", Vector3(0.6, -1.9, -0.8)], [12.12, "/Collo/Testa", Vector3(0.8, 0.6, -0.7)], [16.36, "", Vector3(2.2, -0.4, -0.8)]]

const SUONI := [[1.58, "rottura_metallo"], [2.9, "aracron_tubo_carica"], [3.5, "urto_metallo"], [4.1, "rottura_molle"], [4.98, "aracron_tubo_rotto"], [5.4, "rottura_metallo"], [5.75, "urto_metallo"],
	[7.0, "slam"], [7.25, "rottura_molle"], [8.0, "urto_molle"], [8.78, "aracron_tubo_rotto"], [9.6, "aracron_tubo_carica"], [10.0, "rottura_metallo"], [10.4, "urto_metallo"], [10.85, "rottura_metallo"],
	[11.2, "urto_metallo"], [11.75, "rottura_molle"], [12.1, "aracron_occhio_spento"], [12.95, "slam"], [14.25, "zap"], [14.95, "roar"], [16.35, "big_boom"], [16.38, "urto_metallo"]]
const BOTTI := [1.6, 5.0, 5.76, 7.0, 8.8, 11.2, 12.95, 16.35]


func _initialize() -> void:
	sh = load("res://shaders/disegno.gdshader")
	rng.seed = 41
	root_n = (load(OUT) as PackedScene).instantiate()
	var lib := (root_n.get_node("Mosse") as AnimationPlayer).get_animation_library("")
	if not OS.get_cmdline_user_args().has("--solocamera"):
		_ferraglia()
		var an := _rifai()
		lib.remove_animation("trasforma")
		lib.add_animation("trasforma", an)
		for m in ["attesa", "cammina", "spazzata", "mazzata", "pedaggio", "cannone"]:      # il cappello galleggiava sopra la testa
			_rival(lib.get_animation(m), TESTA + "/Berretto:position", [[0.0, CAPPELLO]])
		_applica_primo(lib.get_animation("antico"))
		var ps := PackedScene.new()
		ps.pack(root_n)
		print("CASELLANTE salvato: ", error_string(ResourceSaver.save(ps, OUT)))
	_camera(lib.get_animation("trasforma"))
	root_n.free()
	quit()


# ------------------------------------------------------------------ i pezzi nuovi
func _ferraglia() -> void:
	for nome in ["Ferraglia", "Saldatura"]:
		if root_n.has_node(nome):
			root_n.get_node(nome).free()
	var tutti := _nodo(root_n, "Ferraglia")
	for i in FERRI:
		var n := _nodo(tutti, "F%d" % i)
		var c: Color = [FERRO, METALLO, RUGGINE, CROMO][i % 4]
		match i % 5:
			0:
				var pts := []
				var sp := []
				for k in 8:
					pts.append(Vector3(k * 0.06 - 0.21, 0, 0) + Vector3(0, 0.08, 0).rotated(Vector3.RIGHT, k * 2.3))
					sp.append(0.02)
				_asta(n, "Molla", pts, sp, METALLO, 5, 0.05)
			1:
				_cassa(n, "Lamiera", Vector3(0.42, 0.035, 0.26), Vector3.ZERO, c, 0.16)
			2:
				_asta(n, "Tubo", [Vector3(-0.4, 0, 0), Vector3(-0.05, 0.05, 0.02), Vector3(0.36, -0.02, 0.1)], [0.05, 0.045, 0.05], c, 8, 0.08)
			3:
				_spuntone(n, "Scheggia", Vector3(-0.3, 0, 0), Vector3.RIGHT, 0.62, 0.07, c)
			4:
				_asta(n, "Bullone", [Vector3(-0.15, 0, 0), Vector3(0.1, 0, 0), Vector3(0.11, 0, 0), Vector3(0.18, 0, 0)], [0.035, 0.035, 0.09, 0.085], c, 6, 0.04)
		n.visible = false
	var luce := OmniLight3D.new()
	luce.name = "Saldatura"
	luce.light_color = Color(0.9, 0.95, 1.0)
	luce.light_energy = 0.0
	luce.omni_range = 7.0
	luce.omni_attenuation = 1.2
	root_n.add_child(luce)
	luce.owner = root_n


# ------------------------------------------------------------------ la mossa
func _chiavi() -> Array:
	var offre := _posa({"b": -24.0, "testa": 16.0, "tx": -22.0, "bd": 10.0, "ad": 44.0, "sbarra": 180.0, "bs": 44.0, "as": 88.0, "cd": 6.0, "sd": 0.0, "cs": -6.0, "ss": -12.0, "mb": -16.0})
	var in_piedi := func(c: Dictionary) -> Dictionary:
		var p := offre.duplicate()
		p.merge(c, true)
		return p
	var ginocchio := func(c: Dictionary) -> Dictionary:
		var p := _posa({"q": 1.36, "cd": 8.0, "sd": -87.0, "cs": 86.0, "ss": -3.0})
		p.merge(c, true)
		return p
	var a_terra := {"q": 1.1, "b": -90.0, "testa": -10.0, "tx": -40.0, "bs": 60.0, "as": 50.0, "bd": 80.0, "ad": 86.0, "sbarra": 92.0, "mb": -16.0, "cd": 40.0, "sd": -100.0, "cs": 70.0, "ss": -40.0}
	return [
		# chiede il pedaggio, si sporge verso Kilgore
		[0.0, offre], [1.3, in_piedi.call({"q": 2.33, "b": -33.0, "tx": -42.0, "as": 97.0, "mb": -32.0})],
		[1.56, in_piedi.call({"q": 2.33, "b": -34.0, "tx": -43.0, "as": 98.0, "mb": -34.0})],
		# la scheggia gli arriva in faccia: la testa scatta via, poi non si muove piu'
		[1.7, in_piedi.call({"q": 2.36, "x": -0.14, "b": -10.0, "tx": -34.0, "ty": 26.0, "testa": -14.0, "bs": 30.0, "as": 62.0, "mb": -44.0}), "urto"],
		[2.2, in_piedi.call({"q": 2.34, "x": -0.12, "b": -14.0, "tx": -26.0, "ty": 30.0, "testa": -4.0, "bs": 34.0, "as": 70.0, "mb": -38.0})],
		# la mano sale piano a toccarla, e quella cresce
		[2.8, in_piedi.call({"b": -28.0, "tx": -18.0, "ty": 24.0, "testa": 10.0, "bs": 92.0, "as": 205.0, "bsx": 26.0, "mb": -22.0})],
		[3.02, in_piedi.call({"b": -12.0, "arco": 10.0, "tx": -42.0, "ty": 12.0, "testa": -24.0, "bs": 100.0, "as": 214.0, "bsx": 34.0, "mb": -62.0}), "urto"],
		# si strappa la faccia, da una parte e dall'altra
		[3.5, _posa({"b": -46.0, "arco": -16.0, "tw": 30.0, "tx": -38.0, "ty": 28.0, "bs": 84.0, "as": 200.0, "bsx": 18.0, "bd": 40.0, "ad": 110.0, "mb": -50.0, "cs": 4.0, "ss": -30.0})],
		[3.95, _posa({"q": 2.2, "b": -28.0, "tw": -36.0, "tx": 44.0, "ty": -36.0, "bs": 100.0, "as": 218.0, "bsx": 24.0, "bd": 10.0, "ad": 80.0, "mb": -20.0, "cs": 10.0, "ss": -50.0})],
		[4.35, _posa({"q": 2.24, "b": -52.0, "arco": -20.0, "tw": 26.0, "tx": -30.0, "ty": 30.0, "bs": 88.0, "as": 206.0, "bsx": 30.0, "bd": 50.0, "ad": 120.0, "mb": -60.0, "cd": 24.0, "sd": -20.0})],
		# si accartoccia, e la schiena si apre in tre strappi: ne esce il palo
		[4.82, _posa({"q": 2.02, "b": -72.0, "arco": -26.0, "tx": 10.0, "bs": 20.0, "as": 70.0, "bd": 30.0, "ad": 70.0, "mb": -10.0, "cd": 40.0, "sd": -20.0, "cs": -10.0, "ss": -50.0})],
		[5.02, _posa({"q": 2.36, "b": 8.0, "arco": 24.0, "testa": -30.0, "collo": 10.0, "tx": 14.0, "bs": -30.0, "as": 10.0, "bsx": 56.0, "bd": -36.0, "ad": 0.0, "bdx": 56.0, "sbarra": 70.0, "cd": 26.0, "sd": -20.0, "cs": -24.0, "ss": -30.0, "mb": -66.0}), "urto"],
		[5.34, _posa({"q": 2.28, "b": -6.0, "arco": 14.0, "testa": -16.0, "tx": -20.0, "bs": -14.0, "as": 24.0, "bsx": 50.0, "bd": -20.0, "ad": 20.0, "bdx": 50.0, "sbarra": 80.0, "mb": -40.0, "cd": 30.0, "sd": -24.0, "cs": -24.0, "ss": -34.0})],
		[5.46, _posa({"q": 2.4, "b": 20.0, "arco": 32.0, "tw": -18.0, "testa": -44.0, "collo": 20.0, "tx": -16.0, "bs": -52.0, "as": -20.0, "bsx": 64.0, "bd": -50.0, "ad": -16.0, "bdx": 62.0, "sbarra": 62.0, "mb": -72.0, "cd": 26.0, "sd": -20.0, "cs": -24.0, "ss": -30.0}), "urto"],
		[5.68, _posa({"q": 2.34, "b": 10.0, "arco": 26.0, "tw": -8.0, "testa": -36.0, "collo": 14.0, "bs": -40.0, "as": 0.0, "bsx": 62.0, "bd": -44.0, "ad": 0.0, "bdx": 60.0, "sbarra": 68.0, "mb": -60.0, "cd": 26.0, "sd": -20.0, "cs": -24.0, "ss": -30.0})],
		[5.8, _posa({"q": 2.44, "b": 32.0, "arco": 42.0, "tw": 16.0, "testa": -58.0, "collo": 28.0, "tx": 12.0, "bs": -70.0, "as": -44.0, "bsx": 72.0, "bd": -64.0, "ad": -30.0, "bdx": 68.0, "sbarra": 52.0, "mb": -78.0, "cd": 22.0, "sd": -16.0, "cs": -20.0, "ss": -26.0}), "urto"],
		[6.4, _posa({"q": 2.38, "b": 28.0, "arco": 38.0, "tw": 10.0, "testa": -54.0, "collo": 26.0, "tx": -8.0, "bs": -62.0, "as": -34.0, "bsx": 70.0, "bd": -58.0, "ad": -22.0, "bdx": 66.0, "sbarra": 58.0, "mb": -74.0, "cd": 24.0, "sd": -18.0, "cs": -22.0, "ss": -28.0})],
		# il palo pesa: lo piega in due e lo butta in ginocchio
		[6.78, ginocchio.call({"q": 1.8, "b": -40.0, "arco": -10.0, "testa": 10.0, "bs": 30.0, "as": 90.0, "bd": 20.0, "ad": 80.0, "mb": -40.0, "cd": 30.0, "sd": -60.0, "cs": 60.0, "ss": -30.0})],
		[7.02, ginocchio.call({"q": 1.26, "b": -84.0, "arco": -20.0, "testa": 40.0, "tx": 30.0, "bs": 44.0, "as": 16.0, "bsx": 26.0, "bd": 60.0, "ad": 40.0, "bdx": 30.0, "sbarra": 90.0, "mb": -24.0}), "urto"],
		[7.55, ginocchio.call({"q": 1.32, "b": -74.0, "arco": -16.0, "testa": 24.0, "tx": -24.0, "bs": 40.0, "as": 20.0, "bsx": 26.0, "bd": 58.0, "ad": 44.0, "bdx": 30.0, "sbarra": 92.0, "mb": -46.0})],
		# le mani al petto; tira, tira ancora, e si apre
		[8.02, ginocchio.call({"b": -40.0, "arco": -8.0, "tw": 18.0, "tx": 20.0, "testa": 10.0, "bs": -4.0, "as": 84.0, "bsx": -8.0, "bd": 50.0, "ad": 60.0, "bdx": 32.0, "sbarra": 96.0, "mb": -30.0})],
		[8.3, ginocchio.call({"b": -26.0, "arco": 6.0, "tw": 6.0, "tx": 6.0, "testa": -6.0, "bs": -14.0, "as": 80.0, "bsx": 4.0, "bd": 44.0, "ad": 56.0, "bdx": 34.0, "sbarra": 96.0, "mb": -52.0})],
		[8.58, ginocchio.call({"b": -48.0, "arco": -14.0, "tw": 22.0, "tx": -16.0, "testa": 16.0, "bs": -2.0, "as": 86.0, "bsx": -10.0, "bd": 52.0, "ad": 60.0, "bdx": 32.0, "sbarra": 96.0, "mb": -26.0})],
		[8.8, ginocchio.call({"b": 20.0, "arco": 34.0, "tw": 8.0, "testa": -52.0, "collo": 24.0, "tx": -12.0, "bs": -10.0, "as": 60.0, "bsx": 64.0, "bd": 20.0, "ad": 40.0, "bdx": 50.0, "sbarra": 90.0, "mb": -78.0}), "urto"],
		[9.25, ginocchio.call({"b": 14.0, "arco": 30.0, "tw": 6.0, "testa": -46.0, "collo": 20.0, "tx": 10.0, "bs": -4.0, "as": 56.0, "bsx": 60.0, "bd": 16.0, "ad": 36.0, "bdx": 48.0, "sbarra": 88.0, "mb": -66.0})],
		# il braccio: lo guarda gonfiarsi, poi il ferro gli esce dalla mano in quattro strappi
		[9.65, ginocchio.call({"b": -18.0, "arco": 4.0, "tw": 20.0, "testa": 0.0, "ty": -40.0, "tx": 20.0, "bs": 84.0, "as": 90.0, "bsx": 48.0, "bd": -20.0, "ad": 14.0, "bdx": 34.0, "sbarra": 60.0, "mb": -36.0})],
		[9.98, ginocchio.call({"b": -24.0, "arco": 0.0, "tw": 22.0, "testa": 6.0, "ty": -44.0, "tx": 26.0, "bs": 78.0, "as": 96.0, "bsx": 46.0, "bd": -22.0, "ad": 14.0, "bdx": 34.0, "sbarra": 60.0, "mb": -30.0})],
		[10.08, ginocchio.call({"b": -4.0, "arco": 12.0, "tw": 26.0, "testa": -18.0, "ty": -30.0, "tx": 10.0, "bs": 98.0, "as": 92.0, "bsx": 54.0, "bd": -36.0, "ad": 2.0, "bdx": 38.0, "sbarra": 56.0, "mb": -66.0}), "urto"],
		[10.36, ginocchio.call({"b": -16.0, "arco": 4.0, "tw": 22.0, "testa": 0.0, "ty": -46.0, "tx": 26.0, "bs": 82.0, "as": 98.0, "bsx": 50.0, "bd": -28.0, "ad": 8.0, "bdx": 36.0, "sbarra": 58.0, "mb": -44.0})],
		[10.48, ginocchio.call({"b": 0.0, "arco": 14.0, "tw": 30.0, "testa": -24.0, "ty": -16.0, "tx": -14.0, "bs": 102.0, "as": 92.0, "bsx": 56.0, "bd": -42.0, "ad": -2.0, "bdx": 40.0, "sbarra": 54.0, "mb": -74.0}), "urto"],
		[10.8, ginocchio.call({"b": -14.0, "arco": 6.0, "tw": 22.0, "testa": -4.0, "ty": -48.0, "tx": 28.0, "bs": 84.0, "as": 94.0, "bsx": 50.0, "bd": -30.0, "ad": 6.0, "bdx": 36.0, "sbarra": 58.0, "mb": -50.0})],
		[10.92, ginocchio.call({"b": 4.0, "arco": 16.0, "tw": 32.0, "testa": -34.0, "ty": -20.0, "tx": 12.0, "bs": 100.0, "as": 90.0, "bsx": 56.0, "bd": -46.0, "ad": -6.0, "bdx": 42.0, "sbarra": 52.0, "mb": -78.0}), "urto"],
		[11.24, ginocchio.call({"b": -8.0, "arco": 8.0, "tw": 24.0, "testa": -10.0, "ty": -44.0, "tx": 26.0, "bs": 80.0, "as": 82.0, "bsx": 52.0, "bd": -38.0, "ad": 4.0, "bdx": 38.0, "sbarra": 56.0, "mb": -60.0}), "urto"],
		# la testa: le monete saltano, l'occhio si apre
		[11.62, ginocchio.call({"b": -22.0, "arco": 2.0, "tw": 14.0, "testa": 10.0, "ty": -10.0, "tx": 6.0, "bs": 40.0, "as": 34.0, "bsx": 46.0, "bd": 24.0, "ad": 40.0, "bdx": 34.0, "sbarra": 86.0, "mb": -20.0})],
		[11.8, ginocchio.call({"b": -4.0, "arco": 14.0, "tw": 10.0, "testa": -20.0, "ty": 6.0, "tx": -10.0, "bs": 20.0, "as": 20.0, "bsx": 50.0, "bd": 10.0, "ad": 34.0, "bdx": 38.0, "sbarra": 84.0, "mb": -70.0}), "urto"],
		[12.1, ginocchio.call({"b": -10.0, "arco": 10.0, "tw": 12.0, "testa": -8.0, "ty": -8.0, "tx": 12.0, "bs": 22.0, "as": 20.0, "bsx": 50.0, "bd": 12.0, "ad": 34.0, "bdx": 38.0, "sbarra": 84.0, "mb": -56.0})],
		[12.55, ginocchio.call({"b": 2.0, "arco": 16.0, "tw": 8.0, "testa": -28.0, "ty": 0.0, "tx": -8.0, "bs": 14.0, "as": 12.0, "bsx": 50.0, "bd": 8.0, "ad": 30.0, "bdx": 38.0, "sbarra": 82.0, "mb": -78.0})],
		# crolla. Silenzio
		[12.96, ginocchio.call(a_terra), "urto"], [13.95, ginocchio.call(a_terra)],
		# solo la testa si rialza
		[14.7, ginocchio.call({"q": 1.16, "b": -78.0, "arco": -18.0, "testa": 40.0, "collo": 26.0, "tx": -30.0, "bs": 44.0, "as": 40.0, "bd": 70.0, "ad": 84.0, "bdx": 30.0, "sbarra": 100.0, "mb": -14.0, "cd": 36.0, "sd": -96.0, "cs": 74.0, "ss": -30.0})],
		[14.98, ginocchio.call({"q": 1.2, "b": -66.0, "arco": -8.0, "testa": 14.0, "collo": 26.0, "tx": 10.0, "bs": 30.0, "as": 36.0, "bd": 60.0, "ad": 84.0, "bdx": 32.0, "sbarra": 104.0, "mb": -80.0, "cd": 30.0, "sd": -94.0, "cs": 78.0, "ss": -20.0}), "urto"],
		[15.3, ginocchio.call({"q": 1.26, "b": -62.0, "arco": -6.0, "testa": 12.0, "collo": 24.0, "tx": 16.0, "bs": 28.0, "as": 36.0, "bd": 56.0, "ad": 84.0, "bdx": 32.0, "sbarra": 110.0, "mb": -70.0})],
		# in piedi, la sbarra sopra la testa, e giu' sull'asfalto
		[15.78, _posa({"q": 1.95, "b": -44.0, "arco": -10.0, "testa": 20.0, "cd": 52.0, "sd": -14.0, "cs": -30.0, "ss": -60.0, "bs": 20.0, "as": 40.0, "bd": 70.0, "ad": 120.0, "sbarra": 170.0, "mb": -40.0})],
		[16.14, _posa({"q": 2.35, "x": -0.12, "b": 11.0, "arco": 18.0, "testa": -18.0, "bd": 174.0, "ad": 200.0, "sbarra": 222.0, "bs": 60.0, "as": 90.0, "bsx": 34.0, "cd": 14.0, "sd": -6.0, "cs": -18.0, "ss": -26.0, "mb": -70.0})],
		[16.36, _posa({"q": 1.8, "x": 0.3, "b": -56.0, "testa": 30.0, "bd": 48.0, "ad": 60.0, "sbarra": 62.0, "bs": -40.0, "as": -12.0, "bsx": 30.0, "cd": 56.0, "sd": -10.0, "cs": -30.0, "ss": -58.0, "mb": -20.0}), "urto"],
		[16.75, _posa({"q": 1.76, "x": 0.28, "b": -60.0, "testa": 34.0, "tx": -30.0, "bd": 46.0, "ad": 58.0, "sbarra": 62.0, "bs": -44.0, "as": -20.0, "bsx": 30.0, "cd": 58.0, "sd": -10.0, "cs": -30.0, "ss": -60.0, "mb": -50.0})],
		[DURATA, _mostro()],
	]


func _rifai() -> Animation:
	var chiavi := _chiavi()
	for k: Array in chiavi:      # la sbarra che batte tocca terra davvero
		if float(k[0]) == 16.36 or float(k[0]) == 16.75:
			k[1]["sbarra"] = _tocca(k[1])
	var an := _anim(DURATA, false, [[0.0, chiavi[0][1]]])
	_molle(an, chiavi)
	_sgombra(an)
	_forma(an, false)
	_pezzi(an)
	_corre_ferraglia(an)
	_salda(an)
	_passo_uno(an, FPS)
	return an


## le pose passano per masse e molle (chi e' pesante guida, chi e' in punta arriva dopo); nel dolore il corpo trema, nel silenzio no
func _molle(an: Animation, chiavi: Array) -> void:
	var masse := MASSE.duplicate()
	masse.merge(GAMBE)
	var tr := {}
	var x := {}
	var v := {}
	for c: String in masse:
		var l := []
		for k: Array in chiavi:
			l.append([float(k[0]), float((k[1] as Dictionary).get(c, 0.0)), str(k[2]) if k.size() > 2 else ""])
		tr[c] = _curva(l)
		x[c] = _leggi(tr[c], 0.0)
		v[c] = 0.0
	var tracce := {}
	for path: String in _gradi(BASE):
		tracce[path] = an.find_track(NodePath(path + ":rotation_degrees"), Animation.TYPE_VALUE)
	var quota := an.find_track(^"Bacino:position", Animation.TYPE_VALUE)
	var n := int(roundf(an.length / SIM))
	for s in n + 1:
		var t := s * SIM
		var fine := smoothstep(an.length - 0.3, an.length, t)
		var p := BASE.duplicate()
		for c: String in masse:
			var m: Array = masse[c]
			var meta := _leggi(tr[c], maxf(t - float(m[2]) + ANTICIPO, 0.0))
			v[c] += ((meta - x[c]) * m[0] * m[0] - v[c] * 2.0 * float(m[1]) * float(m[0])) * SIM
			x[c] += v[c] * SIM
			p[c] = lerpf(x[c], _leggi(tr[c], an.length), fine)
		if s % 5 != 0:      # 24 pose al secondo
			continue
		var f := s / 10      # il tremito cambia ad ogni fotogramma del passo uno
		var k := _dolore(t)
		for q: Array in [["b", 2.2], ["tw", 3.0], ["tx", 5.0], ["testa", 4.0], ["as", 4.0], ["ad", 3.0], ["mb", 6.0]]:
			p[q[0]] += float(q[1]) * k * sin(f * 12.9898 + hash(q[0]) % 97)
		var g := _gradi(p)
		for path: String in tracce:
			an.track_insert_key(tracce[path], t, g[path])
		an.track_insert_key(quota, t, Vector3(p["x"], p["q"], 0))


func _dolore(t: float) -> float:
	for q: Array in [[1.75, 2.75, 0.15], [2.95, 4.8, 0.7], [5.0, 6.5, 1.0], [7.1, 7.9, 0.5], [7.9, 9.3, 0.9], [9.5, 11.5, 1.2], [11.5, 12.7, 0.9], [14.95, 15.4, 0.8]]:
		if t >= q[0] and t < q[1]:
			return q[2]
	return 0.0


## il braccio da cannone ingombra di piu': lo dice al controllo delle compenetrazioni, che ha i tempi della vecchia mossa
func _dentro(lato: String, t: float, testa: Transform3D, petto: Transform3D) -> float:
	return super(lato, 9.0 if t >= T_CANNONE else 0.0, testa, petto)


func _togli(an: Animation, path: String) -> void:
	var i := an.find_track(NodePath(path), Animation.TYPE_VALUE)
	while i >= 0:
		an.remove_track(i)
		i = an.find_track(NodePath(path), Animation.TYPE_VALUE)


func _rival(an: Animation, path: String, chiavi: Array) -> void:
	_togli(an, path)
	_val(an, path, chiavi)


## un pezzo che spunta: due fotogrammi si', uno no, poi resta
func _spunta(an: Animation, path: String, t: float) -> void:
	_vis(an, path, [[0.0, false], [t, true], [t + 0.09, false], [t + 0.17, true]])


func _pezzi(an: Animation) -> void:
	var sch := TESTA + "/Schegge"
	_vis(an, sch, [[0.0, true]])
	var quando := [1.6, 3.5, 3.62, 3.8, 3.95, 4.05, 4.2, 4.35, 4.45, 4.55]
	for j in 10:
		var t0: float = quando[j]
		var v := [[0.0, false], [t0, true]]
		if j != 6 and j != 8:
			v.append([12.1, false])
		_vis(an, sch + "/S%d" % j, v)
		if j == 0:      # quella che lo ha colpito: cresce sotto le dita
			_rival(an, sch + "/S0:scale", [[0.0, Vector3.ONE * 1.15], [2.88, Vector3.ONE * 1.15], [2.97, Vector3.ONE * 2.1], [3.1, Vector3.ONE * 1.7], [3.5, Vector3.ONE * 1.7]])
		else:
			_rival(an, sch + "/S%d:scale" % j, [[0.0, Vector3.ONE * 0.3], [t0, Vector3.ONE * 0.3], [t0 + 0.1, Vector3.ONE * 1.4], [t0 + 0.25, Vector3.ONE]])
	for q: Array in [[T + "/Rottami", 6.95], [T + "/BraccioD/Rottami", 7.3], [TESTA + "/Rottami", 11.35]]:
		var t1: float = q[1]
		var vis := [[0.0, false], [t1, true]]
		if str(q[0]).begins_with(TESTA):
			vis.append([12.1, false])
		_vis(an, q[0], vis)
		_rival(an, q[0] + ":scale", [[0.0, Vector3.ONE * 0.3], [t1, Vector3.ONE * 0.3], [t1 + 0.12, Vector3.ONE * 1.4], [t1 + 0.3, Vector3.ONE]])
	_spunta(an, "Bacino/CosciaD/Stinco/Cyber", 7.05)
	_spunta(an, "Bacino/CosciaS/Stinco/Cyber", 7.2)
	_spunta(an, AD + "/Cyber", 7.4)
	_spunta(an, B + "/Cyber", 7.6)
	_vis(an, T + "/Cyber", [[0.0, false], [8.75, true]])      # il petto si apre in un colpo solo
	_spunta(an, T + "/Cavi", 9.0)
	_spunta(an, AS + "/Cyber", 9.72)
	# il palo esce dalla schiena in tre strappi
	_vis(an, T + "/Semaforo", [[0.0, false], [4.95, true]])
	var sem := [[0.0, Vector3(-0.1, -1.3, 0.16)], [4.95, Vector3(-0.1, -1.3, 0.16)], [5.05, Vector3(-0.2, -0.65, 0.16)], [5.36, Vector3(-0.2, -0.72, 0.16)], [5.46, Vector3(-0.3, 0.0, 0.16)], [5.7, Vector3(-0.3, -0.06, 0.16)], [5.82, Vector3(-0.44, 0.9, 0.16)], [6.0, Vector3(-0.44, 0.75, 0.16)]]
	_rival(an, T + "/Semaforo:position", sem)
	# la freccia sfarfalla, si spegne quando crolla, e all'ultimo colpo diventa la croce
	var lan := T + "/Semaforo/Lanterne/Accesa"
	_vis(an, lan + "Verde", [[0.0, false], [5.85, true], [5.95, false], [6.1, true], [6.7, false], [6.8, true], [12.96, false], [14.25, true], [14.35, false], [14.5, true], [16.35, false]])
	_vis(an, lan + "Rossa", [[0.0, false], [16.35, true], [16.52, false], [16.6, true]])
	# il bastone si riveste mentre e' in ginocchio
	_spunta(an, SB + "/Innesto", 7.1)
	for i in 8:
		var t2 := 7.12 + i * 0.085
		_vis(an, SB + "/Strisce/S%d" % i, [[0.0, false], [t2, true]])
		_vis(an, SB + "/Legno/L%d" % i, [[0.0, true], [t2, false]])
	for q in ["Uncino", "Punta"]:
		_vis(an, SB + "/Legno/" + q, [[0.0, true], [7.8, false]])
	_vis(an, SB + "/Strisce/Catarifrangente", [[0.0, false], [7.8, true]])
	for q in ["Contrappeso", "Perno"]:
		_vis(an, SB + "/Strisce/" + q, [[0.0, false], [7.1, true]])
	# la mano si gonfia e si allunga, poi resta fra le labbra della bocca del cannone, e viene inghiottita
	_rival(an, AS + "/Mano:scale", [[0.0, Vector3.ONE], [9.4, Vector3.ONE], [9.55, Vector3(1.25, 1.1, 1.25)], [9.7, Vector3(1.05, 1.15, 1.05)], [9.85, Vector3(1.4, 1.3, 1.4)], [10.0, Vector3(1.15, 1.5, 1.15)], [10.4, Vector3(1.2, 1.7, 1.2)], [10.85, Vector3(1.0, 1.9, 1.0)], [11.15, Vector3(0.7, 1.4, 0.7)], [11.3, Vector3.ONE]])
	_vis(an, AS + "/Mano", [[0.0, true], [11.2, false]])
	_vis(an, AS + "/Cannone", [[0.0, false], [T_CANNONE, true]])
	_rival(an, AS + "/Cannone:scale", [[0.0, Vector3(0.6, 0.3, 0.6)], [10.0, Vector3(0.6, 0.3, 0.6)], [10.08, Vector3(1.05, 0.5, 1.05)], [10.3, Vector3(0.8, 0.45, 0.8)], [10.4, Vector3(0.8, 0.45, 0.8)], [10.48, Vector3(1.25, 0.7, 1.25)], [10.7, Vector3(0.9, 0.62, 0.9)],
		[10.84, Vector3(0.9, 0.62, 0.9)], [10.92, Vector3(1.3, 0.95, 1.3)], [11.1, Vector3(0.95, 0.85, 0.95)], [11.18, Vector3(0.95, 0.85, 0.95)], [11.26, Vector3(1.12, 1.25, 1.12)], [11.45, Vector3.ONE]])
	# la faccia nuova spinge via quella vecchia
	_vis(an, TESTA + "/Antica/Monete", [[0.0, true], [11.78, false]])
	_vis(an, TESTA + "/Antica", [[0.0, true], [12.1, false]])
	_vis(an, TESTA + "/Moderna", [[0.0, false], [11.78, true]])
	_rival(an, TESTA + "/Moderna:scale", [[0.0, Vector3(0.6, 0.5, 0.6)], [11.78, Vector3(0.9, 0.86, 0.9)], [12.08, Vector3(0.94, 0.92, 0.94)], [12.16, Vector3(1.14, 1.1, 1.14)], [12.35, Vector3.ONE]])
	_rival(an, TESTA + "/Berretto:position", [[0.0, Vector3(-0.12, 0.76, 0)], [12.05, Vector3(-0.12, 0.76, 0)], [12.16, Vector3(-0.1, 1.12, 0)], [12.35, CAPPELLO]])
	_rival(an, TESTA + "/Moderna/Occhio:rotation_degrees", [[0.0, Vector3(0, 0, 60)], [12.1, Vector3(0, 0, 60)], [12.2, Vector3(0, -34, -10)], [12.35, Vector3(0, 30, 12)], [12.5, Vector3.ZERO], [14.5, Vector3(0, 0, -40)], [14.62, Vector3.ZERO], [DURATA, Vector3.ZERO]])
	# le monete rotolano via
	_applica(an, 11.78)
	var occhi := _xf(root_n.get_node(TESTA)) * Vector3(0.28, 0.47, -0.1)
	for i in 2:
		var nome := "Caduta%d" % i
		_vis(an, nome, [[0.0, false], [11.78, true]])
		_togli(an, nome + ":rotation_degrees")
		_rival(an, nome + ":position", [[0.0, occhi], [11.78, occhi], [11.95, occhi + Vector3(0.5 + i * 0.2, 0.35, -0.3 - i * 0.3)], [12.3, Vector3(occhi.x + 1.0 + i * 0.5, 0.05, -0.6 - i * 0.6)], [12.5, Vector3(occhi.x + 1.25 + i * 0.5, 0.35, -0.7 - i * 0.7)], [12.7, Vector3(occhi.x + 1.4 + i * 0.5, 0.05, -0.8 - i * 0.7)]])
		_val(an, nome + ":rotation_degrees", [[11.78, Vector3.ZERO], [12.7, Vector3(900, 200 * i, 360)]])


func _applica(an: Animation, t: float) -> void:
	for path: String in _gradi(BASE):
		(root_n.get_node(path) as Node3D).rotation_degrees = an.value_track_interpolate(an.find_track(NodePath(path + ":rotation_degrees"), Animation.TYPE_VALUE), t)
	(root_n.get_node("Bacino") as Node3D).position = an.value_track_interpolate(an.find_track(^"Bacino:position", Animation.TYPE_VALUE), t)


## i rottami affiorano sull'asfalto, tremano verso di lui, poi strisciano e gli saltano addosso
func _corre_ferraglia(an: Animation) -> void:
	var volo := {}      # indice -> [parte, arriva, nodo, punto]
	for i in FERRI:
		var arriva: float
		var dove: Array
		if i < 12:
			arriva = 6.95 + i * 0.08
			dove = [[T, Vector3(-0.2, 0.7, -0.4)], ["Bacino/CosciaS/Stinco", Vector3(0.1, -0.3, 0)], [T + "/BraccioD", Vector3(0, -0.8, 0)], [B, Vector3(0.1, 0.3, -0.2)]][i % 4]
		elif i < 16:
			arriva = 8.85 + (i - 12) * 0.12
			dove = [T, Vector3(0.35, 0.6, -0.15)]
		else:
			arriva = 9.8 + (i - 16) * 0.15
			dove = [AS, Vector3(0.1, -0.5 - (i % 3) * 0.3, -0.12)]
		volo[i] = [arriva - 0.75, arriva, dove[0], dove[1]]
	var fine := {}
	var nn := int(DURATA * FPS)
	var pos := {}
	for i in FERRI:
		pos[i] = []
	for f in nn + 1:
		var t := f / FPS
		if t < 4.2 or t > 11.6:
			continue
		_applica(an, t)
		for i in FERRI:
			var ang := i * 2.399 + 0.5
			var r := 2.6 + (i * 7 % 11) * 0.42
			var da := Vector3(cos(ang) * r, 0.1, sin(ang) * r)
			var q: Array = volo[i]
			var meta: Vector3 = _xf(root_n.get_node(q[2])) * (q[3] as Vector3)
			var p := da
			var giro := Vector3(0, i * 71.0, 0)
			if t < q[0]:      # trema e si volta verso di lui
				var k := clampf((t - 4.6) / 2.0, 0.0, 1.0)
				p += Vector3(sin(f * 7.3 + i), absf(sin(f * 3.1 + i * 2.0)) * 1.2, cos(f * 5.7 + i)) * 0.05 * k - da.normalized() * 0.25 * k
				giro += Vector3(sin(f * 4.1 + i) * 14.0, sin(f * 2.3 + i) * 10.0, 0) * k
			elif t < q[1]:
				var u: float = (t - q[0]) / (q[1] - q[0])
				var c := pow(u, 2.2)
				p = (da - da.normalized() * 0.25).lerp(meta, c)
				p.y = lerpf(0.12, meta.y, pow(u, 5.0))      # striscia, e salta alla fine
				giro += Vector3(u * 500.0, 0, u * 700.0)
			else:
				p = meta
				giro += Vector3(500.0, 0, 700.0)
			(pos[i] as Array).append([t, p, giro, t < float(q[1]) + 0.17])
	for i in FERRI:
		var nome := "Ferraglia/F%d" % i
		var spunta := 4.25 + (i * 5 % 13) * 0.06
		_vis(an, nome, [[0.0, false], [spunta, true], [float(volo[i][1]) + 0.17, false]])
		var a := []
		var b := []
		for k: Array in pos[i]:
			a.append([k[0], k[1]])
			b.append([k[0], k[2]])
		_val(an, nome + ":position", a)
		_val(an, nome + ":rotation_degrees", b)


## il lampo di saldatura: un fotogramma pieno, uno spento, uno a meta'
func _salda(an: Animation) -> void:
	var en := [[0.0, 0.0]]
	var po := [[0.0, Vector3(0, 2, 0)]]
	for q: Array in SALDA:
		var t := ceilf(float(q[0]) * FPS) / FPS
		_applica(an, t)
		po.append([t - 0.01, _xf(root_n.get_node(T + str(q[1]))) * (q[2] as Vector3)])
		en.append_array([[t, 2.6], [t + 1.0 / FPS, 0.2], [t + 2.0 / FPS, 1.5], [t + 3.0 / FPS, 0.5], [t + 4.0 / FPS, 0.0]])
	for q: Array in [["Saldatura:light_energy", en], ["Saldatura:position", po]]:
		var tr := _discreta(an, q[0])
		for k: Array in q[1]:
			an.track_insert_key(tr, k[0], k[1])


# ------------------------------------------------------------------ la regia
## [da, a, pezzo, punto, [giro da, a], [distanza da, a], [quota da, a], storta, [fov da, a], di lato]. Il giro e' in gradi
## attorno a lui: 0 = di fronte, 58 = dalla camera del gioco, 150 = alle spalle. Pezzo "" = camera piantata nella scena: [da, a, mira]
func _piani() -> Array:
	return [
		[0.0, 1.6, "", [Vector3(-2.4, 2.9, 12.0), Vector3(-1.9, 3.2, 10.0), Vector3(-1.9, 2.6, 0)], [], [], [], 0.0, [40.0, 38.0]],
		[1.6, 3.3, TESTA, Vector3(0.05, 0.5, 0), [52.0, 44.0], [5.2, 4.0], [0.1, 0.0], 0.0, [30.0, 28.0]],
		[3.3, 4.7, TESTA, Vector3(0.0, 0.1, 0), [26.0, 20.0], [6.4, 5.6], [-1.3, -1.5], 7.0, [36.0, 34.0]],
		[4.7, 6.4, T, Vector3(-0.3, 1.1, 0), [116.0, 128.0], [7.6, 6.6], [-2.4, -2.7], -7.0, [46.0, 46.0]],
		[6.4, 7.8, B, Vector3(0.3, 0.5, 0), [66.0, 60.0], [10.5, 9.0], [0.9, 0.4], 0.0, [42.0, 40.0]],
		[7.8, 9.35, T, Vector3(0.1, 1.0, -0.1), [42.0, 34.0], [6.2, 5.2], [-0.7, -0.7], -5.0, [38.0, 37.0]],
		[9.35, 10.75, AS, Vector3(0, -0.7, 0), [78.0, 66.0], [7.4, 6.0], [0.5, 0.3], 0.0, [38.0, 36.0]],
		[10.75, 11.6, AS, Vector3(0, -0.9, 0), [14.0, 11.0], [6.6, 5.6], [-0.3, -0.35], 6.0, [38.0, 36.0]],
		[11.6, 12.7, TESTA, Vector3(0.0, 0.55, 0), [46.0, 40.0], [5.0, 3.9], [-0.2, -0.1], -4.0, [32.0, 30.0]],
		[12.7, 13.95, B, Vector3(0.6, 0.2, 0), [58.0, 58.0], [11.0, 10.4], [4.2, 4.0], 0.0, [38.0, 38.0]],
		[13.95, 15.35, TESTA, Vector3(0.1, 0.4, 0), [24.0, 14.0], [6.4, 4.4], [-0.3, -0.7], 0.0, [32.0, 31.0]],
		[15.35, DURATA, "", [Vector3(-9.2, 1.5, 2.6), Vector3(-9.6, 1.2, 2.9), Vector3(-1.2, 2.85, -0.35)], [], [], [], 0.0, [41.0, 44.0]],
	]


func _camera(boss: Animation) -> void:
	_regia(boss, "trasforma", _piani(), [[0.0, 0.0], [1.6, 1.0]], SUONI, BOTTI)      # i colori se ne vanno quando la scheggia lo colpisce


## scrive una timeline della regia: camera, bianco e nero (chiavi "bn"), suoni e contraccolpi
func _regia(boss: Animation, nome: String, piani: Array, colori: Array, suoni: Array, botti: Array, verde := []) -> void:
	var scena: Node = (load(CUT) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var lib := (scena.get_node("Regia") as AnimationPlayer).get_animation_library("")
	if not lib.has_animation(nome):
		lib.add_animation(nome, Animation.new())
	var an := lib.get_animation(nome)
	while an.get_track_count() > 0:
		an.remove_track(0)
	for m in an.get_marker_names():
		an.remove_marker(m)
	an.length = boss.length
	var pos := _nuova(an, "Camera:position")
	var rot := _nuova(an, "Camera:rotation_degrees")
	var fov := _nuova(an, "Camera:fov")
	var mondo := Basis(Vector3.UP, PI + 0.55)
	for s: Array in piani:
		for i in 2:
			var t: float = float(s[1]) - 0.01 if i == 1 else float(s[0])
			var da: Vector3
			var mira: Vector3
			if str(s[2]) == "":
				da = s[3][i]
				mira = s[3][2]
			else:
				# la mira e' la media del movimento attorno a quell'istante: la camera accompagna senza inseguire i sussulti
				mira = Vector3.ZERO
				for k in 9:
					_applica(boss, clampf(lerpf(s[0], s[1], ((0.15 if float(s[0]) != 13.95 else 0.45) if i == 0 else 0.85) + (k - 4) * 0.035), float(s[0]) + 0.05, float(s[1]) - 0.05))
					mira += mondo * (_xf(root_n.get_node(str(s[2]))) * (s[3] as Vector3)) / 9.0
				var verso := mondo * (Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(s[4][i]))))
				da = mira + verso * float(s[5][i]) + Vector3(0, s[6][i], 0)
				da.y = maxf(da.y, 0.35)
			var e := Basis.looking_at(mira - da).get_euler()
			an.track_insert_key(pos, t, da)
			an.track_insert_key(rot, t, Vector3(rad_to_deg(e.x), rad_to_deg(e.y), float(s[7])))
			an.track_insert_key(fov, t, float(s[8][i]))
	var bn := _discreta(an, "Filtro/Velo:material:shader_parameter/bn")
	for k: Array in colori:
		an.track_insert_key(bn, k[0], k[1])
	if not verde.is_empty():      # il semaforo
		var tv := _discreta(an, "Filtro/Velo:material:shader_parameter/verde")
		for k: Array in verde:
			an.track_insert_key(tv, k[0], k[1])
	var mv := an.add_track(Animation.TYPE_ANIMATION)
	an.track_set_path(mv, "Casellante/Mosse")
	an.animation_track_insert_key(mv, 0.0, nome)
	for i in suoni.size():
		an.add_marker("suono %s %d" % [suoni[i][1], i], suoni[i][0])
	for i in botti.size():
		an.add_marker("botto %d" % i, botti[i])
	var ps := PackedScene.new()
	ps.pack(scena)
	print("REGIA salvata: ", error_string(ResourceSaver.save(ps, CUT)))
	scena.free()


func _nuova(an: Animation, path: String) -> int:
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, path)
	return tr
