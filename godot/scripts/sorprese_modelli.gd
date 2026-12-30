class_name SorpreseModelli
extends RefCounted
## Le forme moderne che arrivano nel mondo (squarci di sorprese.gd e pezzi rimasti di futuro_mondo.gd). Il fronte guarda +Z.
## Alfa sotto 1 = luce propria. Tinte spente e sporche: il futuro qui e' gia' vecchio.

const CEMENTO := Color(0.20, 0.20, 0.21)
const SCURO := Color(0.13, 0.13, 0.145)
const FERRO := Color(0.12, 0.125, 0.14)
const NERO := Color(0.045, 0.045, 0.055)
const RUGGINE := Color(0.20, 0.115, 0.075)
const OSSO := Color(0.42, 0.39, 0.33)
const CALDA := Color(0.72, 0.44, 0.17, 0.42)
const FREDDA := Color(0.34, 0.47, 0.50, 0.42)
const ROSSA := Color(0.95, 0.10, 0.07, 0.12)

static var _fatti := {}


static func maglia(nome: String, sk = null) -> ArrayMesh:
	if nome in ["camion", "moto"]:
		return spenta(DerbyModelli.maglia(nome), nome)
	if sk != null and (nome.begins_with("auto") or nome in ["cabina", "distributori", "lampione"]):
		return spenta(sk.era80._mesh(nome), nome)
	if not _fatti.has(nome):
		var o := W3DBuilder.new()
		match nome:
			"palazzo":
				_palazzo(o, Vector3(8.4, 8.6, 6.4), 5, 7, 1985)
			"palazzina":
				_palazzo(o, Vector3(6.0, 6.2, 5.0), 3, 4, 77)
			"tettoia":
				_tettoia(o)
			"pompa":
				_pompa(o)
			"negozio":
				_negozio(o)
			"semaforo":
				_semaforo(o)
			"semaforo_rosso":
				_b(o, Vector3(0, 3.02, 0.24), Vector3(0.26, 0.26, 0.10), ROSSA)
			"semaforo_verde":
				_b(o, Vector3(0, 2.30, 0.24), Vector3(0.26, 0.26, 0.10), Color(0.12, 0.85, 0.42, 0.12))
			"antenna":
				_antenna(o)
			"insegna_0", "insegna_1", "insegna_2":
				_insegna(o, int(nome.right(1)))
			"locomotiva":
				_vagone(o, true)
			"vagone":
				_vagone(o, false)
			"tenda_giostra":
				_tenda(o)
			"base_giostra":
				_base(o)
			"cavallo":
				_cavallo(o)
			"aereo":
				_aereo(o)
			"elicottero":
				_elicottero(o)
			"rotore":
				_b(o, Vector3.ZERO, Vector3(9.0, 0.05, 0.30), NERO)
				_b(o, Vector3.ZERO, Vector3(0.30, 0.05, 9.0), NERO)
			"piscina":
				_piscina(o)
			"tele":
				_tele(o, FREDDA)
			"tele_spento":
				_tele(o, NERO)
			"satellite":
				_satellite(o)
			"porta":
				_porta(o)
			"anta":
				_b(o, Vector3(0.62, 1.25, 0), Vector3(1.24, 2.4, 0.09), Color(0.14, 0.085, 0.06))
				_b(o, Vector3(1.08, 1.2, 0.09), Vector3(0.08, 0.08, 0.10), OSSO)
			"arma":
				_b(o, Vector3(0, 0.22, 0), Vector3(0.16, 0.14, 0.95), FERRO)
				_b(o, Vector3(0, 0.12, -0.28), Vector3(0.12, 0.22, 0.16), NERO)
				_b(o, Vector3(0, 0.31, 0.12), Vector3(0.07, 0.05, 0.42), Color(0.35, 0.85, 0.95, 0.15))
			"occhi":
				for e: float in [-0.045, 0.045]:
					_b(o, Vector3(e, 0.335, 0.165), Vector3(0.055, 0.05, 0.05), Color(0.85, 0.50, 0.14, 0.3))
			"cero":
				o.cyl(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.05, 0.045, 0.34, 6, OSSO, 0.03)
				_b(o, Vector3(0, 0.42, 0), Vector3(0.15, 0.20, 0.15), Color(1.0, 0.62, 0.22, 0.2))
			"coscia":      # le gambe del viandante: ossa lunghe un metro, si allungano in gioco
				o.cyl(Transform3D.IDENTITY, 0.26, 0.17, 1.0, 8, Color(0.21, 0.19, 0.18), 0.05)
			"stinco":
				o.cyl(Transform3D.IDENTITY, 0.18, 0.07, 1.0, 8, Color(0.21, 0.19, 0.18), 0.05)
			"viandante":
				_viandante(o)
		_pieni(o)
		_fatti[nome] = o.mesh()
	return _fatti[nome]


## le cose di Vespra negli anni Ottanta hanno colori da insegna: qui arrivano dopo anni di pioggia
static func spenta(sana: ArrayMesh, nome: String) -> ArrayMesh:
	var chiave := "spenta_" + nome
	if not _fatti.has(chiave):
		var out := ArrayMesh.new()
		for s in sana.get_surface_count():
			var a := sana.surface_get_arrays(s)
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in col.size():
				var c := col[i]
				var g := c.get_luminance()
				if c.a > 0.7:
					col[i] = Color(lerpf(g, c.r, 0.50) * 0.58, lerpf(g, c.g, 0.50) * 0.58, lerpf(g, c.b, 0.50) * 0.58, 1.0)
				else:
					col[i] = Color(lerpf(g, c.r, 0.8) * 0.30, lerpf(g, c.g, 0.8) * 0.28, lerpf(g, c.b, 0.8) * 0.22, 0.5)
			a[Mesh.ARRAY_COLOR] = col
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, sana.surface_get_format(s))
		_fatti[chiave] = out
	return _fatti[chiave]


## una tinta moltiplicata si porta dietro l'alfa: chi non e' una luce torna pieno
static func _pieni(o: W3DBuilder) -> void:
	for i in o.c.size():
		if o.c[i].a > 0.7:
			o.c[i].a = 1.0


static func _b(o: W3DBuilder, pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	o.box(Transform3D(Basis.from_euler(rot), pos), size, col, 0.05 if col.a > 0.99 else 0.0, 8)


## l'asfalto: lastre d'un metro che seguono il terreno, coi bordi mangiati; `riga` = segnaletica
static func strada(lungo: float, largo: float, riga := true, seme := 3) -> ArrayMesh:
	var chiave := "strada_%.1f_%.1f_%s" % [lungo, largo, riga]
	if _fatti.has(chiave):
		return _fatti[chiave]
	var o := W3DBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var nx := int(lungo)
	var nz := maxi(2, int(largo))
	var pz := largo / nz
	var punti := {}
	for i in nx + 1:      # i bordi non sono una linea tirata col righello
		for j in nz + 1:
			var fuori := 0.0
			if j == 0 or j == nz:
				fuori = rng.randf_range(-0.10, 0.42) * (-1.0 if j == 0 else 1.0)
			punti[Vector2i(i, j)] = Vector3(-lungo * 0.5 + i + (rng.randf_range(-0.6, 0.6) if i == 0 or i == nx else 0.0), 0.16, -largo * 0.5 + j * pz - fuori)
	for i in nx:
		var tono := rng.randf_range(0.074, 0.088)
		for j in nz:
			if (i < 2 or i > nx - 3) and rng.randf() < 0.45:
				continue
			var t := tono + rng.randf_range(-0.005, 0.005)
			o.quad(punti[Vector2i(i, j)], punti[Vector2i(i, j + 1)], punti[Vector2i(i + 1, j + 1)], punti[Vector2i(i + 1, j)], Color(t, t, t * 1.07))
		if not riga or i < 2 or i > nx - 3:
			continue
		var x := -lungo * 0.5 + i
		var bianco := Color(0.36, 0.35, 0.31)
		for z: float in [-largo * 0.5 + 0.55, largo * 0.5 - 0.55]:
			_riga(o, x, z, 1.0, 0.13, bianco)
		_riga(o, x, 0.12, 1.0, 0.09, Color(0.40, 0.30, 0.09))
		_riga(o, x, -0.12, 1.0, 0.09, Color(0.40, 0.30, 0.09))
		if i % 4 < 2:
			for z: float in [-largo * 0.25, largo * 0.25]:
				_riga(o, x, z, 1.0, 0.11, bianco)
	_pieni(o)
	_fatti[chiave] = o.mesh()
	return _fatti[chiave]


static func _riga(o: W3DBuilder, x: float, z: float, l: float, w: float, col: Color) -> void:
	o.quad(Vector3(x, 0.19, z - w * 0.5), Vector3(x, 0.19, z + w * 0.5), Vector3(x + l, 0.19, z + w * 0.5), Vector3(x + l, 0.19, z - w * 0.5), col)


static func _palazzo(o: W3DBuilder, m: Vector3, piani: int, finestre: int, seme: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var h := m.y / piani
	_b(o, Vector3(0, m.y * 0.5, 0), Vector3(m.x, m.y, m.z), CEMENTO)
	for p in piani:
		var y := h * p
		_b(o, Vector3(0, y + h - 0.10, 0), Vector3(m.x + 0.30, 0.18, m.z + 0.30), SCURO)      # i marcapiani
		for lato in 4:
			var largo := m.x if lato % 2 == 0 else m.z
			var fuori := (m.z if lato % 2 == 0 else m.x) * 0.5
			var b := Basis(Vector3.UP, lato * PI * 0.5)
			var n := finestre if lato % 2 == 0 else finestre - 2
			for i in n:
				var x := (i + 0.5) * largo / n - largo * 0.5
				var c := Color(0.055, 0.065, 0.08)
				var sorte := rng.randf()
				if sorte < 0.26:
					c = CALDA
				elif sorte < 0.36:
					c = FREDDA
				o.box(Transform3D(b, b * Vector3(x, y + h * 0.50, fuori + 0.02)), Vector3(largo / n * 0.56, h * 0.50, 0.08), c, 0.0, 8)
				if p > 0 and lato == 0 and i % 2 == 0:      # balconi col ferro
					o.box(Transform3D(b, b * Vector3(x, y + h * 0.16, fuori + 0.40)), Vector3(largo / n * 0.86, 0.10, 0.74), SCURO, 0.03, 8)
					o.box(Transform3D(b, b * Vector3(x, y + h * 0.36, fuori + 0.74)), Vector3(largo / n * 0.86, 0.06, 0.06), RUGGINE, 0.03, 8)
	# il tetto e' cio' che si vede di piu': parapetto, bocche d'aria, serbatoio, antenne, colature
	for e: float in [-1.0, 1.0]:
		_b(o, Vector3(0, m.y + 0.22, e * (m.z * 0.5)), Vector3(m.x + 0.3, 0.45, 0.24), SCURO)
		_b(o, Vector3(e * (m.x * 0.5), m.y + 0.22, 0), Vector3(0.24, 0.45, m.z + 0.3), SCURO)
	for k in 5:
		_b(o, Vector3(rng.randf_range(-0.4, 0.4) * m.x, m.y + 0.02, rng.randf_range(-0.38, 0.38) * m.z), Vector3(rng.randf_range(0.8, 2.2), 0.05, rng.randf_range(0.5, 1.6)), SCURO * 0.85)
	_b(o, Vector3(-m.x * 0.27, m.y + 0.75, -m.z * 0.20), Vector3(1.7, 1.5, 1.5), CEMENTO * 0.9)
	_b(o, Vector3(-m.x * 0.27, m.y + 0.72, -m.z * 0.20 + 0.78), Vector3(0.62, 1.1, 0.06), CALDA)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(m.x * 0.28, m.y + 0.55, -m.z * 0.20)), 0.78, 0.74, 1.3, 10, RUGGINE, 0.05)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(m.x * 0.28, m.y + 1.85, -m.z * 0.20)), 0.86, 0.10, 0.45, 10, FERRO, 0.04)
	for k in 3:
		_b(o, Vector3(m.x * (0.05 + k * 0.15), m.y + 0.28, m.z * 0.24), Vector3(0.85, 0.55, 0.85), FERRO)
		_b(o, Vector3(m.x * (0.05 + k * 0.15), m.y + 0.58, m.z * 0.24), Vector3(0.55, 0.05, 0.55), NERO)
	for k in 2:
		_b(o, Vector3(-m.x * 0.05 - k * 1.3, m.y + 1.2, m.z * 0.30), Vector3(0.06, 2.4, 0.06), FERRO)
		for a in 3:
			_b(o, Vector3(-m.x * 0.05 - k * 1.3, m.y + 1.5 + a * 0.35, m.z * 0.30), Vector3(1.0 - a * 0.25, 0.05, 0.05), FERRO)
	_b(o, Vector3(0, 1.05, m.z * 0.5 + 0.06), Vector3(1.5, 2.1, 0.12), CALDA)
	_b(o, Vector3(0, 2.30, m.z * 0.5 + 0.55), Vector3(2.5, 0.14, 1.2), SCURO)


static func _tettoia(o: W3DBuilder) -> void:
	for x: float in [-3.4, 3.4]:
		for z: float in [-1.7, 1.7]:
			_b(o, Vector3(x, 1.8, z), Vector3(0.30, 3.6, 0.30), FERRO)
	for i in 8:      # la copertura e' a pannelli, qualcuno manca
		if i == 5:
			continue
		_b(o, Vector3(-3.85 + i * 1.1, 3.72, 0), Vector3(1.04, 0.22, 5.0), Color(0.17, 0.165, 0.16) if i % 2 else Color(0.15, 0.145, 0.14))
	for z: float in [-2.52, 2.52]:
		_b(o, Vector3(0, 3.70, z), Vector3(8.9, 0.42, 0.14), Color(0.30, 0.055, 0.045))
		_b(o, Vector3(0, 3.70, z * 1.03), Vector3(8.7, 0.09, 0.05), Color(0.95, 0.24, 0.12, 0.2))
	for x: float in [-4.45, 4.45]:
		_b(o, Vector3(x, 3.70, 0), Vector3(0.14, 0.42, 5.1), Color(0.30, 0.055, 0.045))
	for i in 3:
		_b(o, Vector3(-2.6 + i * 2.6, 3.56, 0), Vector3(1.5, 0.08, 0.36), FREDDA)
	_b(o, Vector3(0, 0.26, 0), Vector3(7.4, 0.24, 1.3), CEMENTO)


static func _pompa(o: W3DBuilder) -> void:
	_b(o, Vector3(0, 0.95, 0), Vector3(0.78, 1.7, 0.52), Color(0.30, 0.055, 0.045))
	_b(o, Vector3(0, 1.84, 0), Vector3(0.86, 0.16, 0.60), OSSO)
	_b(o, Vector3(0, 1.42, 0.27), Vector3(0.52, 0.36, 0.05), FREDDA)
	_b(o, Vector3(0.44, 1.05, 0.10), Vector3(0.10, 0.44, 0.16), NERO)
	_b(o, Vector3(0.52, 0.65, 0.16), Vector3(0.06, 0.9, 0.06), NERO, Vector3(0.25, 0, 0.15))


static func _negozio(o: W3DBuilder) -> void:
	_b(o, Vector3(0, 1.4, 0), Vector3(5.6, 2.8, 3.2), CEMENTO)
	_b(o, Vector3(0, 2.86, 0), Vector3(5.9, 0.2, 3.5), SCURO)
	for i in 3:
		_b(o, Vector3(-1.75 + i * 1.75, 1.45, 1.63), Vector3(1.45, 1.6, 0.08), CALDA if i != 1 else Color(0.06, 0.07, 0.08))
	_b(o, Vector3(1.6, 3.2, -0.6), Vector3(1.0, 0.6, 0.9), FERRO)
	_b(o, Vector3(-1.2, 3.06, 0.2), Vector3(1.8, 0.05, 1.1), SCURO * 0.8)


static func _semaforo(o: W3DBuilder) -> void:
	_b(o, Vector3(0, 0.12, 0), Vector3(0.56, 0.24, 0.56), CEMENTO)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.11, 0.09, 2.3, 7, FERRO, 0.03)
	_b(o, Vector3(0, 2.67, 0), Vector3(0.46, 1.30, 0.40), NERO)
	for i in 3:
		_b(o, Vector3(0, 3.18 - i * 0.36, 0.30), Vector3(0.36, 0.05, 0.26), FERRO)


static func _antenna(o: W3DBuilder) -> void:
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		var giu := Vector3(sin(a) * 1.05, 0, cos(a) * 1.05)
		var su := Vector3(sin(a) * 0.20, 9.0, cos(a) * 0.20)
		o.tubo([giu, su], [0.10, 0.06], 4, FERRO)
	for i in 6:
		var y := 0.9 + i * 1.4
		var r := lerpf(1.05, 0.20, y / 9.0) * 1.42
		_b(o, Vector3(0, y, 0), Vector3(r, 0.07, 0.07), RUGGINE, Vector3(0, PI * 0.25, 0))
		_b(o, Vector3(0, y, 0), Vector3(0.07, 0.07, r), RUGGINE, Vector3(0, PI * 0.25, 0))
	for k in 3:
		_b(o, Vector3(sin(k * 2.1) * 0.55, 7.2 + k * 0.4, cos(k * 2.1) * 0.55), Vector3(0.34, 0.95, 0.20), OSSO * 0.8, Vector3(0, k * 2.1, 0))
	_b(o, Vector3(0, 9.4, 0), Vector3(0.08, 1.4, 0.08), FERRO)
	_b(o, Vector3(0, 10.1, 0), Vector3(0.26, 0.26, 0.26), ROSSA)


const SCRITTE := [["HOTEL", Color(0.80, 0.07, 0.10)], ["VIDEO", Color(0.06, 0.52, 0.62)], ["BAR", Color(0.82, 0.40, 0.05)]]


## l'insegna sul palo, piegata all'indietro cosi' si legge dall'alto
static func _insegna(o: W3DBuilder, i: int) -> void:
	var testo: String = SCRITTE[i][0]
	var col: Color = SCRITTE[i][1]
	var px := 0.115
	var largo := (testo.length() * 6 - 1) * px + 0.5
	for x: float in [-largo * 0.32, largo * 0.32]:
		_b(o, Vector3(x, 1.1, -0.15), Vector3(0.14, 2.2, 0.14), FERRO)
	var t := Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 2.55, 0))
	o.box(t, Vector3(largo, 0.16, 1.30), NERO, 0.03, 8)
	for z: float in [-0.62, 0.62]:
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.10, z)), Vector3(largo, 0.06, 0.06), Color(col.r, col.g, col.b, 0.40), 0.0, 8)
	var e := W3DEighties.new()
	e._text(o, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0)), testo, px, Color(col.r, col.g, col.b, 0.40))
	e.free()


static func _vagone(o: W3DBuilder, testa: bool) -> void:
	for x: float in [-0.85, 0.85]:
		for z: float in [-3.0, -2.1, 2.1, 3.0]:
			o.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x - 0.12, 0.45, z)), 0.42, 0.42, 0.24, 10, NERO, 0.03)
	_b(o, Vector3(0, 0.80, 0), Vector3(2.1, 0.35, 8.2), FERRO)
	_b(o, Vector3(0, 1.95, 0), Vector3(2.5, 2.0, 8.3), Color(0.105, 0.125, 0.135))
	_b(o, Vector3(0, 3.02, 0), Vector3(2.1, 0.22, 8.1), SCURO)
	for i in 3:
		_b(o, Vector3(0, 3.22, -2.5 + i * 2.5), Vector3(1.0, 0.26, 1.1), FERRO)
	for e: float in [-1.0, 1.0]:
		_b(o, Vector3(e * 1.27, 1.42, 0), Vector3(0.05, 0.16, 8.2), Color(0.30, 0.055, 0.045))
		for i in 6:
			_b(o, Vector3(e * 1.27, 2.25, -3.3 + i * 1.32), Vector3(0.06, 0.72, 0.88), CALDA if (i * 7 + int(e)) % 5 != 0 else NERO)
	if testa:
		_b(o, Vector3(0, 1.55, 4.55), Vector3(2.2, 1.5, 0.9), Color(0.30, 0.055, 0.045))
		_b(o, Vector3(0, 2.55, 4.30), Vector3(1.9, 0.60, 0.7), Color(0.06, 0.075, 0.09))
		_b(o, Vector3(0, 0.62, 5.0), Vector3(2.2, 0.5, 0.4), FERRO)
		for x: float in [-0.72, 0.0, 0.72]:
			_b(o, Vector3(x, 1.5, 5.03), Vector3(0.36, 0.36, 0.10), Color(1.0, 0.92, 0.70, 0.04))


static func _base(o: W3DBuilder) -> void:
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), 4.3, 4.2, 0.32, 20, Color(0.16, 0.095, 0.065), 0.05)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), 0.75, 0.70, 3.2, 10, Color(0.24, 0.055, 0.050), 0.05)
	for k in 10:
		var a := TAU * k / 10.0
		_b(o, Vector3(sin(a) * 4.16, 0.40, cos(a) * 4.16), Vector3(0.14, 0.14, 0.14), CALDA)


static func _tenda(o: W3DBuilder) -> void:      # corona aperta: si vedono i cavalli da sopra
	var n := 20
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var col := Color(0.27, 0.050, 0.045) if k % 2 else OSSO * 0.72
		var c := Vector3(0, 4.7, 0)
		var pa := Vector3(sin(a) * 2.2, 3.9, cos(a) * 2.2)
		var pb := Vector3(sin(b) * 2.2, 3.9, cos(b) * 2.2)
		o.tri(c, pa, pb, col)
		if k % 2 == 0:
			_b(o, Vector3(sin(a) * 2.25, 3.84, cos(a) * 2.25), Vector3(0.14, 0.14, 0.14), CALDA)
	for k in 8:
		var a := TAU * k / 8.0
		o.tubo([Vector3(sin(a) * 2.1, 3.9, cos(a) * 2.1), Vector3(sin(a) * 4.2, 3.4, cos(a) * 4.2)], [0.07, 0.05], 4, Color(0.34, 0.26, 0.13))
		_b(o, Vector3(sin(a) * 4.2, 3.36, cos(a) * 4.2), Vector3(0.17, 0.17, 0.17), CALDA)


static func _cavallo(o: W3DBuilder) -> void:
	const F := preload("res://scripts/piazzetta_forme.gd")
	var f: RefCounted = F.new()
	var pelo := Color(0.40, 0.38, 0.35)
	f.palo(Vector3(0, 1.25, -0.62), Vector3(0, 1.30, 0.50), 0.30, 0.27, 7, pelo)
	f.palo(Vector3(0, 1.38, 0.42), Vector3(0, 2.00, 0.80), 0.22, 0.13, 6, pelo)
	f.palo(Vector3(0, 2.04, 0.70), Vector3(0, 1.72, 1.18), 0.15, 0.08, 6, pelo)
	f.palo(Vector3(0, 1.70, 0.36), Vector3(0, 2.18, 0.62), 0.08, 0.05, 4, Color(0.10, 0.07, 0.065))
	f.palo(Vector3(0, 1.36, -0.60), Vector3(0, 0.80, -0.98), 0.09, 0.03, 4, Color(0.10, 0.07, 0.065))
	for e: float in [-0.17, 0.17]:
		f.palo(Vector3(e, 1.15, 0.42), Vector3(e, 0.85, 0.85), 0.09, 0.06, 5, pelo)
		f.palo(Vector3(e, 0.85, 0.85), Vector3(e, 0.50, 0.62), 0.06, 0.05, 5, pelo)
		f.palo(Vector3(e, 1.15, -0.55), Vector3(e, 0.82, -0.88), 0.10, 0.06, 5, pelo)
		f.palo(Vector3(e, 0.82, -0.88), Vector3(e, 0.46, -1.12), 0.06, 0.05, 5, pelo)
	f.palo(Vector3(0, 0.30, 0), Vector3(0, 3.7, 0), 0.045, 0.045, 5, Color(0.34, 0.26, 0.13))
	f.palo(Vector3(0, 1.52, -0.24), Vector3(0, 1.54, 0.16), 0.24, 0.22, 6, Color(0.27, 0.050, 0.045))
	o.v = f.v
	o.c = f.c


static func _aereo(o: W3DBuilder) -> void:
	const F := preload("res://scripts/piazzetta_forme.gd")
	var f: RefCounted = F.new()
	var pelle := Color(0.33, 0.34, 0.36)
	f.palo(Vector3(0, 0, -9.0), Vector3(0, 0, 7.5), 1.35, 1.55, 12, pelle)
	f.palo(Vector3(0, 0, 7.5), Vector3(0, -0.25, 10.8), 1.55, 0.35, 12, pelle)
	f.palo(Vector3(0, 0, -9.0), Vector3(0, 0.6, -13.0), 1.35, 0.22, 12, pelle)
	o.v = f.v
	o.c = f.c
	for e: float in [-1.0, 1.0]:
		var a := Vector3(e * 1.0, -0.4, 3.2)
		var b := Vector3(e * 12.5, 0.6, -4.4)
		var c := Vector3(e * 12.5, 0.6, -6.0)
		var d := Vector3(e * 1.0, -0.4, -2.4)
		for giu: float in [0.0, 0.32]:
			o.quad(a - Vector3(0, giu, 0), b - Vector3(0, giu * 0.4, 0), c - Vector3(0, giu * 0.4, 0), d - Vector3(0, giu, 0), pelle * (0.94 if giu == 0.0 else 0.6))
		_b(o, Vector3(e * 9.0, 0.36, -4.0), Vector3(5.0, 0.05, 0.16), NERO, Vector3(0, e * 0.58, 0))
		for x: float in [4.4, 7.6]:
			o.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * x, -0.85, 1.9 - x * 0.62)), 0.62, 0.50, 2.6, 10, pelle * 0.7, 0.03)
		o.quad(Vector3(e * 0.4, 0.5, -10.2), Vector3(e * 4.6, 0.7, -12.8), Vector3(e * 4.6, 0.7, -13.7), Vector3(e * 0.4, 0.5, -12.4), pelle * 0.9)
		_b(o, Vector3(e * 12.5, 0.7, -5.0), Vector3(0.34, 0.26, 0.5), ROSSA if e < 0 else Color(0.12, 0.9, 0.42, 0.10))
		for i in 13:
			_b(o, Vector3(e * 1.36, 0.62, 6.6 - i * 1.05), Vector3(0.24, 0.26, 0.32), CALDA if (i * 5) % 7 else NERO)
	_b(o, Vector3(0, 2.6, -11.6), Vector3(0.24, 3.8, 2.3), Color(0.30, 0.055, 0.045), Vector3(-0.35, 0, 0))
	_b(o, Vector3(0, 1.12, 8.0), Vector3(1.5, 0.35, 0.8), Color(0.06, 0.075, 0.09), Vector3(0.30, 0, 0))


static func _elicottero(o: W3DBuilder) -> void:
	const F := preload("res://scripts/piazzetta_forme.gd")
	var f: RefCounted = F.new()
	var pelle := Color(0.105, 0.12, 0.125)
	f.palo(Vector3(0, 0, -1.6), Vector3(0, 0.05, 1.2), 1.0, 1.08, 9, pelle)
	f.palo(Vector3(0, 0.05, 1.2), Vector3(0, -0.2, 2.8), 1.08, 0.35, 9, Color(0.07, 0.10, 0.12))
	f.palo(Vector3(0, 0.2, -1.6), Vector3(0, 0.55, -6.6), 0.62, 0.17, 8, pelle)
	o.v = f.v
	o.c = f.c
	_b(o, Vector3(0, 1.25, -0.4), Vector3(0.8, 0.5, 1.7), FERRO)
	_b(o, Vector3(0, 1.1, -6.6), Vector3(0.12, 1.5, 0.75), pelle)
	_b(o, Vector3(0, 0.62, -5.8), Vector3(2.4, 0.09, 0.6), pelle)
	for e: float in [-1.0, 1.0]:
		_b(o, Vector3(e * 1.05, -1.35, 0), Vector3(0.12, 0.12, 4.0), FERRO)
		_b(o, Vector3(e * 0.9, -0.95, 0.8), Vector3(0.09, 0.9, 0.09), FERRO, Vector3(0, 0, e * 0.25))
		_b(o, Vector3(e * 0.9, -0.95, -0.9), Vector3(0.09, 0.9, 0.09), FERRO, Vector3(0, 0, e * 0.25))
	_b(o, Vector3(0, 1.55, -0.4), Vector3(0.2, 0.4, 0.2), FERRO)
	_b(o, Vector3(0, 0.85, -4.2), Vector3(0.18, 0.16, 0.18), ROSSA)


static func _piscina(o: W3DBuilder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 13:      # il bordo di lastre chiare e, dentro, l'acqua illuminata da sotto
		for j in 9:
			var x := -6.0 + i
			var z := -4.0 + j
			var dentro := i > 1 and i < 11 and j > 1 and j < 7
			var c := OSSO * rng.randf_range(0.62, 0.70)
			c.a = 1.0
			if dentro:
				var k := rng.randf_range(0.92, 1.06)
				c = Color(0.016 * k, 0.115 * k, 0.125 * k, 0.6)
				if j in [3, 5] and i % 9 != 2:
					c = Color(0.010, 0.075, 0.09, 0.6)
			var y := 0.30 if dentro else 0.42
			o.quad(Vector3(x - 0.5, y, z - 0.5), Vector3(x - 0.5, y, z + 0.5), Vector3(x + 0.5, y, z + 0.5), Vector3(x + 0.5, y, z - 0.5), c)
	_b(o, Vector3(5.2, 0.7, 0), Vector3(2.4, 0.10, 0.75), OSSO)
	_b(o, Vector3(6.1, 0.42, 0), Vector3(0.4, 0.6, 0.7), FERRO)
	for e: float in [-0.28, 0.28]:
		o.tubo([Vector3(-4.3, 0.2, 1.6 + e), Vector3(-4.8, 1.0, 1.6 + e), Vector3(-5.4, 0.2, 1.6 + e)], [0.05, 0.05, 0.05], 5, FERRO)
	for k in 3:
		_b(o, Vector3(-3.2 + k * 2.6, 0.55, -3.9), Vector3(0.75, 0.10, 1.5), Color(0.24, 0.055, 0.050))
		_b(o, Vector3(-3.2 + k * 2.6, 0.82, -4.7), Vector3(0.75, 0.10, 0.75), Color(0.24, 0.055, 0.050), Vector3(0.8, 0, 0))


static func _tele(o: W3DBuilder, schermo: Color) -> void:
	_b(o, Vector3(0, 0.62, 0), Vector3(1.15, 0.92, 0.85), Color(0.15, 0.095, 0.060))
	_b(o, Vector3(0, 0.62, -0.50), Vector3(0.75, 0.62, 0.35), NERO)
	_b(o, Vector3(0, 0.10, 0), Vector3(0.90, 0.20, 0.60), NERO)
	_b(o, Vector3(-0.12, 0.66, 0.43), Vector3(0.80, 0.66, 0.05), NERO)
	_b(o, Vector3(-0.12, 0.66, 0.47), Vector3(0.68, 0.54, 0.05), schermo)
	if schermo.a < 0.9:      # lo schermo si vede poco dall'alto: il chiarore batte sulla terra davanti
		for i in 3:
			_b(o, Vector3(-0.12, 0.45 + i * 0.17, 0.50), Vector3(0.68, 0.03, 0.02), Color(0.85, 0.95, 0.98, 0.1))
	for e: float in [-1.0, 1.0]:
		_b(o, Vector3(e * 0.24, 1.42, -0.1), Vector3(0.035, 0.80, 0.035), FERRO, Vector3(0, 0, -e * 0.5))


static func _satellite(o: W3DBuilder) -> void:
	_b(o, Vector3(0, 0.6, 0), Vector3(1.3, 1.1, 1.8), Color(0.26, 0.20, 0.10), Vector3(0.35, 0.3, 0.2))
	_b(o, Vector3(1.9, 0.55, 0.3), Vector3(2.6, 0.08, 1.2), Color(0.06, 0.085, 0.17), Vector3(0.1, 0.35, 0.35))
	_b(o, Vector3(-1.7, 0.35, -0.6), Vector3(1.9, 0.08, 1.2), Color(0.06, 0.085, 0.17), Vector3(-0.2, 0.5, -0.25))
	o.cyl(Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.1, 1.2, 0.8)), 0.12, 0.72, 0.42, 12, OSSO, 0.04)
	_b(o, Vector3(0.2, 1.25, -0.4), Vector3(0.18, 0.18, 0.18), ROSSA)


static func _porta(o: W3DBuilder) -> void:
	for x: float in [-0.76, 0.76]:
		_b(o, Vector3(x, 1.35, 0), Vector3(0.24, 2.7, 0.34), Color(0.105, 0.065, 0.05))
	_b(o, Vector3(0, 2.75, 0), Vector3(1.9, 0.28, 0.42), Color(0.105, 0.065, 0.05))
	_b(o, Vector3(0, 0.12, 0), Vector3(1.7, 0.20, 0.6), SCURO)


static func _viandante(o: W3DBuilder) -> void:      # il corpo: un ventre magro, il collo, la testa che pende
	const F := preload("res://scripts/piazzetta_forme.gd")
	var f: RefCounted = F.new()
	var pelle := Color(0.19, 0.17, 0.165)
	f.palo(Vector3(0, 0.2, -3.2), Vector3(0, 0.7, 0.2), 0.45, 0.98, 10, pelle)
	f.palo(Vector3(0, 0.7, 0.2), Vector3(0, 0.5, 2.8), 0.98, 0.48, 10, pelle)
	for i in 7:      # la spina
		f.palo(Vector3(0, 0.75 + sin(i * 0.5) * 0.7, -2.7 + i * 0.85), Vector3(0, 1.45 + sin(i * 0.5) * 0.8, -3.0 + i * 0.85), 0.16, 0.02, 4, pelle * 1.5)
	f.palo(Vector3(0, 0.6, 2.6), Vector3(0, 0.0, 4.6), 0.38, 0.22, 8, pelle)
	f.palo(Vector3(0, 0.1, 4.4), Vector3(0, -1.0, 5.9), 0.40, 0.15, 8, Color(0.36, 0.33, 0.28))
	f.palo(Vector3(0, 0.2, -3.2), Vector3(0, -0.9, -6.4), 0.30, 0.04, 7, pelle)
	o.v = f.v
	o.c = f.c
	for e: float in [-0.26, 0.26]:
		_b(o, Vector3(e, -0.10, 5.15), Vector3(0.12, 0.10, 0.12), Color(0.95, 0.62, 0.25, 0.08))
