extends SceneTree
## Costruisce i pezzi del "dente di ferro":
##  - in scenes/rampino/cutscene.tscn AGGIUNGE (una volta sola) il colpo sull'incappucciato, che suona di pietra, e il
##    dente che si stacca dal rampino. Il resto della timeline non viene toccato.
##  - scenes/rampino/dente.tscn e rivelazione.tscn: scene nuove, poi modificabili in Godot.
## godot --headless --path . -s res://scripts/rampino_storia_costruisci.gd      (-- --forza rigenera le due scene nuove)

const CUT := "res://scenes/rampino/cutscene.tscn"
const DENTE := "res://scenes/rampino/dente.tscn"
const RIVELA := "res://scenes/rampino/rivelazione.tscn"
const SCENA_SCRIPT := "res://scripts/rampino_scena.gd"


func _init() -> void:
	var forza := OS.get_cmdline_user_args().has("--forza")
	_uncino_scena()
	_atto1()
	if forza or not ResourceLoader.exists(DENTE):
		_dente()
	if forza or not ResourceLoader.exists(RIVELA):
		_rivelazione()
	quit()


func _mat(col: Color, luce := 0.0, metallo := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	m.metallic = metallo
	if luce > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = luce
	return m


func _nodo(padre: Node, figlio: Node, nome: String, radice: Node) -> Node:
	figlio.name = nome
	padre.add_child(figlio)
	figlio.owner = radice
	return figlio


func _luce(padre: Node, nome: String, radice: Node, col: Color, raggio: float, energia: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = raggio
	l.light_energy = energia
	l.position = pos
	return _nodo(padre, l, nome, radice) as OmniLight3D


## una traccia di valori; "a scatti" per le visibilita'
func _traccia(a: Animation, percorso: String, chiavi: Array) -> void:
	var i := a.find_track(NodePath(percorso), Animation.TYPE_VALUE)
	if i < 0:
		i = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(i, NodePath(percorso))
		if chiavi[0][1] is bool:
			a.value_track_set_update_mode(i, Animation.UPDATE_DISCRETE)
	for c in chiavi:
		a.track_insert_key(i, float(c[0]), c[1])


func _suono(a: Animation, quando: float, nome: String) -> void:
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_METHOD:
			a.track_insert_key(i, quando, {"method": &"suono", "args": [nome]})
			return


func _salva(radice: Node, percorso: String) -> void:
	var p := PackedScene.new()
	p.pack(radice)
	print(percorso, " ", error_string(ResourceSaver.save(p, percorso)))


func _atto1() -> void:
	var r: Node3D = (load(CUT) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	if r.has_node("Dente"):
		print("Atto I: colpo e dente ci sono gia'")
		return
	var a: Animation = (r.get_node("Regia") as AnimationPlayer).get_animation("salvataggio")
	var petto := Vector3(0.0, 6.35, 3.6)
	var vecchio: Node3D = r.get_node("Uncino")
	var posto_uncino := vecchio.transform
	var ordine := vecchio.get_index()
	r.remove_child(vecchio)
	vecchio.free()
	var nuovo: Node3D = (load(RampinoUncino.SCENA) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	nuovo.transform = posto_uncino
	_nodo(r, nuovo, "Uncino", r)
	r.move_child(nuovo, ordine)

	# l'accetta lanciata dalla mischia
	var sasso := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.22, 0.08)
	sasso.mesh = bm
	sasso.material_override = _mat(Color(0.55, 0.57, 0.6), 0.25, 0.6)
	sasso.visible = false
	_nodo(r, sasso, "Accetta", r)
	_traccia(a, "Accetta:visible", [[0.0, false], [5.9, true], [6.95, false]])
	_traccia(a, "Accetta:position", [[5.9, Vector3(-1.2, 1.6, 5.0)], [6.14, Vector3(-0.65, 4.9, 4.3)], [6.35, petto], [6.6, Vector3(0.7, 6.0, 4.3)], [6.95, Vector3(1.3, 3.6, 4.9)]])
	_traccia(a, "Accetta:rotation", [[5.9, Vector3.ZERO], [6.35, Vector3(0, 0.5, 11.0)], [6.95, Vector3(2.0, 1.0, 15.0)]])

	# schegge di pietra: non e' sangue
	var schegge := Node3D.new()
	schegge.visible = false
	_nodo(r, schegge, "Schegge", r)
	_traccia(a, "Schegge:visible", [[0.0, false], [6.35, true], [7.0, false]])
	var vie := [Vector3(-0.8, 0.5, 0.3), Vector3(-0.4, 0.8, 0.5), Vector3(0.1, 0.9, 0.2), Vector3(0.6, 0.6, 0.6), Vector3(0.9, 0.2, 0.2), Vector3(-0.6, 0.1, 0.7), Vector3(0.3, 0.4, 0.9)]
	for k in vie.size():
		var s := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3.ONE * (0.09 + 0.02 * float(k % 3))
		s.mesh = c
		s.material_override = _mat(Color(0.62, 0.64, 0.68), 0.35)
		s.position = petto
		_nodo(schegge, s, "Scheggia%d" % k, r)
		var via: Vector3 = vie[k]
		_traccia(a, "Schegge/Scheggia%d:position" % k, [[6.35, petto], [6.6, petto + via], [7.0, petto + via * 1.3 + Vector3(0, -1.6, 0)]])
		_traccia(a, "Schegge/Scheggia%d:rotation" % k, [[6.35, Vector3.ZERO], [7.0, via * 9.0]])
	_luce(r, "LucePietra", r, Color(0.8, 0.86, 1.0), 3.5, 0.0, petto + Vector3(0, 0, 0.5))
	_traccia(a, "LucePietra:light_energy", [[0.0, 0.0], [6.33, 0.0], [6.37, 6.0], [6.75, 0.0]])
	# il colpo lo sposta appena: non cade, non grida
	_traccia(a, "Figura:position", [[6.35, Vector3(0, 5.4, 3.4)], [6.45, Vector3(0, 5.4, 3.12)], [6.95, Vector3(0, 5.4, 3.4)]])
	_suono(a, 6.35, "urto_pietra")

	# il dente: si stacca dall'uncino quando aggancia, cade ai piedi di Kilgore e resta a brillare
	var primo: MeshInstance3D = r.get_node("Uncino/Dente0")
	var dente := MeshInstance3D.new()
	dente.mesh = primo.mesh
	dente.material_override = _mat(Color(0.8, 0.82, 0.86), 0.9, 0.7)
	dente.visible = false
	dente.scale = Vector3.ONE * 2.0
	_nodo(r, dente, "Dente", r)
	_luce(dente, "Luccichio", r, Color(0.75, 0.85, 1.0), 0.7, 1.4, Vector3.ZERO)
	_traccia(a, "Dente:visible", [[0.0, false], [8.22, true]])
	_traccia(a, "Dente:position", [[8.22, Vector3(0.1, 1.5, 6.15)], [8.5, Vector3(0.55, 1.9, 6.35)], [8.95, Vector3(0.85, 0.08, 6.6)]])
	_traccia(a, "Dente:rotation", [[8.22, Vector3.ZERO], [8.95, Vector3(9.0, 4.0, 7.85)]])
	_traccia(a, "Uncino/Dente0:visible", [[0.0, true], [8.22, false]])
	_traccia(a, "Uncino/Scheggia0:visible", [[0.0, false], [8.22, true]])
	_suono(a, 8.32, "hit")
	_stacco_dente(r, a)
	_salva(r, CUT)


## il rampino scheggiato dal Barone e il dente tenuto in tasca: combaciano
func _dente() -> void:
	var r := Node3D.new()
	r.name = "Dente"
	r.set_script(load(SCENA_SCRIPT))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.015, 0.018, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.3, 0.36, 0.55)
	e.ambient_light_energy = 0.5
	e.glow_enabled = true
	env.environment = e
	_nodo(r, env, "Ambiente", r)
	var uncino: Node3D = (load(RampinoUncino.SCENA) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	uncino.position = Vector3(0, -0.15, 0)
	uncino.scale = Vector3.ONE / RampinoUncino.K
	_nodo(r, uncino, "Uncino", r)
	r.set_editable_instance(uncino, true)
	var primo: MeshInstance3D = uncino.get_node("Dente0")
	primo.visible = false
	(uncino.get_node("Scheggia0") as Node3D).visible = true
	var posto: Transform3D = primo.transform
	var tasca := MeshInstance3D.new()
	tasca.mesh = primo.mesh
	tasca.material_override = _mat(Color(0.82, 0.86, 0.95), 0.35, 0.6)
	tasca.transform = posto
	tasca.position = Vector3(0.5, -0.2, 0.25)
	_nodo(uncino, tasca, "DenteTasca", r)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.current = true
	_nodo(r, cam, "Camera", r)
	cam.look_at_from_position(Vector3(0.3, 0.42, 1.35), Vector3(0.08, 0.16, 0.0))
	_luce(r, "Chiave", r, Color(1.0, 0.72, 0.42), 3.0, 2.2, Vector3(-0.8, 0.6, 0.7))
	_luce(r, "Controluce", r, Color(0.45, 0.6, 1.0), 3.0, 3.0, Vector3(0.7, 0.5, -0.6))
	_luce(r, "Lampo", r, Color(0.85, 0.92, 1.0), 1.6, 0.0, Vector3(0, -0.15, 0) + posto.origin / RampinoUncino.K + Vector3(0, 0, 0.3))
	var a := Animation.new()
	a.length = 6.5
	_traccia(a, "Uncino:rotation", [[0.0, Vector3(0, -0.9, 0.15)], [4.2, Vector3(0, 0.0, 0.0)], [6.5, Vector3(0, 0.25, 0.0)]])
	_traccia(a, "Uncino/DenteTasca:position", [[0.0, Vector3(0.5, -0.3, 0.25)], [1.4, Vector3(0.5, -0.3, 0.25)], [2.6, Vector3(0.4, 0.3, 0.15)], [3.7, posto.origin + Vector3(0.1, 0.0, 0.0)], [4.0, posto.origin + Vector3(0.1, 0.0, 0.0)], [4.2, posto.origin]])
	_traccia(a, "Uncino/DenteTasca:rotation", [[1.4, posto.basis.get_euler() + Vector3(2.0, 5.0, 1.0)], [3.7, posto.basis.get_euler()]])
	_traccia(a, "Lampo:light_energy", [[0.0, 0.0], [4.18, 0.0], [4.26, 1.6], [5.0, 0.2]])
	_dissolvenze(r, a)
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, NodePath("."))
	a.track_insert_key(t, 4.2, {"method": &"suono", "args": ["urto_pietra"]})
	_regia(r, a)
	_salva(r, DENTE)


## sul tetto e' finita: si abbassa il cappuccio, ed e' Kilgore
func _rivelazione() -> void:
	var r := Node3D.new()
	r.name = "Rivelazione"
	r.set_script(load(SCENA_SCRIPT))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.4, 0.62)
	e.ambient_light_energy = 0.6
	e.glow_enabled = true
	env.environment = e
	_nodo(r, env, "Ambiente", r)
	var luna := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	luna.mesh = sm
	luna.material_override = _mat(Color(0.6, 0.68, 0.85), 0.8)
	luna.position = Vector3(-1.9, 2.1, -6.0)
	_nodo(r, luna, "Luna", r)
	var figura: Node3D = (load("res://scenes/personaggi/monaco.tscn") as PackedScene).instantiate()
	figura.name = "Figura"
	r.add_child(figura)
	figura.owner = r
	r.set_editable_instance(figura, true)
	var eroe: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	var testa: Node3D = eroe.get_node("Verso/Corpo/Testa")
	var volto := Node3D.new()
	volto.position = Vector3(0.0, 0.99, 0.0)
	volto.scale = Vector3.ONE * 0.62
	volto.visible = false
	_nodo(r, volto, "Volto", r)
	for p in testa.get_children():
		var c: Node = p.duplicate()
		volto.add_child(c)
		c.owner = r
	eroe.free()
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.current = true
	_nodo(r, cam, "Camera", r)
	cam.look_at_from_position(Vector3(1.25, 1.42, 2.1), Vector3(0.02, 1.05, 0.0))
	_luce(r, "Calda", r, Color(1.0, 0.75, 0.45), 2.6, 0.9, Vector3(-0.8, 1.0, 0.9))
	_luce(r, "Controluce", r, Color(0.45, 0.6, 1.0), 3.0, 2.6, Vector3(0.8, 1.7, -0.7))
	var a := Animation.new()
	a.length = 7.0
	var corpo := "Figura/Verso/Corpo/"
	_traccia(a, corpo + "Braccio_dx:rotation", [[0.0, Vector3.ZERO], [1.2, Vector3.ZERO], [2.3, Vector3(-2.3, 0, -0.25)], [2.5, Vector3(-2.3, 0, -0.25)], [3.5, Vector3(-0.9, 0, 0.1)], [4.4, Vector3.ZERO]])
	_traccia(a, corpo + "Braccio_sx:rotation", [[0.0, Vector3.ZERO], [1.4, Vector3.ZERO], [2.4, Vector3(-1.7, 0, 0.2)], [3.5, Vector3(-0.6, 0, 0)], [4.4, Vector3.ZERO]])
	# il cappuccio scivola indietro, sulle spalle
	_traccia(a, corpo + "Testa:position", [[2.5, Vector3(0.01, 0.47, 0.0)], [3.5, Vector3(0.01, 0.36, -0.25)]])
	_traccia(a, corpo + "Testa:rotation", [[2.5, Vector3.ZERO], [3.5, Vector3(-1.05, 0, 0)]])
	for n in ["Nero_1", "Nero_2", "Nero_3"]:
		_traccia(a, corpo + "Testa/%s:visible" % n, [[0.0, true], [2.5, false]])
	_traccia(a, "Volto:visible", [[0.0, false], [2.5, true]])
	_traccia(a, "Volto:rotation", [[0.0, Vector3(0.3, 0, 0)], [4.2, Vector3(0.3, 0, 0)], [5.2, Vector3(0.0, 0.5, 0)]])
	_traccia(a, "Camera:fov", [[0.0, 38.0], [2.4, 35.0], [7.0, 27.0]])
	_dissolvenze(r, a)
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, NodePath("."))
	a.track_insert_key(t, 2.5, {"method": &"suono", "args": ["swing"]})
	a.track_insert_key(t, 5.0, {"method": &"suono", "args": ["time_open"]})
	_regia(r, a)
	_salva(r, RIVELA)


func _dissolvenze(r: Node, a: Animation) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	_nodo(r, cl, "Schermo", r)
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nodo(cl, nero, "Nero", r)
	_traccia(a, "Schermo/Nero:modulate", [[0.0, Color(1, 1, 1, 1)], [0.6, Color(1, 1, 1, 0)], [a.length - 0.7, Color(1, 1, 1, 0)], [a.length, Color(1, 1, 1, 1)]])


func _regia(r: Node, a: Animation) -> void:
	var p := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	lib.add_animation("scena", a)
	p.add_animation_library("", lib)
	_nodo(r, p, "Regia", r)


func _cono(raggio: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = raggio
	c.top_radius = 0.0
	c.height = alto
	c.radial_segments = 6
	return c


## mezzo secondo a terra, sul dente che cade: e' quello che Kilgore raccogliera'
func _stacco_dente(r: Node3D, a: Animation) -> void:
	var qui := Vector3(2.25, 0.95, 8.1)
	var guarda := Basis.looking_at(Vector3(0.82, 0.2, 6.58) - qui).get_euler()
	var valori := {"Camera:position": qui, "Camera:rotation": guarda, "Camera:fov": 36.0}
	for p in valori:
		var i := a.find_track(NodePath(p), Animation.TYPE_VALUE)
		var prima: Variant = a.value_track_interpolate(i, 8.54)
		a.track_insert_key(i, 8.54, prima)
		a.track_insert_key(i, 8.55, valori[p])
		a.track_insert_key(i, 9.09, valori[p])


## il rampino in una scena sua, dai pezzi di rampino_uncino.gd
func _uncino_scena() -> void:
	var r := Node3D.new()
	r.name = "Uncino"
	var m := _mat(RampinoUncino.COLORE, 0.0, 0.6)
	m.emission_enabled = true
	m.emission = Color(0.09, 0.11, 0.16)
	for p in RampinoUncino.pezzi():
		var mi := MeshInstance3D.new()
		var da: Vector3 = p[1]
		var a: Vector3 = p[2]
		var c := CylinderMesh.new()
		c.bottom_radius = p[3]
		c.top_radius = p[4]
		c.height = da.distance_to(a) * (1.06 if float(p[4]) > 0.0 else 1.0)
		c.radial_segments = 6
		mi.mesh = c
		mi.material_override = m
		mi.transform = RampinoUncino.verso(da, a)
		mi.visible = str(p[0]) != "Scheggia0"
		_nodo(r, mi, str(p[0]), r)
	_salva(r, RampinoUncino.SCENA)
