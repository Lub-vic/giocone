extends SceneTree

# COSTRUZIONE DELLA CUTSCENE DELLA CAMPANA (base: torre, campana, monti, paese). Si lancia cuoci.gd
var m
var sk
var rn := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _torre(o, c: Vector2) -> void:
	var base: float = 0.0
	var R := 3.2
	var pietre := [Color(0.34, 0.33, 0.36), Color(0.29, 0.29, 0.33), Color(0.38, 0.35, 0.34), Color(0.25, 0.27, 0.27)]
	var corsi := 26
	for k in corsi:
		var y := base + k * 0.55
		var r := R * (1.0 - k * 0.006)
		for lato in 4:
			var b := Basis(Vector3.UP, lato * PI / 2.0)
			var x := -r + (0.4 if k % 2 == 0 else 0.0)
			while x < r - 0.2:
				var l := rn.randf_range(0.7, 1.25)
				l = minf(l, r - x)
				var porta: bool = lato == 0 and absf(x + l * 0.5) < 0.9 and k < 5
				var feritoia: bool = absf(x + l * 0.5) < 0.5 and k % 7 >= 4 and k > 6 and k < 17
				var bifora: bool = absf(x + l * 0.5) < 2.0 and k >= 18 and k < 25
				var crollo: bool = k > 21 and rn.randf() < (k - 21) * 0.16 * (1.6 if lato == 1 else 0.6)
				if not (porta or feritoia or bifora or crollo):
					var col: Color = pietre[rn.randi() % 4]
					o.box(Transform3D(b, Vector3(c.x, y, c.y) + b * Vector3(x + l * 0.5, 0.27, r + rn.randf_range(-0.05, 0.07))), Vector3(l - 0.05, 0.52, 0.6), col, 0.06)
				x += l
		# cornici sporgenti
		if k in [6, 17, 25]:
			for lato in 4:
				var b := Basis(Vector3.UP, lato * PI / 2.0)
				if k < 25 or lato != 1:
					o.box(Transform3D(b, Vector3(c.x, y + 0.55, c.y) + b * Vector3(0, 0, r + 0.2)), Vector3(r * 2.0 + 0.9, 0.3, 0.75), Color(0.42, 0.4, 0.4), 0.04)
	# contrafforti agli spigoli, a gradoni
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for g in 4:
				var s := 1.5 - g * 0.28
				o.box(Transform3D(Basis(Vector3.UP, atan2(sx, sz)), Vector3(c.x + sx * (R + 0.25), base + 1.3 + g * 2.5, c.y + sz * (R + 0.25))), Vector3(s * 0.8, 2.6, s), pietre[g % 4].darkened(0.1), 0.05)
	# trave, campana di bronzo e tetto sfondato
	var alto := base + 22 * 0.55
	o.box(Transform3D(Basis(), Vector3(c.x, alto + 0.9, c.y + 0.0)), Vector3(6.2, 0.4, 0.4), Color(0.2, 0.13, 0.08), 0.05)
	var bronzo := Color(0.62, 0.45, 0.16)
	var tetto := base + corsi * 0.55 + 0.2
	for i in 16:
		var a := i * TAU / 16.0
		if i in [2, 3, 4, 9]:
			var p := Vector3(c.x + cos(a) * 1.5, tetto + 1.6, c.y + sin(a) * 1.5)
			o.box(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.85), p), Vector3(0.22, 4.6, 0.22), Color(0.17, 0.11, 0.07), 0.05)
			continue
		var p0 := Vector3(c.x + cos(a - 0.2) * 3.9, tetto, c.y + sin(a - 0.2) * 3.9)
		var p1 := Vector3(c.x + cos(a + 0.2) * 3.9, tetto, c.y + sin(a + 0.2) * 3.9)
		o.tri(p0, Vector3(c.x, tetto + 4.2, c.y), p1, Color(0.2, 0.16, 0.2).lightened(rn.randf() * 0.08))
	# macerie ai piedi
	for i in 0:
		var a := rn.randf() * TAU
		var d := rn.randf_range(3.8, 9.0)
		o.box(Transform3D(Basis.from_euler(Vector3(rn.randf(), rn.randf() * 6.0, rn.randf())), Vector3(c.x + cos(a) * d, base + 0.1, c.y + sin(a) * d)),
			Vector3(rn.randf_range(0.3, 1.0), rn.randf_range(0.25, 0.5), rn.randf_range(0.3, 0.7)), pietre[rn.randi() % 4], 0.08)


func _piatto(col: Color) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.albedo_color = col
	s.disable_fog = true
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	return s


func _metti(mesh: Mesh, mt: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mt
	mi.position = pos
	mi.extra_cull_margin = 400.0
	sk.vp.add_child(mi)


## l'orizzonte: tre catene di monti sempre piu' chiare, la nebbia in valle, il villaggio acceso e la luna
func _lontano(c: Vector2, verso: Vector2, citta := false) -> void:
	var base: float = sk.elev_at(c.x, c.y) - 9.0
	var rumore := FastNoiseLite.new()
	rumore.frequency = 1.0
	var catene := [[95.0, 7.0, Color(0.045, 0.055, 0.09)], [130.0, 17.0, Color(0.09, 0.11, 0.17)], [175.0, 34.0, Color(0.16, 0.19, 0.27)]]
	for k in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var R: float = catene[k][0]
		var alto: float = catene[k][1]
		var col: Color = catene[k][2].darkened(0.25) if not citta else [Color(0.012, 0.022, 0.045), Color(0.022, 0.045, 0.085), Color(0.045, 0.09, 0.15)][k]
		var prima: Array = []
		for i in 361:
			var a := i * TAU / 360.0
			var q := Vector3(cos(a), 0, sin(a))
			var n := rumore.get_noise_2d(cos(a) * (5.0 + k * 2.0) + k * 17.0, sin(a) * (5.0 + k * 2.0))
			var fine := rumore.get_noise_2d(cos(a) * 40.0, sin(a) * 40.0 + k * 31.0)
			var h := alto * (0.55 + n * 1.1 + fine * 0.22)
			var su := q * R + Vector3(0, maxf(h, 1.0), 0)
			var giu := q * R + Vector3(0, -45.0, 0)
			if not prima.is_empty():
				for v: Array in [[prima[0], col], [su, col], [giu, col.darkened(0.7)], [prima[0], col], [giu, col.darkened(0.7)], [prima[1], col.darkened(0.7)]]:
					st.set_color(v[1])
					st.add_vertex(v[0])
			prima = [su, giu]
		_metti(st.commit(), _piatto(Color.WHITE), Vector3(c.x, base, c.y))
	# il villaggio, laggiu'
	var lato := Vector2(-verso.y, verso.x)
	for i in 0:
		var p: Vector2 = c + verso * rn.randf_range(66.0, 90.0) + lato * rn.randfn(-16.0, 9.0)
		var casa := BoxMesh.new()
		casa.size = Vector3(rn.randf_range(1.4, 2.8), rn.randf_range(1.0, 2.2), rn.randf_range(1.4, 2.4))
		var y := base + 2.0 + rn.randf() * 1.5
		_metti(casa, _piatto(Color(0.035, 0.035, 0.06)), Vector3(p.x, y, p.y))
		var tetto := PrismMesh.new()
		tetto.size = Vector3(casa.size.x * 1.15, rn.randf_range(0.8, 1.6), casa.size.z * 1.1)
		_metti(tetto, _piatto(Color(0.05, 0.045, 0.075)), Vector3(p.x, y + (casa.size.y + tetto.size.y) * 0.5, p.y))
		for w in rn.randi_range(0, 2):
			var f := BoxMesh.new()
			f.size = Vector3(0.28, 0.4, 0.28)
			_metti(f, _piatto(Color(1.0, 0.72, 0.28)), Vector3(p.x, y + rn.randf_range(-0.3, 0.3), p.y) + Vector3(-verso.x, 0, -verso.y) * casa.size.x * 0.55 + Vector3(lato.x, 0, lato.y) * (w - 0.5) * 0.8)
	var luna := SphereMesh.new()
	luna.radius = 8.0
	luna.height = 16.0
	var dir: Vector2 = verso.rotated(-0.38)
	_metti(luna, _piatto(Color(0.9, 0.93, 1.0)), Vector3(c.x + dir.x * 200.0, base + 68.0, c.y + dir.y * 200.0))


## la campana: profilo tornito, un lato scaldato dalle lanterne, e un alone attorno
func _campana(c: Vector2) -> void:
	var y0: float = sk.elev_at(c.x, c.y) + 22 * 0.55 - 1.7
	var profilo := [[1.72, 0.0], [1.58, 0.18], [1.28, 0.42], [1.05, 0.9], [0.92, 1.5], [0.78, 1.95], [0.45, 2.2], [0.0, 2.3]]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a0 := i * TAU / 20.0
		var a1 := (i + 1) * TAU / 20.0
		for k in profilo.size() - 1:
			var p: Array = profilo[k]
			var q: Array = profilo[k + 1]
			for v: Array in [[a0, p], [a1, p], [a1, q], [a0, p], [a1, q], [a0, q]]:
				var dirz := Vector2(cos(v[0]), sin(v[0]))
				var luce := 0.35 + 0.65 * pow(maxf(dirz.dot(Vector2(-0.6, 0.8).rotated(0.0)), 0.0), 1.5) + 0.25 * maxf(-dirz.x, 0.0)
				var col := Color(0.86, 0.55, 0.14) * luce
				if k == 0 or k == 2:
					col *= 1.2
				col.a = 1.0
				s.set_color(col)
				s.add_vertex(Vector3(dirz.x * v[1][0], v[1][1], dirz.y * v[1][0]))
	_metti(s.commit(), _piatto(Color.WHITE), Vector3(c.x, y0, c.y))
	var bocca := TorusMesh.new()
	bocca.inner_radius = 1.62
	bocca.outer_radius = 1.82
	_metti(bocca, _piatto(Color(0.45, 0.27, 0.06)), Vector3(c.x, y0, c.y))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.65, 0.25, 0.2), Color(1.0, 0.55, 0.15, 0.07), Color(1.0, 0.5, 0.1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var alone := _piatto(Color.WHITE)
	alone.vertex_color_use_as_albedo = false
	alone.albedo_texture = tx
	alone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	alone.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	alone.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quadro := QuadMesh.new()
	quadro.size = Vector2(8, 8)
	_metti(quadro, alone, Vector3(c.x, y0 + 0.9, c.y))
	for lato: float in [-1.0, 1.0]:
		var lume := BoxMesh.new()
		lume.size = Vector3(0.3, 0.45, 0.3)
		_metti(lume, _piatto(Color(1.0, 0.85, 0.45)), Vector3(c.x + lato * 2.1, y0 + 0.5, c.y + 0.6 * lato))


## il villaggio laggiu': in una valle piana, fra campi e una strada, con case, campanile e finestre accese
func _paese(c: Vector2, verso: Vector2) -> void:
	var lato := Vector2(-verso.y, verso.x)
	var centro := c + verso * 56.0 - lato * 41.0
	var cima: float = sk.elev_at(c.x, c.y) - 3.5
	# il fondovalle: un'unica piana a campi dal piede della collina fino ai monti (nessun bordo in vista)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# terra scura come quella del mondo, con chiazze morbide: il colore sta sui vertici e sfuma, niente appezzamenti
	var rumore := FastNoiseLite.new()
	rumore.seed = 7
	rumore.frequency = 0.045
	var lontana := Color(0.055, 0.064, 0.098)
	for i in 240:
		for k in 36:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ang := ((i + q.x) % 240) * TAU / 240.0
				var r := 34.0 + (k + q.y) * 2.0
				var v := Vector2(cos(ang), sin(ang)) * r
				var col := Color(0.022, 0.028, 0.04).lerp(Color(0.04, 0.043, 0.052), clampf(rumore.get_noise_2dv(v) * 1.6 + 0.5, 0.0, 1.0))
				st.set_color(col.lerp(lontana, smoothstep(60.0, 105.0, r)))
				st.add_vertex(Vector3(c.x + v.x, cima, c.y + v.y))
	_metti(st.commit(), _piatto(Color.WHITE), Vector3.ZERO)
	# macchie di bosco nella valle, fitte e di taglie diverse, con una radura attorno al paese
	var bosco := SurfaceTool.new()
	bosco.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caso := RandomNumberGenerator.new()
	caso.seed = 41
	var folto := FastNoiseLite.new()
	folto.seed = 19
	folto.frequency = 0.07
	for i in 9000:
		var r := sqrt(caso.randf_range(34.0 * 34.0, 100.0 * 100.0))
		var v := Vector2.from_angle(caso.randf() * TAU) * r
		if folto.get_noise_2dv(v) < 0.08 or (c + v).distance_to(centro) < 17.0:
			continue
		var alto := caso.randf_range(1.2, 3.0)
		var largo := alto * caso.randf_range(0.24, 0.38)
		var piede := Vector3(c.x + v.x, cima, c.y + v.y)
		var tinta := Color(0.01, 0.017, 0.024).lerp(Color(0.028, 0.036, 0.058), smoothstep(55.0, 110.0, r))
		for lato_n in 5:
			var a0 := lato_n * TAU / 5.0
			var a1 := (lato_n + 1) * TAU / 5.0
			for punto: Vector3 in [Vector3(cos(a0) * largo, 0.0, sin(a0) * largo), Vector3(0.0, alto, 0.0), Vector3(cos(a1) * largo, 0.0, sin(a1) * largo)]:
				bosco.set_color(tinta.lightened(0.04 if lato_n < 2 else 0.0))
				bosco.add_vertex(piede + punto)
	_metti(bosco.commit(), _piatto(Color.WHITE), Vector3.ZERO)
	for i in 30:
		var strada := BoxMesh.new()
		strada.size = Vector3(2.2, 0.16, 1.1)
		var q := centro + lato * (i - 15) * 1.9 + verso * sin(i * 0.4) * 2.0
		_metti(strada, _piatto(Color(0.17, 0.16, 0.17)), Vector3(q.x, cima + 0.05, q.y))
	for i in 34:
		var o := Vector2(rn.randfn(0.0, 6.0), rn.randfn(0.0, 6.0)).limit_length(13.0)
		var p := centro + o
		var y := cima + 0.1
		var s := Vector3(rn.randf_range(1.6, 2.8), rn.randf_range(1.2, 2.2), rn.randf_range(1.6, 2.4))
		var chiesa := i == 0
		if chiesa:
			s = Vector3(1.8, 6.0, 1.8)
		var casa := BoxMesh.new()
		casa.size = s
		_metti(casa, _piatto(Color(0.09, 0.085, 0.11)), Vector3(p.x, y + s.y * 0.5, p.y))
		var tetto := PrismMesh.new()
		tetto.size = Vector3(s.x * 1.2, 3.2 if chiesa else 1.2, s.z * 1.1)
		_metti(tetto, _piatto(Color(0.19, 0.09, 0.07)), Vector3(p.x, y + s.y + tetto.size.y * 0.5, p.y))
		var f := BoxMesh.new()
		f.size = Vector3(0.4, 0.55, 0.4)
		for w in rn.randi_range(1, 2):
			var off := -verso * (s.x * 0.52) + lato * ((w - 0.5) * 0.8)
			_metti(f, _piatto(Color(1.0, 0.72, 0.28)), Vector3(p.x + off.x, y + s.y * 0.5, p.y + off.y))


func _anima(_m, _cam: Camera3D, _c: Vector2, _v: Vector2, _viva: MeshInstance3D) -> void:
	pass


func _run() -> void:
	var a: Array = ["", 296, 496, "anim"]
	rn.seed = 7
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	for i in 5:
		await process_frame
	m.auto_doors = false
	m.build_area("world")
	m.state = "play"
	m.spawns.clear()
	var c := Vector2(float(a[1]), float(a[2]))
	var villaggio := Vector2(142.5, 590.0)
	var verso := (villaggio - c).normalized()
	m.weather_t = 9999.0
	m.set_weather("")
	var tappe: Array = []
	for k in 6:
		tappe.append(c.lerp(villaggio, k / 5.0))
	for p: Vector2 in tappe:
		m.ensure_area(p * 16.0, 3)
	for i in 200:
		m.player.position = (c - verso * 24.0) * 16.0
		m.player.inv = 1.0
		m.enemies.clear()
		m.state = "play"
		await process_frame
	sk = m.skin
	m.hud.visible = false
	var o = load("res://scripts/w3d_build.gd").new()
	o.auto_mat = true
	o.sat = 1.3
	o.con = 1.25
	_torre(o, c)
	var og = load("res://scripts/oggetti_scene.gd")
	for i in 260:
		var ang := rn.randf() * TAU
		var d := rn.randf_range(8.0, 34.0)
		var p := c + Vector2(cos(ang), sin(ang)) * d
		var tipo: String = ["pino", "pino", "albero_secco", "masso", "masso", "cespuglio", "lapide", "lapide_spezzata", "croce"][rn.randi() % 9]
		if d > 20.0 and tipo.begins_with("lapide"):
			tipo = "pino"
		if a[3] == "deserto" and tipo in ["pino", "cespuglio"]:
			tipo = "albero_secco" if i % 3 != 0 else "masso"
		# libero il corridoio di vista fra camera e torre
		if (p - c).dot(-verso) > 0.0 and absf((p - c).cross(verso)) < 7.0:
			continue
		if og.ha(tipo):
			og.metti(o, tipo, Transform3D(Basis(Vector3.UP, rn.randf_range(-0.4, 0.4)), Vector3(p.x, 0.0, p.y)), p, rn, [], [], true)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	mi.material_override = sk.mat
	mi.extra_cull_margin = 80.0
	sk.vp.add_child(mi)
	var cam := Camera3D.new()
	sk.vp.add_child(cam)
	cam.far = 500.0
	cam.make_current()
	for i in 3:
		sk.fade_a = 160.0
		sk._stream(true)
		await process_frame
	_lontano(c, verso)
	_campana(c)
	if a[3] in ["b", "capovolta", "anim"]:
		_paese(c, verso)
	await _anima(m, cam, c, verso, mi)
	return
