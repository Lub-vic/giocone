extends SceneTree
## crea scenes/cane/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot):
##   Godot --headless --path godot --script res://scripts/cane_costruisci.gd
## L'OSPITE DELLA VETTA (STORIA.md, omaggio a La Cosa): alla vetta innevata un uomo in cappotto di pelliccia e occhiali da neve
## a fessura spara a un husky che gli sfreccia davanti; poi si volta verso Kilgore. La scena finisce con la camera agli
## occhi di Kilgore (nodo "Camera"): da li' comincia la mira in prima persona (cane_cine.gd).
## Coordinate: Kilgore sta nell'origine su un sentiero e guarda lungo di esso verso -Z; l'uomo e' a 11 m davanti a lui, il cane gli corre incontro
## sul sentiero (parte da dietro l'uomo e gli passa accanto) e l'uomo gli spara contro, cioe' verso Kilgore.

const DURATA := 17.0
const UOMO := Vector3(0.8, 0.0, -11.0)
const OCCHI := Vector3(0.0, 1.7, 0.0)
## il cane: [tempo, posizione]
const CANE := [[0.0, Vector3(-1.3, 0, -30.0)], [3.5, Vector3(-1.1, 0, -18.0)], [5.5, Vector3(-1.0, 0, -12.5)], [7.0, Vector3(-1.0, 0, -7.0)],
		[8.5, Vector3(-1.1, 0, -3.0)], [9.5, Vector3(-1.5, 0, -0.5)], [11.0, Vector3(-1.0, 0, 7.0)], [12.8, Vector3(-0.8, 0, 17.0)]]
const SPARI := [6.6, 7.6, 8.6, 9.6]

var radice: Node3D
var anim := Animation.new()
var chiavi := {}


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = radice
	return n


func _k(nodo: Node, prop: String, t: float, v: Variant) -> void:
	var path := "%s:%s" % [radice.get_path_to(nodo), prop]
	if not chiavi.has(path):
		chiavi[path] = []
	(chiavi[path] as Array).append([t, v])


func _verso(da: Vector3, a: Vector3) -> float:
	return atan2(a.x - da.x, a.z - da.z)


func _figura(tipo: String, padre: Node, nome: String) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	return n


func _pos_cane(t: float) -> Vector3:
	for i in range(1, CANE.size()):
		if t <= float(CANE[i][0]):
			var a: Array = CANE[i - 1]
			var b: Array = CANE[i]
			return (a[1] as Vector3).lerp(b[1], inverse_lerp(float(a[0]), float(b[0]), t))
	return CANE[CANE.size() - 1][1]


func _run() -> void:
	radice = Node3D.new()
	radice.name = "Cane"
	root.add_child(radice)
	radice.set_script(load("res://scripts/cane_cine.gd"))
	radice.set_process(false)

	# cielo e neve (in gioco si tolgono: ci sono il cielo e il terreno veri)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("aeb8c6")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a96aa")
	e.ambient_light_energy = 0.8
	e.fog_enabled = true
	e.fog_light_color = Color("aeb8c6")
	e.fog_density = 0.015
	we.environment = e
	_metti(we, radice, "Cielo")
	var suolo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(300, 300)
	suolo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("dce2ea")
	sm.roughness = 1.0
	suolo.material_override = sm
	_metti(suolo, radice, "Suolo")
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.8
	_metti(sole, radice, "Sole")
	sole.rotation = Vector3(-0.9, 0.6, 0)

	# ------------------------------------------------------------ l'uomo del cappotto
	var uomo := Node3D.new()
	_metti(uomo, radice, "Uomo")
	uomo.position = UOMO
	_figura("uomo_pelliccia", uomo, "Fig")
	(uomo.get_node("Fig/Verso/Corpo/Braccio_dx/Arma") as Node3D).scale = Vector3.ONE * 1.35
	var lampo := OmniLight3D.new()
	lampo.light_color = Color("ffd8a0")
	lampo.omni_range = 9.0
	lampo.light_energy = 0.0
	_metti(lampo, uomo, "Lampo")
	lampo.position = Vector3(0.25, 1.3, 1.0)
	for s in SPARI:
		_k(lampo, "light_energy", s - 0.02, 0.0)
		_k(lampo, "light_energy", s, 7.0)
		_k(lampo, "light_energy", s + 0.09, 0.0)
	# gira seguendo il cane; alla fine si volta verso Kilgore
	for t in [0.0, 3.0, 4.5, 5.5, 7.0, 8.5, 9.5, 11.0, 11.8]:
		_k(uomo, "rotation", t, Vector3(0, _verso(UOMO, _pos_cane(t)), 0))
	_k(uomo, "rotation", 13.2, Vector3(0, _verso(UOMO, Vector3.ZERO), 0))
	var corpo := "Fig/Verso/Corpo"
	# il fucile: a spalla mentre prende la mira, poi abbassato un attimo, poi puntato su Kilgore. La canna del fucile punta in avanti
	# (+Z) rispetto alla mano: l'arma ruota in senso inverso del braccio e resta orizzontale.
	var mira_dx := [[0.0, 0.0], [3.8, 0.0], [5.0, -1.0], [17.0, -1.0]]
	for s: Array in mira_dx:
		_k(uomo.get_node(corpo + "/Braccio_dx"), "rotation", s[0], Vector3(s[1], 0.05 if s[1] < -0.9 else 0.0, 0))
		_k(uomo.get_node(corpo + "/Braccio_dx/Arma"), "rotation", s[0], Vector3(-s[1], 0, 0))
	for s: Array in mira_dx:
		_k(uomo.get_node(corpo + "/Braccio_sx"), "rotation", s[0], Vector3(s[1] * 1.12, -0.55 if s[1] < -0.9 else (-0.3 if s[1] < 0.0 else 0.0), 0))
	# la testa si abbassa sul mirino
	for s: Array in [[0.0, Vector3.ZERO], [3.8, Vector3.ZERO], [5.0, Vector3(0.18, 0, 0.12)], [12.0, Vector3(0.18, 0, 0.12)], [13.4, Vector3(0.05, 0, 0)]]:
		_k(uomo.get_node(corpo + "/Testa"), "rotation", s[0], s[1])
	# il rinculo di ogni sparo
	for s in SPARI:
		_k(uomo.get_node(corpo), "rotation", s - 0.05, Vector3(0.05, 0, 0))
		_k(uomo.get_node(corpo), "rotation", s + 0.02, Vector3(-0.12, 0, 0))
		_k(uomo.get_node(corpo), "rotation", s + 0.35, Vector3(0.05, 0, 0))

	# ------------------------------------------------------------ il cane
	var cane := Node3D.new()
	_metti(cane, radice, "Husky")
	_figura("husky", cane, "Fig")
	cane.scale = Vector3.ONE * 1.5
	for i in CANE.size():
		_k(cane, "position", CANE[i][0], CANE[i][1])
		var dir: Vector3 = (CANE[mini(i + 1, CANE.size() - 1)][1] as Vector3) - (CANE[maxi(i - 1, 0)][1] as Vector3)
		_k(cane, "rotation", CANE[i][0], Vector3(0, atan2(dir.x, dir.z), 0))
	_k(cane, "visible", 0.0, true)
	_k(cane, "visible", 12.9, false)

	# ------------------------------------------------------------ camera
	var rig := Node3D.new()      # il codice lo alza se il terreno sale sopra la camera
	_metti(rig, radice, "Rig")
	var cam := Camera3D.new()
	_metti(cam, rig, "Camera")
	cam.far = 300.0
	cam.fov = 50.0
	var scatti := [
		# [da, a, occhio, mira, fov, occhio finale, mira finale, fov finale, tremore]   (ogni inquadratura e' uno stacco netto)
		# 1 campo lungo sul sentiero, camera rasoterra: l'uomo e' piccolo in fondo
		[0.0, 2.0, Vector3(0.4, 0.3, 1.6), Vector3(0.2, 1.0, -20), 52.0, Vector3(0.3, 0.4, 0.4), Vector3(0.2, 1.0, -20), 46.0, 0.0],
		# 2 teleobiettivo: l'husky che arriva di corsa da lontano
		[2.0, 3.0, Vector3(0.6, 0.6, -10.0), Vector3(-1.1, 0.5, -20), 24.0, Vector3(0.6, 0.6, -10.0), Vector3(-1.1, 0.5, -17), 24.0, 0.012],
		# 3 dettaglio: gli occhiali a fessura dell'uomo, che guarda il cane, lenta spinta in avanti
		[3.0, 4.2, Vector3(0.9, 1.18, -13.2), Vector3(0.8, 1.15, -11), 22.0, Vector3(0.9, 1.18, -12.6), Vector3(0.8, 1.15, -11), 14.0, 0.0],
		# 4 piano medio di profilo: alza il fucile e prende la mira
		[4.2, 5.4, Vector3(3.8, 1.3, -12.6), Vector3(0.8, 0.95, -11), 40.0, Vector3(3.2, 1.25, -12.0), Vector3(0.8, 1.0, -11), 34.0, 0.0],
		# 5 camera bassa davanti al cane: corre verso l\x27obiettivo
		[5.4, 6.2, Vector3(0.3, 0.35, -8.0), Vector3(-1.0, 0.5, -13), 40.0, Vector3(0.3, 0.35, -8.0), Vector3(-1.0, 0.5, -10.5), 40.0, 0.01],
		# 6 dettaglio: il fucile, le mani e la guancia sulla calciatura
		[6.2, 6.6, Vector3(1.6, 1.15, -9.6), Vector3(0.9, 1.1, -10.7), 22.0, Vector3(1.5, 1.15, -9.8), Vector3(0.9, 1.1, -10.7), 19.0, 0.01],
		# 7 la canna: il primo sparo (il lampo arriva a 6,6)
		[6.6, 7.3, Vector3(3.0, 1.0, -8.0), Vector3(0.8, 1.0, -10.8), 40.0, Vector3(2.7, 1.05, -8.4), Vector3(0.8, 1.0, -10.8), 34.0, 0.03],
		# 8 il cane rasoterra, a tutta velocita\x27, verso la camera
		[7.3, 8.1, Vector3(0.4, 0.3, -2.0), Vector3(-1.0, 0.5, -7), 46.0, Vector3(0.4, 0.3, -2.0), Vector3(-1.1, 0.5, -4.6), 52.0, 0.02],
		# 9 dettaglio: le zampe sulla neve, di lato
		[8.1, 8.8, Vector3(0.6, 0.25, -1.2), Vector3(-1.1, 0.25, -3.6), 30.0, Vector3(0.6, 0.25, -1.2), Vector3(-1.3, 0.25, -2.0), 30.0, 0.015],
		# 10 Kilgore in primo piano: gli occhi, i colpi gli fischiano accanto
		[8.8, 9.6, Vector3(0.55, 1.5, -1.7), Vector3(0, 1.48, 0), 26.0, Vector3(0.45, 1.5, -1.5), Vector3(0, 1.48, 0), 22.0, 0.012],
		# 11 alle spalle dell\x27uomo, dall\x27alto: lo sparo lungo il sentiero verso Kilgore
		[9.6, 10.4, Vector3(1.7, 1.85, -12.6), Vector3(-0.4, 1.0, -2), 36.0, Vector3(1.7, 1.85, -12.6), Vector3(-0.8, 0.9, 1), 34.0, 0.02],
		# 12 il cane passa accanto a Kilgore: carrellata laterale
		[10.4, 12.0, Vector3(2.4, 0.7, 1.2), Vector3(-1.4, 0.5, 0), 38.0, Vector3(2.4, 0.7, 1.2), Vector3(-1.0, 0.5, 6), 38.0, 0.0],
		# 14 l\x27uomo si volta e guarda Kilgore: primo piano, spinta in avanti
		[12.0, 14.0, Vector3(0.9, 1.2, -8.9), Vector3(0.8, 1.15, -11), 26.0, Vector3(0.9, 1.2, -9.6), Vector3(0.8, 1.15, -11), 17.0, 0.006],
		# 15 sopra la spalla di Kilgore: il fucile e\x27 puntato su di lui
		[14.0, 15.4, Vector3(0.75, 1.6, 1.4), Vector3(0.8, 1.2, -11), 42.0, Vector3(0.6, 1.62, 1.0), Vector3(0.8, 1.2, -11), 34.0, 0.0],
		# 16 gli occhi di Kilgore: da qui comincia la mira
		[15.4, DURATA, OCCHI, Vector3(0.8, 1.4, -11), 78.0, OCCHI, Vector3(0.8, 1.35, -11), 78.0, 0.0],
	]
	var caso := RandomNumberGenerator.new()
	caso.seed = 1985
	for s: Array in scatti:
		var dur: float = s[1] - s[0]
		var passi := maxi(1, int(dur / 0.2)) if float(s[8]) > 0.0 else 1      # a mano: la camera trema un poco
		for i in passi + 1:
			var f := float(i) / float(passi)
			var tt: float = s[0] + dur * f if i < passi else s[1] - 0.01
			var p: Vector3 = (s[2] as Vector3).lerp(s[5], f)
			var mira: Vector3 = (s[3] as Vector3).lerp(s[6], f)
			var tr: float = s[8]
			if tr > 0.0 and i > 0 and i < passi:
				p += Vector3(caso.randf_range(-tr, tr), caso.randf_range(-tr, tr), caso.randf_range(-tr, tr))
				mira += Vector3(caso.randf_range(-tr, tr), caso.randf_range(-tr, tr), 0.0) * 3.0
			_k(cam, "position", tt, p)
			_k(cam, "rotation", tt, Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis.get_euler())
			_k(cam, "fov", tt, lerpf(float(s[4]), float(s[7]), f))
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])

	# ------------------------------------------------------------ schermo: nero iniziale
	var schermo := CanvasLayer.new()
	_metti(schermo, radice, "Schermo")
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "NeroSchermo")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nero.modulate.a = 1.0
	for s: Array in [[0.0, 1.0], [0.9, 0.0]]:
		_k(nero, "modulate:a", s[0], s[1])

	# ------------------------------------------------------------ tracce
	anim.length = DURATA
	for path: String in chiavi:
		var tr := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr, NodePath(path))
		var discreta := path.ends_with(":visible")
		anim.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE if discreta else Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(tr, k[0], k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s in SPARI:
		anim.track_insert_key(met, s, {"method": &"suono", "args": ["shot"]})
	anim.track_insert_key(met, 5.0, {"method": &"suono", "args": ["cock"]})      # il fucile a spalla
	# il cane corre finche' e' in scena
	var mosse := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(mosse, NodePath("Husky/Fig/Mosse"))
	anim.track_insert_key(mosse, 0.0, {"method": &"play", "args": [&"corre"]})

	var lib := AnimationLibrary.new()
	lib.add_animation("entrata", anim)
	var regia := AnimationPlayer.new()
	_metti(regia, radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/cane")
	print("CANE ", ResourceSaver.save(ps, "res://scenes/cane/cutscene.tscn"))
	quit()
