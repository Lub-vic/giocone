extends SceneTree
## Scrive UNA VOLTA la scena del prototipo «La voce eri tu» (scenes/aree/voce.tscn): due corridoi paralleli divisi da una
## fila di sbarre. Poi comanda la scena: arredi, torce e punti si spostano in Godot. Se c'e' gia' non la tocca (-- rifai).
##   Godot --headless --path godot --script res://scripts/voce_costruisci.gd [-- rifai]
## La logica (registrazione, ritorno, secondo giro) sta in voce.gd, che legge il nodo Voce.

const FILE := "res://scenes/aree/voce.tscn"
const SOPRA := Rect2i(10, 12, 36, 7)       # il corridoio di chi viene registrato
const SOTTO := Rect2i(10, 19, 36, 7)       # la fila delle sbarre (y 19) e il corridoio accanto
const CALDA := Color(1.0, 0.56, 0.26)
const FREDDA := Color(0.42, 0.55, 0.85)

## tipo, x, z, giro (gradi), luce delle torce [forza, colore]
const ARREDI := [
	["torch", 11.0, 12.95, 0, [3.0, CALDA]], ["torch", 15.6, 12.95, 0, [3.2, CALDA]], ["torch", 21.0, 12.95, 0, [3.8, CALDA]], ["torch", 27.5, 12.95, 0, [3.8, CALDA]],
	["torch", 34.5, 12.95, 0, [4.0, CALDA]], ["torch", 39.0, 12.95, 0, [4.0, CALDA]], ["torch", 44.5, 12.95, 0, [4.0, CALDA]],
	["torch", 21.5, 23.6, 180, [2.4, FREDDA]], ["torch", 33.0, 23.6, 180, [2.4, FREDDA]],
	["muro_cella", 31.5, 13.5, 90], ["muro_cella", 31.5, 17.5, 90],
	["paglia_marcia", 12.4, 15.2, 0], ["paglia_marcia", 11.6, 17.6, 40], ["branda", 11.6, 13.0, 0], ["secchio", 15.5, 13.2, 0], ["pozza_acqua", 14.6, 17.4, 0],
	["ceppi_muro", 24.5, 12.3, 0], ["scheletro_incatenato", 30.0, 12.3, 0], ["paglia_marcia", 22.0, 17.6, 0], ["grata_scolo", 25.0, 15.6, 0],
	["ceppi_muro", 36.8, 12.3, 0], ["scheletro_incatenato", 42.0, 12.3, 0], ["pozza_acqua", 40.0, 17.4, 0],
	["paglia_marcia", 12.6, 21.9, 0], ["pozza_acqua", 20.5, 22.6, 0], ["grata_scolo", 29.0, 22.0, 0], ["paglia_marcia", 37.0, 22.8, 60], ["secchio", 15.4, 23.0, 0],
]
## k, nome, x, z
const PUNTI := [
	["risveglio", "Risveglio", 12.4, 15.2], ["ombra", "RisveglioAccanto", 15.4, 22.0], ["leva", "Leva", 17.5, 20.0],
	["guardia", "Guardia", 27.0, 15.5], ["carceriere", "Carceriere", 43.0, 15.5], ["porta", "PortaCella", 17.5, 15.5], ["porta", "PortaSala", 31.5, 15.5],
	["rompe", "Barile1", 19.0, 13.0], ["rompe", "Cassa1", 20.0, 17.0], ["rompe", "Barile2", 28.0, 17.0], ["rompe", "Cassa2", 34.0, 13.0], ["rompe", "Barile3", 38.0, 17.0],
]

var radice: Node3D


func _init() -> void:
	if ResourceLoader.exists(FILE) and not OS.get_cmdline_user_args().has("rifai"):
		print("VOCE: la scena c'e' gia', non la tocco")
		quit()
		return
	radice = Node3D.new()
	radice.name = "Area"
	radice.set_script(load("res://scripts/vista_area.gd"))
	var d0 := (load("res://scenes/aree/d0.tscn") as PackedScene).instantiate()
	for k in d0.get_meta_list():
		if str(k).begins_with("look_"):      # la stessa pietra e la stessa luce delle Celle
			radice.set_meta(k, d0.get_meta(k))
	d0.free()
	var stanze: Array[Rect2i] = [SOPRA, SOTTO]
	var temi: Array[int] = [0, 0]
	# due corridoi larghi: con la luce delle Celle Kilgore non si leggeva
	radice.set_meta("look_luce_eroe", 1.5)
	radice.set_meta("look_luce_ambiente", 0.8)
	var meta := {"nota": "PROTOTIPO «La voce eri tu» (voce.gd). Voce = punti della storia (meta k). La fila di sbarre fra i due corridoi la mette voce.gd lungo z = 19.5.",
		"mw": 60, "mh": 40, "rooms": stanze, "themes": temi, "temi": temi, "exit_cell": Vector2i.ZERO, "boss_kind": "", "boss_pos": Vector2.ZERO, "boss_tint": Color.WHITE, "camp_locks": []}
	for k: String in meta:
		radice.set_meta(k, meta[k])
	var gm := GridMap.new()
	gm.name = "Pianta"
	gm.mesh_library = load("res://scenes/aree/pianta3d.tres") as MeshLibrary
	gm.cell_size = Vector3.ONE
	gm.cell_center_x = false
	gm.cell_center_y = false
	gm.cell_center_z = false
	radice.add_child(gm)
	gm.owner = radice
	for q: Rect2i in stanze:
		for y in range(q.position.y, q.end.y):
			for x in range(q.position.x, q.end.x):
				gm.set_cell_item(Vector3i(x, 0, y), 0)
	for g in ["Torce", "Oggetti", "Nemici"]:
		_gruppo(g)
	var arr := _gruppo("Arredi3D")
	var i := 0
	for a: Array in ARREDI:
		i += 1
		var m := _punto(arr, a[0], a[1], a[2], {"k": "dec:" + str(a[0]), "st": str(1000 + i * 77), "os": "777"})
		m.rotation.y = deg_to_rad(float(a[3]))
		if a.size() > 4:
			m.set_meta("en", a[4][0])
			m.set_meta("col", a[4][1])
	var voce := _gruppo("Voce")
	for p: Array in PUNTI:
		_punto(voce, p[1], p[2], p[3], {"k": p[0], "nome": p[1]})
	var ps := PackedScene.new()
	ps.pack(radice)
	print("VOCE scritta ", error_string(ResourceSaver.save(ps, FILE)))
	radice.free()
	quit()


func _gruppo(nome: String) -> Node3D:
	var g := Node3D.new()
	g.name = nome
	radice.add_child(g)
	g.owner = radice
	return g


func _punto(g: Node3D, nome: String, x: float, z: float, meta: Dictionary) -> Marker3D:
	var m := Marker3D.new()
	m.name = nome
	m.position = Vector3(x, 0, z)
	m.gizmo_extents = 0.4
	for k: String in meta:
		m.set_meta(k, meta[k])
	g.add_child(m, true)
	m.owner = radice
	return m
