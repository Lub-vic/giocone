extends SceneTree
## Costruisce scenes/vr/stanza.tscn (poi si modifica nell'editor; --rifai cancella le modifiche).
##   Godot --headless --path . --script res://scripts/vr_stanza_costruisci.gd -- --rifai      da capo
##   Godot --headless --path . --script res://scripts/vr_stanza_costruisci.gd -- --ombre      solo le ombre, sulla scena com'e' adesso
## Le mesh stanno in scenes/vr/mesh/. Le ombre si cuociono nei vertici tirando raggi verso le luci (Luci/*).

const VX := 0.85      # mezza vasca
const VZ := 0.55
const BORDO := 0.14
const ALTO := 0.80
const SX := 3.3      # mezza stanza
const SZ := 2.8
const LEGNO := Color(0.375, 0.285, 0.21)
const SCURO := Color(0.25, 0.185, 0.145)
const PIETRA := Color(0.42, 0.40, 0.40)
const OTTONE := Color(0.66, 0.50, 0.26)
const FERRO := Color(0.17, 0.165, 0.18)
const OSSO := Color(0.72, 0.66, 0.53)
const CERA := Color(0.80, 0.73, 0.57)
const PASSO := 0.24      # lato massimo di una faccia: piu' fitto = ombre piu' precise
const SCENA := "res://scenes/vr/stanza.tscn"

var r := RandomNumberGenerator.new()
var radice: Node3D
var mats := {}
var M := "legno"          # materiale di cio' che si sta costruendo
var pezzi := {}           # materiale -> [vertici, normali, colori, uv, uv2]
var aloni: Array = []


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	await process_frame      # la radice entra nell albero solo ora
	var a := OS.get_cmdline_user_args()
	if a.has("--ombre"):
		radice = (load(SCENA) as PackedScene).instantiate()
	elif ResourceLoader.exists(SCENA) and not a.has("--rifai"):
		print("STANZA: esiste gia' (-- --rifai per rifarla da capo, -- --ombre per ricuocere le ombre)")
		quit()
		return
	else:
		r.seed = 11
		radice = Node3D.new()
		radice.name = "Stanza"
		radice.set_script(load("res://scripts/vr_stanza.gd"))
		_luci()
		_muri()
		_nicchia()
		_soffitto()
		_tavolo()
		_arredi()
		_cartellone()
		_posti()
	root.add_child(radice)
	await _ombre()
	root.remove_child(radice)
	var ps := PackedScene.new()
	ps.pack(radice)
	print("STANZA: salvata, errore=", ResourceSaver.save(ps, SCENA))
	radice.free()
	quit()


# ------------------------------------------------------------------ strumenti
func _mat(nome: String) -> ShaderMaterial:
	if not mats.has(nome):
		var m := ShaderMaterial.new()
		m.resource_name = nome
		if nome in ["fiamma", "tv"]:
			m.shader = load("res://shaders/vr_%s.gdshader" % nome)
		else:
			m.shader = load("res://shaders/vr_stanza.gdshader")
			m.set_shader_parameter("materia", {"legno": 1, "cerato": 1, "pietra": 2, "intonaco": 3, "stoffa": 4}.get(nome, 0))
			m.set_shader_parameter("lucido", {"cerato": 0.10, "metallo": 0.6, "vetro": 1.3, "liscio": 0.05}.get(nome, 0.0))
			m.set_shader_parameter("punta", {"vetro": 60.0, "metallo": 26.0}.get(nome, 18.0))
			m.set_shader_parameter("emette", {"luce": 1.0, "vetro": 0.12}.get(nome, 0.0))
			m.set_shader_parameter("trama", 0.55 if nome == "stoffa" else 0.9)
		mats[nome] = m
	return mats[nome]


func _gruppo(nome: String, padre: Node = null, p := Vector3.ZERO, giro := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = p
	n.rotation.y = giro
	(padre if padre != null else radice).add_child(n)
	n.owner = radice
	return n


## mette nella scena tutto cio' che si e' costruito finora: una mesh per materiale
func _posa(padre: Node) -> void:
	for mat: String in pezzi:
		var p: Array = pezzi[mat]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p[0]
		arr[Mesh.ARRAY_NORMAL] = p[1]
		arr[Mesh.ARRAY_COLOR] = p[2]
		arr[Mesh.ARRAY_TEX_UV] = p[3]
		arr[Mesh.ARRAY_TEX_UV2] = p[4]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = mat.capitalize()
		mi.mesh = am
		mi.material_override = _mat(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(mi)
		mi.owner = radice
	pezzi.clear()


func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, ua: Vector2, ub: Vector2, uc: Vector2, u2 := Vector2.ZERO) -> void:
	if not pezzi.has(M):
		pezzi[M] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
	var p: Array = pezzi[M]
	if (b - a).cross(c - a).dot(n) > 0.0:      # tutte nello stesso verso: quelle di spalle non si disegnano
		var q := b
		b = c
		c = q
		var uq := ub
		ub = uc
		uc = uq
	p[0].append_array([a, b, c])
	p[1].append_array([n, n, n])
	p[2].append_array([col, col, col])
	p[3].append_array([ua, ub, uc])
	p[4].append_array([u2, u2, u2])


## faccia a quattro lati, divisa in pezzi piccoli; `verso` = da che parte guarda
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, verso: Vector3, col: Color, uv0 := Vector2.ZERO, passo := PASSO) -> void:
	var n := (c - a).cross(d - b)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if n.dot(verso) < 0.0:
		n = -n
	var lu := maxf((b - a).length(), (c - d).length())
	var lv := maxf((d - a).length(), (c - b).length())
	var nu := clampi(ceili(lu / passo), 1, 40)
	var nv := clampi(ceili(lv / passo), 1, 40)
	for i in nu:
		for j in nv:
			var q: Array = []
			var t: Array = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u := float(i + k[0]) / nu
				var v := float(j + k[1]) / nv
				q.append(a.lerp(b, u).lerp(d.lerp(c, u), v))
				t.append(uv0 + (Vector2(v * lv, u * lu) if lv > lu else Vector2(u * lu, v * lv)) * 0.55)      # la venatura corre per il lungo
			_tri(q[0], q[1], q[2], n, col, t[0], t[1], t[2])
			_tri(q[0], q[2], q[3], n, col, t[0], t[2], t[3])


func _tinta(col: Color, k := 0.12) -> Color:
	var f := r.randf_range(1.0 - k, 1.0 + k)
	return Color(col.r * f, col.g * f, col.b * f * r.randf_range(0.96, 1.04), 1.0)


## scatola con gli spigoli smussati. o: b = Basis, sto = quanto e' storta, su = rastremata in alto, sm = smusso, via = faccia da non fare
func _box(c: Vector3, s: Vector3, col: Color, o := {}) -> void:
	var b: Basis = o.get("b", Basis.IDENTITY)
	var sto: float = o.get("sto", 0.003)
	var su: float = o.get("su", 1.0)
	var via: Vector3 = o.get("via", Vector3.ZERO)
	var sm := minf(float(o.get("sm", 0.008)), minf(s.x, minf(s.y, s.z)) * 0.3)
	col = _tinta(col, o.get("var", 0.12))
	var uv := Vector2(r.randf() * 7.0, r.randf() * 7.0)
	var sg: Array = []      # spostamento di ogni angolo
	for i in 8:
		sg.append(Vector3(r.randf_range(-sto, sto), r.randf_range(-sto, sto), r.randf_range(-sto, sto)))
	# punto dell'angolo i visto dalla faccia sull'asse k (rientrato sugli altri due assi)
	var pt := func(i: int, k: int) -> Vector3:
		var q := Vector3.ZERO
		for ax in 3:
			var h := s[ax] * 0.5 - (0.0 if ax == k else sm)
			q[ax] = h if i & (1 << ax) else -h
		if i & 2:
			q.x *= su
			q.z *= su
		return c + b * (q + sg[i])
	for k in 3:
		var k1 := (k + 1) % 3
		var k2 := (k + 2) % 3
		for lato in 2:
			var i0 := lato << k
			var nv := Vector3.ZERO
			nv[k] = 1.0 if lato == 1 else -1.0
			nv = b * nv
			if via != Vector3.ZERO and nv.dot(via) > 0.9:
				continue
			_quad(pt.call(i0, k), pt.call(i0 | (1 << k1), k), pt.call(i0 | (1 << k1) | (1 << k2), k), pt.call(i0 | (1 << k2), k), nv, col, uv + Vector2(k, lato * 2))
	if sm < 0.0015:
		return
	var chiaro := col.lightened(0.10)      # gli spigoli consumati prendono luce
	for k in 3:      # spigoli lungo l'asse k
		var k1 := (k + 1) % 3
		var k2 := (k + 2) % 3
		for m in 4:
			var i0 := ((m & 1) << k1) | ((m >> 1) << k2)
			var nv := Vector3.ZERO
			nv[k1] = 1.0 if m & 1 else -1.0
			nv[k2] = 1.0 if m & 2 else -1.0
			nv = b * nv
			if via != Vector3.ZERO and nv.normalized().dot(via) > 0.6:
				continue
			_quad(pt.call(i0, k1), pt.call(i0 | (1 << k), k1), pt.call(i0 | (1 << k), k2), pt.call(i0, k2), nv, chiaro, uv)
	for i in 8:
		var nv := b * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0).normalized()
		if via == Vector3.ZERO or nv.dot(via) < 0.5:
			_tri(pt.call(i, 0), pt.call(i, 1), pt.call(i, 2), nv, chiaro, uv, uv, uv)


## solido tornito: profilo di (raggio, quota) percorso dal basso verso l'alto all'esterno
func _tornito(c: Vector3, prof: Array, col: Color, lati := 10, b := Basis.IDENTITY) -> void:
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var cc := _tinta(col, 0.04)
		for k in lati:
			var a0 := TAU * k / lati
			var a1 := TAU * (k + 1) / lati
			var e0 := Vector3(cos(a0), 0, sin(a0))
			var e1 := Vector3(cos(a1), 0, sin(a1))
			var em := (e0 + e1).normalized()
			_quad(c + b * (e0 * p0.x + Vector3(0, p0.y, 0)), c + b * (e1 * p0.x + Vector3(0, p0.y, 0)), c + b * (e1 * p1.x + Vector3(0, p1.y, 0)),
				c + b * (e0 * p1.x + Vector3(0, p1.y, 0)), b * (em * (p1.y - p0.y) + Vector3(0, p0.x - p1.x, 0)), cc, Vector2(k * 0.3, i))


## asta fra due punti
func _asta(a: Vector3, z: Vector3, g: float, col: Color, lati := 6, g2 := -1.0) -> void:
	var y := (z - a).normalized()
	var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	_tornito(a, [Vector2(0, 0), Vector2(g, 0), Vector2(g if g2 < 0.0 else g2, a.distance_to(z)), Vector2(0, a.distance_to(z))], col, lati, Basis(x, y, x.cross(y)))


func _palla(c: Vector3, g: float, col: Color, lati := 9, sch := 1.0) -> void:
	var p: Array = []
	for i in 7:
		var a := -PI * 0.5 + PI * i / 6.0
		p.append(Vector2(cos(a) * g, sin(a) * g * sch))
	_tornito(c, p, col, lati)


func _disco(o: Vector3, n: Vector3, g: float, col: Color, lati := 18) -> void:
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x)
	col.a = 1.0
	for k in lati:
		var a0 := TAU * k / lati
		var a1 := TAU * (k + 1) / lati
		_tri(o, o + (x * cos(a0) + y * sin(a0)) * g, o + (x * cos(a1) + y * sin(a1)) * g, n, col, Vector2.ZERO, Vector2(1, 0), Vector2(0, 1))


func _anello(o: Vector3, n: Vector3, g0: float, g1: float, col: Color, lati := 40) -> void:
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x)
	for k in lati:
		var u := x * cos(TAU * k / lati) + y * sin(TAU * k / lati)
		var v := x * cos(TAU * (k + 1) / lati) + y * sin(TAU * (k + 1) / lati)
		_quad(o + u * g0, o + v * g0, o + v * g1, o + u * g1, n, col, Vector2(k * 0.1, 0))


func _fiamma(p: Vector3, h: float, alone := 0.5, forza := 0.28) -> void:
	var prima := M
	M = "fiamma"
	var seme := r.randf()
	for strato in 2:
		var g := h * (0.30 if strato == 0 else 0.17)
		var hh := h * (1.0 if strato == 0 else 0.62)
		var prof := [[0.25, 0.0], [1.0, 0.24], [0.72, 0.52], [0.28, 0.8], [0.0, 1.0]]
		var c0 := Color(1.0, 0.47, 0.13) if strato == 0 else Color(1.0, 0.86, 0.50)
		for i in prof.size() - 1:
			for k in 6:
				var a0 := TAU * k / 6.0
				var a1 := TAU * (k + 1) / 6.0
				var q: Array = []
				for e in [[a0, i], [a1, i], [a1, i + 1], [a0, i + 1]]:
					q.append(p + Vector3(cos(e[0]) * prof[e[1]][0] * g, prof[e[1]][1] * hh, sin(e[0]) * prof[e[1]][0] * g))
				var u0 := Vector2(seme, prof[i][1])
				var u1 := Vector2(seme, prof[i + 1][1])
				_tri(q[0], q[1], q[2], Vector3.UP, c0, u0, u0, u1, Vector2(h, 0))
				_tri(q[0], q[2], q[3], Vector3.UP, c0, u0, u1, u1, Vector2(h, 0))
	M = prima
	if alone > 0.0:
		aloni.append([p + Vector3(0, h * 0.45, 0), alone, Color(1.0, 0.55, 0.24), forza])


## gli aloni raccolti finora diventano nodi del gruppo
func _accendi(padre: Node3D) -> void:
	for a: Array in aloni:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(a[1])
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/vr_alone.gdshader")
		m.set_shader_parameter("tinta", a[2])
		m.set_shader_parameter("forza", a[3])
		var mi := MeshInstance3D.new()
		mi.name = "Alone"
		mi.mesh = q
		mi.material_override = m
		mi.position = a[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(mi, true)
		mi.owner = radice
	aloni.clear()


func _candela(p: Vector3, h: float, g := 0.02, piatto := true, alone := 0.42) -> void:
	if piatto:
		M = "metallo"
		_tornito(p, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.062, 0.012), Vector2(0.05, 0.010), Vector2(0.024, 0.012), Vector2(0.027, 0.03)], OTTONE)
	M = "liscio"
	_tornito(p + Vector3(0, 0.008, 0), [Vector2(g * 1.5, 0), Vector2(g * 1.05, 0.02), Vector2(g * 0.95, h * 0.6), Vector2(g * 1.08, h * 0.93), Vector2(g * 0.7, h), Vector2(0, h * 0.97)], CERA)
	for i in 3:      # colature
		var a := r.randf() * TAU
		var l := h * r.randf_range(0.2, 0.55)
		_asta(p + Vector3(cos(a) * g, h - l, sin(a) * g), p + Vector3(cos(a) * g, h * 0.97, sin(a) * g), g * 0.3, CERA, 5, g * 0.16)
	_asta(p + Vector3(0, h, 0), p + Vector3(0, h + 0.014, 0), 0.0015, Color(0.05, 0.04, 0.04), 4)
	_fiamma(p + Vector3(0, h + 0.012, 0), 0.055, alone)


func _libri(o: Vector3, largo: float, alto: float, prof := 0.19) -> void:
	const TINTE := [Color(0.36, 0.13, 0.11), Color(0.15, 0.22, 0.24), Color(0.36, 0.27, 0.15), Color(0.19, 0.24, 0.16), Color(0.27, 0.18, 0.27), Color(0.50, 0.43, 0.31), Color(0.14, 0.13, 0.16)]
	var x := 0.0
	while x < largo - 0.02:
		var caso := r.randf()
		if caso < 0.07 and x < largo - 0.3:      # una pila coricata
			var y := 0.0
			for i in r.randi_range(2, 4):
				var hp := r.randf_range(0.025, 0.05)
				M = "liscio"
				_box(o + Vector3(x + 0.13, y + hp * 0.5, 0), Vector3(r.randf_range(0.2, 0.25), hp, prof * 0.9), TINTE[r.randi() % 7], {"b": Basis(Vector3.UP, r.randf_range(-0.15, 0.15)), "sm": 0.004})
				y += hp
			x += 0.28
			continue
		if caso < 0.13:
			x += r.randf_range(0.05, 0.12)
			continue
		var w := minf(r.randf_range(0.022, 0.062), largo - x)
		var h := alto * r.randf_range(0.62, 0.95)
		var pende := r.randf_range(0.08, 0.2) if caso > 0.93 else 0.0
		var b := Basis(Vector3.BACK, pende)
		var c := o + Vector3(x + w * 0.5 + pende * h * 0.5, h * 0.5, r.randf_range(-0.01, 0.012))
		var col: Color = TINTE[r.randi() % 7]
		M = "liscio"
		_box(c, Vector3(w - 0.003, h, prof), col, {"b": b, "sm": 0.005, "sto": 0.001, "via": Vector3.FORWARD})
		M = "metallo"
		for f in [0.30, -0.32]:
			if r.randf() < 0.6:
				_box(c + b * Vector3(0, h * f, prof * 0.5), Vector3(w - 0.002, 0.008, 0.004), OTTONE, {"sm": 0.0, "b": b})
		x += w + pende * h * 0.8


func _teschio(p: Vector3, giro: float, s := 1.0) -> void:
	var prima := M
	var b := Basis(Vector3.UP, giro).scaled(Vector3.ONE * s)
	M = "liscio"
	var bb := b * Basis(Vector3.RIGHT, 0.15)
	_tornito(p + b * Vector3(0, 0.03, -0.01), [Vector2(0.03, 0), Vector2(0.058, 0.03), Vector2(0.07, 0.065), Vector2(0.06, 0.1), Vector2(0.032, 0.122), Vector2(0, 0.128)], OSSO, 10, bb)
	_box(p + b * Vector3(0, 0.045, 0.045), Vector3(0.075, 0.05, 0.045), OSSO, {"b": b, "su": 1.15, "sm": 0.01})
	_box(p + b * Vector3(0, 0.012, 0.036), Vector3(0.062, 0.022, 0.05), OSSO.darkened(0.12), {"b": b, "sm": 0.007})
	for s2 in [-1.0, 1.0]:
		_disco(p + b * Vector3(s2 * 0.021, 0.062, 0.0705), b * Vector3(0, 0.1, 1).normalized(), 0.014 * s, Color(0.03, 0.02, 0.02), 7)
	_disco(p + b * Vector3(0, 0.044, 0.0705), b * Vector3.BACK, 0.006 * s, Color(0.05, 0.03, 0.03), 3)
	for i in 6:
		_box(p + b * Vector3(-0.021 + i * 0.0085, 0.026, 0.0645), Vector3(0.0065, 0.011, 0.006), OSSO.lightened(0.2), {"b": b, "sm": 0.0, "sto": 0.0006})
	M = prima


## boccetta con dentro qualcosa che si vede
func _boccia(p: Vector3, g: float, h: float, col: Color, tonda := true) -> void:
	var prima := M
	M = "vetro"
	if tonda:
		_tornito(p, [Vector2(g * 0.5, 0), Vector2(g * 0.95, h * 0.16), Vector2(g, h * 0.33), Vector2(g * 0.7, h * 0.52), Vector2(g * 0.28, h * 0.62)], col)
		_tornito(p, [Vector2(g * 0.28, h * 0.62), Vector2(g * 0.25, h * 0.88), Vector2(g * 0.36, h * 0.9), Vector2(g * 0.36, h * 0.95)], Color(0.34, 0.42, 0.42))
	else:
		_tornito(p, [Vector2(g * 0.95, 0), Vector2(g, h * 0.05), Vector2(g, h * 0.58)], col)
		_tornito(p, [Vector2(g, h * 0.58), Vector2(g * 0.95, h * 0.72), Vector2(g * 0.4, h * 0.82), Vector2(g * 0.4, h * 0.92)], Color(0.34, 0.42, 0.42))
	M = "legno"
	_tornito(p, [Vector2(g * 0.3, h * 0.9), Vector2(g * 0.33, h), Vector2(0, h)], Color(0.55, 0.40, 0.25), 7)
	M = prima


## figura o oggetto del gioco, ricolorato nei vertici e messo in piedi in `p`, alto `h` metri
func _dal_gioco(percorso: String, p: Vector3, giro: float, h: float, tinta := 1.0, smorto := 0.0) -> void:
	var o: Node3D = (load(percorso) as PackedScene).instantiate()
	var tri: Array = []
	var box := AABB()
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		var t := mi.transform
		var visto := mi.visible
		var su := mi.get_parent()
		while su is Node3D and su != o:
			t = (su as Node3D).transform * t
			visto = visto and (su as Node3D).visible
			su = su.get_parent()
		if not visto or mi.mesh == null or String(mi.name).begins_with("Moderno"):
			continue
		var sm := mi.get_active_material(0) as ShaderMaterial
		if sm != null and sm.shader != null and not sm.shader.resource_path.ends_with("disegno.gdshader"):
			continue      # contorni ed effetti
		var tinto := Color(0.5, 0.5, 0.5)
		if sm != null and sm.get_shader_parameter("col") != null:
			tinto = sm.get_shader_parameter("col")
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var cs = a[Mesh.ARRAY_COLOR]
			var ix = a[Mesh.ARRAY_INDEX]
			var n: int = ix.size() if ix != null and ix.size() > 0 else v.size()
			for i in range(0, n - 2, 3):
				var e: Array = []
				for k in 3:
					var j: int = ix[i + k] if ix != null and ix.size() > 0 else i + k
					var q: Vector3 = t * v[j]
					if tri.is_empty() and e.is_empty():
						box = AABB(q, Vector3.ZERO)
					box = box.expand(q)
					e.append(q)
				var j0: int = ix[i] if ix != null and ix.size() > 0 else i
				var co: Color = cs[j0] if sm == null and cs != null and cs.size() > 0 else tinto
				co = co.lerp(Color(co.v, co.v, co.v) * 0.75, smorto)
				tri.append([e, Color(co.r * tinta, co.g * tinta, co.b * tinta, 1.0)])
	o.free()
	if tri.is_empty():
		return
	var k := h / maxf(box.size.y, 0.01)
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var b := Basis(Vector3.UP, giro)
	for e: Array in tri:
		var q: Array = (e[0] as Array).map(func(x: Vector3) -> Vector3: return p + b * ((x - base) * k))
		var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
		if n.length_squared() > 1e-16:
			_tri(q[0], q[1], q[2], n.normalized(), e[1], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


## miniatura dipinta su basetta
func _mini(nome: String, p: Vector3, giro: float, h := 0.075) -> void:
	M = "liscio"
	_tornito(p, [Vector2(0.024, 0), Vector2(0.024, 0.005), Vector2(0.021, 0.008), Vector2(0, 0.008)], Color(0.10, 0.10, 0.11), 12)
	_dal_gioco("res://scenes/personaggi/%s.tscn" % nome, p + Vector3(0, 0.008, 0), giro, h, 1.35)


# ------------------------------------------------------------------ la stanza
func _arco(x: float) -> float:
	return 1.62 + sqrt(maxf(1.25 * 1.25 - x * x, 0.0)) * 0.82


## una parete a corsi di pietra. `buco`(quota) = mezza larghezza del vano a quell'altezza, 0 = pieno. `base` porta dal piano (x lungo, y alto, z verso l'interno) alla stanza
func _corsi(base: Transform3D, mezzo: float, alto: float, buco: Callable, y0 := 0.0) -> void:
	M = "pietra"
	var y := y0
	while y < alto:
		var h := r.randf_range(0.17, 0.30)
		var vano: float = buco.call(y + h * 0.5)
		for tratto in ([[-mezzo, mezzo]] if vano <= 0.0 else [[-mezzo, -vano], [vano, mezzo]]):
			var a: float = tratto[0]
			while a < tratto[1] - 0.01:
				var w := r.randf_range(0.24, 0.62)
				if tratto[1] - a - w < 0.12:
					w = tratto[1] - a
				var sp := r.randf_range(-0.018, 0.022)
				var tono := PIETRA.lerp(Color(0.42, 0.36, 0.30), r.randf() * 0.5).darkened(0.15 if r.randf() < 0.15 else 0.0)
				_box(base * Vector3(a + w * 0.5, y + h * 0.5, sp), Vector3(w - 0.010, h - 0.010, 0.18), tono, {"b": base.basis, "sm": 0.018, "sto": 0.007, "via": -base.basis.z, "var": 0.16})
				a += w
		y += h


func _boiserie(g: Node3D, base: Transform3D, x0: float, x1: float) -> void:
	M = "cerato"
	base = base.translated_local(Vector3(0, 0, 0.022))      # davanti alle pietre piu' sporgenti
	var b := base.basis
	var n := maxi(int(round((x1 - x0) / 0.5)), 1)
	var w := (x1 - x0) / n
	var me := (x0 + x1) * 0.5
	_box(base * Vector3(me, 0.09, 0.125), Vector3(x1 - x0, 0.18, 0.05), SCURO, {"b": b, "sm": 0.012})
	_box(base * Vector3(me, 1.02, 0.13), Vector3(x1 - x0, 0.06, 0.08), LEGNO, {"b": b, "sm": 0.014})
	_box(base * Vector3(me, 0.965, 0.118), Vector3(x1 - x0, 0.05, 0.045), SCURO, {"b": b, "sm": 0.01})
	for i in n:
		var c := x0 + (i + 0.5) * w
		_box(base * Vector3(c, 0.56, 0.10), Vector3(w, 0.78, 0.02), SCURO, {"b": b, "sm": 0.0})
		_box(base * Vector3(c, 0.56, 0.112), Vector3(w - 0.18, 0.56, 0.026), LEGNO.darkened(0.12), {"b": b, "sm": 0.012})
	for i in n + 1:
		_box(base * Vector3(clampf(x0 + i * w, x0 + 0.04, x1 - 0.04), 0.56, 0.12), Vector3(0.08, 0.78, 0.035), SCURO, {"b": b, "sm": 0.01})
	_posa(g)


func _muri() -> void:
	var g := _gruppo("Muri")
	M = "cerato"      # pavimento ad assi larghe e consumate, coi chiodi
	var x := -SX - 0.1
	while x < SX + 0.1:
		var w := r.randf_range(0.19, 0.27)
		var z := -4.0 - r.randf() * 1.2
		while z < SZ + 0.1:
			var l := r.randf_range(1.0, 2.1)
			if not (z + l < -SZ and absf(x) > 1.6):
				_box(Vector3(x + w * 0.5, -0.03 + r.randf_range(-0.003, 0.003), z + l * 0.5), Vector3(w - 0.007, 0.06, l - 0.008), Color(0.29, 0.22, 0.17), {"sto": 0.002, "sm": 0.003, "via": Vector3.DOWN, "var": 0.2})
			z += l
		x += w
	_posa(_gruppo("Pavimento", g))
	var pa := _gruppo("Pareti", g)
	var nulla := func(_y: float) -> float: return 0.0
	var fondo := Transform3D(Basis.IDENTITY, Vector3(0, 0, -SZ - 0.09))
	var sin_ := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-SX - 0.09, 0, 0))
	var des := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(SX + 0.09, 0, 0))
	var dietro := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, SZ + 0.09))
	_corsi(fondo, SX, 3.3, func(py: float) -> float: return 1.27 if py < 1.62 else 1.27 * sqrt(maxf(1.0 - pow((py - 1.62) / 1.04, 2.0), 0.0)))
	_corsi(sin_, SZ, 3.3, nulla, 0.9)
	_corsi(des, SZ, 3.3, nulla)
	_corsi(dietro, SX, 3.3, func(py: float) -> float: return 0.58 if py < 2.1 else 0.0)
	M = "liscio"      # malta dietro i corsi: chiude le fessure
	var malta := Color(0.13, 0.12, 0.125)
	for s in [-1.0, 1.0]:
		_quad(Vector3(s * 1.3, 0, -SZ - 0.13), Vector3(s * 3.6, 0, -SZ - 0.13), Vector3(s * 3.6, 3.3, -SZ - 0.13), Vector3(s * 1.3, 3.3, -SZ - 0.13), Vector3.BACK, malta, Vector2.ZERO, 0.5)
		_quad(Vector3(s * (SX + 0.13), 0, -3), Vector3(s * (SX + 0.13), 0, 3), Vector3(s * (SX + 0.13), 3.3, 3), Vector3(s * (SX + 0.13), 3.3, -3), Vector3(-s, 0, 0), malta, Vector2.ZERO, 0.5)
	for i in 12:
		var xa := -1.3 + 2.6 * i / 12.0
		var xb := -1.3 + 2.6 * (i + 1) / 12.0
		_quad(Vector3(xa, _arco(xa), -SZ - 0.13), Vector3(xb, _arco(xb), -SZ - 0.13), Vector3(xb, 3.3, -SZ - 0.13), Vector3(xa, 3.3, -SZ - 0.13), Vector3.BACK, malta, Vector2.ZERO, 0.5)
	_quad(Vector3(-3.6, 0, SZ + 0.13), Vector3(3.6, 0, SZ + 0.13), Vector3(3.6, 3.3, SZ + 0.13), Vector3(-3.6, 3.3, SZ + 0.13), Vector3.FORWARD, malta, Vector2.ZERO, 0.5)
	# buio dietro a tutto: nessuna fessura lascia vedere fuori
	var nero := Color(0.01, 0.01, 0.012)
	_quad(Vector3(-4, 3.31, -5.2), Vector3(4, 3.31, -5.2), Vector3(4, 3.31, 3.2), Vector3(-4, 3.31, 3.2), Vector3.DOWN, nero, Vector2.ZERO, 9.0)
	_quad(Vector3(-4, -0.07, -5.2), Vector3(4, -0.07, -5.2), Vector3(4, -0.07, 3.2), Vector3(-4, -0.07, 3.2), Vector3.UP, nero, Vector2.ZERO, 9.0)
	for s in [-1.0, 1.0]:
		_quad(Vector3(s * 1.5, -0.1, -5.2), Vector3(s * 1.5, 3.3, -5.2), Vector3(s * 1.5, 3.3, -2.8), Vector3(s * 1.5, -0.1, -2.8), Vector3(-s, 0, 0), nero, Vector2.ZERO, 9.0)
		_quad(Vector3(s * 0.78, -0.1, -4.16), Vector3(s * 1.5, -0.1, -4.16), Vector3(s * 1.5, 3.3, -4.16), Vector3(s * 0.78, 3.3, -4.16), Vector3.BACK, nero, Vector2.ZERO, 9.0)
	_quad(Vector3(-0.8, -0.1, -4.16), Vector3(0.8, -0.1, -4.16), Vector3(0.8, 0.9, -4.16), Vector3(-0.8, 0.9, -4.16), Vector3.BACK, nero, Vector2.ZERO, 9.0)
	_quad(Vector3(-0.8, 2.58, -4.16), Vector3(0.8, 2.58, -4.16), Vector3(0.8, 3.3, -4.16), Vector3(-0.8, 3.3, -4.16), Vector3.BACK, nero, Vector2.ZERO, 9.0)
	_posa(pa)
	_boiserie(_gruppo("BoiserieFondoSinistra", g), fondo, -SX, -1.5)
	_boiserie(_gruppo("BoiserieFondoDestra", g), fondo, 1.5, SX)
	_boiserie(_gruppo("BoiserieSinistra", g), sin_, -SZ, SZ)
	_boiserie(_gruppo("BoiserieDestra1", g), des, 1.0, SZ)      # il camino sta in mezzo
	_boiserie(_gruppo("BoiserieDestra2", g), des, -SZ, -1.0)
	_boiserie(_gruppo("BoiserieDietro1", g), dietro, -SX, -0.75)
	_boiserie(_gruppo("BoiserieDietro2", g), dietro, 0.75, SX)
	# la porta alle spalle, chiusa con le bande di ferro
	var po := _gruppo("Porta", g, Vector3(0, 0, SZ + 0.02), PI)
	M = "legno"
	for i in 6:
		_box(Vector3(-0.475 + i * 0.19, 1.03, 0), Vector3(0.184, 2.06, 0.07), SCURO, {"sm": 0.012})
	M = "metallo"
	for y in [0.4, 1.05, 1.7]:
		_box(Vector3(0, y, 0.045), Vector3(1.08, 0.075, 0.016), FERRO)
		for i in 6:
			_palla(Vector3(-0.475 + i * 0.19, y, 0.056), 0.014, FERRO.lightened(0.15), 6)
	for k in 14:
		var a := TAU * k / 14.0
		var a2 := TAU * (k + 1) / 14.0
		_asta(Vector3(0.38 + cos(a) * 0.07, 1.2 + sin(a) * 0.07, 0.075), Vector3(0.38 + cos(a2) * 0.07, 1.2 + sin(a2) * 0.07, 0.075), 0.009, FERRO, 5)
	M = "pietra"
	for s in [-1.0, 1.0]:
		for i in 7:
			_box(Vector3(s * 0.68, 0.16 + i * 0.31, 0.03), Vector3(0.22, 0.30, 0.2), PIETRA, {"sm": 0.02, "sto": 0.006})
	_box(Vector3(0, 2.2, 0.03), Vector3(1.7, 0.26, 0.24), PIETRA, {"sm": 0.025})
	_posa(po)


## la nicchia ad arco con la vetrata: da' profondita' in fondo e fa entrare la luna
func _nicchia() -> void:
	var g := _gruppo("Nicchia")
	var fz := -4.0
	M = "pietra"
	for i in 17:      # conci dell'arco
		var a := PI * i / 16.0
		var p := Vector3(cos(a) * 1.36, 1.62 + sin(a) * 1.36 * 0.83, -SZ - 0.03)
		_box(p, Vector3(0.27, 0.235, 0.34), PIETRA.lightened(0.06), {"b": Basis(Vector3.BACK, a), "sm": 0.02, "sto": 0.006, "var": 0.1})
	for s in [-1.0, 1.0]:      # pilastri con base e capitello
		for i in 5:
			_box(Vector3(s * 1.38, 0.36 + i * 0.26, -SZ - 0.02), Vector3(0.27, 0.255, 0.33), PIETRA.lightened(0.05), {"sm": 0.018, "sto": 0.005})
		_box(Vector3(s * 1.38, 0.11, -SZ), Vector3(0.38, 0.24, 0.42), PIETRA.darkened(0.08), {"sm": 0.03})
		_box(Vector3(s * 1.38, 1.64, -SZ), Vector3(0.38, 0.12, 0.42), PIETRA.lightened(0.08), {"sm": 0.03, "su": 1.08})
	for s in [-1.0, 1.0]:      # fianchi
		_corsi(Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 1.36, 0, (fz - SZ) * 0.5)), 0.62, 1.72, func(_y: float) -> float: return 0.0)
	for i in 12:      # volta
		var a0 := PI * i / 12.0
		var a1 := PI * (i + 1) / 12.0
		var z := -SZ - 0.1
		while z > fz - 0.05:
			var l := r.randf_range(0.3, 0.5)
			var pa := Vector3(cos(a0) * 1.27, 1.62 + sin(a0) * 1.27 * 0.82, z)
			var pb := Vector3(cos(a1) * 1.27, 1.62 + sin(a1) * 1.27 * 0.82, z)
			_quad(pa, pb, pb - Vector3(0, 0, l), pa - Vector3(0, 0, l), Vector3(-cos(a0), -1.0, 0), _tinta(PIETRA.darkened(0.12), 0.15), Vector2(i, z))
			z -= l
	# parete di fondo, bucata dalla vetrata
	var dentro := func(py: float) -> float: return 0.0 if py < 0.92 else (0.74 if py < 1.75 else 0.74 * sqrt(maxf(1.0 - pow((py - 1.75) / 0.78, 2.0), 0.0)))
	_corsi(Transform3D(Basis.IDENTITY, Vector3(0, 0, fz - 0.05)), 1.35, 2.75, dentro)
	for i in 15:
		var a := PI * i / 14.0
		_box(Vector3(cos(a) * 0.76, 1.75 + sin(a) * 0.80, fz + 0.03), Vector3(0.13, 0.19, 0.17), PIETRA.lightened(0.1), {"b": Basis(Vector3.BACK, a), "sm": 0.015})
	for s in [-1.0, 1.0]:
		for i in 4:
			_box(Vector3(s * 0.76, 1.0 + i * 0.21, fz + 0.03), Vector3(0.13, 0.205, 0.17), PIETRA.lightened(0.1), {"sm": 0.015})
	_box(Vector3(0, 0.87, fz + 0.12), Vector3(1.85, 0.12, 0.36), PIETRA.lightened(0.05), {"sm": 0.025})      # davanzale
	_posa(_gruppo("Pietre", g))
	M = "metallo"      # piombi della vetrata: due lancette e il rosone
	var zf := fz - 0.02
	_box(Vector3(0, 1.35, zf), Vector3(0.05, 0.9, 0.05), FERRO)
	_anello_tondo(Vector3(0, 2.08, zf), 0.27, 0.022, 20)
	for k in 8:
		var a := TAU * k / 8.0
		_asta(Vector3(cos(a) * 0.09, 2.08 + sin(a) * 0.09, zf), Vector3(cos(a) * 0.27, 2.08 + sin(a) * 0.27, zf), 0.008, FERRO, 5)
	_anello_tondo(Vector3(0, 2.08, zf), 0.09, 0.010, 12)
	for s in [-1.0, 1.0]:
		for k in 8:      # testa a sesto acuto di ogni lancetta
			var t0 := float(k) / 8.0
			var t1 := float(k + 1) / 8.0
			var f := func(t: float) -> Vector3: return Vector3(s * (0.35 + (t - 0.5) * 0.66), 1.62 + (1.0 - pow(absf(t - 0.5) * 2.0, 1.7)) * 0.26, zf)
			_asta(f.call(t0), f.call(t1), 0.016, FERRO, 5)
		for i in 5:
			_asta(Vector3(s * 0.02, 1.02 + i * 0.15, zf), Vector3(s * 0.70, 1.02 + i * 0.15, zf), 0.006, FERRO, 4)
		for i in 3:
			_asta(Vector3(s * (0.19 + i * 0.165), 0.92, zf), Vector3(s * (0.19 + i * 0.165), 1.74, zf), 0.006, FERRO, 4)
	_posa(_gruppo("Piombi", g))
	M = "luce"      # la notte: cielo a fasce, luna, monti
	for i in 10:
		var k := i / 9.0
		_quad(Vector3(-1.5, 0.7 + i * 0.22, fz - 0.9), Vector3(1.5, 0.7 + i * 0.22, fz - 0.9), Vector3(1.5, 0.93 + i * 0.22, fz - 0.9), Vector3(-1.5, 0.93 + i * 0.22, fz - 0.9), Vector3.BACK, Color(0.30, 0.36, 0.47).lerp(Color(0.10, 0.13, 0.25), k), Vector2.ZERO, 5.0)
	_disco(Vector3(0.33, 1.72, fz - 0.88), Vector3.BACK, 0.155, Color(0.88, 0.90, 0.88), 22)
	for e in [[-0.04, 0.05, 0.034], [0.05, -0.03, 0.024], [0.01, 0.075, 0.015], [-0.07, -0.05, 0.02]]:
		_disco(Vector3(0.33 + e[0], 1.72 + e[1], fz - 0.875), Vector3.BACK, e[2], Color(0.77, 0.79, 0.79), 9)
	for strato in 2:
		var bx := -1.5
		while bx < 1.5:
			var l := r.randf_range(0.3, 0.55)
			var cima := Vector3(bx + l * r.randf_range(0.35, 0.65), 1.12 - strato * 0.12 + r.randf() * 0.18, fz - 0.86 + strato * 0.02)
			var col := Color(0.19, 0.23, 0.34) if strato == 0 else Color(0.09, 0.10, 0.16)
			_tri(Vector3(bx - 0.15, 0.6, cima.z), Vector3(bx + l + 0.15, 0.6, cima.z), cima, Vector3.BACK, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			bx += l
	_posa(_gruppo("Notte", g))
	# tende pesanti raccolte ai lati
	for s in [-1.0, 1.0]:
		M = "stoffa"
		var te := _gruppo("Tenda" + ("Sinistra" if s < 0 else "Destra"), g, Vector3(s * 1.17, 0, -SZ - 0.32))
		for i in 7:
			for j in 9:
				var f := func(u: float, v: float) -> Vector3:
					var stretta: float = 0.35 + 0.65 * absf(v - 0.42) / 0.58      # legata a meta'
					var lx: float = (u - 0.5) * 0.46 * stretta - s * absf(stretta - 1.0) * -0.12
					return Vector3(lx, 0.05 + v * 2.05, sin(u * 21.0) * 0.045 * (0.5 + stretta * 0.5) + (1.0 - v) * 0.03)
				var p0: Vector3 = f.call(i / 7.0, j / 9.0)
				var p1: Vector3 = f.call((i + 1) / 7.0, j / 9.0)
				var p2: Vector3 = f.call((i + 1) / 7.0, (j + 1) / 9.0)
				var p3: Vector3 = f.call(i / 7.0, (j + 1) / 9.0)
				_quad(p0, p1, p2, p3, Vector3.BACK, Color(0.36, 0.09, 0.10).darkened(0.18 if i % 2 else 0.0), Vector2(i, j), 0.12)
		M = "metallo"
		_box(Vector3(s * 0.08, 0.90, 0.02), Vector3(0.22, 0.05, 0.13), OTTONE, {"sm": 0.015})
		_posa(te)
	M = "metallo"
	_asta(Vector3(-1.3, 2.14, -SZ - 0.32), Vector3(1.3, 2.14, -SZ - 0.32), 0.016, OTTONE, 8)
	_posa(_gruppo("Bastone", g))
	# sul davanzale: candele, teschio, libri, un vaso di fiori secchi
	var dav := _gruppo("Davanzale", g, Vector3(0, 0.93, fz + 0.17))
	_candela(Vector3(-0.62, 0, 0), 0.20)
	_candela(Vector3(-0.50, 0, 0.06), 0.11)
	_candela(Vector3(0.66, 0, 0.02), 0.15)
	_teschio(Vector3(-0.28, 0, 0.03), 0.35)
	M = "liscio"
	for i in 3:
		_box(Vector3(0.32, 0.022 + i * 0.042, 0.02), Vector3(0.24 - i * 0.02, 0.040, 0.17), [Color(0.33, 0.12, 0.11), Color(0.16, 0.22, 0.22), Color(0.42, 0.34, 0.22)][i], {"b": Basis(Vector3.UP, 0.2 - i * 0.22), "sm": 0.006})
	_accendi(dav)
	_posa(dav)
	# i fasci di luna
	var fa := _gruppo("FasciDiLuna", g)
	for i in 3:
		var x0 := -0.42 + i * 0.42
		var im := SurfaceTool.new()
		im.begin(Mesh.PRIMITIVE_TRIANGLES)
		var q := [Vector3(x0 - 0.17, 2.1, fz + 0.05), Vector3(x0 + 0.17, 1.9, fz + 0.05), Vector3(x0 * 1.3 + 0.12, 0.1, -1.75), Vector3(x0 * 1.3 - 0.35, 0.1, -1.95)]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k in [0, 1, 2, 0, 2, 3]:
			im.set_uv(uvs[k])
			im.add_vertex(q[k])
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/vr_alone.gdshader")
		m.set_shader_parameter("tipo", 1)
		m.set_shader_parameter("tinta", Color(0.5, 0.62, 0.95))
		m.set_shader_parameter("forza", 0.07)
		var mi := MeshInstance3D.new()
		mi.name = "Fascio%d" % (i + 1)
		mi.mesh = im.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fa.add_child(mi)
		mi.owner = radice


func _anello_tondo(c: Vector3, g: float, sp: float, n: int, piano := Basis.IDENTITY, col := FERRO) -> void:
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		_asta(c + piano * Vector3(cos(a) * g, sin(a) * g, 0), c + piano * Vector3(cos(b) * g, sin(b) * g, 0), sp, col, 6)


func _soffitto() -> void:
	var g := _gruppo("Soffitto")
	M = "legno"
	var x := -SX - 0.2
	while x < SX + 0.2:      # tavolato
		_box(Vector3(x + 0.15, 3.27, 0), Vector3(0.29, 0.05, 6.2), Color(0.23, 0.165, 0.125), {"via": Vector3.UP, "sm": 0.01})
		x += 0.3
	for i in 5:
		_box(Vector3(-2.7 + i * 1.35, 3.12, 0), Vector3(0.19, 0.25, 5.9), SCURO, {"sto": 0.012, "sm": 0.02})
	for z in [-1.5, 1.4]:
		_box(Vector3(0, 2.92, z), Vector3(6.8, 0.24, 0.24), SCURO, {"sto": 0.012, "sm": 0.025})
		for s in [-1.0, 1.0]:      # saettoni e mensole di pietra
			_box(Vector3(s * 2.95, 2.62, z), Vector3(0.13, 0.85, 0.15), SCURO, {"b": Basis(Vector3.BACK, s * 0.8), "sm": 0.015})
	M = "pietra"
	for z in [-1.5, 1.4]:
		for s in [-1.0, 1.0]:
			_box(Vector3(s * 3.18, 2.25, z), Vector3(0.24, 0.22, 0.26), PIETRA, {"su": 1.35, "sm": 0.03})
	_posa(g)
	# lampadario di ferro sopra il tavolo: e' la luce che tiene insieme la scena
	var la := _gruppo("Lampadario", null, Vector3(0, 2.32, -0.05))
	M = "metallo"
	var piano := Basis(Vector3.RIGHT, PI * 0.5)
	_anello_tondo(Vector3.ZERO, 0.42, 0.014, 24, piano)
	_anello_tondo(Vector3(0, 0.045, 0), 0.42, 0.010, 24, piano)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_asta(Vector3(cos(a) * 0.42, 0.02, sin(a) * 0.42), Vector3(0, 0.42, 0), 0.007, FERRO, 5)
		_asta(Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), Vector3(-cos(a) * 0.42, 0.0, -sin(a) * 0.42), 0.009, FERRO, 5)
	_palla(Vector3(0, 0, 0), 0.045, FERRO)
	for i in 11:      # catena
		_anello_tondo(Vector3(0, 0.44 + i * 0.042, 0), 0.02, 0.0045, 7, Basis(Vector3.UP, PI * 0.5 * (i % 2)))
	for k in 8:
		var a := TAU * k / 8.0
		var p := Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42)
		M = "metallo"
		_tornito(p, [Vector2(0.012, 0), Vector2(0.034, 0.012), Vector2(0.036, 0.02), Vector2(0, 0.018)], FERRO.lightened(0.1), 8)
		_candela(p + Vector3(0, 0.01, 0), r.randf_range(0.07, 0.11), 0.014, false, 0.34)
	_accendi(la)
	_posa(la)


func _tavolo() -> void:
	var g := _gruppo("Tavolo")
	var fx := VX + BORDO
	var fz := VZ + BORDO
	M = "cerato"
	for s in [-1.0, 1.0]:
		_box(Vector3(0, ALTO - 0.03, s * (VZ + BORDO * 0.5)), Vector3(fx * 2.0, 0.07, BORDO), LEGNO, {"sto": 0.001, "sm": 0.014})
		_box(Vector3(s * (VX + BORDO * 0.5), ALTO - 0.031, 0), Vector3(BORDO, 0.068, VZ * 2.0), LEGNO, {"sto": 0.001, "sm": 0.014})
		_box(Vector3(0, ALTO - 0.085, s * (fz - 0.03)), Vector3(fx * 2.0 - 0.05, 0.045, 0.05), SCURO, {"sm": 0.014})      # modanatura
		_box(Vector3(s * (fx - 0.03), ALTO - 0.085, 0), Vector3(0.05, 0.045, fz * 2.0 - 0.05), SCURO, {"sm": 0.014})
		_box(Vector3(0, ALTO - 0.30, s * (VZ + 0.05)), Vector3(VX * 2.0 + 0.16, 0.42, 0.05), SCURO, {"sm": 0.01})
		_box(Vector3(s * (VX + 0.05), ALTO - 0.30, 0), Vector3(0.05, 0.42, VZ * 2.0 + 0.1), SCURO, {"sm": 0.01})
		for i in 5:      # formelle intagliate sui fianchi
			var c := Vector3(-0.64 + i * 0.32, ALTO - 0.30, s * (VZ + 0.08))
			_box(c, Vector3(0.27, 0.32, 0.02), LEGNO.darkened(0.1), {"sm": 0.012})
			_box(c + Vector3(0, 0, s * 0.012), Vector3(0.15, 0.15, 0.02), LEGNO, {"b": Basis(Vector3.BACK, PI * 0.25), "sm": 0.012})
		for i in 3:
			var c := Vector3(s * (VX + 0.08), ALTO - 0.30, -0.33 + i * 0.33)
			_box(c, Vector3(0.02, 0.32, 0.27), LEGNO.darkened(0.1), {"sm": 0.012})
			_box(c + Vector3(s * 0.012, 0, 0), Vector3(0.02, 0.15, 0.15), LEGNO, {"b": Basis(Vector3.RIGHT, PI * 0.25), "sm": 0.012})
	_box(Vector3(0, ALTO - 0.5, 0), Vector3(VX * 2.0 + 0.1, 0.03, VZ * 2.0 + 0.1), SCURO.darkened(0.5))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var q := Vector3(sx * (fx - 0.06), 0, sz * (fz - 0.06))
			_tornito(q, [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.07, 0.03), Vector2(0.06, 0.06), Vector2(0.035, 0.09), Vector2(0.05, 0.13), Vector2(0.075, 0.2), Vector2(0.07, 0.26), Vector2(0.04, 0.30), Vector2(0.065, 0.33), Vector2(0.065, 0.36)], SCURO, 12)
			_box(q + Vector3(0, 0.55, 0), Vector3(0.14, 0.4, 0.14), SCURO, {"sm": 0.014})
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * (fx - 0.06), 0.13, 0), Vector3(0.06, 0.05, fz * 2.0 - 0.2), SCURO, {"sm": 0.012})
	_box(Vector3(0, 0.13, 0), Vector3(fx * 2.0 - 0.12, 0.05, 0.08), SCURO, {"sm": 0.012})
	M = "metallo"
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(sx * (fx - 0.05), ALTO - 0.028, sz * (fz - 0.05)), Vector3(0.125, 0.078, 0.125), OTTONE, {"sto": 0.0, "sm": 0.014})
			_tornito(Vector3(sx * (fx - 0.05), ALTO + 0.01, sz * (fz - 0.05)), [Vector2(0.02, 0), Vector2(0.016, 0.007), Vector2(0, 0.011)], OTTONE.lightened(0.15))
	for s in [-1.0, 1.0]:
		_box(Vector3(0, ALTO + 0.003, s * (VZ + 0.012)), Vector3(VX * 2.0 + 0.05, 0.012, 0.018), OTTONE, {"sto": 0.0, "sm": 0.004})
		_box(Vector3(s * (VX + 0.012), ALTO + 0.003, 0), Vector3(0.018, 0.012, VZ * 2.0), OTTONE, {"sto": 0.0, "sm": 0.004})
		_box(Vector3(0, ALTO + 0.0052, s * (fz - 0.028)), Vector3(fx * 2.0 - 0.26, 0.003, 0.005), OTTONE, {"sto": 0.0, "sm": 0.0})      # filetto
	_posa(g)
	var cop := _gruppo("Coperchio", g)
	M = "cerato"
	for i in 6:
		_box(Vector3(0, ALTO - 0.012, -VZ + (i + 0.5) * VZ / 3.0), Vector3(VX * 2.0, 0.03, VZ / 3.0 - 0.003), LEGNO.darkened(0.12), {"sto": 0.001, "sm": 0.004})
	M = "metallo"      # intarsio: un quadrante con le fasi della luna
	var y := ALTO + 0.0045
	for e in [[0.44, 0.455], [0.405, 0.411], [0.30, 0.307], [0.10, 0.106]]:
		_anello(Vector3(0, y, 0), Vector3.UP, e[0], e[1], OTTONE, 60)
	for k in 60:
		var a := TAU * k / 60.0
		_box(Vector3(cos(a), 0, sin(a)) * (0.425 if k % 5 else 0.36) + Vector3(0, y - 0.001, 0), Vector3(0.016 if k % 5 else (0.085 if k % 15 == 0 else 0.055), 0.004, 0.003 if k % 5 else 0.010), OTTONE, {"b": Basis(Vector3.UP, -a), "sm": 0.0, "sto": 0.0})
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var c := Vector3(cos(a) * 0.205, y, sin(a) * 0.205)
		_anello(c, Vector3.UP, 0.030, 0.034, OTTONE, 16)
		_disco(c + Vector3(0, 0.0005, 0), Vector3.UP, 0.004 + 0.022 * (1.0 - absf(k - 4) / 4.0), OSSO, 14)
	for k in 16:
		var a := TAU * k / 16.0
		_tri(Vector3(cos(a - 0.1) * 0.03, y + 0.001, sin(a - 0.1) * 0.03), Vector3(cos(a + 0.1) * 0.03, y + 0.001, sin(a + 0.1) * 0.03), Vector3(cos(a), 0, sin(a)) * (0.09 if k % 2 else 0.13) + Vector3(0, y + 0.001, 0), Vector3.UP, OTTONE, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_box(Vector3(0.13, y + 0.004, 0.075), Vector3(0.33, 0.005, 0.012), FERRO, {"b": Basis(Vector3.UP, -0.52), "sm": 0.0, "sto": 0.0})
	_box(Vector3(-0.045, y + 0.007, -0.17), Vector3(0.42, 0.005, 0.008), FERRO, {"b": Basis(Vector3.UP, 1.83), "sm": 0.0, "sto": 0.0})
	_posa(cop)
	_cianfrusaglie(_gruppo("SulBordo", g))


## quello che ci si dimentica sul bordo di un tavolo da gioco
func _cianfrusaglie(g: Node3D) -> void:
	var y := ALTO + 0.006
	_candela(Vector3(-0.92, y, -0.62), 0.17, 0.021)
	_candela(Vector3(0.92, y, -0.62), 0.12, 0.024)
	# clessidra
	var c := Vector3(-0.925, y, -0.33)
	M = "cerato"
	for q in [0.0, 0.118]:
		_tornito(c + Vector3(0, q, 0), [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.006), Vector2(0.034, 0.012), Vector2(0, 0.012)], SCURO, 12)
	for k in 3:
		_asta(c + Vector3(cos(TAU * k / 3.0) * 0.029, 0.01, sin(TAU * k / 3.0) * 0.029), c + Vector3(cos(TAU * k / 3.0) * 0.029, 0.12, sin(TAU * k / 3.0) * 0.029), 0.0035, OTTONE, 6)
	M = "vetro"
	_tornito(c, [Vector2(0.022, 0.012), Vector2(0.021, 0.035), Vector2(0.004, 0.063)], Color(0.72, 0.56, 0.32))
	_tornito(c, [Vector2(0.004, 0.066), Vector2(0.020, 0.095), Vector2(0.022, 0.118)], Color(0.38, 0.44, 0.45))
	# dadi
	M = "liscio"
	for e in [[-0.95, -0.12, 0.018, Color(0.55, 0.10, 0.10)], [-0.90, -0.09, 0.018, Color(0.70, 0.65, 0.54)], [-0.925, -0.03, 0.016, Color(0.16, 0.26, 0.42)]]:
		_box(Vector3(e[0], y + e[2] * 0.5, e[1]), Vector3.ONE * e[2], e[3], {"b": Basis(Vector3.UP, r.randf() * 3.0), "sm": 0.003, "sto": 0.0})
	M = "metallo"
	for p in 3:      # monete
		for i in [5, 3, 1][p]:
			_tornito(Vector3(-0.945 + p * 0.030, y + i * 0.0032, 0.06 + (p % 2) * 0.026) + Vector3(r.randf_range(-0.002, 0.002), 0, 0), [Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0125, 0.003), Vector2(0, 0.003)], OTTONE, 12)
	# boccale
	c = Vector3(0.925, y, -0.36)
	_tornito(c, [Vector2(0.036, 0), Vector2(0.040, 0.01), Vector2(0.034, 0.05), Vector2(0.037, 0.095), Vector2(0.033, 0.095), Vector2(0.030, 0.06), Vector2(0, 0.06)], Color(0.42, 0.42, 0.45), 12)
	_anello_tondo(c + Vector3(0.050, 0.050, 0), 0.024, 0.005, 9, Basis.IDENTITY, Color(0.42, 0.42, 0.45))
	_mini("cavaliere", Vector3(0.90, y, -0.20), -2.2)
	_mini("scheletro", Vector3(0.95, y, -0.12), -1.2)
	_mini("goblin", Vector3(0.90, y, -0.05), -1.7, 0.058)
	M = "liscio"      # mazzo di carte e tre carte scoperte
	for i in 5:
		_box(Vector3(0.925, y + 0.003 + i * 0.005, 0.13), Vector3(0.062, 0.0046, 0.09), Color(0.30, 0.10, 0.12) if i == 4 else Color(0.74, 0.69, 0.58), {"b": Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), "sm": 0.0, "sto": 0.0})
	for i in 3:
		_box(Vector3(0.905 + i * 0.018, y + 0.001 + i * 0.0012, 0.27 + i * 0.03), Vector3(0.062, 0.001, 0.09), Color(0.74, 0.69, 0.58), {"b": Basis(Vector3.UP, 0.5 - i * 0.3), "sm": 0.0, "sto": 0.0})
	_accendi(g)
	_posa(g)


func _sedia(g: Node3D) -> void:
	M = "cerato"
	for sx in [-1.0, 1.0]:
		_box(Vector3(sx * 0.21, 0.22, 0.2), Vector3(0.05, 0.44, 0.05), SCURO, {"sm": 0.01})
		_box(Vector3(sx * 0.21, 0.64, -0.21), Vector3(0.055, 1.28, 0.05), SCURO, {"sm": 0.01, "b": Basis(Vector3.RIGHT, -0.05)})
		_tornito(Vector3(sx * 0.21, 1.27, -0.243), [Vector2(0.02, 0), Vector2(0.032, 0.025), Vector2(0.02, 0.05), Vector2(0, 0.07)], SCURO)
		_box(Vector3(sx * 0.21, 0.16, 0), Vector3(0.035, 0.04, 0.38), SCURO)
		_box(Vector3(sx * 0.22, 0.68, 0.0), Vector3(0.055, 0.035, 0.44), LEGNO, {"sm": 0.012})
		_asta(Vector3(sx * 0.21, 0.44, 0.19), Vector3(sx * 0.22, 0.67, 0.19), 0.017, SCURO)
	_box(Vector3(0, 0.43, 0), Vector3(0.48, 0.05, 0.46), LEGNO, {"sm": 0.012})
	for q in [0.62, 1.18]:
		_box(Vector3(0, q, -0.215 - (q - 0.6) * 0.05), Vector3(0.40, 0.07, 0.035), SCURO, {"sm": 0.01})
	M = "stoffa"
	_box(Vector3(0, 0.475, 0.01), Vector3(0.42, 0.07, 0.40), Color(0.33, 0.13, 0.12), {"sm": 0.025})
	_box(Vector3(0, 0.90, -0.215), Vector3(0.36, 0.50, 0.05), Color(0.33, 0.13, 0.12), {"sm": 0.02, "b": Basis(Vector3.RIGHT, -0.05)})
	M = "metallo"
	for i in 6:
		for s in [-1.0, 1.0]:
			_palla(Vector3(s * 0.165, 0.68 + i * 0.09, -0.185 - i * 0.0045), 0.007, OTTONE, 5)
	_posa(g)


func _scaffale(g: Node3D, largo: float, alto: float, ripiani: int) -> float:
	M = "cerato"
	for s in [-1.0, 1.0]:
		_box(Vector3(s * (largo * 0.5 + 0.03), alto * 0.5, 0), Vector3(0.06, alto, 0.33), SCURO, {"sm": 0.01})
		_box(Vector3(s * (largo * 0.5 + 0.03), alto * 0.5, 0.17), Vector3(0.035, alto - 0.2, 0.015), LEGNO, {"sm": 0.005})
	_box(Vector3(0, alto * 0.5, -0.155), Vector3(largo, alto, 0.02), SCURO.darkened(0.35), {"sm": 0.0})
	_box(Vector3(0, alto + 0.03, 0.015), Vector3(largo + 0.2, 0.08, 0.40), LEGNO, {"sm": 0.022})
	_box(Vector3(0, 0.05, 0.01), Vector3(largo + 0.14, 0.10, 0.36), SCURO, {"sm": 0.015})
	var passo := (alto - 0.12) / ripiani
	for i in ripiani:
		_box(Vector3(0, 0.11 + i * passo, 0), Vector3(largo + 0.01, 0.032, 0.32), LEGNO.darkened(0.15), {"sm": 0.008})
	return passo


func _arredi() -> void:
	var g := _gruppo("Arredi")
	# tappeto a cornici, con la frangia
	var ta := _gruppo("Tappeto", g, Vector3(0, 0, 0.15), 0.03)
	M = "stoffa"
	var strati := [[3.5, 2.55, Color(0.13, 0.10, 0.15)], [3.34, 2.39, Color(0.50, 0.37, 0.20)], [3.26, 2.31, Color(0.31, 0.115, 0.11)], [2.80, 1.85, Color(0.46, 0.34, 0.19)], [2.74, 1.79, Color(0.14, 0.13, 0.20)]]
	for i in strati.size():
		_box(Vector3(0, 0.004 + i * 0.003, 0), Vector3(strati[i][0], 0.008, strati[i][1]), strati[i][2], {"sm": 0.0, "sto": 0.0, "via": Vector3.DOWN, "var": 0.02})
	for i in 24:      # rombi lungo la fascia rossa
		for s in [-1.0, 1.0]:
			_box(Vector3(-1.5 + i * 0.1304, 0.0165, s * 1.04), Vector3(0.062, 0.003, 0.062), Color(0.55, 0.42, 0.24) if i % 2 else Color(0.15, 0.15, 0.23), {"b": Basis(Vector3.UP, PI * 0.25), "sm": 0.0, "sto": 0.002})
	for i in 60:
		for s in [-1.0, 1.0]:
			_box(Vector3(s * 1.785, 0.004, -1.25 + i * 0.0424), Vector3(0.075, 0.004, 0.012), Color(0.58, 0.50, 0.36), {"b": Basis(Vector3.UP, r.randf_range(-0.25, 0.25)), "sm": 0.0, "sto": 0.0})
	_posa(ta)
	_sedia(_gruppo("SediaSinistra", g, Vector3(-1.52, 0, 0.12), PI * 0.5 + 0.22))
	_sedia(_gruppo("SediaDestra", g, Vector3(1.56, 0, -0.18), -PI * 0.5 + 0.3))

	# ---- fondo a sinistra: libreria alta con la scala
	var li := _gruppo("Libreria", g, Vector3(-2.38, 0, -2.5))
	var passo := _scaffale(li, 1.45, 2.55, 6)
	for i in 6:
		_libri(Vector3(-0.71, 0.128 + i * passo, 0.02), 1.42, passo - 0.05)
	M = "cerato"
	for s in [-1.0, 1.0]:
		_asta(Vector3(0.42 + s * 0.19, 0, 0.62), Vector3(0.42 + s * 0.17, 2.52, 0.24), 0.019, LEGNO, 7)
	for i in 8:
		var k := (i + 0.7) / 8.4
		_asta(Vector3(0.23, k * 2.52, 0.62 - k * 0.38), Vector3(0.61, k * 2.52, 0.62 - k * 0.38), 0.014, LEGNO.darkened(0.1), 6)
	_dal_gioco("res://scenes/personaggi/corvo.tscn", Vector3(-0.35, 2.62, 0.06), 0.5, 0.26, 2.6)      # veglia dall'alto
	M = "liscio"
	for i in 3:
		_asta(Vector3(0.1 + i * 0.075, 2.66 + (i % 2) * 0.05, -0.1), Vector3(0.14 + i * 0.075, 2.66 + (i % 2) * 0.05, 0.16), 0.032, Color(0.66, 0.58, 0.43), 8)      # rotoli
	_posa(li)

	# ---- fondo a destra: vetrina delle miniature e degli elisir
	var ve := _gruppo("Vetrina", g, Vector3(2.12, 0, -2.52))
	var p2 := _scaffale(ve, 1.0, 2.1, 5)
	var nomi := [["troll", 0.24], ["cavaliere_caduto", 0.24], ["strega", 0.21], ["scheletro_arciere", 0.20], ["ghoul", 0.19], ["goblin_sciamano", 0.17], ["orco", 0.23], ["negromante", 0.2]]
	for i in 3:
		_dal_gioco_basetta("res://scenes/personaggi/%s.tscn" % nomi[i][0], Vector3(-0.32 + i * 0.32, 0.127 + 3 * p2, 0.03), nomi[i][1])
		_dal_gioco_basetta("res://scenes/personaggi/%s.tscn" % nomi[i + 3][0], Vector3(-0.32 + i * 0.32, 0.127 + 2 * p2, 0.03), nomi[i + 3][1])
	var tinte := [Color(0.16, 0.50, 0.32), Color(0.55, 0.14, 0.16), Color(0.30, 0.20, 0.58), Color(0.62, 0.42, 0.12), Color(0.12, 0.36, 0.52)]
	for i in 7:
		_boccia(Vector3(-0.42 + i * 0.14, 0.127 + 4 * p2, 0.02 + (i % 2) * 0.05), r.randf_range(0.032, 0.05), r.randf_range(0.14, 0.23), tinte[(i * 3) % 5], i % 3 != 1)
	_libri(Vector3(-0.49, 0.127 + p2, 0.02), 0.98, p2 - 0.05)
	M = "cerato"
	for s in [-1.0, 1.0]:      # ante in basso
		_box(Vector3(s * 0.25, 0.127 + p2 * 0.48, 0.165), Vector3(0.49, p2 - 0.03, 0.025), SCURO, {"sm": 0.01})
		_box(Vector3(s * 0.25, 0.127 + p2 * 0.48, 0.178), Vector3(0.33, p2 - 0.16, 0.02), LEGNO, {"sm": 0.012})
	M = "metallo"
	for s in [-1.0, 1.0]:
		_palla(Vector3(s * 0.045, 0.127 + p2 * 0.5, 0.195), 0.014, OTTONE, 8)
	_teschio(Vector3(0.28, 2.18, 0.03), -0.4, 1.15)
	_candela(Vector3(-0.3, 2.175, 0.05), 0.13)
	_accendi(ve)
	_posa(ve)

	# ---- pendola accanto alla vetrina
	var pen := _gruppo("Pendola", g, Vector3(3.02, 0, -2.45), -0.5)
	M = "cerato"
	_box(Vector3(0, 0.18, 0), Vector3(0.46, 0.36, 0.28), SCURO, {"sm": 0.02})
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 0.15, 0.96, 0), Vector3(0.06, 1.22, 0.24), SCURO, {"sm": 0.012})
		_tornito(Vector3(s * 0.19, 1.62, 0.11), [Vector2(0.02, 0), Vector2(0.024, 0.02), Vector2(0.015, 0.05), Vector2(0.015, 0.36), Vector2(0.024, 0.4)], LEGNO)
	_box(Vector3(0, 0.96, -0.09), Vector3(0.28, 1.22, 0.04), SCURO.darkened(0.45), {"sm": 0.0})
	_box(Vector3(0, 1.84, -0.01), Vector3(0.46, 0.5, 0.26), SCURO, {"sm": 0.018})
	_box(Vector3(0, 2.13, 0), Vector3(0.54, 0.07, 0.32), LEGNO, {"sm": 0.02})
	_box(Vector3(0, 2.24, 0), Vector3(0.44, 0.16, 0.24), SCURO, {"su": 0.25, "sm": 0.015})
	M = "liscio"
	_disco(Vector3(0, 1.84, 0.124), Vector3.BACK, 0.18, Color(0.74, 0.67, 0.52), 28)
	for k in 12:
		var a := TAU * k / 12.0
		_box(Vector3(cos(a) * 0.15, 1.84 + sin(a) * 0.15, 0.126), Vector3(0.028, 0.007, 0.003), Color(0.09, 0.07, 0.07), {"b": Basis(Vector3.BACK, a), "sm": 0.0, "sto": 0.0})
	_box(Vector3(0.035, 1.865, 0.131), Vector3(0.10, 0.011, 0.003), Color(0.09, 0.07, 0.07), {"b": Basis(Vector3.BACK, 0.6), "sm": 0.0, "sto": 0.0})
	_box(Vector3(-0.01, 1.91, 0.134), Vector3(0.15, 0.007, 0.003), Color(0.09, 0.07, 0.07), {"b": Basis(Vector3.BACK, 1.7), "sm": 0.0, "sto": 0.0})
	M = "metallo"
	_anello_tondo(Vector3(0, 1.84, 0.128), 0.185, 0.010, 26, Basis.IDENTITY, OTTONE)
	_posa(pen)
	var pd := _gruppo("Pendolo", pen, Vector3(0, 1.52, 0.02))
	_box(Vector3(0, -0.36, 0), Vector3(0.010, 0.72, 0.006), OTTONE, {"sm": 0.0})
	_tornito(Vector3(0, -0.74, 0.012), [Vector2(0, -0.012), Vector2(0.066, -0.004), Vector2(0.066, 0.004), Vector2(0, 0.012)], OTTONE, 18, Basis(Vector3.RIGHT, PI * 0.5))
	_posa(pd)

	_camino(g)
	_banco(g)
	_televisore(g)

	# ---- alle spalle e negli angoli
	var an := _gruppo("Angoli", g)
	M = "legno"
	for e in [["barile", Vector3(2.85, 0, 2.3), 0.4, 0.80], ["barile", Vector3(2.35, 0, 2.45), 1.3, 0.62], ["cassa", Vector3(-2.9, 0, 2.4), 0.2, 0.6], ["cassa", Vector3(-2.86, 0.6, 2.42), 0.7, 0.42]]:
		_dal_gioco("res://scenes/oggetti/%s/%s_1.tscn" % [e[0], e[0]], e[1], e[2], e[3], 0.62, 0.45)
	M = "stoffa"      # stendardi ai lati della porta
	for s in [-1.0, 1.0]:
		var c := Vector3(s * 1.55, 0, SZ - 0.06)
		_quad(c + Vector3(-0.3, 2.65, 0), c + Vector3(0.3, 2.65, 0), c + Vector3(0.3, 1.35, 0), c + Vector3(-0.3, 1.35, 0), Vector3.FORWARD, Color(0.33, 0.08, 0.10))
		_tri(c + Vector3(-0.3, 1.35, 0), c + Vector3(0.3, 1.35, 0), c + Vector3(0, 1.12, 0), Vector3.FORWARD, Color(0.33, 0.08, 0.10), Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN)
		_anello(c + Vector3(0, 2.05, -0.006), Vector3.FORWARD, 0.15, 0.18, Color(0.62, 0.48, 0.26), 24)
		_box(c + Vector3(0, 2.05, -0.006), Vector3(0.02, 0.62, 0.002), Color(0.62, 0.48, 0.26), {"sm": 0.0, "sto": 0.0})
	_posa(an)
	# fogli caduti sul pavimento e pile di libri
	var te := _gruppo("PerTerra", g)
	M = "liscio"
	for i in 9:
		_box(Vector3(r.randf_range(-2.7, -1.75), 0.004, r.randf_range(-1.7, 1.4)), Vector3(0.21, 0.0015, 0.29), Color(0.66, 0.59, 0.45), {"b": Basis(Vector3.UP, r.randf() * 6.0), "sm": 0.0, "sto": 0.004})
	for e in [Vector3(-1.6, 0, -2.3), Vector3(1.38, 0, -2.25), Vector3(-2.35, 0, -1.65)]:
		var y := 0.0
		for i in r.randi_range(4, 7):
			var h := r.randf_range(0.03, 0.065)
			_box(e + Vector3(r.randf_range(-0.02, 0.02), y + h * 0.5, 0), Vector3(r.randf_range(0.22, 0.30), h, r.randf_range(0.17, 0.22)), [Color(0.34, 0.13, 0.11), Color(0.17, 0.23, 0.24), Color(0.40, 0.31, 0.19), Color(0.22, 0.20, 0.26)][r.randi() % 4], {"b": Basis(Vector3.UP, r.randf_range(-0.5, 0.5)), "sm": 0.007})
			y += h
		if e.x > 0.0:
			_candela(e + Vector3(0, y, 0), 0.12, 0.024)
	_accendi(te)
	_posa(te)
	_pulviscolo()


func _dal_gioco_basetta(percorso: String, p: Vector3, h: float) -> void:
	if not ResourceLoader.exists(percorso):
		return
	M = "liscio"
	_tornito(p, [Vector2(0.062, 0), Vector2(0.062, 0.012), Vector2(0.054, 0.018), Vector2(0, 0.018)], Color(0.10, 0.10, 0.11), 16)
	_dal_gioco(percorso, p + Vector3(0, 0.018, 0), r.randf_range(-0.4, 0.4), h, 1.35)


func _camino(g: Node3D) -> void:
	var cam := _gruppo("Camino", g, Vector3(3.0, 0, 0.0), -PI * 0.5)
	M = "pietra"
	for s in [-1.0, 1.0]:
		for i in 5:
			_box(Vector3(s * 0.74, 0.14 + i * 0.235, 0.02), Vector3(0.32, 0.23, 0.50), PIETRA, {"sm": 0.022, "sto": 0.007})
		_box(Vector3(s * 0.74, 1.27, 0.06), Vector3(0.40, 0.14, 0.62), PIETRA.lightened(0.07), {"su": 1.12, "sm": 0.03})
	for i in 9:      # architrave ad arco ribassato
		var a := PI * (0.18 + 0.64 * i / 8.0)
		_box(Vector3(cos(a) * 0.86, 0.60 + sin(a) * 0.62, 0.13), Vector3(0.20, 0.20, 0.26), PIETRA.lightened(0.03), {"b": Basis(Vector3.BACK, a), "sm": 0.02, "sto": 0.005})
	_box(Vector3(0, 1.41, 0.07), Vector3(2.0, 0.13, 0.66), PIETRA.lightened(0.05), {"sm": 0.03})      # mensola
	for i in 6:      # cappa che si stringe
		var w := 1.56 - i * 0.13
		var n := 3 if i % 2 == 0 else 2
		for k in n:
			_box(Vector3(-w * 0.5 + w * (k + 0.5) / n, 1.63 + i * 0.31, -0.04 - i * 0.015), Vector3(w / n - 0.008, 0.30, 0.48 - i * 0.035), PIETRA.darkened(0.05), {"sm": 0.022, "sto": 0.008})
	for i in 5:      # focolare
		_box(Vector3(-0.72 + i * 0.36, 0.035, 0.44), Vector3(0.35, 0.07, 0.42), PIETRA.darkened(0.15), {"sm": 0.018, "sto": 0.005})
	M = "liscio"
	var ful := Color(0.16, 0.13, 0.12)
	_quad(Vector3(-0.6, 0, -0.22), Vector3(0.6, 0, -0.22), Vector3(0.6, 1.3, -0.22), Vector3(-0.6, 1.3, -0.22), Vector3.BACK, ful, Vector2.ZERO, 0.12)
	_quad(Vector3(-0.6, 0.02, -0.22), Vector3(0.6, 0.02, -0.22), Vector3(0.6, 0.02, 0.3), Vector3(-0.6, 0.02, 0.3), Vector3.UP, ful, Vector2.ZERO, 0.12)
	_quad(Vector3(-0.6, 1.3, -0.22), Vector3(0.6, 1.3, -0.22), Vector3(0.6, 1.3, 0.2), Vector3(-0.6, 1.3, 0.2), Vector3.DOWN, ful, Vector2.ZERO, 0.2)
	M = "metallo"      # alari e griglia
	for s in [-1.0, 1.0]:
		_asta(Vector3(s * 0.32, 0.02, 0.26), Vector3(s * 0.32, 0.34, 0.26), 0.016, FERRO, 7)
		_palla(Vector3(s * 0.32, 0.37, 0.26), 0.032, OTTONE, 8)
		_box(Vector3(s * 0.32, 0.10, 0.08), Vector3(0.025, 0.025, 0.40), FERRO)
	_asta(Vector3(0.98, 0.0, 0.38), Vector3(0.93, 0.82, 0.24), 0.008, FERRO, 6)      # attizzatoio
	_asta(Vector3(1.05, 0.0, 0.36), Vector3(0.97, 0.78, 0.24), 0.008, FERRO, 6)
	M = "legno"
	for e in [[-0.10, 0.16, 0.02, 0.10, 0.62], [0.12, 0.16, 0.12, -0.14, 0.58], [0.0, 0.25, 0.06, 0.42, 0.52], [0.04, 0.32, 0.05, -0.35, 0.40]]:
		var d: Vector3 = Vector3(cos(e[3]), 0.05, sin(e[3])) * e[4] * 0.5
		_asta(Vector3(e[0], e[1], e[2]) - d, Vector3(e[0], e[1], e[2]) + d, 0.048, Color(0.25, 0.16, 0.12), 7)
	M = "luce"
	for i in 26:      # brace
		_box(Vector3(r.randf_range(-0.34, 0.34), 0.05 + r.randf() * 0.05, r.randf_range(-0.08, 0.2)), Vector3.ONE * r.randf_range(0.02, 0.045), Color(1.0, r.randf_range(0.18, 0.42), 0.06), {"b": Basis(Vector3(1, 1, 0).normalized(), r.randf() * 3.0), "sm": 0.0})
	for i in 11:
		_fiamma(Vector3(-0.28 + i * 0.056, 0.17 + r.randf() * 0.1, 0.02 + r.randf() * 0.14), r.randf_range(0.20, 0.46) * (1.0 - absf(i - 5) * 0.08), 0.0)
	aloni.append([Vector3(0, 0.42, 0.2), 1.9, Color(1.0, 0.42, 0.14), 0.30])
	# legna accatastata
	M = "legno"
	for y in 4:
		for i in 5 - y:
			var q := Vector3(-1.42 + (i + y * 0.5) * 0.115, 0.06 + y * 0.10, 0.12)
			_asta(q - Vector3(0, 0, 0.2), q + Vector3(0, 0, 0.2), 0.054, LEGNO.darkened(0.2), 7)
	# sulla mensola
	_candela(Vector3(-0.82, 1.475, 0.12), 0.22, 0.024)
	_candela(Vector3(-0.68, 1.475, 0.20), 0.13, 0.024)
	_candela(Vector3(0.84, 1.475, 0.14), 0.17, 0.024)
	_teschio(Vector3(0.52, 1.475, 0.28), 0.2, 1.1)
	_boccia(Vector3(0.25, 1.475, 0.28), 0.06, 0.2, Color(0.16, 0.42, 0.36))
	M = "metallo"      # orologio da mensola
	_tornito(Vector3(-0.25, 1.62, 0.28), [Vector2(0, -0.05), Vector2(0.12, -0.05), Vector2(0.125, 0.04), Vector2(0.11, 0.05), Vector2(0, 0.05)], OTTONE, 20, Basis(Vector3.RIGHT, PI * 0.5))
	_box(Vector3(-0.25, 1.49, 0.28), Vector3(0.22, 0.035, 0.12), OTTONE, {"sm": 0.01})
	M = "liscio"
	_disco(Vector3(-0.25, 1.62, 0.333), Vector3.BACK, 0.098, Color(0.76, 0.70, 0.56), 20)
	for e in [[2.3, 0.075], [0.5, 0.05]]:
		_box(Vector3(-0.25 + cos(e[0]) * e[1] * 0.5, 1.62 + sin(e[0]) * e[1] * 0.5, 0.336), Vector3(e[1], 0.007, 0.002), Color(0.08, 0.06, 0.06), {"b": Basis(Vector3.BACK, e[0]), "sm": 0.0, "sto": 0.0})
	# scudo e due spade sopra la cappa
	M = "metallo"
	for s in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, s * 0.75)
		var c := Vector3(0, 2.26, 0.25)
		_box(c + b * Vector3(0, 0.12, 0), Vector3(0.052, 0.95, 0.012), Color(0.50, 0.51, 0.54), {"b": b, "sm": 0.004, "su": 0.6})
		_box(c + b * Vector3(0, -0.37, 0), Vector3(0.24, 0.035, 0.03), OTTONE, {"b": b})
		_box(c + b * Vector3(0, -0.47, 0), Vector3(0.032, 0.17, 0.028), SCURO, {"b": b})
		_palla(c + b * Vector3(0, -0.57, 0), 0.028, OTTONE, 7)
	_tornito(Vector3(0, 2.26, 0.27), [Vector2(0.27, 0), Vector2(0.275, 0.02), Vector2(0.25, 0.03), Vector2(0.08, 0.06), Vector2(0.06, 0.085), Vector2(0, 0.10)], Color(0.36, 0.33, 0.32), 20, Basis(Vector3.RIGHT, PI * 0.5))
	_accendi(cam)
	_posa(cam)


## il banco dell'alchimista, lungo la parete sinistra
func _banco(g: Node3D) -> void:
	var b := _gruppo("Banco", g, Vector3(-2.92, 0, 0.35), PI * 0.5)
	M = "cerato"
	_box(Vector3(0, 0.84, 0), Vector3(1.95, 0.07, 0.68), LEGNO, {"sm": 0.016, "sto": 0.006})
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 0.72, 0.41, 0), Vector3(0.42, 0.80, 0.58), SCURO, {"sm": 0.014})
		for i in 3:
			_box(Vector3(s * 0.72, 0.17 + i * 0.25, 0.295), Vector3(0.36, 0.22, 0.02), LEGNO.darkened(0.08), {"sm": 0.012})
	M = "metallo"
	for s in [-1.0, 1.0]:
		for i in 3:
			_palla(Vector3(s * 0.72, 0.17 + i * 0.25, 0.315), 0.016, OTTONE, 8)
	var y := 0.876
	# alambicco: fornello, pallone, collo, raccolta
	M = "metallo"
	_tornito(Vector3(-0.62, y, -0.02), [Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.06, 0.09), Vector2(0.07, 0.11), Vector2(0, 0.10)], FERRO, 12)
	_fiamma(Vector3(-0.62, y + 0.09, -0.02), 0.07, 0.3)
	for k in 3:
		_asta(Vector3(-0.62 + cos(TAU * k / 3.0) * 0.10, y, -0.02 + sin(TAU * k / 3.0) * 0.10), Vector3(-0.62 + cos(TAU * k / 3.0) * 0.07, y + 0.18, -0.02 + sin(TAU * k / 3.0) * 0.07), 0.006, FERRO, 5)
	M = "vetro"
	_palla(Vector3(-0.62, y + 0.26, -0.02), 0.095, Color(0.20, 0.55, 0.30), 14)
	_asta(Vector3(-0.62, y + 0.34, -0.02), Vector3(-0.60, y + 0.46, -0.02), 0.022, Color(0.36, 0.45, 0.44), 9)
	_asta(Vector3(-0.60, y + 0.455, -0.02), Vector3(-0.26, y + 0.24, 0.0), 0.014, Color(0.36, 0.45, 0.44), 8)
	_boccia(Vector3(-0.25, y, 0.0), 0.065, 0.26, Color(0.24, 0.62, 0.36))
	var tinte := [Color(0.60, 0.16, 0.16), Color(0.16, 0.38, 0.58), Color(0.62, 0.45, 0.13), Color(0.36, 0.20, 0.55)]
	for i in 4:
		_boccia(Vector3(-0.88 + i * 0.075, y, -0.25), 0.030, r.randf_range(0.11, 0.18), tinte[i], i % 2 == 0)
	# il libro aperto
	M = "liscio"
	for s in [-1.0, 1.0]:
		_box(Vector3(0.12 + s * 0.135, y + 0.022, 0.12), Vector3(0.26, 0.035, 0.35), Color(0.74, 0.68, 0.53), {"b": Basis(Vector3.BACK, s * 0.10), "sm": 0.01})
		for i in 9:
			_box(Vector3(0.12 + s * 0.135, y + 0.0435, 0.0 + i * 0.028), Vector3(r.randf_range(0.13, 0.19), 0.001, 0.006), Color(0.25, 0.18, 0.15), {"b": Basis(Vector3.BACK, s * 0.10), "sm": 0.0, "sto": 0.0})
	_box(Vector3(0.12, y + 0.006, 0.12), Vector3(0.58, 0.012, 0.38), Color(0.30, 0.12, 0.10), {"sm": 0.004})
	# penna e calamaio, teschio, candele
	M = "vetro"
	_tornito(Vector3(0.46, y, 0.10), [Vector2(0.03, 0), Vector2(0.034, 0.03), Vector2(0.014, 0.045), Vector2(0.018, 0.055)], Color(0.08, 0.08, 0.14))
	M = "liscio"
	_asta(Vector3(0.46, y + 0.04, 0.10), Vector3(0.54, y + 0.25, 0.04), 0.003, Color(0.78, 0.76, 0.72), 5, 0.016)
	_teschio(Vector3(0.40, y, -0.18), 0.3, 1.1)
	_candela(Vector3(0.58, y, -0.2), 0.19, 0.022)
	_candela(Vector3(0.66, y, -0.1), 0.10, 0.024)
	# sfera armillare
	var c := Vector3(0.80, y + 0.24, 0.08)
	M = "metallo"
	_tornito(Vector3(0.80, y, 0.08), [Vector2(0, 0), Vector2(0.07, 0), Vector2(0.06, 0.02), Vector2(0.015, 0.04), Vector2(0.012, 0.09)], OTTONE, 12)
	for e in [Basis.IDENTITY, Basis(Vector3.UP, PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5 - 0.41)]:
		_anello_tondo(c, 0.15, 0.0045, 22, e, OTTONE)
	_palla(c, 0.04, Color(0.18, 0.32, 0.42), 10)
	_accendi(b)
	_posa(b)
	# sopra il banco: la mappa della valle fra due mensole
	var m := _gruppo("Mappa", g, Vector3(-3.27, 1.72, 0.35), PI * 0.5)
	M = "cerato"
	for s in [-1.0, 1.0]:
		_box(Vector3(0, s * 0.36, 0.03), Vector3(1.16, 0.05, 0.04), LEGNO, {"sm": 0.01})
		_box(Vector3(s * 0.56, 0, 0.03), Vector3(0.05, 0.70, 0.04), LEGNO, {"sm": 0.01})
	M = "liscio"
	_quad(Vector3(-0.54, -0.34, 0.02), Vector3(0.54, -0.34, 0.02), Vector3(0.54, 0.34, 0.02), Vector3(-0.54, 0.34, 0.02), Vector3.BACK, Color(0.64, 0.55, 0.38), Vector2.ZERO, 0.12)
	var ink := Color(0.27, 0.18, 0.13)
	var via := [Vector2(-0.48, -0.20), Vector2(-0.30, -0.10), Vector2(-0.12, -0.16), Vector2(0.05, 0.0), Vector2(0.20, 0.05), Vector2(0.36, 0.20)]
	for i in via.size() - 1:
		_asta(Vector3(via[i].x, via[i].y, 0.023), Vector3(via[i + 1].x, via[i + 1].y, 0.023), 0.004, Color(0.48, 0.13, 0.11), 4)
	for i in 5:
		_asta(Vector3(-0.1 + sin(i * 1.3) * 0.05, 0.32 - i * 0.13, 0.022), Vector3(-0.1 + sin((i + 1) * 1.3) * 0.05, 0.19 - i * 0.13, 0.022), 0.006, Color(0.24, 0.34, 0.42), 4)
	for i in 9:      # monti
		var q := Vector3(-0.42 + i * 0.085 + (0.12 if i > 4 else 0.0), 0.19 + (i % 3) * 0.035, 0.023)
		_tri(q + Vector3(-0.035, 0, 0), q + Vector3(0.035, 0, 0), q + Vector3(0, 0.06, 0), Vector3.BACK, ink, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	for v in via:
		_disco(Vector3(v.x, v.y, 0.027), Vector3.BACK, 0.013, ink, 8)
	_posa(m)
	var me := _gruppo("Mensola", g, Vector3(-3.17, 2.28, 0.35), PI * 0.5)
	M = "cerato"
	_box(Vector3.ZERO, Vector3(1.7, 0.04, 0.24), LEGNO, {"sm": 0.01})
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 0.65, -0.09, -0.03), Vector3(0.04, 0.15, 0.17), SCURO, {"sm": 0.01})
	for i in 10:
		_boccia(Vector3(-0.76 + i * 0.105 + r.randf_range(-0.01, 0.01), 0.02, r.randf_range(-0.03, 0.04)), r.randf_range(0.028, 0.045), r.randf_range(0.12, 0.24), tinte[r.randi() % 4].lerp(Color(0.2, 0.4, 0.3), r.randf() * 0.5), r.randf() < 0.55)
	_libri(Vector3(0.36, 0.02, 0.0), 0.44, 0.27, 0.17)
	_posa(me)


## il televisore che non dovrebbe esserci, su una cassa, con le sue cassette
func _televisore(g: Node3D) -> void:
	var t := _gruppo("Televisore", g, Vector3(-2.72, 0, -1.28), 1.05)
	M = "legno"
	_dal_gioco("res://scenes/oggetti/cassa/cassa_1.tscn", Vector3.ZERO, 0.1, 0.52, 0.95)
	M = "cerato"
	var y := 0.52
	_box(Vector3(0, y + 0.235, -0.02), Vector3(0.62, 0.43, 0.38), Color(0.32, 0.21, 0.14), {"sm": 0.016, "sto": 0.0})
	M = "liscio"
	_box(Vector3(-0.07, y + 0.235, 0.172), Vector3(0.45, 0.37, 0.02), Color(0.10, 0.10, 0.11), {"sm": 0.008, "sto": 0.0})
	_box(Vector3(0.235, y + 0.235, 0.172), Vector3(0.12, 0.37, 0.016), Color(0.16, 0.155, 0.16), {"sm": 0.006, "sto": 0.0})
	for i in 7:
		_box(Vector3(0.235, y + 0.08 + i * 0.013, 0.182), Vector3(0.09, 0.005, 0.004), Color(0.05, 0.05, 0.05), {"sm": 0.0, "sto": 0.0})
	M = "metallo"
	for q in [0.36, 0.26]:
		_tornito(Vector3(0.235, y + q, 0.18), [Vector2(0.032, 0), Vector2(0.028, 0.022), Vector2(0, 0.022)], Color(0.50, 0.49, 0.47), 12, Basis(Vector3.RIGHT, PI * 0.5))
	for s in [-1.0, 1.0]:
		_asta(Vector3(s * 0.02, y + 0.46, -0.05), Vector3(s * 0.24, y + 0.86, -0.1), 0.004, Color(0.55, 0.55, 0.57), 5)
		_box(Vector3(s * 0.22, y + 0.012, -0.02), Vector3(0.03, 0.03, 0.3), FERRO)
	M = "tv"
	var a := Vector3(-0.265, y + 0.085, 0.186)
	_tri(a, a + Vector3(0.39, 0, 0), a + Vector3(0.39, 0.30, 0), Vector3.BACK, Color.WHITE, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))
	_tri(a, a + Vector3(0.39, 0.30, 0), a + Vector3(0, 0.30, 0), Vector3.BACK, Color.WHITE, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0))
	M = "liscio"
	for i in 4:      # videocassette
		_box(Vector3(0.30 + (i % 2) * 0.01, 0.014 + i * 0.027, 0.36), Vector3(0.19, 0.025, 0.105), [Color(0.09, 0.09, 0.10), Color(0.35, 0.12, 0.12), Color(0.12, 0.12, 0.13), Color(0.14, 0.22, 0.30)][i], {"b": Basis(Vector3.UP, r.randf_range(-0.3, 0.3)), "sm": 0.003})
	aloni.append([Vector3(-0.07, y + 0.235, 0.24), 0.9, Color(0.45, 0.65, 0.85), 0.10])
	_accendi(t)
	_posa(t)


func _pulviscolo() -> void:
	var p := CPUParticles3D.new()
	p.name = "Pulviscolo"
	p.amount = 70
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.3, 0.8, 0.9)
	p.position = Vector3(0, 1.5, -2.5)
	p.direction = Vector3(0.2, -0.1, 0.3)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.005
	p.initial_velocity_max = 0.03
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.012
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/vr_alone.gdshader")
	m.set_shader_parameter("tinta", Color(0.62, 0.72, 1.0))
	m.set_shader_parameter("forza", 0.35)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(p)
	p.owner = radice


func _cartellone() -> void:
	# cornice 16:9 con dentro lo schermo dell'interfaccia; si sposta intera sui Posti
	var g := _gruppo("Cartellone")
	var w := 1.36
	var h := w * 9.0 / 16.0
	var cor := _gruppo("Cornice", g)
	M = "cerato"
	for s in [-1.0, 1.0]:
		_box(Vector3(0, s * (h * 0.5 + 0.035), 0), Vector3(w + 0.14, 0.07, 0.045), LEGNO, {"sm": 0.014, "sto": 0.001})
		_box(Vector3(s * (w * 0.5 + 0.035), 0, 0), Vector3(0.07, h, 0.043), LEGNO, {"sm": 0.014, "sto": 0.001})
	_box(Vector3(0, 0, -0.022), Vector3(w + 0.02, h + 0.02, 0.02), SCURO, {"sm": 0.0})
	_box(Vector3(0, h * 0.5 + 0.095, 0), Vector3(0.42, 0.06, 0.04), SCURO, {"sm": 0.014, "su": 0.8})
	M = "metallo"
	for s in [-1.0, 1.0]:
		_box(Vector3(0, s * (h * 0.5 + 0.004), 0.020), Vector3(w, 0.008, 0.008), OTTONE, {"sm": 0.0, "sto": 0.0})
		_box(Vector3(s * (w * 0.5 + 0.004), 0, 0.020), Vector3(0.008, h, 0.008), OTTONE, {"sm": 0.0, "sto": 0.0})
		for sy in [-1.0, 1.0]:
			_box(Vector3(s * (w * 0.5 + 0.037), sy * (h * 0.5 + 0.037), 0.004), Vector3(0.095, 0.095, 0.050), OTTONE, {"sm": 0.014, "sto": 0.0})
			_palla(Vector3(s * (w * 0.5 + 0.037), sy * (h * 0.5 + 0.037), 0.028), 0.015, OTTONE.lightened(0.15), 8)
	_tornito(Vector3(0, h * 0.5 + 0.10, 0.02), [Vector2(0.036, 0), Vector2(0.036, 0.008), Vector2(0, 0.012)], OTTONE, 14, Basis(Vector3.RIGHT, PI * 0.5))
	M = "liscio"      # il fondo sotto i menu: cuoio scuro
	_quad(Vector3(-w * 0.5, -h * 0.5, -0.004), Vector3(w * 0.5, -h * 0.5, -0.004), Vector3(w * 0.5, h * 0.5, -0.004), Vector3(-w * 0.5, h * 0.5, -0.004), Vector3.BACK, Color(0.10, 0.075, 0.075))
	_posa(cor)
	var sch := MeshInstance3D.new()
	sch.name = "Schermo"
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	sch.mesh = q
	sch.position.z = 0.004
	sch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(sch)
	sch.owner = radice
	g.position = Vector3(0, 1.26, -0.30)


func _posti() -> void:
	var g := _gruppo("Posti")
	for d in [["Titolo", Vector3(0, 1.265, -0.32), -6.0, 1.0],      # in piedi sul tavolo chiuso
			["Menu", Vector3(0, 1.37, -0.66), -6.0, 1.12],      # dietro il mondo, appoggiato al bordo
			["Gioco", Vector3(0, 1.52, -0.74), -4.0, 1.25],      # interfaccia di gioco, senza cornice
			["Cinema", Vector3(0, 1.62, -1.5), 0.0, 1.7],      # cutscene, prima persona, scorrimento
			["Testa", Vector3(0, 1.55, 1.05), 0.0, 1.0]]:      # solo per le prove senza visore
		var m := Marker3D.new()
		m.name = d[0]
		m.position = d[1]
		m.rotation_degrees.x = d[2]
		m.scale = Vector3.ONE * float(d[3])
		g.add_child(m)
		m.owner = radice


func _luci() -> void:      # al massimo 8: l'ordine conta (le ombre cotte lo seguono)
	var l := _gruppo("Luci")
	var fuoco := Color(1.0, 0.60, 0.31)
	for d in [["Lampadario", Vector3(0, 2.28, -0.05), Color(1.0, 0.77, 0.55), 1.75, 4.3],
			["Camino", Vector3(2.55, 0.52, 0.0), Color(1.0, 0.43, 0.17), 3.0, 4.2],
			["Luna", Vector3(0.15, 2.0, -3.55), Color(0.46, 0.60, 1.0), 1.9, 4.0],
			["CandelaSinistra", Vector3(-0.92, 1.03, -0.62), fuoco, 1.5, 1.9],
			["CandelaDestra", Vector3(0.92, 0.98, -0.62), fuoco, 1.5, 1.9],
			["Banco", Vector3(-2.72, 1.16, -0.18), fuoco, 1.8, 2.8],
			["Tv", Vector3(-2.35, 0.80, -1.06), Color(0.42, 0.66, 0.92), 1.4, 1.7],
			["Vetrina", Vector3(1.75, 2.0, -2.05), fuoco, 1.4, 2.6]]:
		var o := OmniLight3D.new()
		o.name = d[0]
		o.position = d[1]
		o.light_color = d[2]
		o.light_energy = d[3]
		o.omni_range = d[4]
		o.light_cull_mask = 0
		o.visible = false
		l.add_child(o)
		o.owner = radice


# ------------------------------------------------------------------ ombre cotte nei vertici
func _ombre() -> void:
	var t0 := Time.get_ticks_msec()
	var tutti: Array = []
	var corpi: Array = []
	for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null or not m.shader.resource_path.get_file() in ["vr_stanza.gdshader", "vr_fiamma.gdshader", "vr_tv.gdshader"]:
			continue
		tutti.append(mi)
		var perc := String(radice.get_path_to(mi))
		if m.shader.resource_path.ends_with("vr_fiamma.gdshader") or perc.begins_with("Cartellone") or perc.contains("Coperchio") or perc.contains("Notte") or m.resource_name in ["vetro", "luce"]:
			continue      # non fanno ombra
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		b.add_child(cs)
		root.add_child(b)
		b.global_transform = mi.global_transform
		corpi.append(b)
	await physics_frame
	await physics_frame
	var spazio := root.world_3d.direct_space_state
	var luci: Array = []
	for l: OmniLight3D in radice.get_node("Luci").get_children():
		if luci.size() < 8:
			luci.append([l.position, l.omni_range, 0.2 if l.name in ["Lampadario", "Camino", "Luna"] else 0.025])
	var q := PhysicsRayQueryParameters3D.new()
	var giro: Array = []      # direzioni sparse sulla mezza sfera
	for i in 14:
		var z := 1.0 - (i + 0.5) / 14.0 * 0.92
		var a := i * 2.399963
		giro.append(Vector3(cos(a) * sqrt(1.0 - z * z), z, sin(a) * sqrt(1.0 - z * z)))
	var campioni := [Vector3.ZERO, Vector3(1, 0.4, 0), Vector3(-0.5, -0.4, 0.87), Vector3(-0.5, 0.4, -0.87)]
	var fatti := {}
	var vertici := 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/vr/mesh"))
	for mi: MeshInstance3D in tutti:
		var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var c0 := PackedByteArray()
		var c1 := PackedByteArray()
		c0.resize(v.size() * 4)
		c1.resize(v.size() * 4)
		c0.fill(255)
		c1.fill(255)
		vertici += v.size()
		var perc := String(radice.get_path_to(mi))
		var nome := (mi.material_override as Material).resource_name
		if not perc.begins_with("Cartellone") and not nome in ["fiamma", "tv", "luce"]:
			var t := mi.global_transform
			for i in v.size():
				var p := t * v[i]
				var nn := (t.basis * n[i]).normalized()
				var chiave := Vector3i((p * 500.0).round()) * 7 + Vector3i((nn * 3.0).round())
				var e: PackedByteArray = fatti.get(chiave, PackedByteArray())
				if e.is_empty():
					e.resize(9)
					var o := p + nn * 0.012
					var tx := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
					var tz := nn.cross(tx)
					var chiuso := 0.0
					q.from = o
					for d: Vector3 in giro:
						q.to = o + (tx * d.x + nn * d.y + tz * d.z) * 0.7
						var h := spazio.intersect_ray(q)
						if not h.is_empty():
							chiuso += 1.0 - o.distance_to(h["position"]) / 0.7
					e[8] = int(255.0 * pow(clampf(1.0 - chiuso / giro.size() * 1.15, 0.0, 1.0), 1.4))
					for k in luci.size():
						var lp: Vector3 = luci[k][0]
						if lp.distance_to(p) > float(luci[k][1]) or nn.dot(lp - p) < -0.12:
							e[k] = 0 if nn.dot(lp - p) < -0.12 else 255
							continue
						var vede := 0
						for s: Vector3 in campioni:
							q.from = o
							q.to = lp + s * float(luci[k][2])
							q.to = q.to.lerp(o, 0.05 / maxf(o.distance_to(lp), 0.06))      # la fiamma sta dentro cera e ferro
							if spazio.intersect_ray(q).is_empty():
								vede += 1
						e[k] = vede * 255 / campioni.size()
					fatti[chiave] = e
				for k in 4:
					c0[i * 4 + k] = e[k]
					c1[i * 4 + k] = e[4 + k]
				c[i].a = e[8] / 255.0
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_CUSTOM0] = c0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		var file := "res://scenes/vr/mesh/%s.res" % perc.to_lower().replace("/", "_")
		ResourceSaver.save(am, file, ResourceSaver.FLAG_COMPRESS)
		am.take_over_path(file)
		mi.mesh = am
	for b: Node in corpi:
		b.free()
	print("STANZA: ombre in ", snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1), " s, vertici=", vertici, " punti=", fatti.size(), " mesh=", tutti.size())
