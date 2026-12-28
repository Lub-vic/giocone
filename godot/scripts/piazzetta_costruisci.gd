extends SceneTree
# Scrive UNA VOLTA scenes/piazzetta/piazzetta.tscn (il mockup del salto grafico): poi la scena si modifica nell'editor.
# (senza --headless: li' i fili d'erba si perdono) Per rifarla da capo: Godot --path godot --script res://scripts/piazzetta_costruisci.gd -- rifai

const F := preload("res://scripts/piazzetta_forme.gd")
const DIR := "res://scenes/piazzetta/"
const ACQUA := -0.05
var rn := RandomNumberGenerator.new()
var no := FastNoiseLite.new()
var r3: Node3D
var mat := {}

func _initialize() -> void:
	if ResourceLoader.exists(DIR + "piazzetta.tscn") and not OS.get_cmdline_user_args().has("rifai"):
		print("La scena c'e' gia': per rifarla da capo aggiungere -- rifai")
		quit()
		return
	DirAccess.make_dir_recursive_absolute(DIR + "mesh")
	DirAccess.make_dir_recursive_absolute(DIR + "materiali")
	rn.seed = 1985
	no.seed = 7
	no.frequency = 0.16
	materiali()
	r3 = Node3D.new()
	r3.name = "Piazzetta"
	r3.set_script(load("res://scripts/piazzetta.gd"))
	suolo()
	selciato()
	erba()
	casa("Locanda", Vector3(-8.6, 0, -7.0), 0.10, Vector3(9.4, 3.3, 5.6), 2.6, "coccio", Vector2(0.035, 0.02), Color(0.50, 0.42, 0.31))
	casa("CasaArdesia", Vector3(8.9, 0, -7.2), -0.22, Vector3(6.6, 3.6, 5.2), 3.0, "ardesia", Vector2(-0.05, 0.03), Color(0.40, 0.42, 0.40))
	casa("CasaScandole", Vector3(-13.6, 0, 5.2), 1.42, Vector3(6.2, 2.7, 5.2), 2.3, "scandola", Vector2(0.03, -0.05), Color(0.44, 0.36, 0.28))
	tettoia()
	focolare()
	pozzo(Vector3(5.6, 0, 3.0))
	bancarella(Vector3(-5.2, 0, 6.6), 0.35)
	oggetti()
	panni()
	albero(Vector3(1.7, 0, -8.2))
	luci()
	figure()
	r3.owner = null
	_propri(r3)
	var ps := PackedScene.new()
	print("pack ", ps.pack(r3), " salva ", ResourceSaver.save(ps, DIR + "piazzetta.tscn"))
	r3.free()
	quit()

func _propri(nd: Node) -> void:
	for ch in nd.get_children():
		ch.owner = r3
		if ch.scene_file_path == "":
			_propri(ch)

# ---------------------------------------------------------------- materiali

func _m(nome: String, tipo: int, par: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/piazzetta_materia.gdshader")
	m.set_shader_parameter("tipo", tipo)
	for k in par:
		m.set_shader_parameter(k, par[k])
	mat[nome] = salva(m, "materiali/" + nome + ".tres")

func salva(r: Resource, dove: String) -> Resource:
	r.resource_name = dove.get_file().get_basename()
	ResourceSaver.save(r, DIR + dove)
	r.take_over_path(DIR + dove)
	return r

func materiali() -> void:
	_m("pietra", 0, {"ruvido": 0.82, "bagnato": 0.35, "rilievo": 1.0})
	_m("selciato", 0, {"ruvido": 0.75, "bagnato": 1.0, "rilievo": 0.9})
	_m("legno", 1, {"ruvido": 0.8, "bagnato": 0.35, "rilievo": 0.8})
	_m("coccio", 2, {"ruvido": 0.7, "bagnato": 0.6, "rilievo": 0.8})
	_m("ardesia", 0, {"ruvido": 0.55, "bagnato": 0.8, "rilievo": 0.7})
	_m("intonaco", 3, {"ruvido": 0.95, "rilievo": 0.9})
	_m("ferro", 4, {"ruvido": 0.62, "metallo": 0.75, "rilievo": 0.5, "tinta": Color(0.42, 0.42, 0.45)})
	_m("rame", 4, {"ruvido": 0.5, "metallo": 0.85, "rilievo": 0.4, "tinta": Color(0.6, 0.55, 0.5)})
	_m("terra", 5, {"ruvido": 0.95, "bagnato": 0.35, "rilievo": 1.0})
	_m("stoffa", 6, {"ruvido": 0.95, "vento": 1.0, "rilievo": 0.7, "tinta": Color(0.55, 0.52, 0.48)})
	for k: Array in [["fig_viola", 6, Color(0.17, 0.115, 0.27), {}], ["fig_rosso", 6, Color(0.42, 0.075, 0.10), {}],
			["fig_nero", 8, Color(0.035, 0.03, 0.035), {"ruvido": 0.7}], ["fig_buio", 6, Color(0.004, 0.003, 0.006), {}],
			["fig_pelle", 7, Color(0.60, 0.37, 0.26), {"ruvido": 0.6}], ["fig_legno", 1, Color(0.30, 0.19, 0.11), {}],
			["fig_cuoio", 8, Color(0.24, 0.13, 0.07), {"ruvido": 0.5}], ["fig_oro", 4, Color(0.9, 0.6, 0.2), {"ruvido": 0.3, "metallo": 1.0}],
			["fig_ferro", 4, Color(0.55, 0.57, 0.6), {"ruvido": 0.32, "metallo": 0.95}],
			["fig_occhi", 7, Color(1.0, 0.7, 0.2), {"luce_propria": Vector3(3.2, 1.7, 0.35)}],
			["mantello", 6, Color(0.30, 0.045, 0.055), {"ruvido": 0.9}]]:
		var d: Dictionary = k[3]
		d.merge({"tinta": k[2], "usa_vertici": false, "figura": true, "texel": 22.0, "rilievo": 0.7})
		_m(k[0], k[1], d)
	_m("vetro", 7, {"luce_propria": Vector3(1.5, 0.62, 0.14), "tinta": Color(0.6, 0.4, 0.2)})
	_m("brace", 5, {"luce_propria": Vector3(2.2, 0.38, 0.04), "tinta": Color(0.2, 0.05, 0.02)})
	for s: String in ["acqua", "erba", "fiamma"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/piazzetta_%s.gdshader" % s)
		mat[s] = salva(m, "materiali/%s.tres" % s)

func nuovo() -> RefCounted:
	var b := F.new()
	b.rn.seed = rn.randi()
	return b

func metti(padre: Node, nome: String, b: RefCounted, m: String, ombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var pre: String = "" if padre == r3 else str(padre.name) + "_"
	mi.mesh = salva(b.mesh(), "mesh/%s%s.res" % [pre, nome])
	mi.material_override = mat[m]
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	if not ombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi

func gruppo(nome: String, pos := Vector3.ZERO, giro := 0.0) -> Node3D:
	var g := Node3D.new()
	g.name = nome
	g.position = pos
	g.rotation.y = giro
	r3.add_child(g)
	return g

func urto(padre: Node3D, forma: Shape3D, pos: Vector3, giro := 0.0) -> void:
	var s := StaticBody3D.new()
	s.name = "Urto"
	var cs := CollisionShape3D.new()
	cs.name = "Forma"
	cs.shape = forma
	s.position = pos
	s.rotation.y = giro
	padre.add_child(s, true)
	s.add_child(cs)

func urto_cassa(padre: Node3D, m: Vector3, pos: Vector3, giro := 0.0) -> void:
	var f := BoxShape3D.new()
	f.size = m
	urto(padre, f, pos, giro)

func urto_tondo(padre: Node3D, r: float, pos: Vector3) -> void:
	var f := CylinderShape3D.new()
	f.radius = r
	f.height = 2.0
	urto(padre, f, pos + Vector3.UP)

func vario(col: Color, k := 0.18) -> Color:
	var g := 1.0 + rn.randf_range(-k, k)
	var tt := rn.randf_range(-0.04, 0.04)
	return Color(col.r * (g + tt), col.g * g, col.b * (g - tt))

# ---------------------------------------------------------------- terra, selciato, acqua, erba

func quota(p: Vector2) -> float:
	var h := no.get_noise_2d(p.x * 2.2, p.y * 2.2) * 0.13
	var buca := no.get_noise_2d(p.x * 1.35 + 80.0, p.y * 1.35 - 40.0)
	return h - smoothstep(0.30, 0.56, buca) * 0.30 * smoothstep(0.35, 0.9, lastricato(p))

# 1 = selciato pieno, 0 = terra: la piazza tonda e tre strade
func lastricato(p: Vector2) -> float:
	var o := no.get_noise_2d(p.x * 2.0 + 200.0, p.y * 2.0) * 2.6
	var k := smoothstep(9.6, 7.0, Vector2(p.x, p.y * 1.25).length() + o)
	k = maxf(k, smoothstep(2.5, 1.3, absf(p.x - 1.6 - sin(p.y * 0.3) * 1.2) + o * 0.3) * (1.0 if p.y > 0.0 else 0.0))
	k = maxf(k, smoothstep(2.2, 1.2, absf(p.y + 0.6 + sin(p.x * 0.25) * 1.1) + o * 0.3))
	return k

func suolo() -> void:
	var b := nuovo()
	var q := 0.5
	for i in range(-48, 48):
		for j in range(-34, 34):
			var p: Array[Vector3] = []
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var s := (Vector2(i, j) + k) * q
				p.append(Vector3(s.x, quota(s), s.y))
			var ce := (p[0] + p[2]) * 0.5
			var col := Color(0.115, 0.085, 0.060).lerp(Color(0.075, 0.085, 0.045), clampf(no.get_noise_2d(ce.x * 3.0, ce.z * 3.0) + 0.4, 0.0, 1.0))
			b.faccia(PackedVector3Array([p[0], p[1], p[2]]), ce + Vector3.DOWN, Vector3.RIGHT, col)
			b.faccia(PackedVector3Array([p[0], p[2], p[3]]), ce + Vector3.DOWN, Vector3.RIGHT, col)
	metti(r3, "Terra", b, "terra", false)
	# l'acqua c'e' solo dove il suolo e' piu' basso, e sul bordo svanisce nella pietra bagnata
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.25
	for i in range(-80, 80):
		for j in range(-56, 56):
			var f := []
			var piu := 0.0
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var s := (Vector2(i, j) + k) * w
				var pr := smoothstep(0.0, 0.10, ACQUA - quota(s))
				piu = maxf(piu, pr)
				f.append([s, pr])
			if piu <= 0.0:
				continue
			for e: Array in f:
				st.set_normal(Vector3.UP)
				st.set_color(Color(1, 1, 1, e[1]))
				st.add_vertex(Vector3(e[0].x, 0, e[0].y))
	var a := MeshInstance3D.new()
	a.name = "Pozzanghere"
	a.mesh = salva(st.commit(), "mesh/pozzanghere.res")
	a.position.y = ACQUA
	a.material_override = mat["acqua"]
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	r3.add_child(a)

# una pietra vera per ogni cella di un mosaico irregolare
func selciato() -> void:
	var g := gruppo("Selciato")
	var q := 0.86
	var semi := {}
	for i in range(-40, 41):
		for j in range(-29, 30):
			semi[Vector2i(i, j)] = (Vector2(i + (0.5 if j % 2 else 0.0), j) + Vector2(rn.randf_range(-0.3, 0.3), rn.randf_range(-0.3, 0.3))) * q
	var pezzi := {}
	for i in range(-38, 39):
		for j in range(-27, 28):
			var ce: Vector2 = semi[Vector2i(i, j)]
			var k := lastricato(ce)
			if rn.randf() > k * 1.05 or ce.length() < 1.55:
				continue
			var poly := PackedVector2Array([ce + Vector2(-1, -1), ce + Vector2(1, -1), ce + Vector2(1, 1), ce + Vector2(-1, 1)])
			for di in range(-2, 3):
				for dj in range(-2, 3):
					if di == 0 and dj == 0:
						continue
					var al: Vector2 = semi[Vector2i(i + di, j + dj)]
					poly = taglia(poly, (ce + al) * 0.5, (al - ce).normalized(), rn.randf_range(0.035, 0.06))
			if poly.size() < 3:
				continue
			var key := Vector2i(floori(ce.x / 12.0), floori(ce.y / 12.0))
			if not pezzi.has(key):
				pezzi[key] = nuovo()
			var y := quota(ce) + rn.randf_range(0.035, 0.105)
			var col := vario(Color(0.215, 0.20, 0.20), 0.30)
			if rn.randf() < 0.12:
				col = vario(Color(0.25, 0.185, 0.14), 0.2)
			if k < 0.8:
				col = col.lerp(Color(0.10, 0.12, 0.06), 0.35)
			pezzi[key].prisma(poly, y - 0.24, y, rn.randf_range(0.06, 0.10), col, Vector3(cos(i * 1.7), 0, sin(i * 1.7)), Vector2(rn.randf_range(-0.09, 0.09), rn.randf_range(-0.09, 0.09)))
	for key: Vector2i in pezzi:
		metti(g, "Pietre_%d_%d" % [key.x + 5, key.y + 5], pezzi[key], "selciato", key.length() < 1.8)

func taglia(p: PackedVector2Array, su: Vector2, nr: Vector2, fuga: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var da := (a - su).dot(nr) + fuga
		var db := (b - su).dot(nr) + fuga
		if da <= 0.0:
			o.append(a)
		if da * db < 0.0:
			o.append(a.lerp(b, da / (da - db)))
	return o

func erba() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := TAU * i / 5.0 + i * 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x) * 0.035
		var o := d * 0.05
		var me := o + d * 0.10 + Vector3.UP * (0.24 + 0.04 * i)
		var ci := o + d * (0.26 + 0.03 * i) + Vector3.UP * (0.40 + 0.05 * i)
		for tr: Array in [[o - l, 0.0, o + l, 0.0, me + l * 0.8, 0.5], [o - l, 0.0, me + l * 0.8, 0.5, me - l * 0.8, 0.5], [me - l * 0.8, 0.5, me + l * 0.8, 0.5, ci, 1.0]]:
			for k in 3:
				st.set_normal((d + Vector3.UP).normalized())
				st.set_uv(Vector2(0, tr[k * 2 + 1]))
				st.add_vertex(tr[k * 2])
	var ms := st.commit()
	var posti: Array[Transform3D] = []
	var tinte: Array[Color] = []
	var tent := 0
	while posti.size() < 8500 and tent < 120000:
		tent += 1
		var p := Vector2(rn.randf_range(-21, 21), rn.randf_range(-14, 14))
		var k := 1.0 - lastricato(p)
		var chiazza := smoothstep(-0.12, 0.35, no.get_noise_2d(p.x * 2.6 - 90.0, p.y * 2.6))
		var h := quota(p)
		if h < ACQUA + 0.01 or p.length() < 2.6:
			continue
		if rn.randf() > k * chiazza + 0.012 + (0.05 if k > 0.05 else 0.0):
			continue
		var gr := rn.randf_range(0.55, 1.15) * (0.55 + 0.55 * k)
		posti.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(gr, gr * rn.randf_range(0.7, 1.2), gr)), Vector3(p.x, h, p.y)))
		tinte.append(vario(Color(0.10, 0.145, 0.055).lerp(Color(0.24, 0.20, 0.085), rn.randf() * rn.randf()), 0.25))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ms
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, posti[i])
		mm.set_instance_custom_data(i, tinte[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Erba"
	mi.multimesh = salva(mm, "mesh/erba.res")
	mi.material_override = mat["erba"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	r3.add_child(mi)

# ---------------------------------------------------------------- case

func casa(nome: String, pos: Vector3, giro: float, m: Vector3, colmo: float, tetto: String, pende: Vector2, muro: Color) -> void:
	var g := gruppo(nome, pos, giro)
	var W := m.x; var H := m.y; var D := m.z
	var hw := W * 0.5; var hd := D * 0.5
	var mu := nuovo(); mu.storto = pende
	var le := nuovo(); le.storto = pende
	var pi := nuovo(); pi.storto = pende
	var te := nuovo(); te.storto = pende
	var ve := nuovo(); ve.storto = pende
	var fe := nuovo(); fe.storto = pende
	var quercia := Color(0.125, 0.080, 0.052)
	mu.cassa(Vector3(W, H * 2.0, D), muro, 0.0, 0.06)
	for s: float in [-1.0, 1.0]:                          # i due frontoni
		mu.faccia(PackedVector3Array([Vector3(s * hw, H, -hd), Vector3(s * hw, H, hd), Vector3(s * hw, H + colmo, 0)]), Vector3(0, H, 0), Vector3.BACK, muro, 0.3)
		le.trave(Vector3(s * (hw + 0.05), H, -hd), Vector3(s * (hw + 0.05), H + colmo, 0), 0.13, vario(quercia))
		le.trave(Vector3(s * (hw + 0.05), H, hd), Vector3(s * (hw + 0.05), H + colmo, 0), 0.13, vario(quercia))
	# zoccolo di pietre
	for lato: Array in [[Vector3(-hw, 0, hd), Vector3(hw, 0, hd)], [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd)], [Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd)], [Vector3(hw, 0, -hd), Vector3(hw, 0, hd)]]:
		var a: Vector3 = lato[0]
		var b: Vector3 = lato[1]
		var d := (b - a).normalized()
		var lu := (b - a).length()
		for riga in 2:
			var x := rn.randf_range(-0.2, 0.1)
			while x < lu:
				var l := rn.randf_range(0.4, 0.8)
				pi.t = Transform3D(Basis(Vector3.UP, -atan2(d.z, d.x) + rn.randf_range(-0.06, 0.06)), a + d * (x + l * 0.5) + Vector3(0, 0.15 + riga * 0.36, 0))
				pi.cassa(Vector3(l * 0.94, 0.36, rn.randf_range(0.36, 0.56) - riga * 0.1), vario(Color(0.23, 0.215, 0.20), 0.25), 0.06, 0.03)
				x += l
		# travi in vista
		var fu := Vector3(d.z, 0, -d.x)
		if fu.dot(a) < 0.0:
			fu = -fu
		var np := int(lu / 1.7)
		for i in np + 1:
			var p := a + d * lu * i / np + fu * 0.04
			le.trave(p + Vector3.UP * 0.5, p + Vector3.UP * H + d * rn.randf_range(-0.08, 0.08), 0.12, vario(quercia))
			if i < np and rn.randf() < 0.45:
				le.trave(p + Vector3.UP * 0.6, p + d * lu / np + Vector3.UP * (H - 0.2), 0.08, vario(quercia))
		le.trave(a + fu * 0.05 + Vector3.UP * (H - 0.1), b + fu * 0.05 + Vector3.UP * (H - 0.1), 0.15, vario(quercia))
	# finestre accese e porta sul davanti (verso la piazza: +z)
	var posti: Array[float] = [-0.30, 0.30]
	if W >= 8.0:
		posti = [-0.34, -0.08, 0.36]
	for k in posti:
		var x := k * W
		finestra(ve, le, Vector3(x, H * 0.56, hd + 0.06), rn.randf_range(-0.05, 0.05))
	var px: float = 0.02 * W if W < 8.0 else 0.15 * W
	le.t = Transform3D(Basis(Vector3.UP, 0.0), Vector3(px, 1.05, hd + 0.05))
	for i in 5:
		le.t.origin.x = px - 0.48 + i * 0.24
		le.cassa(Vector3(0.22, 2.1, 0.12), vario(Color(0.20, 0.11, 0.065), 0.25), 0.0, 0.01, Vector3.UP)
	le.t = Transform3D(Basis.IDENTITY, Vector3(px, 2.2, hd + 0.12))
	le.cassa(Vector3(1.6, 0.22, 0.34), vario(quercia), 0.04, 0.03)
	pi.t = Transform3D(Basis(Vector3.UP, 0.05), Vector3(px, 0.05, hd + 0.55))
	pi.cassa(Vector3(1.7, 0.26, 0.8), Color(0.27, 0.25, 0.235), 0.07, 0.05)
	for y: float in [0.55, 1.6]:
		fe.t = Transform3D(Basis.IDENTITY, Vector3(px - 0.1, y, hd + 0.13))
		fe.cassa(Vector3(0.95, 0.09, 0.05), Color(0.30, 0.29, 0.28))
	copertura(g, te, le, W, H, D, colmo, tetto)
	# comignolo di pietre
	var cx := -W * 0.27
	for i in 7:
		var y := H + colmo * 0.45 + i * 0.30
		for s in 4:
			var an := s * PI * 0.5
			pi.t = Transform3D(Basis(Vector3.UP, an + rn.randf_range(-0.05, 0.05)), Vector3(cx, y, -0.75) + Vector3(sin(an), 0, cos(an)) * 0.34 + Vector3(cos(an), 0, -sin(an)) * (0.12 if i % 2 else -0.12))
			pi.cassa(Vector3(0.62, 0.29, 0.30), vario(Color(0.215, 0.18, 0.16), 0.28), 0.045, 0.03)
	metti(g, "Muri", mu, "intonaco")
	metti(g, "Travi", le, "legno")
	metti(g, "Pietre", pi, "pietra")
	metti(g, "Tetto", te, {"coccio": "coccio", "ardesia": "ardesia", "scandola": "legno"}[tetto])
	metti(g, "Vetri", ve, "vetro", false)
	metti(g, "Ferri", fe, "ferro")
	for k in posti:
		var sp := SpotLight3D.new()
		sp.name = "LuceFinestra"
		sp.position = Vector3(k * W + pende.x * 2.0, H * 0.62, hd + 0.05)
		sp.rotation = Vector3(-0.62, PI, 0)
		sp.light_color = Color(1.0, 0.62, 0.27)
		sp.light_energy = 5.0
		sp.spot_range = 7.0
		sp.spot_angle = 40.0
		sp.spot_attenuation = 1.1
		sp.light_volumetric_fog_energy = 2.0
		g.add_child(sp, true)
	urto_cassa(g, Vector3(W + 0.5, 4.0, D + 0.5), Vector3(0, 2, 0))
	fumo(g, "FumoComignolo", Vector3(cx + pende.x * 5.0, H + colmo * 0.45 + 2.2, -0.75), 14, 6.5, 0.5, Color(0.42, 0.44, 0.52, 0.26))

func finestra(ve: RefCounted, le: RefCounted, p: Vector3, giro: float) -> void:
	var b := Basis(Vector3.BACK, giro)
	for i in 2:
		for j in 2:
			ve.t = Transform3D(b, p + b * Vector3(-0.21 + i * 0.42, -0.26 + j * 0.52, 0))
			ve.cassa(Vector3(0.36, 0.46, 0.05), Color.WHITE * rn.randf_range(0.7, 1.0))
	var q := Color(0.14, 0.09, 0.06)
	for k: Array in [[Vector3(0, 0.56, 0.05), Vector3(1.05, 0.12, 0.2)], [Vector3(0, -0.58, 0.12), Vector3(1.25, 0.12, 0.42)], [Vector3(-0.47, 0, 0.05), Vector3(0.12, 1.1, 0.18)], [Vector3(0.47, 0, 0.05), Vector3(0.12, 1.1, 0.18)], [Vector3(0, 0, 0.03), Vector3(0.05, 1.0, 0.08)], [Vector3(0, 0, 0.03), Vector3(0.85, 0.05, 0.08)]]:
		le.t = Transform3D(b, p + b * (k[0] as Vector3))
		le.cassa(k[1], vario(q))
	for s: float in [-1.0, 1.0]:                           # scuri aperti, uno sempre un po' storto
		var ap := Basis(Vector3.UP, -s * rn.randf_range(0.35, 1.0)) * Basis(Vector3.BACK, rn.randf_range(-0.07, 0.07))
		for i in 3:
			le.t = Transform3D(ap, p + Vector3(s * 0.55, 0, 0.12)) * Transform3D(Basis.IDENTITY, Vector3(s * (0.10 + i * 0.17), 0, 0))
			le.cassa(Vector3(0.155, 1.1, 0.05), vario(Color(0.13, 0.17, 0.15), 0.2), 0.0, 0.008, Vector3.UP)

func copertura(g: Node3D, te: RefCounted, le: RefCounted, W: float, H: float, D: float, colmo: float, tipo: String) -> void:
	var gr := 0.55                                         # gronda
	var hd := D * 0.5
	var ang := atan2(colmo, hd)
	var L := sqrt(colmo * colmo + hd * hd) + gr
	var esp: float = {"coccio": 0.62, "ardesia": 0.56, "scandola": 0.66}[tipo]
	var lar: float = {"coccio": 0.52, "ardesia": 0.68, "scandola": 0.50}[tipo]
	var lun := W + 0.9
	for s: float in [-1.0, 1.0]:
		var giu := Vector3(0, -sin(ang), s * cos(ang))
		var su := Vector3(0, cos(ang), s * sin(ang))
		var lat := su.cross(giu)
		var cima := Vector3(0, H + colmo, 0)
		# il tavolato sotto: chiude alla luce e si vede dove manca una tegola
		var na := int(L / 0.5)
		for i in na:
			le.t = Transform3D(Basis(lat, su, giu), cima + giu * (i + 0.5) * L / na - su * 0.04)
			le.cassa(Vector3(lun - 0.1, 0.07, L / na * 0.96), vario(Color(0.085, 0.058, 0.040), 0.2), 0.0, 0.01)
		le.t = Transform3D(Basis(lat, su, giu), cima + giu * L - su * 0.06)
		le.cassa(Vector3(lun, 0.16, 0.12), vario(Color(0.13, 0.085, 0.055)), 0.03, 0.02)
		var file := int(ceil(L / esp))
		for r in range(file - 1, -1, -1):
			var nc := int(lun / lar)
			for k in nc:
				if rn.randf() < 0.012:
					continue
				var x := -lun * 0.5 + (k + 0.5 + (0.5 if (r % 2 and tipo != "coccio") else 0.0)) * lun / nc
				if x > lun * 0.5:
					continue
				var y := (r + 0.5) * L / file
				var cede := sin((x / lun + 0.5) * PI) * 0.17 * (1.0 - y / L * 0.6) + no.get_noise_2d(x * 5.0, y * 5.0 + s * 40.0) * 0.07
				var sto := 0.05 if rn.randf() > 0.06 else 0.28
				var b := Basis(lat, su, giu) * Basis(Vector3.RIGHT, 0.10) * Basis(Vector3.UP, rn.randf_range(-sto, sto))
				te.t = Transform3D(b, cima + lat * x + giu * y + su * (0.10 - cede))
				var mu := smoothstep(0.05, 0.4, no.get_noise_2d(x * 3.0 + s * 60.0, y * 3.5)) * (0.8 if s < 0.0 else 0.5)
				var lu: float = esp * 1.35
				match tipo:
					"coccio":
						var cc := vario(Color(0.36, 0.135, 0.075).lerp(Color(0.26, 0.15, 0.11), rn.randf()), 0.24).lerp(Color(0.10, 0.125, 0.05), mu * 0.8)
						coppo(te, lun / nc * 0.62, lu, cc)
					"ardesia":
						var ca := vario(Color(0.135, 0.155, 0.185), 0.28).lerp(Color(0.12, 0.15, 0.07), mu * 0.6)
						var h := lun / nc * 0.49
						te.prisma(PackedVector2Array([Vector2(-h, -lu * 0.5), Vector2(h, -lu * 0.5), Vector2(h, lu * 0.32), Vector2(h * 0.45, lu * 0.5), Vector2(-h * 0.45, lu * 0.5), Vector2(-h, lu * 0.32)]), -0.02, 0.035, 0.012, ca)
					_:
						var cs := vario(Color(0.20, 0.155, 0.115), 0.32).lerp(Color(0.11, 0.135, 0.06), mu * 0.7)
						te.cassa(Vector3(lun / nc * rn.randf_range(0.86, 0.97), 0.055, lu * rn.randf_range(0.92, 1.12)), cs, 0.012, 0.015, Vector3.BACK)
	# il colmo
	var nk := int(lun / 0.5)
	for k in nk:
		var x := -lun * 0.5 + (k + 0.5) * lun / nk
		var cede := sin((x / lun + 0.5) * PI) * 0.17
		te.t = Transform3D(Basis(Vector3.UP, PI * 0.5 + rn.randf_range(-0.07, 0.07)) * Basis(Vector3.RIGHT, 0.05), Vector3(x, H + colmo + 0.10 - cede, 0))
		if tipo == "coccio":
			coppo(te, 0.30, 0.62, vario(Color(0.34, 0.14, 0.085), 0.25))
		else:
			te.cassa(Vector3(0.42, 0.10, 0.54), vario(Color(0.15, 0.15, 0.16) if tipo == "ardesia" else Color(0.19, 0.14, 0.10), 0.25), 0.04, 0.02)

func coppo(b: RefCounted, r: float, l: float, col: Color) -> void:
	var s := rn.randf()
	var p: Array[Vector2] = []
	for i in 5:
		var a := PI * i / 4.0
		p.append(Vector2(-cos(a) * r, sin(a) * r * 0.62))
	for i in 4:
		var a := p[i]
		var c := p[i + 1]
		b.faccia(PackedVector3Array([Vector3(a.x * 0.8, a.y * 0.8, -l * 0.5), Vector3(c.x * 0.8, c.y * 0.8, -l * 0.5), Vector3(c.x, c.y, l * 0.5), Vector3(a.x, a.y, l * 0.5)]), Vector3(0, -0.5, 0), Vector3.BACK, col, s)
		b.faccia(PackedVector3Array([Vector3(a.x, a.y, l * 0.5), Vector3(c.x, c.y, l * 0.5), Vector3(c.x * 0.8, c.y * 0.72, l * 0.5), Vector3(a.x * 0.8, a.y * 0.72, l * 0.5)]), Vector3(0, 0, 0), Vector3.RIGHT, col * 0.8, s)

# ---------------------------------------------------------------- la bottega del ferraio: tettoia aperta con assi mancanti

func tettoia() -> void:
	var g := gruppo("Ferraio", Vector3(11.6, 0, 4.6), -0.16)
	var le := nuovo(); le.storto = Vector2(-0.03, 0.02)
	var fe := nuovo()
	var ra := nuovo()
	var pi := nuovo()
	var q := Color(0.17, 0.11, 0.07)
	for x: float in [-2.7, 2.7]:
		for z: float in [-2.1, 2.1]:
			le.palo(Vector3(x, 0, z), Vector3(x + rn.randf_range(-0.1, 0.1), 2.7 if z > 0 else 3.4, z), 0.16, 0.13, 6, vario(q))
	for z: float in [-2.1, 2.1]:
		le.trave(Vector3(-3.1, 2.7 if z > 0 else 3.4, z), Vector3(3.1, 2.75 if z > 0 else 3.4, z), 0.13, vario(q))
	for i in 15:
		if i in [4, 9, 10]:
			continue
		var x := -3.1 + i * 0.44
		var a := atan2(0.7, 4.2)
		le.t = Transform3D(Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, rn.randf_range(-0.05, 0.05)), Vector3(x, 3.22 + rn.randf_range(0, 0.05), rn.randf_range(-0.2, 0.2)))
		le.cassa(Vector3(0.40, 0.07, rn.randf_range(4.7, 5.5)), vario(Color(0.21, 0.165, 0.125), 0.3), 0.015, 0.02, Vector3.BACK)
	le.t = Transform3D.IDENTITY
	# banco, incudine sul ceppo, scudi e lame appoggiati, pentole di rame
	for i in 3:
		le.t = Transform3D(Basis.IDENTITY, Vector3(-4.1, 0.95, -0.9 + i * 0.36))
		le.cassa(Vector3(2.0, 0.09, 0.33), vario(Color(0.25, 0.16, 0.095)), 0.015, 0.012)
	le.t = Transform3D.IDENTITY
	for x: float in [-4.95, -3.25]:
		for z: float in [-0.95, -0.15]:
			le.palo(Vector3(x, 0, z), Vector3(x, 0.92, z), 0.07, 0.07, 4, vario(q))
	le.palo(Vector3(-4.3, 0, 1.9), Vector3(-4.3, 0.62, 1.9), 0.42, 0.38, 9, vario(Color(0.16, 0.10, 0.065)), Color(0.36, 0.25, 0.15))
	fe.t = Transform3D(Basis(Vector3.UP, 0.4), Vector3(-4.3, 0.72, 1.9))
	fe.cassa(Vector3(0.44, 0.22, 0.26), Color(0.36, 0.37, 0.40), 0.03)
	fe.t.origin.y = 0.93
	fe.prisma(PackedVector2Array([Vector2(-0.36, -0.15), Vector2(0.34, -0.17), Vector2(0.72, 0.0), Vector2(0.34, 0.17), Vector2(-0.36, 0.15)]), -0.1, 0.1, 0.03, Color(0.52, 0.53, 0.56))
	for i in 4:
		ra.t = Transform3D(Basis(Vector3.UP, i * 1.1), Vector3(-4.75 + i * 0.46, 1.0, -0.55 + 0.22 * (i % 2)))
		var r := 0.21 - i * 0.02
		ra.tornito([Vector2(r * 0.7, 0), Vector2(r, 0.08), Vector2(r, 0.26), Vector2(r * 1.12, 0.29), Vector2(r * 0.85, 0.27), Vector2(r * 0.7, 0.06), Vector2(0.01, 0.05)], 9, Color(0.80, 0.36, 0.17), 0.08)
	for i in 3:                                             # scudi contro il palo
		fe.t = Transform3D(Basis(Vector3.UP, -1.2 + i * 0.5) * Basis(Vector3.RIGHT, 1.12), Vector3(-2.75 + i * 0.75, 0.48, 2.65 + i * 0.05))
		fe.tornito([Vector2(0.56, 0), Vector2(0.54, 0.05), Vector2(0.40, 0.10), Vector2(0.17, 0.13), Vector2(0.15, 0.22), Vector2(0.02, 0.27)], 10, [Color(0.52, 0.54, 0.58), Color(0.42, 0.20, 0.12), Color(0.48, 0.46, 0.40)][i], 0.12)
	for i in 5:                                             # spade infilate in una botte
		var b := Vector3(-1.0 + 0.07 * i, 0.5, 2.9 + 0.05 * (i % 2))
		var ci := b + Vector3(rn.randf_range(-0.3, 0.3), 1.15, rn.randf_range(-0.15, 0.35))
		fe.t = Transform3D.IDENTITY
		fe.palo(b, ci, 0.045, 0.045, 4, Color(0.62, 0.64, 0.68))
		ra.t = Transform3D(Basis(Vector3.UP, rn.randf() * 3.0), ci)
		ra.cassa(Vector3(0.34, 0.06, 0.07), Color(0.62, 0.42, 0.18))
	metti(g, "Legni", le, "legno")
	metti(g, "Ferri", fe, "ferro")
	metti(g, "Rami", ra, "rame")
	botte(g, Vector3(-0.85, 0, 2.95), 0.42, 0.85, true)
	for i in 9:
		pi.roccia(Vector3(rn.randf_range(-2.3, 2.3), 0.1, rn.randf_range(-1.9, 1.2)), Vector3.ONE * rn.randf_range(0.12, 0.3), vario(Color(0.13, 0.13, 0.14)))
	metti(g, "Carbone", pi, "pietra")
	lanterna(g, Vector3(-2.75, 2.35, 2.45), 2.6)
	urto_cassa(g, Vector3(2.2, 2, 1.3), Vector3(-4.1, 1, -0.55))
	urto_tondo(g, 0.5, Vector3(-4.3, 0, 1.9))
	urto_cassa(g, Vector3(3.0, 2, 0.9), Vector3(-1.6, 1, 2.75))
	for x: float in [-2.7, 2.7]:
		urto_tondo(g, 0.25, Vector3(x, 0, -2.1))

func botte(g: Node3D, p: Vector3, r: float, h: float, aperta := false, coricata := false) -> void:
	var b := nuovo()
	var f := nuovo()
	var tr := Transform3D(Basis(Vector3.UP, rn.randf() * TAU), p)
	if coricata:
		tr = Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * r)
	b.t = tr
	f.t = tr
	b.tornito([Vector2(r * 0.8, 0), Vector2(r, h * 0.35), Vector2(r, h * 0.65), Vector2(r * 0.82, h), Vector2(r * 0.70, h), Vector2(r * 0.70, h * (0.45 if aperta else 0.93))], 13, Color(0.25, 0.155, 0.09), 0.28)
	for i in 4:
		if aperta:
			break
		var z := -r * 0.52 + i * r * 0.35
		var l := sqrt(maxf(r * r * 0.5 - z * z, 0.02)) * 2.0
		b.t = tr * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.93, z))
		b.cassa(Vector3(l, 0.05, r * 0.33), vario(Color(0.28, 0.18, 0.105)), 0.01, 0.005)
	for y: float in [0.12, 0.36, 0.66, 0.88]:
		var rr := r * (1.03 - pow(absf(y - 0.5) * 2.0, 2.0) * 0.2)
		f.tornito([Vector2(rr, y * h - 0.03), Vector2(rr + 0.012, y * h - 0.03), Vector2(rr + 0.012, y * h + 0.03), Vector2(rr, y * h + 0.03)], 13, Color(0.34, 0.33, 0.34), 0.1)
	var i := g.get_child_count()
	metti(g, "Botte%d" % i, b, "legno")
	metti(g, "Cerchi%d" % i, f, "ferro")

func lanterna(g: Node3D, p: Vector3, forza: float) -> void:
	var f := nuovo()
	var vv := nuovo()
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		f.trave(p + Vector3(cos(a), 0, sin(a)) * 0.15, p + Vector3(cos(a) * 0.12, 0.34, sin(a) * 0.12), 0.022, Color(0.16, 0.15, 0.15))
	f.t = Transform3D(Basis(Vector3.UP, 0.2), p)
	f.tornito([Vector2(0.21, 0.33), Vector2(0.10, 0.45), Vector2(0.02, 0.50)], 6, Color(0.2, 0.19, 0.19))
	f.tornito([Vector2(0.17, -0.05), Vector2(0.19, 0.0), Vector2(0.02, 0.02)], 6, Color(0.2, 0.19, 0.19))
	f.t = Transform3D.IDENTITY
	f.trave(p + Vector3.UP * 0.5, p + Vector3.UP * 0.75, 0.02, Color(0.2, 0.19, 0.19))
	vv.t = Transform3D(Basis.IDENTITY, p)
	vv.tornito([Vector2(0.03, 0.03), Vector2(0.10, 0.10), Vector2(0.08, 0.22), Vector2(0.01, 0.31)], 5, Color.WHITE)
	metti(g, "Lanterna", f, "ferro", false)
	metti(g, "Fiammella", vv, "vetro", false)
	var o := OmniLight3D.new()
	o.name = "LuceLanterna"
	o.position = p + Vector3(0, 0.1, 0)
	o.light_color = Color(1.0, 0.60, 0.26)
	o.light_energy = forza
	o.omni_range = 7.0
	o.omni_attenuation = 1.3
	o.light_volumetric_fog_energy = 1.5
	g.add_child(o, true)

# ---------------------------------------------------------------- fuoco

func focolare() -> void:
	var g := gruppo("Falo")
	var pi := nuovo()
	var le := nuovo()
	var br := nuovo()
	for i in 15:
		var a := TAU * i / 15.0
		pi.roccia(Vector3(cos(a) * 1.32, 0.12, sin(a) * 1.32) * rn.randf_range(0.95, 1.06), Vector3(0.30, 0.26, 0.30) * rn.randf_range(0.8, 1.2), vario(Color(0.17, 0.155, 0.15), 0.25))
	for i in 8:
		var a := TAU * i / 8.0 + rn.randf_range(-0.2, 0.2)
		le.palo(Vector3(cos(a) * 1.05, 0.12, sin(a) * 1.05), Vector3(-cos(a + 0.4) * 0.16, 0.62 + rn.randf() * 0.25, -sin(a + 0.4) * 0.16), 0.13, 0.09, 6, Color(0.045, 0.030, 0.024))
	for i in 46:
		var a := rn.randf() * TAU
		var r := sqrt(rn.randf()) * 0.92
		br.roccia(Vector3(cos(a) * r, 0.08 + (1.0 - r) * 0.12, sin(a) * r), Vector3.ONE * rn.randf_range(0.05, 0.13), Color.WHITE)
	metti(g, "Cerchio", pi, "pietra")
	metti(g, "Ceppi", le, "legno")
	metti(g, "Braci", br, "brace", false)
	for i in 8:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := TAU * i / 7.0
		var o := Vector3(cos(a), 0, sin(a)) * (0.42 if i < 7 else 0.0)
		var alt := rn.randf_range(0.95, 1.5) if i < 7 else 2.1
		var anelli := [[0.20, 0.0], [0.27, 0.22], [0.17, 0.55], [0.0, 1.0]]
		for k in 3:
			for s in 5:
				var q := []
				for e: Array in [[k, s], [k, s + 1], [k + 1, s + 1], [k + 1, s]]:
					var an: Array = anelli[e[0]]
					var th: float = TAU * e[1] / 5.0 + e[0] * 0.5
					var rr: float = an[0] * (1.3 if i == 7 else 1.0)
					q.append([o * (1.0 - an[1] * 0.75) + Vector3(cos(th) * rr, 0.15 + an[1] * alt, sin(th) * rr), an[1]])
				for z: int in [0, 1, 2, 0, 2, 3]:
					st.set_uv(Vector2(0, q[z][1]))
					st.add_vertex(q[z][0])
		var mi := MeshInstance3D.new()
		mi.name = "Fiamma%d" % (i + 1)
		mi.mesh = salva(st.commit(), "mesh/fiamma%d.res" % i)
		var mf := (mat["fiamma"] as ShaderMaterial).duplicate() as ShaderMaterial
		mf.set_shader_parameter("fase", i * 0.37)
		mi.material_override = mf
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		g.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "LuceFalo"
	l.position = Vector3(0, 1.35, 0)
	l.light_color = Color(1.0, 0.52, 0.20)
	l.light_energy = 9.0
	l.omni_range = 19.0
	l.omni_attenuation = 1.15
	l.shadow_enabled = true
	l.shadow_blur = 0.6
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.6
	l.light_volumetric_fog_energy = 1.3
	g.add_child(l)
	var sc := GPUParticles3D.new()
	sc.name = "Scintille"
	sc.amount = 46
	sc.lifetime = 2.6
	sc.position = Vector3(0, 0.6, 0)
	sc.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 14, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.5
	pm.direction = Vector3.UP
	pm.spread = 28.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.4
	pm.gravity = Vector3(0.7, 0.5, 0.25)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.6
	pm.turbulence_noise_scale = 2.0
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	sc.process_material = pm
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE * 0.06
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(4.0, 1.5, 0.3)
	bx.material = sm
	sc.draw_pass_1 = bx
	sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(sc)
	fumo(g, "FumoFalo", Vector3(0, 2.2, 0), 12, 5.0, 0.55, Color(0.32, 0.30, 0.32, 0.16))
	urto_tondo(g, 1.45, Vector3.ZERO)
	# tronchi per sedersi
	var tr := gruppo("Tronchi")
	var b := nuovo()
	for i in 4:
		var a: float = [0.55, 2.35, 3.7, 5.3][i]
		var ce := Vector3(cos(a), 0, sin(a)) * 3.15
		var d := Vector3(-sin(a + 0.15), 0, cos(a + 0.15)) * 0.95
		b.palo(ce - d + Vector3.UP * 0.25, ce + d + Vector3.UP * 0.27, 0.27, 0.25, 8, vario(Color(0.17, 0.11, 0.07)), Color(0.42, 0.29, 0.17))
		urto_cassa(tr, Vector3(0.5, 1.0, 2.0), ce + Vector3.UP * 0.5, -a - 0.15)
	metti(tr, "Legni", b, "legno")

var _fumo_tex: ImageTexture

func fumo(g: Node3D, nome: String, p: Vector3, quanti: int, vita: float, su: float, col: Color) -> void:
	if _fumo_tex == null:
		var im := Image.create(20, 20, false, Image.FORMAT_RGBA8)
		for x in 20:
			for y in 20:
				var d := Vector2(x - 9.5, y - 9.5).length() / 9.5
				var k := clampf(1.15 - d * 1.15 + no.get_noise_2d(x * 9.0, y * 9.0) * 0.7, 0.0, 1.0)
				im.set_pixel(x, y, Color(1, 1, 1, floorf(k * 5.0) / 5.0 if d < 1.0 else 0.0))
		_fumo_tex = ImageTexture.create_from_image(im)
		salva(_fumo_tex, "materiali/fumo.res")
	var f := GPUParticles3D.new()
	f.name = nome
	f.position = p
	f.amount = quanti
	f.lifetime = vita
	f.preprocess = vita
	f.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(14, 14, 14))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = su
	pm.initial_velocity_max = su * 1.7
	pm.gravity = Vector3(0.16, 0.05, 0.07)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -12.0
	pm.angular_velocity_max = 12.0
	pm.scale_min = 0.8
	pm.scale_max = 1.3
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0.3)); cu.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = cu
	pm.scale_curve = ct
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(col, 0.0), col, Color(col, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	f.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.6)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _fumo_tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	qm.material = m
	f.draw_pass_1 = qm
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(f)

# ---------------------------------------------------------------- pozzo, bancarella, oggetti sparsi

func pozzo(p: Vector3) -> void:
	var g := gruppo("Pozzo", p, 0.35)
	var pi := nuovo()
	var le := nuovo()
	var fe := nuovo()
	for r in 3:
		for i in 11:
			var a := TAU * (i + 0.5 * (r % 2)) / 11.0
			pi.t = Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + rn.randf_range(-0.06, 0.06)), Vector3(cos(a) * 1.02, 0.14 + r * 0.29, sin(a) * 1.02))
			pi.cassa(Vector3(0.60, 0.29, 0.40), vario(Color(0.24, 0.225, 0.215), 0.28), 0.055, 0.03)
	for s: float in [-1.0, 1.0]:
		le.palo(Vector3(s * 1.12, 0.6, 0), Vector3(s * 1.16, 2.35, 0), 0.10, 0.08, 5, vario(Color(0.17, 0.11, 0.07)))
	le.palo(Vector3(-1.35, 2.0, 0), Vector3(1.45, 2.0, 0), 0.11, 0.11, 7, vario(Color(0.23, 0.15, 0.09)))
	for s: float in [-1.0, 1.0]:                          # meta' del tettuccio e' crollata
		for i in 7:
			if s > 0.0 and i > 2:
				continue
			le.t = Transform3D(Basis(Vector3.RIGHT, s * 0.7) * Basis(Vector3.UP, rn.randf_range(-0.08, 0.08)), Vector3(-1.2 + i * 0.40, 2.40, s * 0.36))
			le.cassa(Vector3(0.36, 0.06, 1.0), vario(Color(0.20, 0.16, 0.12), 0.3), 0.012, 0.015, Vector3.BACK)
	le.t = Transform3D.IDENTITY
	fe.trave(Vector3(0.1, 1.95, 0.1), Vector3(0.12, 1.1, 0.12), 0.022, Color(0.25, 0.24, 0.24))
	fe.t = Transform3D(Basis.IDENTITY, Vector3(0.12, 0.78, 0.12))
	fe.tornito([Vector2(0.17, 0), Vector2(0.23, 0.32), Vector2(0.20, 0.32), Vector2(0.15, 0.05), Vector2(0.01, 0.05)], 9, Color(0.45, 0.45, 0.47), 0.1)
	metti(g, "Pietre", pi, "pietra")
	metti(g, "Legni", le, "legno")
	metti(g, "Secchio", fe, "ferro")
	var a := MeshInstance3D.new()
	a.name = "Acqua"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9; cm.bottom_radius = 0.9; cm.height = 0.02; cm.radial_segments = 11
	a.mesh = cm
	a.position.y = 0.32
	a.material_override = mat["acqua"]
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(a)
	urto_tondo(g, 1.3, Vector3.ZERO)

func telo(b: RefCounted, p: Callable, nu: int, nv: int, col: Callable) -> void:
	for i in nu:
		for j in nv:
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			var w := []
			for x: Vector2 in q:
				w.append(p.call(x.x / nu, x.y / nv))
			var ce: Vector3 = (w[0] + w[2]) * 0.5
			b.faccia(PackedVector3Array([w[0], w[1], w[2]]), ce + Vector3(0, -1, -0.3), Vector3.RIGHT, col.call(i, j))
			b.faccia(PackedVector3Array([w[0], w[2], w[3]]), ce + Vector3(0, -1, -0.3), Vector3.RIGHT, col.call(i, j))

func bancarella(p: Vector3, giro: float) -> void:
	var g := gruppo("Bancarella", p, giro)
	var le := nuovo()
	var st := nuovo()
	var ro := nuovo()
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.9, 0.9]:
			le.palo(Vector3(x, 0, z), Vector3(x, 2.35 if z > 0 else 2.0, z), 0.08, 0.065, 5, vario(Color(0.19, 0.125, 0.08)))
	for i in 4:
		le.t = Transform3D(Basis.IDENTITY, Vector3(0, 0.92, 0.55 + i * 0.30))
		le.cassa(Vector3(3.3, 0.08, 0.28), vario(Color(0.26, 0.17, 0.10)), 0.015, 0.015)
	for i in 3:                                              # cassette con mele, rape e zucche
		var cx := -1.05 + i * 1.05
		for s: float in [-1.0, 1.0]:
			le.t = Transform3D(Basis(Vector3.UP, 0.04 * s), Vector3(cx, 1.05, 1.0 + s * 0.36))
			le.cassa(Vector3(0.9, 0.2, 0.05), vario(Color(0.30, 0.20, 0.12)), 0.0, 0.01)
			le.t = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx + s * 0.43, 1.05, 1.0))
			le.cassa(Vector3(0.72, 0.2, 0.05), vario(Color(0.30, 0.20, 0.12)), 0.0, 0.01)
		for k in [16, 11, 6][i]:
			var r: float = [0.085, 0.10, 0.16][i]
			ro.roccia(Vector3(cx + rn.randf_range(-0.33, 0.33), 1.06 + rn.randf_range(0, 0.07), 1.0 + rn.randf_range(-0.25, 0.25)), Vector3(r, r * 0.85, r), vario([Color(0.42, 0.06, 0.04), Color(0.42, 0.30, 0.34), Color(0.55, 0.22, 0.04)][i], 0.25))
	# il tendone cala fra i pali e il bordo davanti sbatte
	st.libero = func(q: Vector3) -> float: return clampf((q.z - 0.7) * 1.4, 0.12, 1.0)
	telo(st, func(a: float, b: float) -> Vector3:
		return Vector3(-1.75 + a * 3.5, 2.05 + b * 0.35 - sin(a * PI) * sin(b * PI) * 0.28 - (0.32 if b > 0.95 else 0.0), -1.05 + b * 2.35 - (0.12 if b > 0.95 else 0.0)), 12, 6,
		func(i: int, _j: int) -> Color: return vario(Color(0.42, 0.075, 0.07) if int(i / 2.0) % 2 == 0 else Color(0.52, 0.45, 0.33), 0.08))
	metti(g, "Legni", le, "legno")
	metti(g, "Tendone", st, "stoffa")
	metti(g, "Merce", ro, "coccio")
	botte(g, Vector3(2.3, 0, 0.6), 0.42, 0.95)
	lanterna(g, Vector3(1.62, 1.55, 1.15), 2.0)
	urto_cassa(g, Vector3(3.6, 2, 2.6), Vector3(0, 1, 0.3))
	urto_tondo(g, 0.45, Vector3(2.3, 0, 0.6))

func cassetta(g: Node3D, b: RefCounted, p: Vector3, m: float, giro: float) -> void:
	var bt := Basis(Vector3.UP, giro)
	b.t = Transform3D(bt, p + Vector3.UP * m * 0.5)
	b.cassa(Vector3.ONE * m * 0.92, Color(0.09, 0.06, 0.04))
	for f in 5:
		var fb: Basis = [Basis.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.BACK, PI * 0.5), Basis(Vector3.BACK, -PI * 0.5)][f]
		for i in 4:
			b.t = Transform3D(bt * fb, p + Vector3.UP * m * 0.5) * Transform3D(Basis.IDENTITY, Vector3(0, m * 0.47, (-0.375 + i * 0.25) * m))
			b.cassa(Vector3(m, 0.05, m * 0.235), vario(Color(0.27, 0.18, 0.105), 0.22), 0.012, 0.01)
		for s: float in [-1.0, 1.0]:
			b.t = Transform3D(bt * fb, p + Vector3.UP * m * 0.5) * Transform3D(Basis.IDENTITY, Vector3(s * m * 0.42, m * 0.51, 0))
			b.cassa(Vector3(m * 0.13, 0.05, m * 1.02), vario(Color(0.22, 0.14, 0.08)), 0.012, 0.0, Vector3.BACK)
	urto_cassa(g, Vector3.ONE * m, p + Vector3.UP * m * 0.5, giro)

func oggetti() -> void:
	var g := gruppo("Oggetti")
	for k: Array in [[Vector3(-2.9, 0, -3.95), 0.44, 1.05], [Vector3(-2.0, 0, -4.25), 0.42, 1.0], [Vector3(5.3, 0, -4.6), 0.44, 1.0], [Vector3(-10.2, 0, 3.3), 0.42, 1.0]]:
		botte(g, k[0], k[1], k[2])
		urto_tondo(g, k[1], k[0])
	botte(g, Vector3(-3.3, 0, 8.7), 0.42, 1.0, false, true)
	var b := nuovo()
	cassetta(g, b, Vector3(6.4, 0, -3.9), 0.95, 0.25)
	cassetta(g, b, Vector3(7.5, 0, -3.75), 0.8, -0.3)
	cassetta(g, b, Vector3(6.75, 0.95, -3.95), 0.62, 0.7)
	cassetta(g, b, Vector3(-9.6, 0, 8.6), 0.9, 0.5)
	# catasta di legna
	b.t = Transform3D(Basis(Vector3.UP, 0.12), Vector3(-11.6, 0, -3.4))
	for r in 4:
		for i in 7 - r:
			b.palo(Vector3(-1.3 + r * 0.19 + i * 0.38, 0.19 + r * 0.33, -0.45), Vector3(-1.3 + r * 0.19 + i * 0.38 + rn.randf_range(-0.04, 0.04), 0.19 + r * 0.33, 0.5 + rn.randf_range(-0.1, 0.1)), 0.18, 0.18, 7, vario(Color(0.18, 0.115, 0.075), 0.3), vario(Color(0.42, 0.29, 0.17)))
	b.t = Transform3D.IDENTITY
	urto_cassa(g, Vector3(3.0, 2, 1.1), Vector3(-11.6, 1, -3.4))
	# steccato a sud
	for i in 26:
		var x := -9.5 + i * 0.42
		if x > -1.6 and x < 4.6:
			continue
		var h := rn.randf_range(0.9, 1.35)
		b.palo(Vector3(x, 0, 11.0 + sin(x) * 0.3), Vector3(x + rn.randf_range(-0.12, 0.12), h, 11.0 + sin(x) * 0.3 + rn.randf_range(-0.1, 0.15)), 0.10, 0.045, 5, vario(Color(0.16, 0.125, 0.095), 0.3))
	metti(g, "Legni", b, "legno")
	# paiolo accanto al fuoco, su tre pietre
	var f := nuovo()
	f.t = Transform3D(Basis.IDENTITY, Vector3(1.75, 0.16, 1.35))
	f.tornito([Vector2(0.18, 0), Vector2(0.42, 0.16), Vector2(0.46, 0.38), Vector2(0.38, 0.56), Vector2(0.45, 0.61), Vector2(0.36, 0.60), Vector2(0.36, 0.42), Vector2(0.01, 0.42)], 12, Color(0.34, 0.33, 0.34), 0.07)
	metti(g, "Paiolo", f, "ferro")
	urto_tondo(g, 0.5, Vector3(1.75, 0, 1.35))
	var s := nuovo()
	for i in 60:
		var p := Vector2(rn.randf_range(-19, 19), rn.randf_range(-13, 13))
		if p.length() < 2.2:
			continue
		s.roccia(Vector3(p.x, quota(p) + 0.03, p.y), Vector3(1, 0.7, 1) * rn.randf_range(0.07, 0.2), vario(Color(0.21, 0.20, 0.19), 0.3))
	metti(g, "Sassi", s, "pietra")
	lanterna(g, Vector3(4.9, 2.15, -4.45), 2.4)
	var pl := nuovo()
	pl.palo(Vector3(4.6, 0, -4.7), Vector3(4.55, 3.0, -4.65), 0.10, 0.07, 5, Color(0.15, 0.10, 0.07))
	pl.trave(Vector3(4.5, 2.88, -4.72), Vector3(5.05, 2.95, -4.40), 0.045, Color(0.15, 0.10, 0.07))
	metti(g, "PaloLanterna", pl, "legno")

func panni() -> void:
	var g := gruppo("Panni")
	var a := Vector3(-3.6, 3.1, -4.3)
	var b := Vector3(5.6, 3.3, -5.4)
	var fune := func(k: float) -> Vector3: return a.lerp(b, k) + Vector3.DOWN * sin(k * PI) * 0.55
	var c := nuovo()
	for i in 14:
		c.trave(fune.call(i / 14.0), fune.call((i + 1) / 14.0), 0.022, Color(0.35, 0.29, 0.2))
	metti(g, "Fune", c, "legno", false)
	var i := 0
	for k: Array in [[0.10, 0.12, 1.3, Color(0.62, 0.57, 0.46)], [0.27, 0.08, 0.9, Color(0.36, 0.10, 0.09)], [0.42, 0.15, 1.5, Color(0.60, 0.56, 0.48)], [0.63, 0.07, 0.8, Color(0.16, 0.22, 0.30)], [0.76, 0.12, 1.25, Color(0.55, 0.47, 0.33)]]:
		i += 1
		var s := nuovo()
		s.libero = func(q: Vector3) -> float: return clampf((3.0 - q.y) * 1.1, 0.0, 1.2)
		telo(s, func(u: float, w: float) -> Vector3: return (fune.call(k[0] + u * k[1]) as Vector3) + Vector3(0, -w * k[2], w * 0.35 + sin(u * 9.0) * 0.05 * w), 5, 6, func(_x: int, _y: int) -> Color: return vario(k[3], 0.05))
		metti(g, "Panno%d" % i, s, "stoffa")

func albero(p: Vector3) -> void:
	var g := gruppo("AlberoSecco", p)
	var b := nuovo()
	ramo(b, Vector3(0, -0.1, 0), Vector3(0.15, 1.0, 0.1).normalized(), 1.35, 0.42, 0)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		b.palo(Vector3(0, 0.35, 0), Vector3(cos(a) * 0.95, -0.05, sin(a) * 0.95), 0.24, 0.07, 5, Color(0.12, 0.095, 0.08))
	metti(g, "Rami", b, "legno")
	urto_tondo(g, 0.55, Vector3.ZERO)

func ramo(b: RefCounted, p: Vector3, d: Vector3, l: float, r: float, liv: int) -> void:
	var q := p + d * l
	b.palo(p, q, r, r * 0.72, 6 if liv < 2 else 4, vario(Color(0.125, 0.10, 0.085), 0.15))
	if liv >= 5:
		return
	for i in (3 if liv in [1, 2] else 2):
		var nd := (d + Vector3(rn.randf_range(-1, 1), rn.randf_range(-0.25, 0.45), rn.randf_range(-1, 1)) * (0.62 if liv else 0.35)).normalized()
		ramo(b, q, nd, l * rn.randf_range(0.68, 0.88), r * 0.66, liv + 1)

# ---------------------------------------------------------------- luna, aria, camera

func luci() -> void:
	var l := DirectionalLight3D.new()
	l.name = "Luna"
	l.rotation = Vector3(-0.92, 0.75, 0)
	l.light_color = Color(0.56, 0.72, 0.90)
	l.light_energy = 0.30
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 60.0
	l.shadow_blur = 0.7
	l.light_angular_distance = 0.0
	l.light_volumetric_fog_energy = 0.6
	r3.add_child(l)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.016, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.34, 0.42, 0.52)
	e.ambient_light_energy = 0.16
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.12
	e.sdfgi_enabled = true
	e.sdfgi_cascades = 3
	e.sdfgi_min_cell_size = 0.25
	e.sdfgi_use_occlusion = true
	e.sdfgi_bounce_feedback = 0.4
	e.sdfgi_read_sky_light = false
	e.sdfgi_energy = 1.0
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.4
	e.ssao_light_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.1
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.007
	e.volumetric_fog_albedo = Color(0.75, 0.8, 0.95)
	e.volumetric_fog_length = 45.0
	e.volumetric_fog_ambient_inject = 0.0
	var we := WorldEnvironment.new()
	we.name = "Aria"
	we.environment = salva(e, "aria.tres")
	r3.add_child(we)
	var ca := Camera3D.new()
	ca.name = "Camera"
	ca.fov = 38.6
	ca.position = Vector3(0, 28, 1.5)
	ca.rotation_degrees.x = -90.0
	ca.far = 80.0
	ca.near = 2.0
	ca.current = true
	r3.add_child(ca)

# ---------------------------------------------------------------- Kilgore e i due paesani

func figure() -> void:
	var k := CharacterBody3D.new()
	k.name = "Kilgore"
	k.position = Vector3(2.6, 0.06, 4.4)
	var cs := CollisionShape3D.new()
	cs.name = "Forma"
	var ca := CapsuleShape3D.new()
	ca.radius = 0.38
	ca.height = 1.8
	cs.shape = ca
	cs.position.y = 0.9
	k.add_child(cs)
	r3.add_child(k)
	figura(k, "eroe", "Eroe")
	var lu := OmniLight3D.new()
	lu.name = "LuceBastone"
	lu.light_color = Color(1.0, 0.74, 0.34)
	lu.light_energy = 1.1
	lu.omni_range = 4.5
	lu.position = Vector3(0.6, 2.0, 0.2)
	k.add_child(lu)
	for q: Array in [["anziano", "Anziano", Vector3(-2.35, 0.06, 1.15)], ["contadina", "Contadina", Vector3(-1.0, 0.06, -2.55)]]:
		var c := CharacterBody3D.new()
		c.name = q[1] + "Corpo"
		c.position = q[2]
		c.rotation.y = atan2(-q[2].x, -q[2].z)
		var s2 := cs.duplicate()
		c.add_child(s2)
		r3.add_child(c)
		figura(c, q[0], q[1])

func figura(padre: Node3D, chi: String, nome: String) -> void:
	var f: Node3D = (load("res://scenes/personaggi/%s.tscn" % chi) as PackedScene).instantiate()
	f.name = nome
	f.scale = Vector3.ONE * 1.4
	padre.add_child(f)
