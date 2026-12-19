extends "res://scripts/forge_debito_gobbo.gd"
## IL DEBITO come fresa da galleria: un verme di lamiera a segmenti che esce dalla lava e si china verso chi guarda, con in cima
## un disco di anelli concentrici pieni di denti che girano in senso opposto. Al centro un'iride di sei petali copre il cuore:
## quando si apre (set_mask) gli anelli rallentano e il cuore brucia scoperto. Stesso uso del gobbo: build(), anima(), set_mask(), cuore.

const INCL := 0.32      # quanto il disco guarda in alto (rad)

var anelli: Array = []      # {nodo, vel, ang}
var occhi_pos: Array = []   # occhietti sul corpo: [posizione, raggio]
var occhi: Array = []
var petali: Array = []      # {nodo, a}
var testa_pos := Vector3(0, 95, 10)
var testa_base := Basis.IDENTITY
var escala := 1.0           # la bocca puo' stare su un corpo piu' piccolo (gobbo)


static func _frame(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := Vector3.UP.cross(z)
	if x.length() < 0.1:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)


func build(parent: Node3D, scale_v: float) -> Node3D:
	v = scale_v
	var root := Node3D.new()
	root.name = "Fresa"
	parent.add_child(root)
	rig_root = root
	anelli.clear()
	petali.clear()
	occhi_pos.clear()
	occhi.clear()
	_corpo(root)
	_testa_fresa(root)
	_luci_fresa(root)
	arms.clear()
	return root


## il verme: nove segmenti sulla spina, con fascette cromate, giunti di cavo con la brace dentro, cavi che pendono
func _corpo(root: Node3D) -> void:
	var spina: Array = [Vector3(0, -70, -175), Vector3(0, -5, -160), Vector3(0, 55, -120), Vector3(0, 76, -47), testa_pos]
	var kinds: Array = ["iron", "nera", "iron", "rust"]
	var n := 9
	for k in n:
		var t0 := 0.02 + 0.9 * float(k) / n
		var t1 := 0.02 + 0.9 * float(k + 1) / n - 0.04
		var a: Vector3 = _spline(spina, t0)
		var b: Vector3 = _spline(spina, t1)
		var rad := lerpf(48.0, 38.0, t0)
		tube([a, b], [rad, rad], str(kinds[k % 4]), 16, 0.03, 0, 0.1, 2)
		var fr := _frame(b - a)
		torus(a, fr, rad * 1.03, 2.4, "chrome", 16, 4)
		torus(b, fr, rad * 1.03, 2.4, "chrome", 16, 4)
		if k < n - 1:
			var c: Vector3 = _spline(spina, 0.02 + 0.9 * float(k + 1) / n)
			tube([b, c], [rad * 0.95, rad * 0.95], "lingua", 14, 0.16, 7, 0.1, 3)
			occhi_pos.append([(b + c) * 0.5 + Vector3(rad * 1.0, 0, 0), 3.6 + 2.0 * hash3(k, 1.0, 2.0)])
			occhi_pos.append([(b + c) * 0.5 - Vector3(rad * 1.0, 0, 0), 3.0 + 2.0 * hash3(k, 3.0, 2.0)])
	for i in 8:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var pp: Vector3 = _spline(spina, 0.12 + i * 0.09)
		var st := pp + Vector3(sd * 40.0, 14.0, 0.0)
		tube([st, st + Vector3(sd * 14.0, -20.0, -6.0), st + Vector3(sd * 22.0, -58.0, -10.0)], [3.0, 2.6, 2.2], "cable", 6, 0.05, 0, 0.1, 8)
	# fasci di cavi che pendono dai giunti verso la lava: neri e, uno su tre, rossi come vene
	for k in n - 1:
		var tj := 0.02 + 0.9 * float(k + 1) / n - 0.02
		var pj: Vector3 = _spline(spina, tj)
		var fj := _frame(_spline(spina, minf(1.0, tj + 0.01)) - _spline(spina, tj - 0.01))
		var rj := lerpf(48.0, 38.0, tj)
		for c in 4:
			var ang := TAU * hash3(k, c, 5.0)
			var st: Vector3 = pj + (fj.x * cos(ang) + fj.y * sin(ang)) * rj * 0.95
			var sd := 1.0 if cos(ang) > 0.0 else -1.0
			var far := 30.0 + 60.0 * hash3(k, c, 7.0)
			var th := 2.2 + 2.6 * hash3(k, c, 8.0)
			var kc := "red" if c % 3 == 0 else "cable"
			tube([st, st + Vector3(sd * far * 0.5, -10.0 - far * 0.3, (hash3(k, c, 9.0) - 0.5) * 40.0), st + Vector3(sd * far * 0.9, -50.0 - far * 0.5, (hash3(k, c, 10.0) - 0.5) * 60.0), st + Vector3(sd * far * 0.8, -100.0, (hash3(k, c, 11.0) - 0.5) * 60.0)], [th, th, th * 0.9, th * 0.8], kc, 6, 0.1, 0, 0.1, 12)
		# punte d'osso che bucano la carne del giunto
		for bs in 2:
			var ab := TAU * hash3(k, bs, 21.0)
			var out := fj.x * cos(ab) + fj.y * sin(ab)
			tube([pj + out * rj * 0.9, pj + out * (rj + 20.0) + fj.z * 7.0], [2.6, 0.3], "bone", 5, 0.1, 0, 0.1, 3)
	# protuberanze: cisti e bubboni di carne sul corpo, alcuni con un occhio, qualche sacca che brilla
	for i in 24:
		var tt := 0.06 + 0.8 * hash3(i, 1.0, 1.0)
		var pp: Vector3 = _spline(spina, tt)
		var ff := _frame(_spline(spina, minf(1.0, tt + 0.01)) - _spline(spina, tt - 0.01))
		var aa := TAU * hash3(i, 2.0, 1.0)
		var rr := lerpf(48.0, 38.0, tt)
		var rs := 5.0 + 9.0 * hash3(i, 3.0, 1.0)
		var dirr := ff.x * cos(aa) + ff.y * sin(aa)
		var at := pp + dirr * rr * 0.98
		var kk := "lingua" if i % 3 == 0 else ("red" if i % 3 == 1 else "skin")
		blob(at, Vector3(rs, rs * 0.9, rs), kk, 0.35, 2, 0.1)
		if i % 4 == 0:
			occhi_pos.append([at + dirr * rs * 0.8, 2.6 + 1.6 * hash3(i, 4.0, 1.0)])
		if i % 6 == 2:
			blob(at + dirr * rs * 0.9, Vector3.ONE * rs * 0.45, "ember", 0.2, 1, 0.1)
	# vene rosse a spirale lungo tutto il corpo
	for vn in 5:
		var vp: Array = []
		for s in 10:
			var ts := 0.08 + 0.82 * float(s) / 9.0
			var pv: Vector3 = _spline(spina, ts)
			var fv := _frame(_spline(spina, minf(1.0, ts + 0.01)) - _spline(spina, ts - 0.01))
			var av := TAU * float(vn) / 5.0 + ts * 5.0
			vp.append(pv + (fv.x * cos(av) + fv.y * sin(av)) * lerpf(48.0, 38.0, ts) * 1.02)
		tube(vp, [2.2, 2.6, 2.0, 2.6, 2.2, 2.6, 2.0, 2.6, 2.2, 2.0], "red", 5, 0.2, 0, 0.1, 30)
	body = _flush(root, "corpo", 1)
	for oc: Array in occhi_pos:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = float(oc[1]) * v
		ball.height = float(oc[1]) * 2.0 * v
		ball.radial_segments = 6
		ball.rings = 3
		eye.mesh = ball
		eye.material_override = _glow(Color(1.0, 0.05, 0.02), 6.5)
		eye.position = (oc[0] as Vector3) * v
		eye.scale = Vector3(1.0, 0.7, 1.0)
		body.add_child(eye)
		occhi.append(eye)


## il disco: collare, quattro anelli (ognuno un nodo che gira), iride di sei petali, il cuore nel fondo
func _testa_fresa(root: Node3D) -> void:
	head = Node3D.new()
	head.name = "testa"
	root.add_child(head)
	testa_base = _frame(Vector3(0, sin(INCL), cos(INCL)))
	head.transform = Transform3D(testa_base.scaled(Vector3.ONE * escala), testa_pos * v)
	var col: Array = []
	for zi in 6:
		var fz2 := float(zi) / 5.0
		var rowc: Array = []
		for j in 20:
			var ac := TAU * j / 20.0
			var rc := (64.0 - 20.0 * fz2) * (1.0 + 0.06 * sin(j * 3.0 + zi))
			rowc.append(Vector3(cos(ac) * rc, sin(ac) * rc, -2.0 - 44.0 * fz2))
		col.append(rowc)
	_loft("lingua", col, true, 0.1)
	torus(Vector3(0, 0, -2), Basis.IDENTITY, 66.0, 6.5, "lingua", 24, 5)
	torus(Vector3(0, 0, -20), Basis.IDENTITY, 52.0, 3.0, "red", 20, 4)
	# fili di bava che colano dal labbro in basso
	var gl := testa_base.inverse() * Vector3(0, -1, 0)
	for i in 16:
		var a3 := atan2(gl.y, gl.x) + (hash3(i, 1.0, 4.0) - 0.5) * 2.6
		var b3 := Vector3(cos(a3) * 66.0, sin(a3) * 66.0, 3.0)
		var l3 := 18.0 + 46.0 * hash3(i, 2.0, 4.0)
		tube([b3, b3 + gl * l3 * 0.5 + Vector3(0, 0, 5.0), b3 + gl * l3 + Vector3(0, 0, 2.0)], [1.5, 1.1, 0.5], "pale", 5, 0.0, 0, 0.1, 6)
	# l'imbuto: la parete interna della bocca, di carne grinzosa, si restringe fino alla gola
	var imb: Array = []
	for zi in 8:
		var fz := float(zi) / 7.0
		var row: Array = []
		for j in 24:
			var aj := TAU * j / 24.0
			var rj := (16.0 + 48.0 * fz) * (1.0 + 0.09 * sin(j * 3.0 + zi * 1.7) + 0.05 * sin(j * 7.0 + zi))
			row.append(Vector3(cos(aj) * rj, sin(aj) * rj, -36.0 + 36.0 * fz))
		imb.append(row)
	_loft("gola", imb.slice(0, 4), true, 0.1)
	_loft("red", imb.slice(3, 8), true, 0.1)
	_flush(head, "collare", 2)
	var defs: Array = [[17.0, 27.0, 5, 22.0, 8.0, "lingua", 0.9, -30.0, Vector3(0.06, 0.04, 0.0)], [29.0, 41.0, 8, 35.0, 18.0, "red", -0.6, -20.0, Vector3(-0.05, 0.06, 0.0)], [43.0, 55.0, 13, 49.0, 22.0, "lingua", 0.4, -10.0, Vector3(0.04, -0.06, 0.0)], [57.0, 67.0, 16, 62.0, 18.0, "red", -0.25, 0.0, Vector3(-0.03, 0.03, 0.0)]]
	for d: Array in defs:
		_anello(float(d[0]), float(d[1]), int(d[2]), float(d[3]), float(d[4]), str(d[5]))
		var nodo := _flush(head, "anello_%d" % anelli.size(), 2)
		anelli.append({"nodo": nodo, "vel": float(d[6]), "ang": 0.0, "z": float(d[7]), "tilt": d[8]})
	# il fondo buio e il cuore
	blob(Vector3(0, 0, -44), Vector3(28, 28, 4), "gola", 0.0, 2, 0.1)
	# il cuore e' attaccato: un gambo di carne dal fondo della gola e sei arterie che salgono alle pareti dell'imbuto
	tube([Vector3(0, 0, -44), Vector3(0, 0, -34), Vector3(0, 0, -22)], [11.0, 8.0, 7.0], "red", 10, 0.12, 5, 0.1, 6)
	for ar in 6:
		var aa := TAU * (float(ar) + 0.4 * hash3(ar, 1.0, 12.0)) / 6.0
		var ca := cos(aa)
		var sa := sin(aa)
		tube([Vector3(ca * 5.0, sa * 5.0, -16.0), Vector3(ca * 14.0, sa * 14.0, -24.0), Vector3(ca * 24.0, sa * 24.0, -28.0), Vector3(ca * 33.0, sa * 33.0, -22.0)], [3.0, 2.6, 2.2, 2.0], "red", 6, 0.15, 0, 0.1, 12)
	_flush(head, "fondo", 2)
	for i in 6:
		box(Vector3(-8.5, 0, 0), Vector3(17, 17.5, 2.5), "lingua")
		box(Vector3(-15.0, 3.5, 1.8), Vector3(2.2, 3.2, 2.4), "dente")
		box(Vector3(-15.0, -3.5, 1.8), Vector3(2.2, 3.2, 2.4), "dente")
		var pn := _flush(head, "petalo_%d" % i, 2)
		petali.append({"nodo": pn, "a": TAU * i / 6.0})
	cuore = MeshInstance3D.new()
	cuore.name = "cuore"
	var sf := SphereMesh.new()
	sf.radius = 12.0 * v
	sf.height = 24.0 * v
	sf.radial_segments = 8
	sf.rings = 4
	cuore.mesh = sf
	cuore.material_override = _glow(Color(1.0, 0.4, 0.08), 4.5)
	cuore.position = Vector3(0, 0, -12.0) * v
	head.add_child(cuore)
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.45, 0.15)
	luce.light_energy = 3.0
	luce.omni_range = 60.0 * v
	luce.light_cull_mask = LAYER
	cuore.add_child(luce)
	throat = _lamp(head, Vector3(0, 0, 4.0), Color(1.0, 0.42, 0.08), 0.0, 44.0)
	set_mask(0.0)


## un anello: piastra piatta, filo di brace sul bordo, denti lunghi curvati lungo la rotazione
func _anello(ri: float, ro: float, nt: int, rm: float, lt: float, kind: String) -> void:
	var m := 28
	var prof: Array = [Vector2(ri, 3.5), Vector2(ro, 3.5), Vector2(ro, -3.5), Vector2(ri, -3.5), Vector2(ri, 3.5)]
	var rows: Array = []
	for pv: Vector2 in prof:
		var row: Array = []
		for j in m:
			var a := TAU * j / m
			row.append(Vector3(cos(a) * pv.x, sin(a) * pv.x, pv.y))
		rows.append(row)
	_loft(kind, rows, true, 0.1)
	torus(Vector3(0, 0, 3.8), Basis.IDENTITY, ro, 2.4, "lingua", 28, 4)
	# denti umani, smussati e storti, in due file sfalsate, curvi verso il centro come in una lampreda
	for row in 2:
		var rr := rm + (float(row) - 0.5) * (ro - ri) * 0.45
		for i in nt:
			var a2 := TAU * (float(i) + 0.5 * row + (hash3(i, rm, float(row)) - 0.5) * 0.25) / nt
			var radial := Vector3(cos(a2), sin(a2), 0.0)
			var base := radial * rr + Vector3(0, 0, 3.0)
			if hash3(i, rm, 17.0 + row) < 0.2:
				continue
			var l2 := lt * (0.3 + 1.0 * hash3(i, rm, 3.0 + row)) * (1.9 if hash3(i, rm, 23.0 + row) > 0.92 else 1.0)
			var lean := 2.0 + 5.0 * hash3(i, rm, 9.0 + row)
			tube([base, base - radial * l2 * 0.45 + Vector3(0, 0, l2 * 0.2), base - radial * l2 * 0.95 + Vector3(0, 0, l2 * 0.35)], [3.6, 3.0, 1.2], "dente", 6, 0.12, 0, 0.1, 4)


func _luci_fresa(root: Node3D) -> void:
	_lamp(root, Vector3(0, -30, 60), Color(1.0, 0.5, 0.2), 2.4, 230.0)
	_lamp(root, Vector3(60, 170, 60), Color(0.7, 0.78, 1.0), 3.0, 330.0)
	_lamp(head, Vector3(0, 40, 95), Color(1.0, 0.78, 0.6), 2.2, 170.0)


## open: 0 iride chiusa e anelli al massimo, 1 petali spalancati e anelli quasi fermi, il cuore scoperto
func set_mask(open: float) -> void:
	mask_open = open
	for pt: Dictionary in petali:
		var a: float = pt["a"]
		var hinge := Vector3(cos(a) * 17.0, sin(a) * 17.0, -24.0) * v
		(pt["nodo"] as Node3D).transform = Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 2.3 * open), hinge)
	if throat != null:
		throat.light_energy = 2.4 * open
	if cuore != null:
		cuore.visible = open > 0.05


func anima(t: float, dt: float, pr: Dictionary) -> void:
	var open: float = pr.get("open", 0.0)
	for an: Dictionary in anelli:
		an["ang"] = float(an["ang"]) + dt * float(an["vel"]) * (1.0 - 0.85 * open)
		(an["nodo"] as Node3D).transform = Transform3D(Basis.from_euler(an["tilt"] as Vector3) * Basis(Vector3.BACK, float(an["ang"])), Vector3(0, 0, float(an["z"])) * v)
	head.transform = Transform3D(testa_base * Basis.from_euler(Vector3(sin(t * 0.5) * 0.04, sin(t * 0.37) * 0.05, 0.0)), testa_pos * v + Vector3(0, sin(t * 1.3) * 0.6 * v, 0))
	set_mask(open)
	if cuore != null:
		cuore.scale = Vector3.ONE * (1.0 + 0.16 * sin(t * 9.0))
	for ei in occhi.size():
		var e: MeshInstance3D = occhi[ei]
		e.visible = fmod(t + ei * 0.83, 3.1 + 0.4 * (ei % 3)) > 0.16
		e.scale = Vector3(1.0, 0.7, 1.0) * (1.0 + 0.12 * sin(t * 3.0 + ei))
