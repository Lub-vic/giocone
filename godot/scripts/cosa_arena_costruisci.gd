extends SceneTree
## Crea LO SCENARIO DELL'ARENA DELLA COSA (scenes/cosa/arena.tscn): la conca di palude oltre la frattura delle Caverne.
## Poi si cambia nell'editor di Godot:
## - meta "centro" e "raggi" della radice: dove sta la conca e quanto e' grande (in celle; si cammina dentro l'ellisse);
## - "Oggetti": istanze degli oggetti del mondo (scenes/oggetti/<tipo>/), si spostano, si girano, si scalano, si
##   duplicano; nel gioco si uniscono e prendono il materiale del mondo. Quelli dentro la conca non fermano Kilgore;
## - "Frattura": dove si apre la crepa che brilla (meta "lunghezza" in celle), girandolo si gira la crepa;
## - "Luci": nodi Node3D con meta "colore": luci finte del gioco (meta "forza" opzionale);
## - "Riferimento": solo per l'editor (il fondo della conca), il gioco non lo usa.
## Non sovrascrive la scena se esiste gia': per rifarla da capo  -- --forza
## Uso: godot --headless --path godot --script res://scripts/cosa_arena_costruisci.gd [-- --forza]

const SCENA := "res://scenes/cosa/arena.tscn"
const CENTRO := Vector2(36, 31)
const RAGGI := Vector2(18, 13)

var rng := RandomNumberGenerator.new()
var radice: Node3D
var ogg: Node3D


func _initialize() -> void:
	if FileAccess.file_exists(SCENA) and not OS.get_cmdline_user_args().has("--forza"):
		print("ARENA: la scena esiste gia' e forse l'hai cambiata nell'editor; non la tocco (-- --forza per rifarla)")
		quit()
		return
	rng.seed = 1982
	radice = Node3D.new()
	radice.name = "ArenaCosa"
	radice.set_meta("centro", CENTRO)
	radice.set_meta("raggi", RAGGI)
	# il fondo, solo per vedere la conca nell'editor
	var rif := MeshInstance3D.new()
	rif.name = "Riferimento"
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 48
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.2, 0.19, 0.14)
	cm.material = mt
	rif.mesh = cm
	rif.position = Vector3(CENTRO.x, -0.02, CENTRO.y)
	rif.scale = Vector3(RAGGI.x, 1.0, RAGGI.y)
	_metti(radice, rif)
	var fr := Node3D.new()
	fr.name = "Frattura"
	fr.position = Vector3(CENTRO.x + 1.0, 0.0, CENTRO.y - RAGGI.y - 2.5)
	fr.rotation.y = 0.12
	fr.set_meta("lunghezza", 16.0)
	_metti(radice, fr)
	var luci := Node3D.new()
	luci.name = "Luci"
	_metti(radice, luci)
	# poca luce: il bagliore rosa del cielo infetto e un fuoco fatuo sul fango; il resto e' la luna (W3DSkin)
	for l: Array in [[Vector2(CENTRO.x, CENTRO.y - RAGGI.y - 1.5), Color(1.0, 0.32, 0.55), 4.5],
			[Vector2(CENTRO.x - 9, CENTRO.y + 3), Color(0.35, 0.6, 0.5), 1.5]]:
		var n := Node3D.new()
		n.name = "Luce"
		n.position = Vector3(l[0].x, 1.5, l[0].y)
		n.set_meta("colore", l[1])
		n.set_meta("forza", l[2])
		_metti(luci, n)
	ogg = Node3D.new()
	ogg.name = "Oggetti"
	_metti(radice, ogg)

	# due cerchi di alberi attorno alla conca, col varco a sud (da dove si entra)
	_anello(1.04, 1.22, 1.8, {"mangrovia": 4.0, "salice": 2.5, "albero_secco": 2.5, "albero_bruciato": 1.0})
	_anello(1.28, 1.8, 2.4, {"mangrovia": 3.0, "salice": 3.0, "albero_secco": 2.0, "albero_gigante": 0.4})
	# lungo il bordo, dentro: canne, sassi, tronchi, fango
	_sparsi("canneto", 14, 0.8, 0.98)
	_sparsi("masso", 5, 0.84, 1.0)
	_sparsi("tronco_caduto", 2, 0.86, 0.98)
	_sparsi("pozza_di_fango", 4, 0.55, 0.9)
	_sparsi("ometto_di_pietre", 1, 0.85, 0.95)
	_a("stagno", -0.55, 0.62)
	_a("stagno", 2.6, 0.7)
	_a("carcassa_gigante", 0.35, 1.0)
	_a("funghi_giganti", 3.6, 0.95)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/cosa"))
	var err := ResourceSaver.save(ps, SCENA)
	print("ARENA: ", ogg.get_child_count(), " oggetti, salvata err=", err)
	quit()


func _metti(padre: Node, n: Node) -> void:
	padre.add_child(n)
	n.owner = radice


func _varco(a: float) -> bool:
	return absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.22      # a sud (z che cresce) si entra


func _anello(f0: float, f1: float, passo: float, tipi: Dictionary) -> void:
	var giro := TAU * (RAGGI.x + RAGGI.y) * 0.5 * (f0 + f1) * 0.5
	var n := int(giro / passo)
	for i in n:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / n
		if _varco(a):
			continue
		_oggetto(_pesca(tipi), a, rng.randf_range(f0, f1), rng.randf_range(0.85, 1.25))


func _sparsi(tipo: String, n: int, f0: float, f1: float) -> void:
	for i in n:
		var a := rng.randf() * TAU
		if _varco(a) and tipo != "canneto":
			a += 0.6
		_oggetto(tipo, a, rng.randf_range(f0, f1), rng.randf_range(0.8, 1.2))


func _a(tipo: String, a: float, f: float) -> void:
	_oggetto(tipo, a, f, 1.0)


func _pesca(tipi: Dictionary) -> String:
	var tot := 0.0
	for k in tipi:
		tot += float(tipi[k])
	var r := rng.randf() * tot
	for k in tipi:
		r -= float(tipi[k])
		if r <= 0.0:
			return k
	return tipi.keys()[0]


func _oggetto(tipo: String, a: float, f: float, sc: float) -> void:
	var files: Array = []
	var dir := "res://scenes/oggetti/%s/" % tipo
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".tscn"):
			files.append(dir + fn)
	if files.is_empty():
		return
	var n := (load(files[rng.randi() % files.size()]) as PackedScene).instantiate() as Node3D
	n.name = tipo
	n.position = Vector3(CENTRO.x + cos(a) * RAGGI.x * f, 0.0, CENTRO.y + sin(a) * RAGGI.y * f)
	n.rotation.y = rng.randf() * TAU
	n.scale = Vector3.ONE * sc
	ogg.add_child(n, true)
	n.owner = radice
