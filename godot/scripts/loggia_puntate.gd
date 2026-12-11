extends SceneTree
## LE SEI PUNTATE DEL TELEVISORE (al posto dei messaggi nel sonno): ritaglia la regia intera ("entrata") di
## scenes/loggia/cutscene.tscn in sei animazioni "puntata_1".."puntata_6", che poi si modificano in Godot.
## Rilanciarlo rifa' le sei puntate (e cancella i ritocchi fatti a quelle; "entrata" non la tocca):
##   Godot --headless --path godot --script res://scripts/loggia_puntate.gd

const SCENA := "res://scenes/loggia/cutscene.tscn"
const STANZA_Y := "Stanza"

var scene: Node
var madre: Animation
var salto := 17.0


func _initialize() -> void:
	scene = (load(SCENA) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var regia := scene.get_node("Regia") as AnimationPlayer
	madre = regia.get_animation("entrata")
	var lib := regia.get_animation_library("")
	_casa()
	var o := (scene.get_node("Stanza") as Node3D).position
	# [segmenti della regia intera, chi si vede nella stanza (kilgore, omino), camera nella stanza, in casa]
	# nelle inquadrature proprie: [da, a (secondi dall'ingresso nella stanza), p0, mira0, fov0, p1, mira1, fov1]
	var tenda := [[0.0, 3.4, o + Vector3(-5.6, 1.5, -5.4), o + Vector3(-7.9, 1.4, -6.6), 34.0, o + Vector3(-6.0, 1.3, -5.2), o + Vector3(-7.9, 1.2, -6.0), 28.0]]
	var vuota := [[0.0, 3.8, o + Vector3(0.4, 2.1, 0.4), o + Vector3(1.3, 0.2, -3.8), 46.0, o + Vector3(1.0, 1.6, -1.4), o + Vector3(1.6, 0.5, -4.0), 38.0]]
	var balla := [[0.0, 9.0, o + Vector3(0.4, 1.0, 0.2), o + Vector3(0.6, 0.8, -4.6), 40.0, o + Vector3(0.6, 0.9, -1.2), o + Vector3(0.5, 0.75, -4.2), 36.0]]
	var spalle := [[0.0, 7.0, o + Vector3(-3.6, 1.7, -6.6), o + Vector3(-1.0, 0.9, -3.0), 40.0, o + Vector3(-2.7, 1.55, -5.7), o + Vector3(-1.2, 0.9, -3.2), 34.0]]
	var lui := [[0.0, 7.9, o + Vector3(-0.1, 1.15, -1.4), o + Vector3(-1.6, 0.85, -4.0), 38.0, o + Vector3(-0.8, 1.05, -2.5), o + Vector3(-1.6, 0.95, -4.0), 30.0]]
	# [segmenti della regia intera, Kilgore, omino, camera nella stanza, in casa, luce in piu' (posto, colore, forza)]
	var puntate := [
		[[[0.0, 9.0]], false, false, [], false, []],                                           # solo disturbo
		[[[10.5, salto + 0.2], [salto + 3.0, salto + 6.4]], false, false, tenda, false,       # un lembo di tenda
				[o + Vector3(-6.4, 2.4, -5.2), Color("ff5a40"), 2.2]],
		[[[12.5, salto + 0.2], [salto + 0.2, 24.0]], false, false, vuota, false,               # il pavimento e la poltrona vuota
				[o + Vector3(0.6, 2.2, -2.4), Color("ffb890"), 1.6]],
		[[[13.5, salto + 0.2], [24.0, 33.0]], false, true, balla, false, []],                  # l'omino che balla
		[[[13.5, salto + 0.2], [24.0, 31.0]], true, false, spalle, false,                      # qualcuno in poltrona, di spalle
				[o + Vector3(-0.2, 2.0, -3.0), Color("ff7050"), 1.2]],
		[[[12.0, salto + 0.2], [33.0, madre.length]], true, true, lui, true,                   # e' Kilgore, e l'omino guarda in camera
				[o + Vector3(-0.4, 1.7, -2.6), Color("ffc8a0"), 1.3]],
	]
	for i in puntate.size():
		var p: Array = puntate[i]
		var nome := "puntata_%d" % (i + 1)
		if lib.has_animation(nome):
			lib.remove_animation(nome)
		var a := _ritaglia(p[0], p[1], p[2], p[3], p[4])
		_luce_in_piu(a, i + 1, p[5], p[0][0][1] - p[0][0][0])
		lib.add_animation(nome, a)
		print("LOGGIA ", nome, " ", snappedf(lib.get_animation(nome).length, 0.1), " s")
	var ps := PackedScene.new()
	ps.pack(scene)
	print("LOGGIA salvata ", error_string(ResourceSaver.save(ps, SCENA)))
	quit()


func _ritaglia(segmenti: Array, kilgore: bool, omino: bool, cam: Array, casa: bool) -> Animation:
	var a := Animation.new()
	var lunga := 0.0
	for s: Array in segmenti:
		lunga += s[1] - s[0]
	a.length = lunga
	for t in madre.get_track_count():
		var tipo := madre.track_get_type(t)
		var n := a.add_track(tipo)
		a.track_set_path(n, madre.track_get_path(t))
		if tipo == Animation.TYPE_VALUE:
			a.value_track_set_update_mode(n, madre.value_track_get_update_mode(t))
			a.track_set_interpolation_type(n, madre.track_get_interpolation_type(t))
		var da := 0.0
		for s: Array in segmenti:
			var inizio: float = s[0]
			var fine: float = minf(s[1], madre.length)
			if tipo == Animation.TYPE_VALUE:
				a.track_insert_key(n, da, madre.value_track_interpolate(t, inizio))
				a.track_insert_key(n, da + fine - inizio - 0.002, madre.value_track_interpolate(t, fine - 0.002))
			for k in madre.track_get_key_count(t):
				var kt := madre.track_get_key_time(t, k)
				if kt > inizio + 0.001 and kt < fine - 0.003 or (tipo == Animation.TYPE_METHOD and kt >= inizio and kt < fine):
					a.track_insert_key(n, da + kt - inizio, madre.track_get_key_value(t, k))
			da += fine - inizio
	_fissa(a, "Stanza/Kilgore:visible", [[0.0, kilgore]])
	var stanza_da: float = segmenti[0][1] - segmenti[0][0] - 0.2
	_fissa(a, "Stanza/Omino:visible", [[0.0, false], [stanza_da, omino]] if omino else [[0.0, false]])
	_fissa(a, "Casa:visible", [[0.0, casa], [stanza_da, false]] if casa else [[0.0, false]])
	if not cam.is_empty():      # nella stanza la camera di questa puntata
		var da2: float = segmenti[0][1] - segmenti[0][0]
		for riga: Array in [["Camera:position", 0], ["Camera:rotation", 1], ["Camera:fov", 2]]:
			var tr := a.find_track(NodePath(riga[0]), Animation.TYPE_VALUE)
			for c: Array in cam:
				var t0: float = da2 + c[0]
				var t1: float = minf(da2 + c[1], lunga - 0.002)
				_via(a, tr, t0 - 0.001, t1 + 0.001)
				var v0: Variant = c[2] if riga[1] == 0 else (_verso(c[2], c[3]) if riga[1] == 1 else c[4])
				var v1: Variant = c[5] if riga[1] == 0 else (_verso(c[5], c[6]) if riga[1] == 1 else c[7])
				a.track_insert_key(tr, t0, v0)
				a.track_insert_key(tr, t1, v1)
	# si entra e si esce dal buio
	var nero := a.find_track(NodePath("Schermo/NeroSchermo:modulate:a"), Animation.TYPE_VALUE)
	_via(a, nero, -1.0, 1.2)
	_via(a, nero, lunga - 0.9, lunga + 1.0)
	for k: Array in [[0.0, 1.0], [1.2, 0.0], [lunga - 0.9, 0.0], [lunga - 0.05, 1.0]]:
		a.track_insert_key(nero, k[0], k[1])
	return a


## una luce solo per quella puntata, accesa quando si e' nella stanza
func _luce_in_piu(a: Animation, n: int, dati: Array, stanza_da: float) -> void:
	if dati.is_empty():
		return
	var nome := "LucePuntata%d" % n
	var st := scene.get_node("Stanza") as Node3D
	var l := st.get_node_or_null(nome) as OmniLight3D
	if l == null:
		l = _nodo(OmniLight3D.new(), st, nome) as OmniLight3D
	l.position = (dati[0] as Vector3) - st.position
	l.light_color = dati[1]
	l.light_energy = dati[2]
	l.omni_range = 7.0
	l.light_specular = 0.2
	l.visible = false
	_fissa(a, "Stanza/%s:visible" % nome, [[0.0, false], [stanza_da, true]])


func _via(a: Animation, t: int, da: float, fino: float) -> void:
	for k in range(a.track_get_key_count(t) - 1, -1, -1):
		var kt := a.track_get_key_time(t, k)
		if kt > da and kt < fino:
			a.track_remove_key(t, k)


func _fissa(a: Animation, path: String, chiavi: Array) -> void:
	var t := a.find_track(NodePath(path), Animation.TYPE_VALUE)
	if t < 0:
		t = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t, NodePath(path))
	else:
		_via(a, t, -1.0, a.length + 1.0)
	a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	for k: Array in chiavi:
		a.track_insert_key(t, k[0], k[1])


func _verso(da: Vector3, mira: Vector3) -> Vector3:
	return Transform3D(Basis.IDENTITY, da).looking_at(mira, Vector3.UP).basis.get_euler()


## la stanza di casa attorno al televisore (solo l'ultima puntata): assi, due pareti, una finestra con la luna
func _casa() -> void:
	if scene.has_node("Casa"):
		return
	var casa := _nodo(Node3D.new(), scene, "Casa") as Node3D
	casa.visible = false
	var legno := _tinta("2a1c12")
	var muro := _tinta("2e2a28")
	for i in 20:
		_asse(casa, Vector3(-5.7 + i * 0.6, -0.05, 4.0), Vector3(0.57, 0.1, 14.0), _tinta("2a1c12" if i % 2 == 0 else "241710"), "Asse")
	_asse(casa, Vector3(0, 2.0, -1.6), Vector3(12.0, 4.0, 0.2), muro, "Fondo")
	for lato: float in [-1.0, 1.0]:
		_asse(casa, Vector3(lato * 4.2, 2.0, 4.0), Vector3(0.2, 4.0, 14.0), muro, "Parete")
	_asse(casa, Vector3(0, 4.1, 4.0), Vector3(9.0, 0.2, 14.0), muro, "Soffitto")
	_asse(casa, Vector3(1.9, 1.9, -1.48), Vector3(1.1, 1.3, 0.06), _tinta("32486a", 0.7), "Vetro")
	for x: float in [1.35, 1.9, 2.45]:
		_asse(casa, Vector3(x, 1.9, -1.42), Vector3(0.09, 1.4, 0.08), legno, "Telaio")
	for y: float in [1.22, 1.9, 2.58]:
		_asse(casa, Vector3(1.9, y, -1.42), Vector3(1.2, 0.09, 0.08), legno, "Traversa")
	var luce := _nodo(OmniLight3D.new(), casa, "LuceFinestra") as OmniLight3D
	luce.position = Vector3(1.7, 2.1, -0.6)
	luce.light_color = Color("8fa8d8")
	luce.light_energy = 0.7
	luce.omni_range = 7.0
	luce.shadow_enabled = true
	var lume := _nodo(OmniLight3D.new(), casa, "Lume") as OmniLight3D
	lume.position = Vector3(-2.4, 2.2, 1.6)
	lume.light_color = Color("ffb870")
	lume.light_energy = 0.9
	lume.omni_range = 6.0
	lume.shadow_enabled = true


func _nodo(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = scene
	return n


func _asse(padre: Node, p: Vector3, size: Vector3, m: Material, nome: String) -> void:
	var mi := _nodo(MeshInstance3D.new(), padre, nome) as MeshInstance3D
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = p


func _tinta(c: String, luce := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.95
	if luce > 0.0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = luce
	return m
