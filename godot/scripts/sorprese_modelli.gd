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


## i pezzi con una scritta che cambia con la lingua
const CON_SCRITTE := ["tettoia"]
static var _lingua := ""


## cambiata la lingua: si riscrive la forma dentro la stessa mesh, cosi' cambia anche dove il pezzo e' gia' nel mondo
static func cambia_lingua() -> void:
	if _lingua == Loc.language():
		return
	_lingua = Loc.language()
	for nome: String in CON_SCRITTE:
		var prima: ArrayMesh = _fatti.get(nome)
		if prima == null:
			continue
		_fatti.erase(nome)
		var ora := maglia(nome)
		prima.clear_surfaces()
		for i in ora.get_surface_count():
			prima.add_surface_from_arrays(ora.surface_get_primitive_type(i), ora.surface_get_arrays(i), [], {}, ora.surface_get_format(i))
		_fatti[nome] = prima


static func maglia(nome: String, _sk = null) -> ArrayMesh:
	cambia_lingua()
	if not _fatti.has(nome):
		var o := W3DBuilder.new()
		o.mat = W3DBuilder.M_PLAIN      # lamiera e ossa: niente giunti di muratura
		if FuturoModelli.fa(o, nome) or SorpreseForme.fa(o, nome) or SorpreseCose.fa(o, nome):      # i modelli scolpiti
			_pieni(o)
			_fatti[nome] = o.mesh()
			return _fatti[nome]
		match nome:
			"tenda_giostra":
				_tenda(o)
			"base_giostra":
				_base(o)
			"piscina":
				_piscina(o)
			"cervo0", "cervo1", "cervo2":      # tre momenti del galoppo (per il banco)
				SorpreseCervo.intero(o, int(nome.right(1)) * 2.1)
			"arma":
				_b(o, Vector3(0, 0.22, 0), Vector3(0.16, 0.14, 0.95), FERRO)
				_b(o, Vector3(0, 0.12, -0.28), Vector3(0.12, 0.22, 0.16), NERO)
				_b(o, Vector3(0, 0.31, 0.12), Vector3(0.07, 0.05, 0.42), Color(0.35, 0.85, 0.95, 0.15))
			"occhi":
				for e: float in [-1.0, 1.0]:
					_b(o, Vector3(e * 0.048, 0.318, 0.118), Vector3(0.012, 0.016, 0.020), Color(0.80, 0.30, 0.10, 0.35))
			"cero":
				o.cyl(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.05, 0.045, 0.34, 8, OSSO, 0.03)
				for k in 3:      # cera colata
					_b(o, Vector3(sin(k * 2.1) * 0.045, 0.26 - k * 0.05, cos(k * 2.1) * 0.045), Vector3(0.022, 0.13, 0.022), OSSO)
				for k in 6:      # una goccia di fuoco
					var a0 := TAU * k / 6.0
					var a1 := TAU * (k + 1) / 6.0
					var g := Color(1.0, 0.60, 0.20, 0.2)
					o.tri(Vector3(0, 0.35, 0), Vector3(sin(a0) * 0.034, 0.41, cos(a0) * 0.034), Vector3(sin(a1) * 0.034, 0.41, cos(a1) * 0.034), g)
					o.tri(Vector3(0.012, 0.56, 0), Vector3(sin(a0) * 0.034, 0.41, cos(a0) * 0.034), Vector3(sin(a1) * 0.034, 0.41, cos(a1) * 0.034), g)
		_pieni(o)
		_fatti[nome] = o.mesh()
	return _fatti[nome]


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


static func _base(o: W3DBuilder) -> void:
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), 4.3, 4.2, 0.32, 20, Color(0.16, 0.095, 0.065), 0.05)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), 0.75, 0.70, 3.2, 10, Color(0.24, 0.055, 0.050), 0.05)
	for k in 10:
		var a := TAU * k / 10.0
		o.blob(Vector3(sin(a) * 4.16, 0.40, cos(a) * 4.16), Vector3(0.075, 0.09, 0.075), CALDA, 7, 5, 0.0, 0.0)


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
			o.blob(Vector3(sin(a) * 2.25, 3.84, cos(a) * 2.25), Vector3(0.075, 0.09, 0.075), CALDA, 7, 5, 0.0, 0.0)
	for k in 8:
		var a := TAU * k / 8.0
		o.tubo([Vector3(sin(a) * 2.1, 3.9, cos(a) * 2.1), Vector3(sin(a) * 4.2, 3.4, cos(a) * 4.2)], [0.07, 0.05], 4, Color(0.34, 0.26, 0.13))
		o.blob(Vector3(sin(a) * 4.2, 3.36, cos(a) * 4.2), Vector3(0.075, 0.09, 0.075), CALDA, 7, 5, 0.0, 0.0)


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
