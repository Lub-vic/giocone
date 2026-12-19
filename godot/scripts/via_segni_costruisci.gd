extends SceneTree
## Scrive i segni del futuro lungo la Via della Cenere (Atto III): scenes/scorrimento/segno_<nome>.tscn. Una volta
## sola, poi si ritoccano nell'editor (-- --forza per rifarli). Ogni scena e' DRITTA come l'autostrada del Casellante:
## x avanti lungo la via, z verso la camera, i pannelli guardano +z. Li posa via_segni.gd, dietro la strada.
## Lancio: Godot --headless --path godot -s res://scripts/via_segni_costruisci.gd [-- --forza]

const OUT := "res://scenes/scorrimento/segno_%s.tscn"
const PIETRA := Color(0.23, 0.22, 0.20)
const PIETRA_2 := Color(0.17, 0.16, 0.15)
const FERRO := Color(0.13, 0.14, 0.16)
const RUGGINE := Color(0.22, 0.12, 0.07)
const LAMIERA := Color(0.30, 0.31, 0.34)
const BIANCO := Color(0.46, 0.46, 0.43)            # bianco sporco: nel mondo cupo il bianco pieno brilla troppo
const NERO := Color(0.05, 0.05, 0.06)
const ROSSO := Color(0.42, 0.07, 0.06)
const ARANCIO := Color(0.50, 0.20, 0.07)
const BLU := Color(0.07, 0.12, 0.24)
const AMBRA := Color(1.0, 0.55, 0.15, 0.35)        # alpha < 1: luce propria (catarifrangenti)
const MAGENTA := Color(1.0, 0.14, 0.72, 0.35)


func _b(o: W3DBuilder, pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	o.box(Transform3D(Basis.from_euler(rot), pos), size, col, 0.05, 8)


func _scrivi(nome: String, pezzi: Array) -> void:
	var path := OUT % nome
	if ResourceLoader.exists(path):
		if not OS.get_cmdline_user_args().has("--forza"):
			print("SEGNI %s esiste gia': non lo tocco (-- --forza per rifarlo)" % nome)
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var scena := Node3D.new()
	scena.name = "Segno_" + nome.capitalize().replace(" ", "")
	root.add_child(scena)
	for q: Array in pezzi:
		var mi := MeshInstance3D.new()
		mi.name = str(q[0])
		mi.mesh = (q[1] as W3DBuilder).mesh()
		mi.set_meta("mat", "stand")
		scena.add_child(mi)
	print(SceneBake.save(scena, path))
	scena.free()


func _initialize() -> void:
	# la pietra miliare: antica, ma qualcuno le ha messo una fascia catarifrangente
	var o := W3DBuilder.new()
	_b(o, Vector3(0, 0.38, 0), Vector3(0.52, 0.82, 0.30), PIETRA)
	_b(o, Vector3(0, 0.84, 0), Vector3(0.40, 0.14, 0.26), PIETRA)
	_b(o, Vector3(0, 0.95, 0), Vector3(0.24, 0.08, 0.22), PIETRA_2)
	_b(o, Vector3(0, 0.06, 0), Vector3(0.66, 0.14, 0.40), PIETRA_2)
	_b(o, Vector3(0, 0.62, 0.155), Vector3(0.50, 0.10, 0.02), BIANCO)
	_b(o, Vector3(0, 0.52, 0.155), Vector3(0.50, 0.08, 0.02), ROSSO)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0.14, 0.62, 0.17)), Vector3(0.09, 0.06, 0.02), AMBRA, 0.02, 4)
	_scrivi("miliare", [["Pietra", o]])

	# il paletto segnavia, storto, mezzo affondato nella cenere
	var p := W3DBuilder.new()
	_b(p, Vector3(0, 0.50, 0), Vector3(0.13, 1.0, 0.13), BIANCO, Vector3(0, 0, 0.16))
	_b(p, Vector3(0.13, 0.80, 0), Vector3(0.14, 0.22, 0.14), NERO, Vector3(0, 0, 0.16))
	p.box(Transform3D(Basis.from_euler(Vector3(0, 0, 0.16)), Vector3(0.12, 0.76, 0.075)), Vector3(0.06, 0.11, 0.02), AMBRA, 0.02, 4)
	_b(p, Vector3(0.02, 0.03, 0), Vector3(0.34, 0.08, 0.26), PIETRA_2)
	_scrivi("paletto", [["Paletto", p]])

	# il birillo: plastica sbiadita in mezzo a un mondo di pietra
	var c := W3DBuilder.new()
	_b(c, Vector3(0, 0.03, 0), Vector3(0.46, 0.06, 0.46), NERO)
	# cono intero, poi la fascia bianca appena piu' larga a meta' altezza
	c.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), 0.19, 0.03, 0.66, 10, ARANCIO, 0.05)
	c.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.33, 0)), 0.132, 0.102, 0.12, 10, BIANCO, 0.04, false)
	_scrivi("birillo", [["Birillo", c]])

	# un tratto di guard rail spuntato da terra, piegato a un capo
	var g := W3DBuilder.new()
	for x: float in [-1.2, 0.0, 1.2]:
		_b(g, Vector3(x, 0.38, -0.1), Vector3(0.10, 0.76, 0.10), FERRO)
	_b(g, Vector3(-0.3, 0.62, 0.0), Vector3(2.6, 0.26, 0.06), LAMIERA)
	_b(g, Vector3(-0.3, 0.62, 0.035), Vector3(2.6, 0.06, 0.02), FERRO)
	_b(g, Vector3(1.45, 0.52, 0.12), Vector3(0.9, 0.26, 0.06), LAMIERA, Vector3(0, -0.55, -0.32))
	_scrivi("guardrail", [["GuardRail", g]])

	# il cartello autostradale arrugginito: una freccia che indica avanti, verso il casello
	var s := W3DBuilder.new()
	for x2: float in [-0.75, 0.75]:
		_b(s, Vector3(x2, 1.25, -0.06), Vector3(0.10, 2.5, 0.10), RUGGINE)
	var storto := Vector3(0, 0, -0.07)
	_b(s, Vector3(0, 2.25, 0), Vector3(2.1, 1.05, 0.06), BLU, storto)
	_b(s, Vector3(0, 2.72, 0.035), Vector3(1.96, 0.05, 0.02), BIANCO, storto)
	_b(s, Vector3(0, 1.78, 0.035), Vector3(1.96, 0.05, 0.02), BIANCO, storto)
	_b(s, Vector3(-0.12, 2.25, 0.04), Vector3(1.1, 0.12, 0.02), BIANCO, storto)
	# la punta: le due aste si chiudono verso destra (avanti, verso il casello)
	for su: float in [1.0, -1.0]:
		_b(s, Vector3(0.30, 2.25 + su * 0.13, 0.04), Vector3(0.44, 0.12, 0.02), BIANCO, Vector3(0, 0, -0.07 - su * 0.75))
	_b(s, Vector3(0.98, 1.80, 0.05), Vector3(0.22, 0.16, 0.04), RUGGINE, Vector3(0.5, 0, 0.3))      # l'angolo piegato
	_scrivi("cartello", [["Cartello", s]])

	# il segnale di corsia: una X al neon, la sola luce del futuro prima del casello
	var x3 := W3DBuilder.new()
	_b(x3, Vector3(0, 1.4, -0.05), Vector3(0.14, 2.8, 0.14), FERRO)
	_b(x3, Vector3(0, 2.95, 0), Vector3(0.9, 0.9, 0.24), NERO)
	_b(x3, Vector3(0, 2.95, 0.10), Vector3(0.78, 0.78, 0.04), FERRO)
	for a2: float in [0.785, -0.785]:
		x3.box(Transform3D(Basis.from_euler(Vector3(0, 0, a2)), Vector3(0, 2.95, 0.13)), Vector3(0.80, 0.08, 0.02), MAGENTA, 0.02, 4)
	_scrivi("corsia", [["Corsia", x3]])
	quit()
