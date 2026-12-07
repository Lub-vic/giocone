extends "base.gd"

# lo stesso posto, trasformato nella citta' del futuro
const NEBBIA := Color(0.045, 0.1, 0.17)
var st: SurfaceTool
var velo := 0.0
var solo_monti := false
var fronte := Vector2.ZERO      # verso la torre: le insegne guardano da questa parte


## una scatola con le facce ombreggiate a mano, sfumata nella foschia: da' volume senza luci
func _cubo(tr: Transform3D, s: Vector3, col: Color, luce := false) -> void:
	var h := s * 0.5
	var facce := [[Vector3.RIGHT, 0.62], [Vector3.LEFT, 1.25], [Vector3.UP, 1.5], [Vector3.DOWN, 0.4], [Vector3.BACK, 0.95], [Vector3.FORWARD, 0.75]]
	for f: Array in facce:
		var n: Vector3 = f[0]
		var u := Vector3(n.y, n.z, n.x)
		var w := n.cross(u)
		var k: float = 1.0 if luce else f[1]
		var cc := Color(col.r * k, col.g * k, col.b * k).lerp(NEBBIA, velo * (0.35 if luce else 1.0))
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(cc)
			st.add_vertex(tr * ((n + u * q.x + w * q.y) * h))


func _finestre(tr: Transform3D, s: Vector3, passo: float, col: Color, quante: float, nastro := false) -> void:
	for faccia in 4:
		var b := tr.basis * Basis(Vector3.UP, faccia * PI / 2.0)
		var largo: float = s.x if faccia % 2 == 0 else s.z
		var fondo: float = s.z if faccia % 2 == 0 else s.x
		var y := -s.y * 0.5 + passo
		while y < s.y * 0.5 - passo * 0.5:
			if nastro:
				if rn.randf() < quante:
					_cubo(Transform3D(b, tr.origin + b * Vector3(0, y, fondo * 0.5)), Vector3(largo * 0.86, passo * 0.28, 0.08), col, true)
			else:
				var x := -largo * 0.5 + 0.5
				while x < largo * 0.5 - 0.3:
					if rn.randf() < quante:
						_cubo(Transform3D(b, tr.origin + b * Vector3(x, y, fondo * 0.5)), Vector3(0.26, passo * 0.45, 0.08), col * rn.randf_range(0.55, 1.0), true)
					x += 0.6
			y += passo


func _palazzo(p: Vector3, tipo: int, h: float) -> void:
	var muri := [Color(0.025, 0.03, 0.05), Color(0.07, 0.045, 0.035), Color(0.02, 0.05, 0.07), Color(0.08, 0.085, 0.1)]
	var luci := [Color(1.0, 0.7, 0.28), Color(0.35, 0.9, 1.0), Color(1.0, 0.82, 0.45), Color(0.8, 0.92, 1.0)]
	var col: Color = muri[rn.randi() % 4]
	var l: Color = luci[rn.randi() % 4]
	var gira := Basis(Vector3.UP, rn.randf_range(-0.7, 0.7))
	var l0 := rn.randf_range(3.5, 6.5)
	var y := p.y
	match tipo:
		0:  # a gradoni, con guglia
			var w := l0 * 1.2
			for k in 3:
				var hk: float = h * [0.5, 0.3, 0.2][k]
				var tr := Transform3D(gira, Vector3(p.x, y + hk * 0.5, p.z))
				_cubo(tr, Vector3(w, hk, w), col)
				_finestre(tr, Vector3(w, hk, w), 1.1, l, 0.3)
				_cubo(Transform3D(gira, Vector3(p.x, y + hk, p.z)), Vector3(w * 1.08, 0.3, w * 1.08), col * 1.8)
				y += hk
				w *= 0.68
			_cubo(Transform3D(gira, Vector3(p.x, y + 2.5, p.z)), Vector3(0.18, 5.0, 0.18), col * 2.0)
			_cubo(Transform3D(gira, Vector3(p.x, y + 5.0, p.z)), Vector3(0.35, 0.35, 0.35), Color(1, 0.15, 0.15), true)
		1:  # torre di vetro a fasce, spigoli smussati
			for ang: float in [0.0, PI / 4.0]:
				var tr := Transform3D(gira * Basis(Vector3.UP, ang), Vector3(p.x, y + h * 0.5, p.z))
				_cubo(tr, Vector3(l0 * 0.8, h, l0 * 0.8), col * 1.3)
				_finestre(tr, Vector3(l0 * 0.8, h, l0 * 0.8), 1.3, l * 0.8, 0.6, true)
			_cubo(Transform3D(gira, Vector3(p.x, y + h + 0.5, p.z)), Vector3(l0 * 0.5, 1.0, l0 * 0.5), col)
		2:  # casermone largo con serbatoio e antenne
			var s := Vector3(l0 * 1.9, h * 0.6, l0 * 0.8)
			var tr := Transform3D(gira, Vector3(p.x, y + s.y * 0.5, p.z))
			_cubo(tr, s, col)
			_finestre(tr, s, 0.9, l, 0.22)
			var cima := Vector3(p.x, y + s.y, p.z)
			for gx: float in [-0.5, 0.5]:
				for gz: float in [-0.5, 0.5]:
					_cubo(Transform3D(gira, cima + gira * Vector3(gx + 1.5, 0.6, gz)), Vector3(0.12, 1.2, 0.12), col * 1.6)
			_cubo(Transform3D(gira, cima + gira * Vector3(1.5, 1.9, 0)), Vector3(1.5, 1.5, 1.5), Color(0.16, 0.1, 0.08))
			for a in 4:
				_cubo(Transform3D(gira, cima + gira * Vector3(-a * 0.9, 1.0, 0.3)), Vector3(0.08, rn.randf_range(1.2, 2.8), 0.08), col * 1.8)
		3:  # due torri col ponte
			for gx: float in [-1.0, 1.0]:
				var hk: float = h * (1.0 if gx < 0 else 0.78)
				var tr := Transform3D(gira, Vector3(p.x, y + hk * 0.5, p.z) + gira * Vector3(gx * l0 * 0.55, 0, 0))
				_cubo(tr, Vector3(l0 * 0.6, hk, l0 * 0.7), col)
				_finestre(tr, Vector3(l0 * 0.6, hk, l0 * 0.7), 1.0, l, 0.3)
				_cubo(Transform3D(gira, tr.origin + Vector3(0, hk * 0.5, 0)), Vector3(l0 * 0.7, 0.25, l0 * 0.8), l * 0.7, true)
			_cubo(Transform3D(gira, Vector3(p.x, y + h * 0.55, p.z)), Vector3(l0 * 0.6, 0.8, 1.0), col * 1.5)
	# insegna verticale a trattini (come caratteri), su qualcuno
	if rn.randf() < (0.55 if velo < 0.4 else 0.1):
		var ci: Color = [Color(1.0, 0.16, 0.12), Color(0.1, 1.0, 0.85), Color(1.0, 0.62, 0.05), Color(0.4, 1.0, 0.25)][rn.randi() % 4]
		gira = Basis(Vector3.UP, atan2(fronte.x, fronte.y))
		var base := Vector3(p.x, p.y + h * 0.68, p.z) + gira * Vector3(-l0 * 0.3, 0, l0 * 1.25)
		var g := 1.1
		var lungo := rn.randi_range(4, 7)
		_cubo(Transform3D(gira, base + gira * Vector3(0, lungo * 0.55, -0.1) * g), Vector3(1.5, lungo * 1.15 + 0.4, 0.2) * g, Color(0.035, 0.02, 0.05))
		for orlo: float in [-0.72, 0.72]:
			_cubo(Transform3D(gira, base + gira * Vector3(orlo, lungo * 0.55, 0.12) * g), Vector3(0.12, lungo * 1.15 + 0.4, 0.08) * g, ci, true)
		for k in lungo:
			for tratto in 5:
				var orizz := rn.randf() < 0.55
				_cubo(Transform3D(gira, base + gira * Vector3(rn.randf_range(-0.3, 0.3), k * 1.15 + 0.2 + rn.randf_range(-0.35, 0.35), 0.14) * g),
					Vector3(0.7 if orizz else 0.14, 0.18 if orizz else 0.6, 0.08) * g, ci.lightened(0.15), true)


## al posto dell'orizzonte di prima: monti viola e tutta la citta'
func _lontano(c: Vector2, verso: Vector2, _c := false) -> void:
	if solo_monti:
		super._lontano(c, verso, false)
		return
	super._lontano(c, verso, true)
	var base: float = sk.elev_at(c.x, c.y) - 9.0
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# la citta' sta DIETRO la torre, vista dalle inquadrature (che guardano verso il villaggio)
	var posti: Array = []
	for i in 1500:
		var a := verso.angle() + rn.randf_range(-1.7, 1.7)
		var d := rn.randf_range(30.0, 90.0)
		var p := c + Vector2(cos(a), sin(a)) * d
		if posti.any(func(q): return q.distance_to(p) < 6.5):
			continue
		posti.append(p)
		velo = clampf((d - 36.0) / 68.0, 0.0, 0.8)
		var h := rn.randf_range(9.0, 18.0) + (d - 30.0) * 0.12
		if rn.randf() < 0.07:
			h *= 1.8
		fronte = -verso
		_palazzo(Vector3(p.x, base - 3.0, p.y), rn.randi() % 4, h)
	# le strade accese, a raggiera e ad anelli
	velo = 0.1
	for k in 13:
		var a := verso.angle() - 1.7 + k * 0.28
		var d := 29.0
		while d < 90.0:
			velo = clampf((d - 36.0) / 68.0, 0.0, 0.7)
			var q := Vector3(c.x + cos(a) * d, base - 1.0, c.y + sin(a) * d)
			_cubo(Transform3D(Basis(Vector3.UP, -a), q), Vector3(1.6, 0.12, 0.7), Color(1.0, 0.55, 0.12), true)
			d += 2.3
	# la sopraelevata, con i fari delle auto
	velo = 0.15
	var giro := verso.angle() - 1.5
	while giro < verso.angle() + 1.5:
		var q := Vector3(c.x + cos(giro) * 26.0, base + 6.0, c.y + sin(giro) * 26.0)
		var b := Basis(Vector3.UP, -giro)
		_cubo(Transform3D(b, q), Vector3(2.4, 0.5, 1.8), Color(0.1, 0.09, 0.13))
		_cubo(Transform3D(b, q + Vector3(0, -4.0, 0)), Vector3(0.5, 8.0, 0.5), Color(0.08, 0.07, 0.1))
		if rn.randf() < 0.45:
			_cubo(Transform3D(b, q + b * Vector3(rn.randf_range(-0.8, 0.8), 0.4, 0)), Vector3(0.25, 0.2, 0.9), Color(1, 0.95, 0.7) if rn.randf() < 0.5 else Color(1, 0.2, 0.15), true)
		giro += 0.068
	# mezzi volanti con la scia
	for i in 22:
		var a := verso.angle() + rn.randf_range(-1.2, 1.2)
		var q := Vector3(c.x + cos(a) * rn.randf_range(30, 60), base + rn.randf_range(14, 36), c.y + sin(a) * rn.randf_range(30, 60))
		var b := Basis(Vector3.UP, -a)
		var ci := Color(0.4, 0.9, 1.0) if i % 2 == 0 else Color(1.0, 0.4, 0.6)
		velo = 0.2
		_cubo(Transform3D(b, q), Vector3(0.5, 0.3, 1.1), Color(0.14, 0.13, 0.18))
		for k in 5:
			_cubo(Transform3D(b, q + b * Vector3(0, 0, -0.8 - k * 0.55)), Vector3(0.1, 0.08, 0.45), ci * (1.0 - k * 0.17), true)
	_metti(st.commit(), _piatto(Color.WHITE), Vector3.ZERO)
	for k: Array in [[-0.75, 0.3], [0.5, -0.4], [1.0, 0.2]]:
		var a: float = verso.angle() + k[0]
		var cono := CylinderMesh.new()
		cono.top_radius = 11.0
		cono.bottom_radius = 0.2
		cono.height = 240.0
		cono.cap_top = false
		cono.cap_bottom = false
		var mt := _piatto(Color(0.4, 0.75, 1.0, 0.09))
		mt.vertex_color_use_as_albedo = false
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var b := Basis(Vector3(cos(a), 0, sin(a)), k[1])
		var piede := Vector3(c.x + cos(a) * 55.0, base + 8.0, c.y + sin(a) * 55.0)
		var mi := MeshInstance3D.new()
		mi.mesh = cono
		mi.material_override = mt
		mi.transform = Transform3D(b, piede + b.y * 120.0)
		mi.extra_cull_margin = 400.0
		sk.vp.add_child(mi)
