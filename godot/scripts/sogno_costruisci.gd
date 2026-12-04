extends SceneTree
## Costruisce UNA VOLTA le scene del sogno in scenes/sogno/ (4 dic): la scenografia (scenario.tscn, con la cappella
## nuova, piu' grande, fatta di pezzi separati) e gli attori (sagoma, ramo, anta, anta_dx). Da qui in poi si modificano
## nell'editor di Godot; il gioco le carica soltanto (W3DDream). Non sovrascrive: per rifarle cancellare i file.
## Uso: Godot --headless --path godot --script res://scripts/sogno_costruisci.gd

const DIR := "res://scenes/sogno/"
const F := -0.3          # la facciata: il vano della porta, la sua luce e la sagoma restano dove erano

var stone_mats := {}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_save(_scenery(), "scenario")
	for kind: String in ["sagoma", "ramo", "anta", "anta_dx"]:
		var n := Node3D.new()
		n.name = kind.capitalize().replace(" ", "")
		if kind == "ramo":
			_build_branch(n)
		elif kind == "sagoma":
			_build_figure(n)
		else:
			_build_leaf(n, -1.0 if kind == "anta_dx" else 1.0)
		_save(n, kind)
	quit(0)


func _save(n: Node, file: String) -> void:
	var path := DIR + file + ".tscn"
	if FileAccess.file_exists(path):
		print("SOGNO: ", path, " esiste gia', non lo tocco")
		n.free()
		return
	_own(n, n)
	var ps := PackedScene.new()
	var err := ps.pack(n)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	print("SOGNO: ", path, " ", "salvata" if err == OK else "errore %d" % err)
	n.free()


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _group(parent: Node3D, name: String, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.name = name
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	return g


# ------------------------------------------------------------------ materiali
## materiale a tinta piena: la luce della scena e' dipinta, non dipende dall'ora del gioco
func _paint(col: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	if col.a < 1.0 or add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## la pietra della cappella: lo shader del sogno con la sua luce della sera e i corsi di pietra
func _stone(key: String) -> ShaderMaterial:
	if stone_mats.has(key):
		return stone_mats[key]
	var cols := {"pietra": Color(0.27, 0.26, 0.28), "chiara": Color(0.33, 0.315, 0.33), "zoccolo": Color(0.2, 0.195, 0.21),
		"ardesia": Color(0.14, 0.15, 0.19), "nero": Color(0.03, 0.02, 0.03)}
	var c: Color = cols[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sogno_chiesa.gdshader")
	m.set_shader_parameter("colore", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("corsi", 1.0 if key in ["pietra", "zoccolo"] else 0.0)
	m.resource_name = key
	stone_mats[key] = m
	return m


# ------------------------------------------------------------------ pezzi
func _mesh(parent: Node3D, name: String, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, name := "Blocco") -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, name, b, m, pos, rot)


func _cyl(parent: Node3D, name: String, pos: Vector3, r_bottom: float, r_top: float, h: float, sides: int, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = h
	c.radial_segments = sides
	c.rings = 0
	return _mesh(parent, name, c, m, pos, rot)


## una guglia a quattro facce (la punta in alto)
func _spike(parent: Node3D, name: String, foot: Vector3, r: float, h: float, m: Material) -> MeshInstance3D:
	return _cyl(parent, name, foot + Vector3(0, h * 0.5, 0), r, 0.0, h, 4, m, Vector3(0, PI * 0.25, 0))


## disco morbido (bagliore) rivolto alla camera
func _soft(parent: Node3D, pos: Vector3, size: Vector2, col: Color, add := true, name := "Bagliore") -> MeshInstance3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var m := _paint(col, add)
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = size
	return _mesh(parent, name, q, m, pos)


# ------------------------------------------------------------------ la scenografia
func _scenery() -> Node3D:
	var root := Node3D.new()
	root.name = "Sogno"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1985
	# cielo della sera: fasce di grigio azzurro, piu' chiare in basso
	var sky := _group(root, "Cielo")
	for i in 12:
		var k := i / 11.0
		_box(sky, Vector3(0, -2.0 + i * 2.6, -10.5), Vector3(70, 2.65, 0.2), _paint(Color(0.34, 0.43, 0.56).lerp(Color(0.2, 0.27, 0.4), k)), Vector3.ZERO, "Fascia%d" % i)
	_box(root, Vector3(0, -0.15, 2.0), Vector3(60, 0.3, 26), _paint(Color(0.05, 0.035, 0.04)), Vector3.ZERO, "Terra")
	_chapel(_group(root, "Cappella"))
	var graves := _group(root, "Lapidi")
	var stone := _paint(Color(0.2, 0.2, 0.23))
	for gr: Array in [[-4.4, 0.4, 0.9], [-3.9, -2.0, 0.7], [-5.6, -1.0, 1.15], [3.9, 0.9, 0.75], [4.8, -1.6, 1.05], [5.9, 0.2, 0.65]]:
		var lean := rng.randf_range(-0.14, 0.14)      # le lapidi del cimitero attorno
		var one := _group(graves, "Lapide", Vector3(gr[0], 0, gr[1]))
		_box(one, Vector3(0, float(gr[2]) * 0.5, 0), Vector3(0.55, gr[2], 0.16), stone, Vector3(0, 0, lean), "Lastra")
		_box(one, Vector3(-lean * float(gr[2]), float(gr[2]) + 0.06, 0), Vector3(0.36, 0.14, 0.16), stone, Vector3(0, 0, lean), "Cimasa")
	# la luce nel vano della porta: la sua forza segue la traccia "luce" della regia (W3DDream.apply)
	var lights := _group(root, "Luci")
	var names := ["Vano", "Arco"]
	var ki := 0
	for gq: Array in [[Vector3(0, 1.31, -0.13), Vector3(1.36, 2.14, 0.02), Vector3.ZERO],
			[Vector3(0, 2.25, -0.135), Vector3(0.94, 0.94, 0.02), Vector3(0, 0, PI * 0.25)]]:
		_box(lights, gq[0], gq[1], _paint(Color(0.13, 0.34, 0.64)), gq[2], names[ki])
		ki += 1
	for g2: Array in [[Vector3(0.08, 1.3, -0.1), Vector2(1.7, 2.6), Color(0.4, 0.78, 1.0, 1.0), "Bagliore"],
			[Vector3(-0.05, 0.85, -0.09), Vector2(1.1, 1.5), Color(0.74, 0.95, 1.0, 0.95), "Cuore"],
			[Vector3(0.0, 1.5, 0.45), Vector2(3.0, 3.6), Color(0.1, 0.24, 0.55, 0.22), "Alone"],
			[Vector3(0.0, 0.35, 1.0), Vector2(2.8, 0.9), Color(0.16, 0.34, 0.65, 0.22), "Riflesso"]]:
		_soft(lights, g2[0], g2[1], g2[2], true, g2[3])
	_build_fence(_group(root, "Cancellata"))
	# i punti verso cui guarda la camera della regia ("mira" nelle inquadrature)
	var marks := _group(root, "Ancore")
	for a: Array in [["PORTA", Vector3(0, 1.5, -0.2)], ["CROCE", Vector3(0, 19.0, -1.72)], ["FIANCO", Vector3(-2.8, 1.7, -2.4)]]:
		var mk := Marker3D.new()
		mk.name = a[0]
		mk.position = a[1]
		mk.gizmo_extents = 0.5
		marks.add_child(mk)
	return root


## LA CAPPELLA DEL CIMITERO PIANGENTE (rifatta il 4 dic, piu' grande): navata con contrafforti e finestre a sesto
## acuto, facciata con portale a ghimberga e rosone, torre campanaria sopra l'ingresso con cella e guglia.
## La facciata e' a z = -0.3; il vano della porta (largo 1,4, alto 2,2 con la punta d'arco) non cambia.
func _chapel(c: Node3D) -> void:
	var W := 5.6         # larghezza della navata
	var D := 8.0         # profondita'
	var H := 4.6         # altezza dei muri
	var R := 3.2         # altezza del frontone
	var zc := F - D * 0.5
	var pietra := _stone("pietra")
	var chiara := _stone("chiara")
	var ardesia := _stone("ardesia")
	var nero := _stone("nero")
	var vetro := _paint(Color(0.3, 0.21, 0.12))
	# navata
	var nave := _group(c, "Navata")
	_box(nave, Vector3(0, 0.2, zc), Vector3(W + 0.6, 0.4, D + 0.6), _stone("zoccolo"), Vector3.ZERO, "Zoccolo")
	_box(nave, Vector3(0, H * 0.5, zc), Vector3(W, H, D), pietra, Vector3.ZERO, "Muri")
	for z: float in [F - 0.15, F - D + 0.15]:
		var p := PrismMesh.new()
		p.size = Vector3(W, R, 0.3)
		_mesh(nave, "Frontone", p, pietra, Vector3(0, H + R * 0.5, z))
	for side: float in [-1.0, 1.0]:      # contrafforti e finestre dei fianchi
		for z2: float in [F - 2.7, F - 5.3, F - D + 0.2]:
			var cf := _group(nave, "Contrafforte", Vector3(side * (W * 0.5 + 0.3), 0, z2))
			_box(cf, Vector3(0, 1.8, 0), Vector3(0.6, 3.6, 0.45), pietra, Vector3.ZERO, "Pilastro")
			_spike(cf, "Cappello", Vector3(0, 3.6, 0), 0.42, 0.55, chiara)
		for z3: float in [F - 1.45, F - 4.0, F - 6.6]:
			var fw := _group(nave, "Finestra", Vector3(side * W * 0.5, 0, z3))
			_box(fw, Vector3(side * 0.01, 2.2, 0), Vector3(0.06, 2.0, 0.72), chiara, Vector3.ZERO, "Cornice")
			_box(fw, Vector3(side * 0.01, 3.2, 0), Vector3(0.06, 0.51, 0.51), chiara, Vector3(PI * 0.25, 0, 0), "CorniceArco")
			_box(fw, Vector3(side * 0.05, 2.2, 0), Vector3(0.04, 1.8, 0.5), vetro, Vector3.ZERO, "Vetro")
			_box(fw, Vector3(side * 0.05, 3.1, 0), Vector3(0.04, 0.354, 0.354), vetro, Vector3(PI * 0.25, 0, 0), "VetroArco")
			_box(fw, Vector3(side * 0.07, 2.4, 0), Vector3(0.04, 2.2, 0.05), chiara, Vector3.ZERO, "Colonnina")
	# tetto d'ardesia, parallelo agli spioventi del frontone
	var roof := _group(c, "Tetto")
	var pitch := atan2(R, W * 0.5)
	var run := W * 0.5 + 0.4
	for side2: float in [-1.0, 1.0]:
		var ln := run / cos(pitch)
		var mid := Vector3(side2 * run * 0.5, H + R + 0.15 - run * 0.5 * tan(pitch), zc)
		_box(roof, mid, Vector3(ln, 0.22, D + 0.8), ardesia, Vector3(0, 0, -side2 * pitch), "Falda")
	_box(roof, Vector3(0, H + R + 0.2, zc), Vector3(0.28, 0.2, D + 0.8), chiara, Vector3.ZERO, "Colmo")
	# facciata: contrafforti d'angolo con i pinnacoli, cornice marcapiano
	var front := _group(c, "Facciata")
	for side3: float in [-1.0, 1.0]:
		var ca := _group(front, "Angolo", Vector3(side3 * (W * 0.5 + 0.15), 0, F - 0.2))
		_box(ca, Vector3(0, 2.1, 0), Vector3(0.55, 4.2, 0.8), pietra, Vector3.ZERO, "Pilastro")
		_box(ca, Vector3(0, 4.35, 0), Vector3(0.45, 0.3, 0.6), chiara, Vector3.ZERO, "Cornice")
		_spike(ca, "Pinnacolo", Vector3(0, 4.5, 0), 0.34, 1.5, chiara)
	_box(front, Vector3(0, 4.5, F + 0.06), Vector3(W + 0.2, 0.16, 0.22), chiara, Vector3.ZERO, "Marcapiano")
	# torre campanaria sopra l'ingresso
	var TW := 2.8
	var tz := F - 0.02 - TW * 0.5
	var tower := _group(c, "Torre")
	_box(tower, Vector3(0, 4.8, tz), Vector3(TW, 9.6, TW), pietra, Vector3.ZERO, "Fusto")
	for side4: float in [-1.0, 1.0]:
		_box(tower, Vector3(side4 * (TW * 0.5 + 0.02), 4.7, F - 0.1), Vector3(0.45, 9.4, 0.6), pietra, Vector3.ZERO, "Lesena")
	_box(tower, Vector3(0, 9.75, tz), Vector3(TW + 0.3, 0.3, TW + 0.3), chiara, Vector3.ZERO, "Cornice")
	_box(tower, Vector3(0, 11.3, tz), Vector3(TW - 0.2, 2.8, TW - 0.2), pietra, Vector3.ZERO, "Cella")
	for k in 4:      # le bifore della cella, una per lato
		var face := _group(tower, "Bifora", Vector3(0, 0, tz), k * PI * 0.5)
		var out := (TW - 0.2) * 0.5 + 0.02
		for dx: float in [-0.27, 0.27]:
			_box(face, Vector3(dx, 10.95, out), Vector3(0.42, 1.4, 0.04), nero, Vector3.ZERO, "Vano")
			_box(face, Vector3(dx, 11.65, out), Vector3(0.3, 0.3, 0.04), nero, Vector3(0, 0, PI * 0.25), "Punta")
		_box(face, Vector3(0, 11.1, out + 0.03), Vector3(0.1, 1.6, 0.06), chiara, Vector3.ZERO, "Colonnina")
		_box(face, Vector3(0, 10.2, out + 0.05), Vector3(1.4, 0.12, 0.12), chiara, Vector3.ZERO, "Davanzale")
	_box(tower, Vector3(0, 12.82, tz), Vector3(TW + 0.2, 0.25, TW + 0.2), chiara, Vector3.ZERO, "Coronamento")
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_spike(tower, "Pinnacolo", Vector3(cx * (TW * 0.5 - 0.05), 12.95, tz + cz * (TW * 0.5 - 0.05)), 0.24, 1.3, chiara)
	_cyl(tower, "Guglia", Vector3(0, 12.95 + 2.8, tz), 1.25, 0.0, 5.6, 8, ardesia, Vector3(0, PI / 8.0, 0))
	_box(tower, Vector3(0, 19.0, tz), Vector3(0.14, 1.1, 0.14), chiara, Vector3.ZERO, "Croce")
	_box(tower, Vector3(0, 19.2, tz), Vector3(0.62, 0.13, 0.13), chiara, Vector3.ZERO, "CroceBraccio")
	# rosone e monofora sulla torre
	var rose := _group(c, "Rosone", Vector3(0, 5.7, F))
	_cyl(rose, "Anello", Vector3(0, 0, 0.06), 0.95, 0.95, 0.18, 24, chiara, Vector3(PI * 0.5, 0, 0))
	_cyl(rose, "Vetro", Vector3(0, 0, 0.16), 0.8, 0.8, 0.04, 24, vetro, Vector3(PI * 0.5, 0, 0))
	for k2 in 4:
		_box(rose, Vector3(0, 0, 0.19), Vector3(0.07, 1.6, 0.05), chiara, Vector3(0, 0, k2 * PI * 0.25), "Raggio")
	_cyl(rose, "Mozzo", Vector3(0, 0, 0.2), 0.16, 0.16, 0.06, 12, chiara, Vector3(PI * 0.5, 0, 0))
	var slit := _group(c, "Monofora", Vector3(0, 8.0, F))
	_box(slit, Vector3(0, 0, 0.03), Vector3(0.36, 1.1, 0.04), vetro, Vector3.ZERO, "Vetro")
	_box(slit, Vector3(0, 0.55, 0.03), Vector3(0.255, 0.255, 0.04), vetro, Vector3(0, 0, PI * 0.25), "VetroArco")
	# il portale: il vano nero (stesse misure di prima), stipiti, colonnine, arco acuto e ghimberga
	var door := _group(c, "Portale")
	_box(door, Vector3(0, 1.1, F + 0.06), Vector3(1.4, 2.2, 0.16), nero, Vector3.ZERO, "Vano")
	_box(door, Vector3(0, 2.25, F + 0.06), Vector3(1.0, 1.0, 0.16), nero, Vector3(0, 0, PI * 0.25), "PuntaArco")
	for side5: float in [-1.0, 1.0]:
		_box(door, Vector3(side5 * 0.82, 1.15, F + 0.1), Vector3(0.2, 2.3, 0.3), chiara, Vector3.ZERO, "Stipite")
		_cyl(door, "Colonnina", Vector3(side5 * 1.02, 1.2, F + 0.18), 0.08, 0.08, 2.0, 8, chiara)
		_box(door, Vector3(side5 * 1.02, 2.26, F + 0.18), Vector3(0.24, 0.14, 0.24), chiara, Vector3.ZERO, "Capitello")
		_box(door, Vector3(side5 * 0.44, 2.69, F + 0.1), Vector3(1.3, 0.18, 0.3), chiara, Vector3(0, 0, -side5 * PI * 0.25), "Arco")
		_box(door, Vector3(side5 * 0.575, 3.2, F + 0.15), Vector3(1.95, 0.16, 0.2), chiara, Vector3(0, 0, -side5 * 0.917), "Ghimberga")
	_spike(door, "Fiore", Vector3(0, 3.9, F + 0.15), 0.14, 0.55, chiara)
	_box(door, Vector3(0, 0.46, F + 0.6), Vector3(2.6, 0.12, 1.0), _stone("zoccolo"), Vector3.ZERO, "Gradino")
	_box(door, Vector3(0, 0.2, F + 0.8), Vector3(3.4, 0.4, 1.5), _stone("zoccolo"), Vector3.ZERO, "Sagrato")


## la cancellata a punte, con il battente aperto a destra
func _build_fence(root: Node3D) -> void:
	var iron := _paint(Color(0.34, 0.44, 0.56))
	var iron_lt := _paint(Color(0.52, 0.63, 0.74))
	var z := 5.0
	var x := -6.0
	while x <= 1.7:
		_post(root, Vector3(x, 0, z), 1.5, iron if int(x * 10.0) % 3 else iron_lt)
		x += 0.78
	for rail: float in [0.4, 1.24]:
		_box(root, Vector3(-2.15, rail, z), Vector3(7.8, 0.085, 0.085), iron_lt, Vector3.ZERO, "Traversa")
	# il battente aperto: parte dal montante e va verso la camera, in sbieco
	var gate := _group(root, "Battente")
	var from := Vector3(2.15, 0, z)
	var to := Vector3(3.5, 0, z + 1.7)
	for i in 6:
		_post(gate, from.lerp(to, i / 5.0), 1.82 - i * 0.02, iron)
	var mid := (from + to) * 0.5
	var turn := -atan2(to.z - from.z, to.x - from.x)
	for rail2: float in [0.45, 1.38, 1.64]:
		_box(gate, mid + Vector3(0, rail2, 0), Vector3(from.distance_to(to), 0.07, 0.07), iron, Vector3(0, turn, 0), "Traversa")


func _post(parent: Node3D, at: Vector3, h: float, m: Material) -> void:
	var p := _group(parent, "Sbarra", at)
	_box(p, Vector3(0, h * 0.5, 0), Vector3(0.075, h, 0.075), m, Vector3.ZERO, "Asta")
	for k in 4:      # la punta che si assottiglia
		_box(p, Vector3(0, h + 0.025 + k * 0.045, 0), Vector3(0.062 - k * 0.015, 0.05, 0.05), m, Vector3.ZERO, "Punta")


# ------------------------------------------------------------------ attori
## la figura, a cubi come tutte le altre del gioco: stesso costruttore (SideRigs.Vox) e stesso lato del cubo.
## Qui x e' di lato, y in su, z verso l'obiettivo. E' in controluce: ogni cubo ha il suo tono quasi nero e quelli
## sul bordo prendono la luce azzurra che arriva da dietro.
func _build_figure(n: Node3D) -> void:
	var v := SideRigs.Vox.new()
	var ink := Color.WHITE
	v.box(-2, 0, -1, 4, 5, 3, ink)                                   # veste
	v.box(-3, 0, -1, 1, 3, 2, ink).box(2, 0, -1, 1, 3, 2, ink)
	v.box(-2, 5, -1, 4, 3, 3, ink)                                   # vita
	v.box(-3, 8, -1, 6, 2, 3, ink).box(-4, 10, -1, 8, 1, 3, ink)    # busto che si allarga
	v.box(-5, 11, -1, 10, 1, 3, ink).box(-4, 12, -1, 8, 1, 3, ink)   # spalle larghe e spioventi
	for side: int in [-5, 4]:                                        # braccia, staccate dal fianco in basso
		v.box(side, 7, 0, 1, 4, 2, ink)
	v.box(-5, 5, 0, 1, 2, 1, ink).box(4, 5, 0, 1, 2, 1, ink)         # mani
	v.box(-2, 13, -1, 4, 1, 3, ink)                                  # il collo, piu' stretto di testa e spalle
	v.ell(Vector3(0, 16.1, 0), Vector3(2.7, 2.5, 2.2), ink)          # testa tonda, senza punte in cima
	v.box(-3, 14, -1, 6, 2, 2, ink)                                  # i capelli lunghi ai lati del viso
	v.put(Vector3i(-4, 14, 0), ink)                                  # una ciocca sola, da un lato
	var rng := RandomNumberGenerator.new()
	rng.seed = 87
	var inside := Color(0.006, 0.01, 0.024)
	var edge := Color(0.035, 0.085, 0.17)
	for k: Vector3i in v.m.keys():
		var rim: bool = not v.m.has(k + Vector3i(1, 0, 0)) or not v.m.has(k + Vector3i(-1, 0, 0)) or not v.m.has(k + Vector3i(0, 1, 0))
		var col: Color = edge if rim else inside
		v.m[k] = SideRigs.mul(col, rng.randf_range(0.55, 1.45))
	var m := _paint(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(n, "Corpo", _cube_mesh_of(v), m, Vector3.ZERO)
	# un alone sottile sul contorno: la luce che gli passa attorno
	_soft(n, Vector3(0, 1.2, -0.3), Vector2(1.5, 2.6), Color(0.1, 0.25, 0.55, 0.3), true, "Alone")


## le facce visibili dei cubi, con la cima piu' chiara e il fondo piu' scuro: la luce della scena e' dipinta
func _cube_mesh_of(v: SideRigs.Vox) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := SideRigs.V
	var faces := [
		[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)], 0.8],
		[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1)], 0.8],
		[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)], 1.7],
		[Vector3i(0, -1, 0), [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)], 0.45],
		[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)], 1.0]]
	for k: Vector3i in v.m:
		for f: Array in faces:
			if v.m.has(k + (f[0] as Vector3i)):
				continue
			var col := SideRigs.mul(v.m[k], float(f[2]))
			var q: Array = f[1]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.add_vertex((Vector3(k) + (q[i] as Vector3)) * side)
	return st.commit()


## il ramo scuro che passa davanti all'obiettivo
func _build_branch(n: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var leaf := _paint(Color(0.012, 0.016, 0.014))
	for i in 150:
		var k := rng.randf()
		var centre := Vector3(0.4, 3.1, 0).lerp(Vector3(-0.35, 3.75, 0), k * k)
		var spread := lerpf(0.34, 0.07, k)
		if rng.randf() < 0.4:      # la chioma da cui parte, verso il bordo
			centre = Vector3(0.55, rng.randf_range(2.4, 3.5), 0)
			spread = 0.24
		_box(n, centre + Vector3(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread), rng.randf_range(-0.15, 0.15)),
				Vector3.ONE * rng.randf_range(0.05, 0.15), leaf, Vector3(rng.randf(), rng.randf(), rng.randf()), "Foglia")


## un battente del portone: va da x = 0 (cardine) verso il centro del vano; way = -1 per quello di destra
func _build_leaf(n: Node3D, way: float) -> void:
	var wood := _paint(Color(0.12, 0.052, 0.045))
	var inset := _paint(Color(0.075, 0.032, 0.032))
	_box(n, Vector3(way * 0.345, 1.075, 0), Vector3(0.69, 2.15, 0.07), wood, Vector3.ZERO, "Asse")
	for k in 3:
		for face: float in [-0.042, 0.042]:
			_box(n, Vector3(way * 0.345, 0.38 + k * 0.69, face), Vector3(0.46, 0.52, 0.015), inset, Vector3.ZERO, "Riquadro")
	_box(n, Vector3(way * 0.58, 1.0, 0.08), Vector3(0.06, 0.06, 0.05), _paint(Color(0.4, 0.36, 0.3)), Vector3.ZERO, "Maniglia")
