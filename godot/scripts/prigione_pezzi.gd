class_name PrigionePezzi
extends RefCounted
## Il kit della prigione umida (6 dic): pezzi riusabili, costruiti come gli altri oggetti del mondo e salvati come scene
## in scenes/oggetti/<tipo>/. Origine alla base del pezzo, fronte verso +Z. Collisioni e luci come nei costruttori del mondo.

const TIPI := {
	"cella_sbarre": ["Cella con sbarre", 2], "muro_cella": ["Muro di cella", 2], "porta_cella": ["Porta di cella", 2], "ceppi_muro": ["Ceppi e catene al muro", 2],
	"branda": ["Branda con paglia", 3], "secchio": ["Secchio", 2], "scheletro_incatenato": ["Scheletro incatenato", 2],
	"grata_scolo": ["Grata di scolo", 2], "pozza_acqua": ["Pozza d'acqua", 3], "paglia_marcia": ["Paglia marcia", 3],
}

const FERRO := Color(0.30, 0.28, 0.27)
const RUGGINE := Color(0.36, 0.22, 0.14)
const LEGNO := Color(0.20, 0.14, 0.10)
const LEGNO_UMIDO := Color(0.14, 0.12, 0.09)
const OSSO := Color(0.66, 0.62, 0.52)
const PAGLIA := Color(0.46, 0.38, 0.17)
const PAGLIA_M := Color(0.30, 0.27, 0.13)
const ACQUA := Color(0.07, 0.12, 0.13)
const PIETRA := Color(0.36, 0.35, 0.33)


static func build(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> bool:
	match tipo:
		"cella_sbarre": _cella(o, r, cols)
		"muro_cella": _muro(o, r, cols)
		"porta_cella": _porta(o, r, cols)
		"ceppi_muro": _ceppi(o, r)
		"branda": _branda(o, r, cols)
		"secchio": _secchio(o, r, cols)
		"scheletro_incatenato": _scheletro(o, r)
		"grata_scolo": _grata(o, r)
		"pozza_acqua": _pozza(o, r)
		"paglia_marcia": _paglia(o, r)
		_: return false
	return true


static func _t(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


static func _fe(r: RandomNumberGenerator) -> Color:
	return (FERRO * 0.8).lerp(RUGGINE, r.randf_range(0.0, 0.7))


## pannello di sbarre: 3 celle di larghezza, alto come il muro; la cella di mezzo e' la porta, aperta (battente girato verso fuori) e si attraversa
static func _cella(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	var w := 3.0
	var h := 1.7
	# montanti e traverse di pietra ai lati e in alto
	for sx in [-w * 0.5, w * 0.5]:
		o.box(_t(Vector3(sx, h * 0.5, 0)), Vector3(0.28, h, 0.34), PIETRA * r.randf_range(0.9, 1.15), 0.1, 8)
	o.box(_t(Vector3(0, h + 0.1, 0)), Vector3(w + 0.3, 0.26, 0.34), PIETRA, 0.1, 8)
	o.box(_t(Vector3(0, 0.1, 0)), Vector3(w, 0.2, 0.3), PIETRA * 0.9, 0.1, 8)
	# traverse di ferro
	for y in [0.45, 1.0, 1.5]:
		o.box(_t(Vector3(0, y, 0)), Vector3(w - 0.2, 0.12, 0.12), _fe(r), 0.08, 8)
	# borchie sui punti dove le traverse incrociano le sbarre
	for y in [0.45, 1.0, 1.5]:
		for i in 7:
			o.box(_t(Vector3(-w * 0.5 + 0.3 + float(i) * (w - 0.6) / 6.0, y, 0.09)), Vector3(0.14, 0.14, 0.06), FERRO * 1.5, 0.05, 8)
	# sbarre, qualcuna storta
	var n := 12
	for i in n:
		var x := -w * 0.5 + 0.2 + (w - 0.4) * float(i) / float(n - 1)
		if absf(x) < 0.55:
			continue      # il vano della porta resta libero
		var tilt := 0.0
		if r.randf() < 0.14:
			tilt = r.randf_range(-0.07, 0.07)
		o.box(Transform3D(Basis(Vector3.BACK, tilt), Vector3(x, h * 0.5, 0)), Vector3(0.1, h - 0.1, 0.1), _fe(r), 0.08, 8)
	# il battente aperto, girato di 90 gradi sulle cerniere (a sinistra del vano), con la serratura sul bordo libero
	for y in [0.45, 1.0, 1.5]:
		o.box(_t(Vector3(-0.5, y, 0.45)), Vector3(0.1, 0.12, 0.9), _fe(r), 0.08, 8)
	for i in 5:
		o.box(_t(Vector3(-0.5, 0.82, 0.08 + 0.185 * float(i))), Vector3(0.1, 1.5, 0.1), _fe(r), 0.08, 8)
	o.box(_t(Vector3(-0.5, 0.85, 0.9)), Vector3(0.14, 0.26, 0.12), RUGGINE * 0.8, 0.08, 8)
	for y in [0.35, 1.35]:
		o.box(_t(Vector3(-0.5, y, 0.0)), Vector3(0.18, 0.12, 0.1), FERRO * 0.8, 0.08, 8)
	cols.append(["b", Vector2(-1.0, 0), Vector2(0.5, 0.2), 0.0])
	cols.append(["b", Vector2(1.0, 0), Vector2(0.5, 0.2), 0.0])


static func _porta(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	var legno := LEGNO_UMIDO.lerp(LEGNO, r.randf())
	o.box(_t(Vector3(0, 1.1, 0)), Vector3(1.3, 2.2, 0.14), legno, 0.12, 8)
	for y in [0.35, 1.1, 1.85]:
		o.box(_t(Vector3(0, y, 0.09)), Vector3(1.32, 0.12, 0.05), _fe(r), 0.08, 8)
	# finestrella con sbarre
	o.box(_t(Vector3(0, 1.7, 0.08)), Vector3(0.4, 0.3, 0.05), Color(0.02, 0.02, 0.03), 0.02, 8)
	for x in [-0.12, 0.0, 0.12]:
		o.box(_t(Vector3(x, 1.7, 0.12)), Vector3(0.025, 0.34, 0.025), _fe(r), 0.05, 8)
	o.box(_t(Vector3(0.45, 1.0, 0.12)), Vector3(0.16, 0.2, 0.08), RUGGINE * 0.8, 0.08, 8)
	# stipiti
	for sx in [-0.72, 0.72]:
		o.box(_t(Vector3(sx, 1.2, 0)), Vector3(0.16, 2.4, 0.3), PIETRA, 0.1, 8)
	o.box(_t(Vector3(0, 2.4, 0)), Vector3(1.6, 0.2, 0.3), PIETRA, 0.1, 8)
	cols.append(["b", Vector2(0, 0), Vector2(0.8, 0.2), 0.0])


## blocco di muro (z = 0) con piastra, due anelli e catene lunghe fino a terra, con polsiere sul pavimento
static func _ceppi(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.box(_t(Vector3(0, 1.3, -0.1)), Vector3(2.2, 2.6, 0.2), PIETRA * r.randf_range(0.8, 1.0), 0.12, 8)      # il pezzo di muro
	o.box(_t(Vector3(0, 2.05, 0.04)), Vector3(1.7, 0.14, 0.1), _fe(r), 0.08, 8)
	for sx in [-0.65, 0.65]:
		o.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, 2.05, 0.12)), 0.1, 0.1, 0.06, 8, FERRO, 0.05)
		var n := 13
		for i in n:
			var y := 1.95 - float(i) * 0.14
			var ang := 0.0 if i % 2 == 0 else PI * 0.5
			o.box(Transform3D(Basis(Vector3.UP, ang), Vector3(sx + r.randf_range(-0.015, 0.015), y, 0.14)), Vector3(0.11, 0.09, 0.05), _fe(r), 0.05, 8)
		o.cyl(_t(Vector3(sx, 0.0, 0.4)), 0.16, 0.16, 0.06, 8, RUGGINE, 0.06, false)      # polsiera a terra
		o.cyl(_t(Vector3(sx, 0.0, 0.4)), 0.09, 0.09, 0.07, 8, Color(0.04, 0.04, 0.04), 0.0, false)
	# macchie umide sotto
	o.box(_t(Vector3(0, 0.02, 0.15)), Vector3(1.8, 0.03, 0.5), ACQUA * 1.4, 0.0, 8)


static func _branda(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	var l := 2.0
	var wd := 0.9
	for sx in [-0.85, 0.85]:
		for sz in [-0.35, 0.35]:
			o.box(_t(Vector3(sx, 0.22, sz)), Vector3(0.1, 0.44, 0.1), LEGNO_UMIDO, 0.1, 8)
	for i in 5:
		o.box(_t(Vector3(0, 0.46, -0.36 + float(i) * 0.18), r.randf_range(-0.03, 0.03)), Vector3(l, 0.06, 0.15), LEGNO.lerp(LEGNO_UMIDO, r.randf()), 0.1, 8)
	# paglia e uno straccio
	for i in 4:
		o.rock(Vector3(r.randf_range(-0.6, 0.6), 0.55, r.randf_range(-0.2, 0.2)), Vector3(0.5, 0.1, 0.35), PAGLIA.lerp(PAGLIA_M, r.randf()), 0.1, 0.3, r.randf() * TAU)
	o.box(_t(Vector3(0.45, 0.58, 0.0), 0.2), Vector3(0.7, 0.04, 0.5), Color(0.28, 0.2, 0.17), 0.12, 8)
	cols.append(["b", Vector2.ZERO, Vector2(1.05, 0.5), 0.0])


static func _secchio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	o.cyl(_t(Vector3(0, 0, 0)), 0.22, 0.28, 0.4, 8, LEGNO_UMIDO.lerp(LEGNO, r.randf()), 0.1)
	o.cyl(_t(Vector3(0, 0.38, 0)), 0.29, 0.29, 0.03, 8, FERRO, 0.05, false)
	o.cyl(_t(Vector3(0, 0.12, 0)), 0.285, 0.285, 0.03, 8, FERRO, 0.05, false)
	o.cyl(_t(Vector3(0, 0.395, 0)), 0.2, 0.2, 0.01, 8, ACQUA, 0.0)
	cols.append(["c", Vector2.ZERO, 0.3])


## uno scheletro seduto contro il muro (z = 0), con le braccia alzate e legate: figura grande e riconoscibile
static func _scheletro(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var ossa := OSSO.lerp(Color(0.5, 0.46, 0.38), r.randf())
	o.box(_t(Vector3(0, 1.3, -0.1)), Vector3(2.2, 2.6, 0.2), PIETRA * 0.9, 0.12, 8)       # muro dietro
	o.rock(Vector3(0.03, 1.28, 0.32), Vector3(0.46, 0.5, 0.44), ossa, 0.05, 0.1, 0.0)          # cranio
	o.box(_t(Vector3(0.03, 1.28, 0.55)), Vector3(0.3, 0.1, 0.1), Color(0.03, 0.03, 0.03), 0.0, 8)   # occhiaie
	o.box(_t(Vector3(0, 0.78, 0.28)), Vector3(0.55, 0.7, 0.3), ossa * 0.9, 0.06, 8)            # torace
	for i in 4:
		o.box(_t(Vector3(0, 0.62 + float(i) * 0.14, 0.45)), Vector3(0.6, 0.04, 0.06), ossa * 1.05, 0.04, 8)   # costole
	o.box(_t(Vector3(0, 0.34, 0.4)), Vector3(0.5, 0.2, 0.4), ossa * 0.82, 0.06, 8)           # bacino
	for sx in [-0.18, 0.18]:
		o.box(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(sx, 0.16, 0.9)), Vector3(0.13, 0.13, 0.95), ossa, 0.05, 8)   # femori distesi
		o.box(_t(Vector3(sx * 1.1, 0.07, 1.5), 0.0), Vector3(0.11, 0.1, 0.55), ossa * 0.9, 0.05, 8)             # tibie
		o.box(Transform3D(Basis(Vector3.BACK, sx * 0.9), Vector3(sx * 2.0, 1.4, 0.18)), Vector3(0.1, 1.3, 0.1), ossa, 0.05, 8)   # braccia alzate
		for i in 4:
			o.box(_t(Vector3(sx * 2.9 + r.randf_range(-0.02, 0.02), 1.95 + float(i) * 0.14, 0.12), float(i) * 1.57), Vector3(0.11, 0.09, 0.05), _fe(r), 0.05, 8)
	o.box(_t(Vector3(0, 2.4, 0.06)), Vector3(1.2, 0.12, 0.1), _fe(r), 0.08, 8)
	for i in 4:
		o.box(_t(Vector3(r.randf_range(-0.7, 0.7), 0.04, r.randf_range(0.6, 1.4)), r.randf() * TAU), Vector3(0.35, 0.07, 0.07), ossa, 0.05, 8)


static func _grata(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.box(_t(Vector3(0, 0.0, 0)), Vector3(1.3, 0.05, 1.3), Color(0.02, 0.03, 0.03), 0.0, 8)
	for i in 6:
		o.box(_t(Vector3(-0.55 + float(i) * 0.22, 0.05, 0)), Vector3(0.07, 0.08, 1.3), _fe(r), 0.06, 8)
	o.box(_t(Vector3(0, 0.07, -0.62)), Vector3(1.4, 0.08, 0.1), FERRO, 0.05, 8)
	o.box(_t(Vector3(0, 0.07, 0.62)), Vector3(1.4, 0.08, 0.1), FERRO, 0.05, 8)


static func _pozza(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var s := r.randf_range(1.1, 1.8)
	o.cyl(_t(Vector3(0, 0.0, 0)), 0.9 * s, 0.9 * s, 0.03, 12, ACQUA * 1.5, 0.0)
	o.cyl(_t(Vector3(r.randf_range(-0.2, 0.2), 0.0, r.randf_range(-0.2, 0.2))), 0.55 * s, 0.55 * s, 0.035, 10, ACQUA * 0.8, 0.0)
	for i in 3:
		var a := r.randf() * TAU
		o.rock(Vector3(cos(a) * 0.95 * s, 0.03, sin(a) * 0.95 * s), Vector3(0.3, 0.06, 0.25), PIETRA * 0.85, 0.1, 0.2, a)


static func _paglia(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 6:
		var a := r.randf() * TAU
		var d := r.randf_range(0.0, 0.6)
		o.rock(Vector3(cos(a) * d, 0.04, sin(a) * d), Vector3(r.randf_range(0.35, 0.6), 0.07, r.randf_range(0.25, 0.4)), PAGLIA.lerp(PAGLIA_M, r.randf()), 0.12, 0.3, r.randf() * TAU)


## tramezzo pieno tra due celle: lungo 3 lungo l'asse X, spesso, con filari di pietre e coronamento chiaro (si legge anche dall'alto)
static func _muro(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	var l := 3.0
	var h := 1.7
	o.box(_t(Vector3(0, h * 0.5, 0)), Vector3(l, h, 0.5), PIETRA * r.randf_range(0.85, 1.0), 0.14, 8)
	o.box(_t(Vector3(0, h + 0.06, 0)), Vector3(l + 0.08, 0.14, 0.58), PIETRA * 1.35, 0.1, 8)
	for fy in [0.4, 0.95, 1.4]:
		var x := -l * 0.5 + r.randf_range(0.2, 0.6)
		while x < l * 0.5 - 0.2:
			var bl := r.randf_range(0.5, 0.9)
			o.box(_t(Vector3(minf(x + bl * 0.5, l * 0.5 - 0.2), fy, 0.27)), Vector3(bl - 0.06, 0.5, 0.06), PIETRA * r.randf_range(0.7, 1.15), 0.12, 8)
			x += bl
	cols.append(["b", Vector2(0, 0), Vector2(l * 0.5, 0.25), 0.0])
