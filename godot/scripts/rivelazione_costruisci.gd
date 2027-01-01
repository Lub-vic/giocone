extends SceneTree
## Costruisce scenes/rampino/rivelazione.tscn: sul colmo del fienile l'incappucciato si scopre, ed e' Kilgore.
##   godot --headless --path godot --script res://scripts/rivelazione_costruisci.gd
## NON rilanciare se la scena e' stata ritoccata in Godot: la riscrive da capo.
## Quattro inquadrature: alle spalle col cielo; le mani sul cappuccio, che scivola giu' di schiena; il volto che si alza al buio;
## dall'aia, alle spalle di se stesso in quella notte, che guarda in su.

const VIA := "res://scenes/rampino/rivelazione.tscn"
const PERS := "res://scenes/personaggi/inquieti/"
const DURA := 15.6
const AVANTI := 0.72      # i modelli sono disegnati di tre quarti: cosi' guardano dritto davanti a se'

var r: Node3D
var a: Animation


func _initialize() -> void:
	_fai.call_deferred()


func _metti(padre: Node, n: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = r
	return n


func _k(via: String, chiavi: Array, scatto := false, morbido := -1.8) -> void:
	var t := a.find_track(NodePath(via), Animation.TYPE_VALUE)
	if t < 0:
		t = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t, NodePath(via))
		if scatto:
			a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	for k: Array in chiavi:
		a.track_insert_key(t, k[0], k[1], 1.0 if scatto else morbido)


## gli angoli di spalla e gomito che portano la mano in un punto (nel sistema del corpo), partendo dalla posa data
func _braccio(f: Node3D, l: String, meta: Vector3, da: Array) -> Array:
	var b := f.get_node("Verso/Corpo/Braccio_" + l) as Node3D
	var v := b.get_node("Avambraccio_" + l) as Node3D
	var mano := Vector3(-0.02 if l == "sx" else 0.02, -0.095, 0.3)
	var x := [da[0].x, da[0].y, da[0].z, da[1].x]
	var costo := func(q: Array) -> float:
		var tb := Transform3D(Basis.from_euler(Vector3(q[0], q[1], q[2])), b.position)
		var tv := Transform3D(Basis.from_euler(Vector3(q[3], 0, 0)), v.position)
		var gomito := tb * v.position
		var p := tb * (tv * mano)
		return p.distance_to(meta) + 0.02 * absf(q[1]) + 0.02 * absf(q[2]) + 0.15 * maxf(0.0, 0.17 - absf(gomito.x)) + (2.0 * maxf(0.0, q[3] - 0.1) + 2.0 * maxf(0.0, -1.5 - q[3]))
	var passo := 0.4
	while passo > 0.002:
		var meglio := false
		for i in 4:
			for s: float in [passo, -passo]:
				var q := x.duplicate()
				q[i] += s
				if costo.call(q) < costo.call(x) - 0.00001:
					x = q
					meglio = true
		if not meglio:
			passo *= 0.5
	print("mano ", l, " scarto ", snappedf(costo.call(x), 0.01))
	return [Vector3(x[0], x[1], x[2]), Vector3(x[3], 0, 0)]


func _luce(nome: String, p: Vector3, col: Color, forza: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	l.position = p
	_metti(r, l, nome)
	return l


func _fai() -> void:
	r = Node3D.new()
	r.name = "Rivelazione"
	get_root().add_child(r)
	# solo per l'editor: nel mondo il cielo e' quello vero
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.4, 0.62)
	e.ambient_light_energy = 0.6
	amb.environment = e
	_metti(r, amb, "Ambiente")

	var f: Node3D = (load(PERS + "monaco.tscn") as PackedScene).instantiate()
	_metti(r, f, "Figura")
	r.set_editable_instance(f, true)
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.012, 0.012, 0.016)
	nero.roughness = 1.0
	for l: String in ["sx", "dx"]:      # le mani di Kilgore: due sfere nere, mai la carne
		var v := f.get_node("Verso/Corpo/Braccio_%s/Avambraccio_%s" % [l, l]) as Node3D
		for n: Node in v.find_children("*", "", true, false):
			if n is Node3D:
				(n as Node3D).visible = false
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		sm.radial_segments = 12
		sm.rings = 6
		s.mesh = sm
		s.material_override = nero
		s.position = Vector3(-0.02 if l == "sx" else 0.02, -0.095, 0.29)
		_metti(v, s, "ManoNera")
		var manica := MeshInstance3D.new()      # l'avambraccio era carne: qui e' la manica, larga in fondo
		var cm := CylinderMesh.new()
		cm.bottom_radius = 0.04
		cm.top_radius = 0.06
		cm.height = s.position.length() * 0.8
		cm.radial_segments = 7
		cm.rings = 1
		manica.mesh = cm
		manica.material_override = (f.get_node("Verso/Corpo/Braccio_%s/Marrone_1" % l) as MeshInstance3D).material_override
		var su := s.position.normalized()
		var lato := su.cross(Vector3.UP).normalized()
		manica.transform = Transform3D(Basis(lato, su, lato.cross(su)), s.position * 0.4)
		_metti(v, manica, "Manica")

	# la testa di Kilgore, attaccata al corpo: segue ogni suo movimento
	var eroe: Node3D = (load(PERS + "eroe.tscn") as PackedScene).instantiate()
	var corpo := f.get_node("Verso/Corpo") as Node3D
	var volto := Node3D.new()
	_metti(corpo, volto, "TestaKilgore")
	for q in eroe.get_node("Verso/Corpo/Testa").get_children():
		var c: Node3D = q.duplicate()
		var nome := str(q.name)
		volto.add_child(c)
		c.name = nome
		c.owner = r
	eroe.free()
	var giovane: Node3D = (load(PERS + "eroe.tscn") as PackedScene).instantiate()
	_metti(r, giovane, "Quellanotte")
	giovane.position = Vector3(1.5, -5.45, 8.7)
	giovane.rotation.y = PI + AVANTI + 0.1
	giovane.visible = false

	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.03
	_metti(r, cam, "Camera")
	_luce("Calda", Vector3(0.7, 0.35, 1.5), Color(1.0, 0.68, 0.4), 2.2, 2.4)
	_luce("Controluce", Vector3(-0.9, 1.9, -0.9), Color(0.45, 0.6, 1.0), 5.0, 3.0)
	var cl := CanvasLayer.new()
	cl.layer = 90
	_metti(r, cl, "Schermo")
	var buio := ColorRect.new()
	buio.color = Color.BLACK
	buio.set_anchors_preset(Control.PRESET_FULL_RECT)
	buio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_metti(cl, buio, "Nero")

	a = Animation.new()
	a.length = DURA
	var C := "Figura/Verso/Corpo"
	var tp: Vector3 = (f.get_node(C.trim_prefix("Figura/") + "/Testa") as Node3D).position
	# il respiro e il peso: il corpo non e' mai fermo, e si china prima di scoprirsi
	_k(C + ":rotation", [[0.0, Vector3(0.05, 0, 0.02)], [1.9, Vector3(0.02, 0, -0.02)], [3.4, Vector3(0.1, 0, 0)], [5.0, Vector3(0.2, 0, 0)], [6.7, Vector3(0.06, 0, 0)],
		[8.0, Vector3(0.16, 0, 0)], [9.6, Vector3(0.0, 0, 0)], [11.0, Vector3(0.05, 0, 0.02)], [13.0, Vector3(0.14, 0, 0)], [DURA, Vector3(0.12, 0, 0)]])
	_k("Figura:rotation", [[0.0, Vector3(0, AVANTI + 0.3, 0)], [3.0, Vector3(0, AVANTI, 0)], [7.39, Vector3(0, AVANTI, 0)]])
	_k("Figura:position", [[0.0, Vector3.ZERO], [11.2, Vector3(-0.5, -0.33, 2.5)]], true)      # dall'aia si vede solo chi sta sul bordo del colmo
	# le mani
	for l: String in ["sx", "dx"]:
		var s := -1.0 if l == "sx" else 1.0
		var zero := [Vector3.ZERO, Vector3.ZERO]
		var giu := [Vector3(0.15, 0, 0), Vector3(0.5, 0, 0)]
		var su := _braccio(f, l, Vector3(0.21 * s - 0.05, 0.6, 0.24), zero)
		var tira := _braccio(f, l, Vector3(0.23 * s - 0.05, 0.74, 0.12), su)
		var dietro := _braccio(f, l, Vector3(0.25 * s - 0.05, 0.6, 0.02), tira)
		var rit := 0.0 if l == "dx" else 0.16      # mai due braccia identiche
		for i in 2:
			_k("%s/Braccio_%s%s:rotation" % [C, l, "" if i == 0 else "/Avambraccio_" + l], [[0.0, giu[i]], [2.2 + rit, giu[i]], [3.9 + rit, su[i]], [5.0, su[i]],
				[5.6, tira[i]], [6.3, dietro[i]], [7.5 + rit, giu[i]], [DURA, giu[i]]])
	# il cappuccio: si solleva appena, scivola indietro e si affloscia sulle spalle
	_k(C + "/Testa:position", [[0.0, tp], [5.0, tp], [5.6, tp + Vector3(0.05, 0.05, -0.1)], [6.3, tp + Vector3(0.09, -0.09, -0.27)], [6.7, tp + Vector3(0.09, -0.13, -0.27)]])
	_k(C + "/Testa:rotation", [[0.0, Vector3(0.1, 0.15, 0)], [1.9, Vector3(0.05, -0.1, 0)], [3.4, Vector3(0.15, 0, 0)], [5.0, Vector3(0.2, 0, 0)], [5.6, Vector3(-0.35, 0, 0)], [6.3, Vector3(-1.15, 0, 0)], [6.7, Vector3(-1.25, 0, 0)]])
	_k(C + "/Testa:scale", [[0.0, Vector3.ONE], [5.3, Vector3.ONE], [6.3, Vector3(1.05, 0.62, 0.8)], [6.8, Vector3(1.1, 0.5, 0.75)]])
	for n in f.get_node("Verso/Corpo/Testa/Storta").get_children():
		if not str(n.name).begins_with("Marrone"):      # sotto il cappuccio adesso c'e' lui
			_k("%s/Testa/Storta/%s:visible" % [C, n.name], [[0.0, true], [4.2, false]], true)
	# la testa vera: nascosta dal cappuccio, poi si alza piano e gli occhi si accendono
	_k(C + "/TestaKilgore:visible", [[0.0, false], [5.3, true]], true)
	var q := Vector3(0.0, 0.47, 0.02)
	_k(C + "/TestaKilgore:position", [[5.3, q + Vector3(-0.06, -0.06, 0.1)], [6.2, q]])
	_k(C + "/TestaKilgore:scale", [[5.3, Vector3.ONE * 0.42], [6.2, Vector3.ONE * 0.7]])
	_k(C + "/TestaKilgore:rotation", [[5.3, Vector3(0.35, 0, 0)], [7.4, Vector3(0.5, 0.3, 0)], [8.4, Vector3(0.5, 0.35, 0)], [9.9, Vector3(-0.12, 0.45, 0.04)], [10.9, Vector3(-0.1, 0.45, 0.04)], [12.4, Vector3(0.15, 0.3, 0)], [DURA, Vector3(0.4, 0.3, 0.03)]])
	for n in ["Occhi_1", "Occhi_2"]:
		_k("%s/TestaKilgore/%s:visible" % [C, n], [[0.0, false], [8.7 if n == "Occhi_1" else 8.82, true]], true)
	# giu' nell'aia
	_k("Quellanotte:visible", [[0.0, false], [11.2, true]], true)
	_k("Quellanotte/Verso/Corpo/Testa:rotation", [[11.2, Vector3(0.1, 0.3, 0)], [12.4, Vector3(0.1, 0.3, 0)], [13.6, Vector3(-0.45, 0, 0)]])
	_k("Quellanotte/Verso/Corpo:rotation", [[11.2, Vector3(0.15, 0.3, 0)], [12.4, Vector3(0.12, 0.3, 0)], [13.8, Vector3(-0.12, 0, 0)]])

	var scatti := [
		[0.0, 4.2, Vector3(-1.5, 0.35, -3.3), Vector3(0.1, 1.0, 0), 40.0, Vector3(-1.15, 0.5, -2.7), Vector3(0.05, 1.05, 0)],
		[4.2, 7.4, Vector3(1.0, 1.25, -1.35), Vector3(0.0, 1.1, 0.05), 38.0, Vector3(0.82, 1.3, -1.25), Vector3(0.0, 1.12, 0.05)],
		[7.4, 11.2, Vector3(0.5, 0.85, 1.75), Vector3(0.0, 1.05, 0), 36.0, Vector3(0.36, 0.9, 1.35), Vector3(0.0, 1.14, 0)],
		[11.2, DURA, Vector3(2.5, -4.3, 11.6), Vector3(0.3, -1.9, 2.5), 40.0, Vector3(2.3, -4.35, 11.1), Vector3(0.0, -1.2, 2.5)],
	]
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var occhio: Vector3 = s[5] if fine == 1 else s[2]
			_k("Camera:position", [[t, occhio]], false, 1.0)
			_k("Camera:rotation", [[t, Transform3D(Basis.IDENTITY, occhio).looking_at(s[6] if fine == 1 else s[3], Vector3.UP).basis.get_euler()]], false, 1.0)
			_k("Camera:fov", [[t, s[4] - 2.0 * fine]], false, 1.0)
	_k("Schermo/Nero:modulate", [[0.0, Color(1, 1, 1, 1)], [0.8, Color(1, 1, 1, 0)], [DURA - 1.2, Color(1, 1, 1, 0)], [DURA, Color(1, 1, 1, 1)]], false, 1.0)
	var tm := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(tm, NodePath("."))
	a.track_insert_key(tm, 5.3, {"method": &"suono", "args": ["swing"]})
	a.track_insert_key(tm, 8.7, {"method": &"suono", "args": ["time_open"]})
	var p := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	lib.add_animation("scena", a)
	p.add_animation_library("", lib)
	_metti(r, p, "Regia")
	get_root().remove_child(r)
	r.set_script(load("res://scripts/rampino_scena.gd"))
	var ps := PackedScene.new()
	ps.pack(r)
	print("RIVELAZIONE ", error_string(ResourceSaver.save(ps, VIA)))
	r.free()
	quit()
