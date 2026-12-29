class_name ArrediFuori
extends ArrediGotici
## Gli oggetti del mondo aperto della grafica nuova: tombe, pozzi, barili, casse, cartelli, forche... Stesso posto, stesso
## ingombro, stesse collisioni e luci delle scene di sempre (scenes/oggetti/), forme gotiche a pezzi veri. Li salva
## tetti_fuori_costruisci.gd in scenes/oggetti_nuovi/<tipo>/ (coi pezzi come nodi); li monta OggettiScene.prepara.

const FUORI := ["lapide", "lapide_spezzata", "croce", "tumulo", "tomba_aperta", "lastra", "sarcofago", "ometto_di_pietre", "pozzo", "barile", "cassa",
	"cartello", "legnaia", "assi_recinto", "muretto_rotto", "forca", "spaventapasseri", "casotto_pedaggio", "sbarra_pedaggio"]
const LUCE := {"Muri": 1.22, "Sculture": 1.30, "Legno": 1.62, "Ferro": 1.3, "Cera": 1.0, "Stoffa": 1.55, "Vetri": 1.0}
const TERRA := Color(0.092, 0.064, 0.046)
const MUSCO := Color(0.058, 0.078, 0.034)
const ROGNA := Color(0.205, 0.198, 0.150)      # i licheni chiari
const CORDA := Color(0.150, 0.112, 0.066)


static var posati: Array = []      # i corvi dell'ultimo oggetto fatto: [posizione, verso] (vivono da soli: Corvi)


static func oggetto(tipo: String, seme: int, quale := 1) -> Dictionary:
	var g := ArrediFuori.new()
	g.variante = quale
	g.r.seed = seme
	g.no.seed = seme % 1000
	g.no.frequency = 0.5
	for f: RefCounted in [g.ferro, g.pietra, g.legno, g.cera, g.stoffa, g.muri, g.tetto, g.vetri]:
		(f.rn as RandomNumberGenerator).seed = g.r.randi()
	posati = []
	g.call("f_" + tipo)
	var out := {}
	# +16 = oggetto disegnato: pende un poco e trema, come quelli di sempre
	for q: Array in [["Muri", g.muri, 31.0], ["Sculture", g.pietra, 31.0], ["Legno", g.legno, 25.0], ["Ferro", g.ferro, 24.0], ["Cera", g.cera, 23.0], ["Stoffa", g.stoffa, 23.0], ["Vetri", g.vetri, 23.0]]:
		if (q[1].v as PackedVector3Array).size() > 0:
			var k: float = LUCE[q[0]]
			for i in (q[1].c as PackedColorArray).size():
				var c: Color = q[1].c[i]
				if c.a > 0.915:
					q[1].c[i] = Color(c.r * k, c.g * k, c.b * k)
			out[q[0]] = [q[1], q[2]]
	return out


# ------------------------------------------------------------------ attrezzi
## non e' un pezzo dell'oggetto: vola via
func corvo(p: Vector3, guarda: float) -> void:
	posati.append([qui * p, guarda])


## una lastra in piedi: profilo (x, y) convesso, dritta sull'asse z, con gli spigoli smussati davanti e dietro
func lastrone(f: RefCounted, prof: PackedVector2Array, z: float, sp: float, c: Color, sm := 0.030) -> void:
	for e: float in [1.0, -1.0]:
		var q := PackedVector2Array()
		for p in prof:
			q.append(Vector2(p.x, -p.y * e))
		f.t = qui * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * e), Vector3(0, 0, z))
		f.prisma(q, 0.0, sp * 0.5, sm, _v(c, 0.05), Vector3.BACK)
	f.t = Transform3D.IDENTITY


func acuto(a: float, vi: float, alto: float, n := 4) -> PackedVector2Array:
	var q := PackedVector2Array([Vector2(-a, 0)])
	q.append_array(ogiva(a, vi, alto, n))
	q.append(Vector2(a, 0))
	return q


func muschio(p: Vector3, s: float, n := 3) -> void:
	for i in n:
		stoffa.t = qui
		stoffa.roccia(p + Vector3(r.randf_range(-s, s), 0, r.randf_range(-s, s) * 0.5), Vector3(s, s * 0.28, s * 0.7) * r.randf_range(0.5, 1.0), _v(MUSCO, 0.25))
		stoffa.t = Transform3D.IDENTITY


func sassi(n: int, dentro: float, fuori: float, s: float, c := CONCIO) -> void:
	for i in n:
		var a := r.randf() * TAU
		var k := s * r.randf_range(0.5, 1.2)
		muri.roccia(Vector3(cos(a), 0, sin(a)) * r.randf_range(dentro, fuori) + Vector3(0, k * 0.25, 0), Vector3(k, k * 0.6, k * 0.85), _v(c, 0.18))


## righe incise che nessuno legge piu'
func scritta(y: float, z: float, l: float, n: int) -> void:
	for i in n:
		var w := l * r.randf_range(0.55, 1.0)
		pz(pietra, Vector3((l - w) * r.randf_range(-0.4, 0.4), y - i * 0.085, z), Vector3(w, 0.026, 0.02), SCURO * 0.8, Vector3.ZERO, 0.0)


func crepa(p: Vector3, passi: int, giu: Vector3) -> void:
	for i in passi:
		var q := p + giu + Vector3(r.randf_range(-0.09, 0.09), 0, 0)
		pa(pietra, p, q, 0.014, 0.010, 3, SCURO * 0.6)
		p = q


## lo zoccolo di una tomba: due gradoni sconnessi, muschio e ceri spenti
func zoccolo(lx: float, lz: float) -> void:
	for i in 3:      # il gradone basso e' in tre pietre
		pz(muri, Vector3((i - 1) * lx * 0.335, 0.075, 0), Vector3(lx * 0.33, 0.17 + r.randf_range(-0.03, 0.03), lz * r.randf_range(0.94, 1.03)), CONCIO * r.randf_range(0.62, 0.82), Vector3(r.randf_range(-2, 2), r.randf_range(-3, 3), r.randf_range(-3, 3)), 0.035)
	pz(muri, Vector3(0, 0.22, -0.03), Vector3(lx * 0.80, 0.15, lz * 0.58), CONCIO * 0.88, Vector3(0, r.randf_range(-2, 2), 0), 0.035)
	muschio(Vector3(lx * 0.30, 0.16, lz * 0.30), 0.13)
	muschio(Vector3(-lx * 0.34, 0.14, -lz * 0.28), 0.12, 2)


func ceri_spenti(p: Vector3, n := 3) -> void:
	for i in n:
		cero(p + Vector3(i * 0.10 - 0.1, 0, r.randf_range(-0.05, 0.05)), r.randf_range(0.07, 0.20), false, 0.9)


func fiori_morti(p: Vector3) -> void:
	for i in 6:
		var e := p + Vector3(r.randf_range(-0.16, 0.16), 0.03, r.randf_range(0.16, 0.30))
		pa(stoffa, p, e, 0.008, 0.007, 3, ALGA * 1.3)
		pa(stoffa, e, e + Vector3(r.randf_range(-0.02, 0.02), 0.015, 0.06), 0.038, 0.012, 5, VINO * r.randf_range(0.7, 1.2))
	pa(stoffa, p + Vector3(0, 0.02, 0.02), p + Vector3(0, 0.025, 0.08), 0.035, 0.035, 5, TELO)


func rosa(p: Vector3, ra: float, z: float, c: Color) -> void:      # il cerchio della croce celtica, a pezzi curvi
	const N := 12
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		pa(pietra, p + Vector3(cos(a) * ra, sin(a) * ra, z), p + Vector3(cos(b) * ra, sin(b) * ra, z), 0.050, 0.050, 5, c)


## una figura ammantata e china, col volto nascosto
func dolente(p: Vector3, s: float, c: Color) -> void:
	var era := qui
	qui = qui * Transform3D(Basis.from_scale(Vector3.ONE * s), p)
	veste(pietra, Vector3.ZERO, [Vector2(0.25, 0), Vector2(0.21, 0.25), Vector2(0.15, 0.50), Vector2(0.17, 0.66), Vector2(0.07, 0.78)], 7, 0.16, c, 0.75)
	qui = qui * Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.74, 0.03))
	veste(pietra, Vector3.ZERO, [Vector2(0.10, -0.02), Vector2(0.125, 0.10), Vector2(0.09, 0.22), Vector2(0.01, 0.30)], 6, 0.05, c * 1.12, 1.0)
	disco_su(Vector3(0, 0.10, 0.118), 0.062, SCURO * 0.4)
	qui = era * Transform3D(Basis.from_scale(Vector3.ONE * s), p)
	for e: float in [-1.0, 1.0]:
		catena(pietra, [Vector3(e * 0.15, 0.62, 0.02), Vector3(e * 0.17, 0.42, 0.13), Vector3(e * 0.02, 0.50, 0.20)], 0.055, 0.035, 5, c * 1.1)
	qui = era


func disco_su(p: Vector3, ra: float, c: Color) -> void:      # un buco scuro rivolto in avanti
	var q := PackedVector3Array()
	for i in 7:
		q.append(p + Vector3(cos(TAU * i / 7.0) * ra * 0.8, sin(TAU * i / 7.0) * ra, 0))
	pietra.t = qui
	pietra.faccia(q, p - Vector3.BACK, Vector3.RIGHT, c)
	pietra.t = Transform3D.IDENTITY


func rete_di(p: Vector3, l: Vector3, n: int, c: Color) -> void:      # maglie di catena che pendono fra due punti
	for i in n:
		var u0 := float(i) / n
		var u1 := (i + 0.85) / n
		var s := 0.020 if i % 2 == 0 else 0.012
		pa(ferro, p + l * u0 - Vector3(0, sin(u0 * PI) * 0.10, 0), p + l * u1 - Vector3(0, sin(u1 * PI) * 0.10, 0), s, s, 4, c)


# ------------------------------------------------------------------ il cimitero
func f_lapide() -> void:
	zoccolo(1.16, 0.86)
	qui = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.10, 0.03), 0, [0.03, -0.12, 0.02, 0.10, -0.03][variante - 1])), Vector3(0, 0.27, -0.05))
	var c := CONCIO * r.randf_range(0.92, 1.08)
	match variante:
		1:      # la stele ad arco acuto: teschio alato e scritta
			lastrone(pietra, acuto(0.42, 0.78, 0.46), 0, 0.22, c)
			cordone(pietra, 0, 0.115, 0.34, 0.06, 0.76, 0.36, 0.030, c * 1.25)
			teschio_piatto(Vector3(0, 0.84, 0.12), 0.85, true)
			scritta(0.58, 0.115, 0.44, 4)
		2:      # la lancetta alta, col pinnacolo e la piangente nella nicchia
			lastrone(pietra, acuto(0.40, 1.02, 0.52), 0, 0.26, c * 0.96)
			pannello(pietra, 0, 0.134, 0.24, 0.16, 0.78, 0.34, SCURO * 0.7)
			cordone(pietra, 0, 0.14, 0.27, 0.12, 0.78, 0.40, 0.040, c * 1.28)
			pz(pietra, Vector3(0, 0.12, 0.20), Vector3(0.56, 0.09, 0.20), c * 1.1)
			dolente(Vector3(0, 0.16, 0.20), 0.92, c * 1.15)
			pa(pietra, Vector3(0, 1.50, 0), Vector3(0, 1.62, 0), 0.07, 0.10, 5, c)
			pa(pietra, Vector3(0, 1.62, 0), Vector3(0, 1.92, 0), 0.10, 0.008, 5, c * 1.1)
		3:      # spalle larghe, urna velata in cima
			lastrone(pietra, PackedVector2Array([Vector2(-0.44, 0), Vector2(-0.47, 0.84), Vector2(-0.30, 1.0), Vector2(0.30, 1.0), Vector2(0.47, 0.84), Vector2(0.44, 0)]), 0, 0.26, c)
			pz(pietra, Vector3(0, 1.03, 0), Vector3(0.74, 0.09, 0.32), c * 1.2)
			tn(pietra, Vector3(0, 1.07, 0), [Vector2(0.09, 0), Vector2(0.05, 0.05), Vector2(0.15, 0.22), Vector2(0.16, 0.30), Vector2(0.10, 0.36), Vector2(0.03, 0.46), Vector2(0.001, 0.52)], 8, c * 1.1)
			veste(pietra, Vector3(0.03, 1.14, 0), [Vector2(0.21, 0), Vector2(0.18, 0.22), Vector2(0.12, 0.32), Vector2(0.02, 0.37)], 7, 0.14, c * 1.22, 1.0, 0.14)
			for e: float in [-1.0, 1.0]:      # due torce rovesciate: la vita spenta
				pa(pietra, Vector3(e * 0.33, 0.80, 0.145), Vector3(e * 0.33, 0.26, 0.145), 0.045, 0.026, 5, c * 1.2)
				pa(pietra, Vector3(e * 0.33, 0.26, 0.145), Vector3(e * 0.33, 0.12, 0.15), 0.055, 0.006, 5, c * 0.9)
			scritta(0.70, 0.135, 0.40, 5)
		4:      # rotonda e storta, mangiata, colla clessidra e le ossa
			var q := PackedVector2Array([Vector2(-0.43, 0)])
			for i in 9:
				var a := PI - PI * i / 8.0
				q.append(Vector2(cos(a) * 0.43, 0.76 + sin(a) * 0.40))
			q.append(Vector2(0.43, 0))
			lastrone(pietra, q, 0, 0.20, c * 0.9)
			teschio_piatto(Vector3(0, 0.88, 0.11), 0.95, false)
			osso_piatto(Vector3(-0.20, 0.52, 0.115), Vector3(0.20, 0.70, 0.115), c)
			osso_piatto(Vector3(0.20, 0.52, 0.12), Vector3(-0.20, 0.70, 0.12), c)
			scritta(0.40, 0.105, 0.46, 3)
			crepa(Vector3(-0.30, 1.06, 0.105), 5, Vector3(0.06, -0.17, 0))
		_:      # la croce trilobata su una stele stretta
			lastrone(pietra, PackedVector2Array([Vector2(-0.36, 0), Vector2(-0.28, 1.02), Vector2(0.28, 1.02), Vector2(0.36, 0)]), 0, 0.26, c)
			pz(pietra, Vector3(0, 1.06, 0), Vector3(0.68, 0.10, 0.34), c * 1.18)
			cordone(pietra, 0, 0.135, 0.20, 0.10, 0.62, 0.24, 0.026, c * 1.25)
			scritta(0.56, 0.135, 0.26, 4)
			crocetta(pietra, Vector3(0, 1.10, 0), 0.86, 0.30, 0.075, c * 1.08)
	if variante != 4:
		crepa(Vector3(r.randf_range(0.1, 0.25), 0.5, 0.14), 3, Vector3(0.03, -0.14, 0))
	muschio(Vector3(-0.22, 0.04, 0.12), 0.13)
	var davanti := qui      # il retro: nel mondo sono girate a caso, e di spalle non devono essere lisce
	qui = davanti * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var zz := [0.115, 0.135, 0.135, 0.105, 0.135][variante - 1] as float
	cordone(pietra, 0, zz, 0.27 if variante != 5 else 0.19, 0.08, 0.56, 0.28, 0.026, c * 1.22, 3)
	if variante in [1, 5]:
		crocetta_incisa(Vector3(0, 0.46, zz))
	elif variante == 3:
		teschio_piatto(Vector3(0, 0.50, zz), 0.8, false)
	crepa(Vector3(-0.2, 0.72, zz + 0.005), 4, Vector3(0.05, -0.14, 0))
	muschio(Vector3(0.16, 0.04, zz + 0.02), 0.15)
	qui = Transform3D.IDENTITY
	if variante in [2, 4]:      # e l'edera se l'e' presa
		edera(Vector3(0.05, 0.22, -0.20), Vector3.FORWARD, 0.85, 0.36)
	if variante % 2 == 1:
		ceri_spenti(Vector3(-0.30, 0.15, 0.32))
	else:
		fiori_morti(Vector3(0.10, 0.17, 0.16))
	if variante == 1:
		teschio(Vector3(0.36, 0.26, 0.30), -0.4, 0.80)


## croce di pietra coi capi a giglio
func crocetta(f: RefCounted, p: Vector3, h: float, br: float, sp: float, c: Color) -> void:
	var ce := p + Vector3(0, h * 0.62, 0)
	pa(f, p, p + Vector3(0, h * 0.93, 0), sp * 1.15, sp * 0.85, 4, c)
	pa(f, ce - Vector3(br * 0.92, 0, 0), ce + Vector3(br * 0.92, 0, 0), sp * 0.9, sp * 0.9, 4, c)
	for d: Vector3 in [Vector3.UP * h * 0.36, Vector3.RIGHT * br * 0.90, Vector3.LEFT * br * 0.90]:
		var q := ce + d
		var n := d.normalized()
		pa(f, q - n * 0.02, q + n * sp * 1.0, sp * 0.8, sp * 1.55, 5, c * 1.1)
		pa(f, q + n * sp * 1.0, q + n * sp * 2.2, sp * 1.55, 0.01, 5, c * 1.1)


func teschio_piatto(p: Vector3, s: float, ali: bool) -> void:      # a rilievo sulla lapide
	var c := CONCIO * 1.35
	pa(pietra, p - Vector3(0, 0, 0.04), p + Vector3(0, 0, 0.055 * s), 0.135 * s, 0.105 * s, 7, c)
	pz(pietra, p + Vector3(0, -0.135 * s, 0.01), Vector3(0.13 * s, 0.10 * s, 0.07 * s), c * 0.9)
	for e: float in [-1.0, 1.0]:
		pa(pietra, p + Vector3(e * 0.048 * s, 0.0, 0.03 * s), p + Vector3(e * 0.048 * s, 0, 0.060 * s), 0.034 * s, 0.032 * s, 5, SCURO * 0.4)
		if ali:
			for i in 4:
				var a := p + Vector3(e * (0.12 + i * 0.012), 0.05 - i * 0.045, 0.0)
				pa(pietra, a, a + Vector3(e * (0.22 - i * 0.035), 0.10 - i * 0.055, 0.01), 0.036, 0.012, 4, c * (1.0 - i * 0.07))
	pz(pietra, p + Vector3(0, -0.055 * s, 0.058 * s), Vector3(0.022, 0.035, 0.012), SCURO * 0.4, Vector3.ZERO, 0.0)


func osso_piatto(a: Vector3, b: Vector3, c: Color) -> void:
	pa(pietra, a, b, 0.024, 0.024, 4, c * 1.25)
	for p: Vector3 in [a, b]:
		pa(pietra, p - Vector3(0, 0.03, 0), p + Vector3(0, 0.03, 0), 0.034, 0.034, 5, c * 1.25)


func f_lapide_spezzata() -> void:
	zoccolo(1.20, 0.88)
	var c := CONCIO * r.randf_range(0.88, 1.02)
	var al := [0.62, 0.50, 0.74][variante - 1] as float
	qui = Transform3D(Basis(Vector3.BACK, [0.09, -0.06, 0.04][variante - 1]), Vector3(0, 0.27, -0.05))
	# il moncone, con la rottura a denti
	lastrone(pietra, PackedVector2Array([Vector2(-0.42, 0), Vector2(-0.42, al), Vector2(-0.18, al * 0.86), Vector2(0.08, al * 0.80), Vector2(0.42, al * 0.55), Vector2(0.42, 0)]), 0, 0.22, c)
	pa(pietra, Vector3(-0.32, al * 0.82, 0), Vector3(-0.35, al * 1.22, 0.01), 0.10, 0.02, 4, c * 1.1)
	pa(pietra, Vector3(-0.10, al * 0.74, 0), Vector3(-0.08, al * 1.02, 0), 0.09, 0.02, 4, c)
	scritta(al * 0.52, 0.115, 0.42, 3)
	crepa(Vector3(0.05, al * 0.78, 0.115), 3, Vector3(0.05, -0.13, 0))
	muschio(Vector3(-0.2, 0.03, 0.13), 0.13)
	# la testa della lapide, caduta davanti di traverso
	qui = Transform3D(Basis.from_euler(Vector3(-1.36, [0.5, -0.6, 0.2][variante - 1], 0.10)), Vector3([0.25, -0.25, 0.1][variante - 1], 0.12, 0.98))
	lastrone(pietra, acuto(0.40, 0.12, 0.44), 0, 0.20, c * 1.06)
	cordone(pietra, 0, 0.105, 0.31, 0.04, 0.12, 0.34, 0.028, c * 1.25)
	teschio_piatto(Vector3(0, 0.20, 0.11), 0.80, false)
	qui = Transform3D.IDENTITY
	sassi(6, 0.45, 0.85, 0.12)
	if variante == 2:
		corvo(Vector3(-0.33, 0.27 + al * 1.16, -0.05), r.randf_range(-0.6, 0.6))
	if variante == 3:
		mano(pietra, Vector3(-0.42, 0.02, 0.62), Vector3(0.1, 1, 0.15).normalized(), OSSO * 0.8, 1.7)


func f_croce() -> void:
	if variante in [1, 5]:      # celtica, di pietra
		zoccolo(1.14, 1.0)
		var c := CONCIO * r.randf_range(0.95, 1.08)
		qui = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.05, 0.05), 0, 0.09 if variante == 5 else -0.05)), Vector3(0, 0.28, 0))
		pz(pietra, Vector3(0, 0.12, 0), Vector3(0.42, 0.26, 0.34), c * 0.85)
		for i in 4:
			pz(pietra, Vector3(0, 0.40 + i * 0.33, 0), Vector3(0.23 - i * 0.012, 0.325, 0.21), c * r.randf_range(0.92, 1.10), Vector3(0, r.randf_range(-1.5, 1.5), 0), 0.025)
			for e: float in [-1.0, 1.0]:      # l'intreccio inciso
				pa(pietra, Vector3(-0.07 * e, 0.27 + i * 0.33, 0.112), Vector3(0.07 * e, 0.53 + i * 0.33, 0.112), 0.013, 0.013, 3, SCURO)
		for e: float in [-1.0, 1.0]:
			pz(pietra, Vector3(e * 0.31, 1.22, 0), Vector3(0.40, 0.22, 0.20), c * 1.04)
			pz(pietra, Vector3(e * 0.53, 1.22, 0), Vector3(0.10, 0.29, 0.23), c * 1.18)
		pz(pietra, Vector3(0, 1.62, 0), Vector3(0.31, 0.10, 0.24), c * 1.18)
		rosa(Vector3(0, 1.22, 0), 0.32, 0.05, c * 1.12)
		rosa(Vector3(0, 1.22, 0), 0.32, -0.05, c * 0.9)
		if variante == 5:
			teschio_piatto(Vector3(0, 1.22, 0.115), 0.85, false)
		else:
			pa(pietra, Vector3(0, 1.22, 0.08), Vector3(0, 1.22, 0.15), 0.085, 0.03, 6, c * 1.25)
		muschio(Vector3(0.1, 0.26, 0.12), 0.12)
		qui = Transform3D.IDENTITY
		ceri_spenti(Vector3(0.30, 0.15, 0.34))
		return
	if variante == 3:      # di ferro battuto, su un masso
		muri.roccia(Vector3(0, 0.14, 0), Vector3(0.55, 0.30, 0.48), _v(CONCIO * 0.8, 0.1))
		pz(muri, Vector3(0, 0.36, 0), Vector3(0.40, 0.20, 0.34), CONCIO * 0.9)
		var f := RUGGINE.lerp(FERRO, 0.55)
		qui = Transform3D(Basis(Vector3.BACK, -0.06), Vector3(0, 0.40, 0))
		pa(ferro, Vector3.ZERO, Vector3(0, 1.50, 0), 0.048, 0.036, 5, f)
		for e: float in [-1.0, 1.0]:
			pa(ferro, Vector3(0, 1.10, 0), Vector3(e * 0.44, 1.10, 0), 0.036, 0.032, 5, f)
			lancia_verso(Vector3(e * 0.44, 1.10, 0), Vector3(e, 0, 0), f)
			catena(ferro, [Vector3(e * 0.03, 0.62, 0), Vector3(e * 0.22, 0.66, 0), Vector3(e * 0.28, 0.82, 0), Vector3(e * 0.17, 0.92, 0), Vector3(e * 0.10, 0.82, 0)], 0.022, 0.014, 4, f)      # i riccioli
			catena(ferro, [Vector3(e * 0.03, 1.36, 0), Vector3(e * 0.16, 1.36, 0), Vector3(e * 0.24, 1.26, 0), Vector3(e * 0.25, 1.13, 0)], 0.018, 0.014, 4, f)
		lancia_verso(Vector3(0, 1.50, 0), Vector3.UP, f)
		pa(ferro, Vector3(0, 1.10, 0.02), Vector3(0, 1.10, 0.07), 0.085, 0.05, 6, f * 1.2)
		rete_di(Vector3(-0.38, 1.08, 0.03), Vector3(0.56, -0.40, 0.03), 9, f * 1.3)
		qui = Transform3D.IDENTITY
		muschio(Vector3(0.15, 0.30, 0.22), 0.13)
		return
	# due travi legate: la croce di chi non aveva i soldi per la pietra
	var l := LEGNO * r.randf_range(0.75, 0.95)
	sassi(9, 0.16, 0.42, 0.17)
	qui = Transform3D(Basis.from_euler(Vector3(0.05, 0, 0.11 if variante == 2 else -0.08)), Vector3.ZERO)
	catena(legno, [Vector3(0, -0.1, 0), Vector3(0.02, 0.75, 0), Vector3(-0.01, 1.40, 0.01), Vector3(0.02, 2.02, 0)], 0.105, 0.080, 6, l)
	catena(legno, [Vector3(-0.60, 1.38, 0.10), Vector3(-0.05, 1.46, 0.11), Vector3(0.62, 1.43, 0.09)], 0.075, 0.062, 6, l * 1.15)
	for i in 3:
		pa(stoffa, Vector3(-0.13 + i * 0.03, 1.33, 0.15), Vector3(0.10 + i * 0.03, 1.55, 0.15), 0.022, 0.022, 4, CORDA)
		pa(stoffa, Vector3(0.13 - i * 0.03, 1.33, 0.16), Vector3(-0.10 - i * 0.03, 1.55, 0.16), 0.022, 0.022, 4, CORDA * 0.85)
	if variante == 2:      # il sudario strappato sulle braccia
		sudario(Vector3(-0.52, 1.46, 0.18), Vector3(0.50, 1.50, 0.18), 0.85, Vector3.BACK)
	else:      # la corona di spine e l'elmo di chi c'e' sotto
		for i in 9:
			var a := TAU * i / 9.0
			var b := TAU * (i + 1) / 9.0
			pa(ferro, Vector3(cos(a) * 0.19, 1.45 + sin(a) * 0.19, 0.20), Vector3(cos(b) * 0.19, 1.45 + sin(b) * 0.19, 0.20), 0.020, 0.020, 4, RUGGINE)
			pa(ferro, Vector3(cos(a) * 0.19, 1.45 + sin(a) * 0.19, 0.20), Vector3(cos(a + 0.2) * 0.29, 1.45 + sin(a + 0.2) * 0.29, 0.23), 0.014, 0.002, 3, RUGGINE)
		tn(ferro, Vector3(0.02, 1.96, 0), [Vector2(0.19, 0), Vector2(0.17, 0.14), Vector2(0.09, 0.24), Vector2(0.001, 0.29)], 7, FERRO * 1.6)
	qui = Transform3D.IDENTITY
	fiori_morti(Vector3(0.05, 0.10, 0.36))


func lancia_verso(p: Vector3, d: Vector3, c: Color) -> void:
	pa(ferro, p, p + d * 0.05, 0.032, 0.075, 4, c)
	pa(ferro, p + d * 0.05, p + d * 0.20, 0.075, 0.004, 4, c)


## la terra smossa: un colmo allungato, a zolle
func terra_smossa(p: Vector3, lx: float, lz: float, h: float, nu := 7, nv := 11) -> void:
	telo(func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * 2.0
		var b := (v - 0.5) * 2.0
		var d := minf(1.0, sqrt(a * a + b * b * 0.9))
		var q := no.get_noise_2d(a * 9.0 + p.x, b * 14.0 + p.z)
		var k := 1.0 - 0.18 * absf(a * b)
		return p + Vector3(a * lx * k + q * 0.05, h * (1.0 - pow(d, 2.4)) * (1.0 + q * 0.5) - 0.02, b * lz * k + q * 0.07), nu, nv, TERRA, 0.0, 0.16)


func f_tumulo() -> void:
	terra_smossa(Vector3.ZERO, 0.86, 1.48, 0.40)
	for i in 13:      # i sassi tutt'intorno
		var a := TAU * i / 13.0 + r.randf_range(-0.1, 0.1)
		var s := r.randf_range(0.11, 0.21)
		if absf(sin(a)) > 0.96 and sin(a) < 0:
			continue
		muri.roccia(Vector3(cos(a) * 0.80, s * 0.4, sin(a) * 1.42), Vector3(s, s * 0.75, s), _v(CONCIO, 0.18))
	# alla testa: croce di assi, col rosario
	qui = Transform3D(Basis.from_euler(Vector3(-0.08, 0, [0.10, -0.12, 0.05, -0.06][variante - 1])), Vector3(0, 0.0, -1.34))
	pz(legno, Vector3(0, 0.70, 0), Vector3(0.15, 1.42, 0.07), LEGNO * 0.9, Vector3(0, 0, 1.5))
	pz(legno, Vector3(0, 1.02, 0.06), Vector3(0.74, 0.13, 0.06), LEGNO * 1.1, Vector3(0, 0, r.randf_range(-7, 7)))
	for q: Vector2 in [Vector2(-0.03, 1.05), Vector2(0.03, 0.99)]:
		pa(ferro, Vector3(q.x, q.y, 0.08), Vector3(q.x, q.y, 0.12), 0.024, 0.018, 4, RUGGINE)
	catena(ferro, [Vector3(-0.28, 1.10, 0.10), Vector3(-0.16, 0.74, 0.12), Vector3(-0.05, 0.60, 0.12), Vector3(0.10, 0.76, 0.12), Vector3(0.24, 1.08, 0.10)], 0.012, 0.012, 3, OSSO * 0.5)
	qui = Transform3D.IDENTITY
	# il lume (la luce della scena e' li')
	pz(muri, Vector3(0.40, 0.36, -0.70), Vector3(0.30, 0.09, 0.26), CONCIO * 0.8, Vector3(3, 20, -4))
	for i in 3:
		cero(Vector3(0.33 + i * 0.075, 0.40, -0.70 + (i % 2) * 0.08), [0.22, 0.12, 0.16][i], i != 1)
	match variante:
		2:      # qualcuno, li' sotto, non era morto
			mano(pietra, Vector3(-0.15, 0.32, 0.25), Vector3(0.12, 1, 0.2).normalized(), OSSO * 0.85, 2.0)
			pa(stoffa, Vector3(-0.15, 0.22, 0.24), Vector3(-0.145, 0.42, 0.27), 0.085, 0.080, 6, TELO * 0.8)
		3:
			pa(legno, Vector3(0.28, 0.10, 0.62), Vector3(0.62, 1.28, 0.86), 0.026, 0.022, 5, LEGNO * 1.3)
			pz(ferro, Vector3(0.24, 0.28, 0.58), Vector3(0.24, 0.32, 0.03), FERRO * 1.5, Vector3(12, 0, -16))
		4:
			teschio(Vector3(-0.18, 0.44, 0.40), 0.3, 0.95)
			osso(Vector3(-0.40, 0.36, 0.62), Vector3(0.04, 0.36, 0.70))
			osso(Vector3(-0.30, 0.38, 0.78), Vector3(0.02, 0.38, 0.56))
		_:
			fiori_morti(Vector3(-0.08, 0.42, 0.10))


func f_tomba_aperta() -> void:
	stoffa.faccia(PackedVector3Array([Vector3(-0.60, 0.035, -1.18), Vector3(0.60, 0.035, -1.18), Vector3(0.60, 0.035, 1.18), Vector3(-0.60, 0.035, 1.18)]), Vector3(0, -1, 0), Vector3.RIGHT, Color(0.006, 0.005, 0.007))
	for i in 26:      # l'orlo: zolle bagnate che ci cadono dentro
		var a := TAU * i / 26.0
		var q := Vector3(signf(cos(a)) * 0.66 * pow(absf(cos(a)), 0.4), 0.05, signf(sin(a)) * 1.24 * pow(absf(sin(a)), 0.4))
		var s := r.randf_range(0.12, 0.22)
		stoffa.roccia(q + Vector3(r.randf_range(-0.03, 0.05), 0, r.randf_range(-0.05, 0.05)), Vector3(s, s * 0.65, s), _v(TERRA * 0.85, 0.2))
	terra_smossa(Vector3(0.98, 0, 0.25), 0.36, 1.05, 0.42, 5, 8)
	# la bara, col fondo nel buio
	qui = Transform3D(Basis(Vector3.UP, r.randf_range(-0.06, 0.06)), Vector3(-0.02, 0.0, 0.0))
	var sag: Array[Vector2] = [Vector2(-0.20, -0.96), Vector2(0.20, -0.96), Vector2(0.40, -0.44), Vector2(0.24, 0.98), Vector2(-0.24, 0.98), Vector2(-0.40, -0.44)]
	for i in 6:
		var a := sag[i]
		var b := sag[(i + 1) % 6]
		var m := (a + b) * 0.5
		pz(legno, Vector3(m.x, 0.10, m.y), Vector3(a.distance_to(b) + 0.03, 0.16, 0.045), LEGNO * r.randf_range(0.75, 1.0), Vector3(0, -rad_to_deg((b - a).angle()), 0))
	if variante != 3:      # chi ci dorme
		teschio(Vector3(0, 0.11, -0.68), 0.0, 0.85)
		pa(pietra, Vector3(0, 0.07, -0.50), Vector3(0, 0.07, 0.12), 0.030, 0.034, 5, OSSO * 0.7)
		for i in 5:
			for e: float in [-1.0, 1.0]:
				catena(pietra, [Vector3(0, 0.09, -0.42 + i * 0.085), Vector3(e * (0.17 - i * 0.012), 0.13, -0.40 + i * 0.085), Vector3(e * 0.13, 0.06, -0.37 + i * 0.085)], 0.020, 0.012, 3, OSSO * 0.8)
		for e: float in [-1.0, 1.0]:
			osso(Vector3(e * 0.08, 0.07, 0.20), Vector3(e * 0.10, 0.07, 0.58))
			osso(Vector3(e * 0.10, 0.07, 0.62), Vector3(e * 0.08, 0.07, 0.92), 0.9)
			osso(Vector3(e * 0.22, 0.09, -0.44), Vector3(e * 0.24, 0.08, -0.12), 0.8)
	else:      # vuota: il fondo graffiato da dentro
		assi(Vector3(0, 0.05, 0.2), Vector3(0.46, 0.03, 1.4), 4, LEGNO * 0.5, false)
		for i in 7:
			pa(legno, Vector3(-0.15 + i * 0.05, 0.072, -0.30), Vector3(-0.17 + i * 0.055, 0.072, 0.12), 0.007, 0.004, 3, LEGNO * 1.9)
	qui = Transform3D(Basis.from_euler(Vector3(0.05, 0.42, 0.42)), Vector3(-0.70, 0.36, 0.30))      # il coperchio scaraventato di lato
	assi(Vector3.ZERO, Vector3(0.50, 0.05, 1.70), 4, LEGNO * 1.05, false)
	for z: float in [-0.55, 0.55]:
		pz(legno, Vector3(0, 0.045, z), Vector3(0.50, 0.04, 0.11), LEGNO * 0.8)
	pa(ferro, Vector3(0, 0.06, -0.36), Vector3(0, 0.06, 0.20), 0.026, 0.026, 4, FERRO)
	pa(ferro, Vector3(-0.14, 0.06, -0.18), Vector3(0.14, 0.06, -0.18), 0.026, 0.026, 4, FERRO)
	qui = Transform3D(Basis.from_euler(Vector3(-0.10, 0, 0.09)), Vector3(0, 0, -1.48))      # la lapide a capo
	lastrone(pietra, acuto(0.34, 0.62, 0.36), 0, 0.17, CONCIO * 0.95)
	cordone(pietra, 0, 0.09, 0.27, 0.10, 0.60, 0.28, 0.022, CONCIO * 1.2)
	crocetta_incisa(Vector3(0, 0.62, 0.09))
	qui = Transform3D.IDENTITY
	pa(legno, Vector3(1.02, 0.30, -0.55), Vector3(1.24, 1.38, -0.78), 0.027, 0.023, 5, LEGNO * 1.35)
	pz(legno, Vector3(1.245, 1.40, -0.785), Vector3(0.17, 0.035, 0.035), LEGNO * 1.3)
	pz(ferro, Vector3(0.98, 0.26, -0.51), Vector3(0.24, 0.32, 0.03), FERRO * 1.6, Vector3(-12, 0, -11))
	if variante == 2:
		mano(pietra, Vector3(-0.50, 0.12, 0.70), Vector3(-0.8, 0.35, 0.1).normalized(), OSSO * 0.9, 1.9)


func crocetta_incisa(p: Vector3) -> void:
	pz(pietra, p, Vector3(0.05, 0.36, 0.02), SCURO * 0.7, Vector3.ZERO, 0.0)
	pz(pietra, p + Vector3(0, 0.07, 0.001), Vector3(0.22, 0.05, 0.02), SCURO * 0.7, Vector3.ZERO, 0.0)


func f_lastra() -> void:      # una pietra tombale a filo di terra, in pezzi
	var c := CONCIO * r.randf_range(0.8, 1.0)
	var m := Vector2(r.randf_range(-0.06, 0.06), r.randf_range(-0.06, 0.06))
	var q: Array[Vector2] = [Vector2(-0.36, -0.32), Vector2(0.02, -0.34), Vector2(0.36, -0.30), Vector2(0.38, 0.05), Vector2(0.33, 0.32), Vector2(-0.05, 0.33), Vector2(-0.35, 0.29), Vector2(-0.38, 0.0)]
	for i in 4:
		var p := PackedVector2Array()
		for w: Vector2 in [m, q[i * 2], q[(i * 2 + 1) % 8], q[(i * 2 + 2) % 8]]:
			p.append(w.lerp((m + q[i * 2] + q[(i * 2 + 1) % 8] + q[(i * 2 + 2) % 8]) * 0.25, 0.045))
		muri.prisma(p, -0.05, r.randf_range(0.075, 0.135), 0.022, _v(c, 0.10), Vector3.RIGHT, Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05)))
	muschio(Vector3(m.x, 0.07, m.y), 0.09)
	pa(ferro, Vector3(0.17, 0.13, 0.14), Vector3(0.17, 0.13, 0.22), 0.045, 0.045, 6, RUGGINE)


func f_sarcofago() -> void:
	var c := CONCIO * r.randf_range(0.92, 1.04)
	for i in 4:      # lo zoccolo a blocchi
		for e: float in [-1.0, 1.0]:
			pz(muri, Vector3(e * 0.40, 0.08, -1.02 + i * 0.68), Vector3(0.80, 0.18, 0.66), CONCIO * r.randf_range(0.62, 0.82), Vector3(0, r.randf_range(-1.5, 1.5), r.randf_range(-1.5, 1.5)), 0.04)
	pz(pietra, Vector3(0, 0.44, 0), Vector3(1.10, 0.58, 2.22), c * 0.75)
	pz(pietra, Vector3(0, 0.20, 0), Vector3(1.24, 0.10, 2.36), c * 1.05)
	for e: float in [-1.0, 1.0]:      # le nicchie, coi piangenti
		qui = Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3.ZERO)
		for i in 4:
			var x := -0.81 + i * 0.54
			pannello(pietra, x, 0.558, 0.19, 0.25, 0.46, 0.20, SCURO * 0.8)
			cordone(pietra, x, 0.565, 0.21, 0.24, 0.46, 0.22, 0.026, c * 1.3, 3)
			veste(pietra, Vector3(x, 0.25, 0.575), [Vector2(0.085, 0), Vector2(0.055, 0.18), Vector2(0.05, 0.26), Vector2(0.01, 0.34)], 4, 0.12, c * 1.05, 0.6)
	for e: float in [0.0, PI]:
		qui = Transform3D(Basis(Vector3.UP, e), Vector3.ZERO)
		cordone(pietra, 0, 1.118, 0.30, 0.24, 0.44, 0.24, 0.030, c * 1.3, 3)
		teschio_piatto(Vector3(0, 0.48, 1.12), 0.95, false)
	qui = Transform3D.IDENTITY
	pz(pietra, Vector3(0, 0.735, 0), Vector3(0.88, 0.02, 1.98), SCURO * 0.25)      # dentro e' buio
	qui = Transform3D(Basis(Vector3.UP, [0.0, 0.17, -0.05][variante - 1]), Vector3([0.0, 0.24, 0.0][variante - 1], 0.74, [0.0, 0.10, 0.0][variante - 1])) * Transform3D(Basis(Vector3.BACK, -0.05 if variante == 2 else 0.0), Vector3.ZERO)
	pz(pietra, Vector3(0, 0.06, 0), Vector3(1.24, 0.13, 2.36), c * 0.86, Vector3.ZERO, 0.045)
	if variante == 3:      # il coperchio a spioventi, con la croce e i costoloni
		for i in 5:
			for e: float in [-1.0, 1.0]:
				pz(pietra, Vector3(e * 0.27, 0.235, -0.90 + i * 0.45), Vector3(0.60, 0.07, 0.43), c * r.randf_range(0.92, 1.12), Vector3(0, 0, -e * 30.0))
		pa(pietra, Vector3(0, 0.40, -1.12), Vector3(0, 0.40, 1.12), 0.06, 0.06, 5, c * 1.25)
		pa(pietra, Vector3(-0.42, 0.21, -0.45), Vector3(0, 0.42, -0.45), 0.05, 0.05, 5, c * 1.25)
		pa(pietra, Vector3(0.42, 0.21, -0.45), Vector3(0, 0.42, -0.45), 0.05, 0.05, 5, c * 1.25)
	else:      # il morto di pietra disteso, le mani giunte
		var era := qui
		pz(pietra, Vector3(0, 0.16, -0.86), Vector3(0.50, 0.10, 0.32), c * 1.05, Vector3.ZERO, 0.04)
		qui = era * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.22, 0.98))      # in piedi verso -Z: poi lo si corica
		qui = era * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.22, 0.98))
		veste(pietra, Vector3.ZERO, [Vector2(0.23, 0), Vector2(0.25, 0.12), Vector2(0.22, 0.60), Vector2(0.24, 1.10), Vector2(0.27, 1.46), Vector2(0.10, 1.62)], 8, 0.13, c * 1.12, 0.62)
		qui = era
		pa(pietra, Vector3(0, 0.30, -0.70), Vector3(0, 0.30, -0.98), 0.115, 0.10, 7, c * 1.2)
		pa(pietra, Vector3(0, 0.36, -0.82), Vector3(0, 0.435, -0.84), 0.075, 0.045, 5, c * 1.25)
		for e: float in [-1.0, 1.0]:
			catena(pietra, [Vector3(e * 0.25, 0.28, -0.52), Vector3(e * 0.24, 0.33, -0.18), Vector3(e * 0.03, 0.42, -0.34)], 0.065, 0.045, 5, c * 1.15)
		pa(pietra, Vector3(0, 0.40, -0.30), Vector3(0, 0.53, -0.44), 0.055, 0.015, 5, c * 1.3)
		pa(pietra, Vector3(0, 0.36, 0.0), Vector3(0, 0.37, 0.92), 0.035, 0.012, 4, c * 1.3)      # la spada sul petto
		pa(pietra, Vector3(-0.13, 0.365, 0.02), Vector3(0.13, 0.365, 0.02), 0.026, 0.026, 4, c * 1.3)
	qui = Transform3D.IDENTITY
	if variante == 2:
		mano(pietra, Vector3(-0.44, 0.76, 0.25), Vector3(-0.75, 0.25, 0.1).normalized(), OSSO * 0.9, 1.8)
	muschio(Vector3(0.45, 0.20, 1.05), 0.17, 4)
	muschio(Vector3(-0.42, 0.88, -0.9), 0.13, 2)
	ceri_spenti(Vector3(-0.42, 0.16, 1.24), 4)
	sassi(3, 1.35, 1.5, 0.12)


func f_ometto_di_pietre() -> void:
	var y := 0.0
	var ra := 0.56
	var p := Vector3.ZERO
	for i in 7:
		var h := ra * r.randf_range(0.50, 0.66)
		muri.t = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.12, 0.12), r.randf() * TAU, r.randf_range(-0.12, 0.12))), p + Vector3(0, y + h * 0.5, 0))
		var q := PackedVector2Array()
		for k in 7:
			q.append(Vector2.from_angle(TAU * k / 7.0) * ra * r.randf_range(0.78, 1.12))
		muri.prisma(q, -h * 0.5, h * 0.52, h * 0.26, _v(CONCIO, 0.16))
		muri.t = Transform3D.IDENTITY
		y += h * 0.93
		ra *= 0.80
		p += Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05))
	if variante == 2:
		teschio(p + Vector3(0, y + 0.13, 0), r.randf_range(-0.6, 0.6), 1.05, true)
	else:
		pa(legno, p + Vector3(0.1, y * 0.55, 0.05), p + Vector3(0.26, y + 0.42, 0.10), 0.030, 0.018, 5, LEGNO)
		for i in 3:      # gli stracci di chi e' passato
			pa(stoffa, p + Vector3(0.24, y + 0.28 - i * 0.10, 0.10), p + Vector3(0.24 + r.randf_range(-0.18, 0.1), y - 0.10 - i * 0.12, 0.24), 0.022, 0.050, 3, [VINO, TELO, STOFFA][i])
	sassi(6, 0.50, 0.68, 0.13)
	muschio(Vector3(0.28, 0.30, 0.30), 0.14)


# ------------------------------------------------------------------ villaggio e strade
func f_pozzo() -> void:
	posati.append([Vector3.ZERO, 0.0, -1.0])      # ci cade una goccia (Vita)
	for y in 4:      # la canna, a conci sfalsati
		for i in 13:
			var a := TAU * (i + 0.5 * (y % 2)) / 13.0
			var ra := 1.04 - y * 0.012 + r.randf_range(-0.025, 0.035)
			pz(muri, Vector3(cos(a) * ra, 0.115 + y * 0.225, sin(a) * ra), Vector3(0.48, 0.215, 0.30), CONCIO * r.randf_range(0.70, 1.08) * (0.78 + y * 0.08), Vector3(0, 90.0 - rad_to_deg(a), r.randf_range(-2, 2)), 0.035)
	for i in 9:
		var a := TAU * i / 9.0 + 0.1
		if variante == 2 and i == 3:
			continue      # una pietra dell'orlo se n'e' andata
		pz(pietra, Vector3(cos(a) * 1.02, 0.965, sin(a) * 1.02), Vector3(0.74, 0.13, 0.44), CONCIO * r.randf_range(1.0, 1.2), Vector3(r.randf_range(-2, 2), 90.0 - rad_to_deg(a), 0), 0.04)
	disco(vetri, Vector3(0, 0.40, 0), 0.92, 12, Color(0.010, 0.016, 0.020))
	for i in 5:
		muschio(Vector3(cos(i * 1.3) * 1.18, 0.20 + (i % 2) * 0.4, sin(i * 1.3) * 1.18), 0.13, 1)
	var l := LEGNO * 0.95
	for e: float in [-1.0, 1.0]:
		catena(legno, [Vector3(e * 1.14, 0, 0), Vector3(e * 1.10, 1.2, 0.01), Vector3(e * 1.12, 2.34, 0)], 0.105, 0.085, 6, l)
		pa(legno, Vector3(e * 1.10, 1.72, 0), Vector3(e * 0.62, 2.28, 0), 0.050, 0.045, 5, l * 0.9)
		pa(legno, Vector3(e * 1.12, 2.26, -0.78), Vector3(e * 1.12, 2.26, 0.78), 0.060, 0.060, 5, l * 0.85)
		for z: float in [-1.0, 1.0]:      # i puntoni del tetto aguzzo
			pa(legno, Vector3(e * 1.12, 2.22, z * 0.80), Vector3(e * 1.12, 3.32, 0), 0.050, 0.045, 5, l * 0.8)
	for z: float in [-1.0, 1.0]:      # scandole
		for f in 6:
			var u := (f + 0.5) / 6.0
			for i in 9:
				if r.randf() < 0.05:
					continue
				var x := -1.22 + (i + 0.5 * (1 + f % 2)) * 0.262
				if absf(x) > 1.30:
					continue
				pz(legno, Vector3(x, lerpf(2.16, 3.24, u) + 0.03, z * lerpf(0.90, 0.07, u)), Vector3(0.245, 0.26, 0.032), l * r.randf_range(0.55, 0.82), Vector3(-z * 37.0, 0, r.randf_range(-3, 3)), 0.008)
	pa(ferro, Vector3(-1.28, 3.36, 0), Vector3(1.28, 3.36, 0), 0.036, 0.036, 4, FERRO)
	for i in 7:
		lancia(Vector3(-1.2 + i * 0.4, 3.34, 0), 0.34 if i % 2 == 0 else 0.22, 0.026)
	pa(legno, Vector3(-1.12, 1.50, 0), Vector3(1.12, 1.50, 0), 0.115, 0.115, 7, l * 1.15)      # il rullo con la corda e la manovella
	for i in 6:
		pa(stoffa, Vector3(-0.24 + i * 0.075, 1.50, 0), Vector3(-0.18 + i * 0.075, 1.50, 0), 0.140, 0.140, 7, CORDA * r.randf_range(0.8, 1.15))
	catena(ferro, [Vector3(1.12, 1.50, 0), Vector3(1.38, 1.50, 0), Vector3(1.40, 1.16, 0.10), Vector3(1.64, 1.15, 0.10)], 0.032, 0.028, 4, FERRO * 1.3)
	pa(stoffa, Vector3(0.05, 1.40, 0.13), Vector3(0.05, 1.02, 0.10), 0.018, 0.018, 4, CORDA)
	tn(legno, Vector3(0.05, 0.66, 0.10), [Vector2(0.13, 0), Vector2(0.18, 0.30), Vector2(0.15, 0.30), Vector2(0.11, 0.06), Vector2(0.001, 0.06)], 9, l * 1.2)
	for y: float in [0.72, 0.89]:
		tn(ferro, Vector3(0.05, y, 0.10), [Vector2(0.155, 0), Vector2(0.178, 0.0), Vector2(0.184, 0.035), Vector2(0.155, 0.035)], 9, FERRO)
	for e: float in [-1.0, 1.0]:
		pa(ferro, Vector3(0.05 + e * 0.17, 0.95, 0.10), Vector3(0.05, 1.10, 0.10), 0.010, 0.010, 3, FERRO)
	if variante == 2:      # le dita sull'orlo
		mano(pietra, Vector3(0.28, 1.00, 0.86), Vector3(0.05, 0.28, 0.95).normalized(), OSSO * 0.8, 1.6)
	else:
		corvo(Vector3(-0.90, 1.03, 0.62), 0.4)
	sassi(5, 1.22, 1.32, 0.10)


func f_barile() -> void:
	var l := LEGNO * r.randf_range(0.95, 1.2)
	const N := 11
	var pr: Array[Vector2] = [Vector2(0.34, 0.0), Vector2(0.405, 0.22), Vector2(0.43, 0.48), Vector2(0.405, 0.74), Vector2(0.345, 0.96)]
	for i in N:      # le doghe, una per una
		var a := TAU * i / N
		var c := _v(l, 0.17)
		var corta := 0.80 if variante == 2 and i == 3 else 1.0
		for k in 4:
			var h0 := pr[k]
			var h1 := pr[k + 1]
			if k == 3:
				h1 = Vector2(lerpf(h0.x, h1.x, corta), lerpf(h0.y, h1.y, corta if corta == 1.0 else 0.2))
			var q := PackedVector3Array()
			for w: Array in [[h0, -1.0], [h0, 1.0], [h1, 1.0], [h1, -1.0]]:
				var b: float = a + w[1] * (PI / N) * 0.94
				q.append(Vector3(cos(b) * w[0].x, w[0].y, sin(b) * w[0].x))
			legno.faccia(q, Vector3(0, h0.y, 0), Vector3.UP, c)
			if k == 3:      # lo spessore in cima
				legno.faccia(PackedVector3Array([q[3], q[2], Vector3(q[2].x * 0.86, q[2].y, q[2].z * 0.86), Vector3(q[3].x * 0.86, q[3].y, q[3].z * 0.86)]), Vector3(0, 0, 0), Vector3.RIGHT, c * 1.25)
	for y: float in [0.10, 0.30, 0.66, 0.86]:      # i cerchi di ferro, coi chiodi
		var rr := 0.36 + 0.078 * sin(PI * y / 0.96)
		tn(ferro, Vector3(0, y - 0.03, 0), [Vector2(rr - 0.02, 0), Vector2(rr + 0.012, 0.0), Vector2(rr + 0.012, 0.065), Vector2(rr - 0.02, 0.065)], N, RUGGINE.lerp(FERRO, 0.6))
		pa(ferro, Vector3(0, y, rr * 0.95), Vector3(0, y, rr + 0.045), 0.024, 0.012, 5, FERRO * 1.5)
	match variante:
		2:      # scoperchiato: dentro qualcosa ristagna
			disco(vetri, Vector3(0, 0.70, 0), 0.355, 11, Color(0.030, 0.007, 0.008))
			teschio(Vector3(0.06, 0.74, 0.04), 0.5, 0.75)
		3:      # il rubinetto e la colata
			coperchio_tondo(0.92, 0.315, l)
			pa(legno, Vector3(0, 0.24, 0.38), Vector3(0, 0.23, 0.54), 0.034, 0.026, 5, l * 1.4)
			gocce_a(Vector3(0, 0.012, 0.44), 0.10, 4)
		_:
			coperchio_tondo(0.92, 0.315, l)
			if variante == 4:
				cero(Vector3(0.10, 0.94, 0.06), 0.14, false)
				cero(Vector3(-0.08, 0.94, -0.10), 0.08, false)
			else:
				pa(ferro, Vector3(-0.08, 0.96, 0.02), Vector3(0.10, 0.96, 0.02), 0.020, 0.020, 4, FERRO)
	muschio(Vector3(-0.32, 0.03, 0.24), 0.10, 2)


func gocce_a(p: Vector3, l: float, n: int) -> void:
	for i in n:
		disco(stoffa, p + Vector3(r.randf_range(-l, l), 0.002 * i, r.randf_range(-l, l)), r.randf_range(0.05, 0.12), 7, VINO * 0.45, 0.3)


func coperchio_tondo(y: float, ra: float, l: Color) -> void:
	for i in 5:
		var x := (i - 2) * ra * 0.40
		var w := sqrt(maxf(ra * ra - x * x, 0.01))
		pz(legno, Vector3(x, y, 0), Vector3(ra * 0.385, 0.035, w * 2.0), l * r.randf_range(0.85, 1.15), Vector3.ZERO, 0.008)
	pz(legno, Vector3(0, y + 0.026, 0), Vector3(ra * 1.7, 0.03, 0.09), l * 0.8, Vector3.ZERO, 0.008)


func f_cassa() -> void:
	var la := [0.98, 1.44, 1.24, 0.98][variante - 1] as float
	var h := [0.78, 1.12, 0.92, 0.80][variante - 1] as float
	var l := LEGNO * r.randf_range(1.0, 1.25)
	pz(legno, Vector3(0, h * 0.48, 0), Vector3(la * 0.90, h * 0.90, la * 0.90), SCURO * 0.3, Vector3.ZERO, 0.0)
	var file := 4 if h < 0.85 else 5
	for g in 4:
		qui = Transform3D(Basis(Vector3.UP, g * PI / 2), Vector3.ZERO)
		for i in file:
			if g == 1 and i == 2 and variante != 1:      # un'asse sfondata
				pz(legno, Vector3(-la * 0.27, h * (i + 0.5) / file, la * 0.465), Vector3(la * 0.38, h / file - 0.022, 0.035), l * 0.85, Vector3(0, 0, -5))
				continue
			pz(legno, Vector3(0, h * (i + 0.5) / file, la * 0.465), Vector3(la * 0.93, h / file - 0.018, 0.035), l * r.randf_range(0.78, 1.08), Vector3(0, 0, r.randf_range(-1, 1)), 0.01)
		for e: float in [-1.0, 1.0]:
			pz(legno, Vector3(e * la * 0.44, h * 0.5, la * 0.490), Vector3(0.105, h, 0.045), l * 1.15, Vector3.ZERO, 0.012)
			for y: float in [0.12, 0.88]:
				pa(ferro, Vector3(e * la * 0.44, h * y, la * 0.50), Vector3(e * la * 0.44, h * y, la * 0.53), 0.022, 0.014, 4, FERRO * 1.4)
		var su := 1.0 if g % 2 == 0 else -1.0      # la saetta
		pa(legno, Vector3(-la * 0.38, h * (0.5 - su * 0.38), la * 0.500), Vector3(la * 0.38, h * (0.5 + su * 0.38), la * 0.500), 0.042, 0.042, 4, l * 0.95)
	qui = Transform3D.IDENTITY
	var aperta := variante in [2, 4]
	if aperta:      # la paglia, e quello che ci hanno messo dentro
		for i in 16:
			var p := Vector3(r.randf_range(-0.36, 0.36) * la, h * 0.93, r.randf_range(-0.36, 0.36) * la)
			pa(stoffa, p, p + Vector3(r.randf_range(-0.2, 0.2), r.randf_range(0.02, 0.10), r.randf_range(-0.2, 0.2)), 0.030, 0.008, 3, PAGLIA * r.randf_range(0.6, 1.0))
		teschio(Vector3(0.10 * la, h * 0.98, 0.14 * la), 0.5, 0.95)
		teschio(Vector3(-0.18 * la, h * 0.96, 0.02), -0.3, 0.85)
		qui = Transform3D(Basis.from_euler(Vector3(0, 0.30, -0.10)), Vector3(-la * 0.16, h + 0.04, -la * 0.24))
	else:
		qui = Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), Vector3(0, h + 0.02, 0))
	var n := 4 if la < 1.1 else 6
	for i in n:
		if aperta and i >= n / 2 + 1:
			break
		pz(legno, Vector3(0, 0, ((i + 0.5) / n - 0.5) * la), Vector3(la * 1.02, 0.042, la / n - 0.018), l * r.randf_range(0.9, 1.15), Vector3(0, r.randf_range(-0.8, 0.8), 0), 0.01)
	if not aperta:
		for e: float in [-1.0, 1.0]:
			pz(legno, Vector3(e * la * 0.36, 0.034, 0), Vector3(0.10, 0.03, la * 0.98), l * 0.85, Vector3.ZERO, 0.01)
		pz(ferro, Vector3(0, 0.030, 0), Vector3(0.10, 0.02, la * 1.03), RUGGINE.lerp(FERRO, 0.5), Vector3.ZERO, 0.005)
	qui = Transform3D.IDENTITY


func f_cartello() -> void:
	var l := LEGNO * 1.05
	catena(legno, [Vector3(0, -0.05, 0), Vector3(0.03, 0.9, 0.01), Vector3(-0.02, 1.7, 0), Vector3(0.02, 2.24, 0)], 0.105, 0.075, 6, l)
	lancia(Vector3(0.02, 2.18, 0), 0.42, 0.036)
	sassi(8, 0.14, 0.27, 0.13)
	var fr := func(y: float, d: float, c: Color) -> void:
		qui = Transform3D(Basis.from_euler(Vector3(0, 0, r.randf_range(-0.07, 0.07))), Vector3(0, y, 0.10))
		var b := PackedVector2Array([Vector2(-0.16, -0.13), Vector2(0.78, -0.145), Vector2(0.99, 0.0), Vector2(0.78, 0.145), Vector2(-0.12, 0.13), Vector2(-0.19, 0.02)])
		if d < 0:
			for i in b.size():
				b[i].x = -b[i].x
		lastrone(legno, b, 0.0, 0.055, c, 0.012)
		for i in 5:      # le lettere, scavate col coltello
			pz(legno, Vector3(d * (0.12 + i * 0.13), r.randf_range(-0.01, 0.02), 0.030), Vector3(0.022, r.randf_range(0.09, 0.15), 0.012), LEGNO * 0.25, Vector3(0, 0, r.randf_range(-24, 24)), 0.0)
		for q: float in [-0.05, 0.05]:
			pa(ferro, Vector3(0, q, 0.02), Vector3(0, q, 0.055), 0.024, 0.014, 5, FERRO * 1.4)
		qui = Transform3D.IDENTITY
	fr.call(1.86, 1.0, l * 1.35)
	match variante:
		1:
			fr.call(1.46, -1.0, l * 1.15)
			corvo(Vector3(0.62, 2.00, 0.10), 0.3)
		2:
			teschio(Vector3(0.0, 1.42, 0.16), 0.0, 1.0, true)
		_:      # un cappio, per chi sa leggere solo quello
			pa(stoffa, Vector3(0.62, 1.74, 0.10), Vector3(0.62, 1.44, 0.10), 0.018, 0.018, 4, CORDA)
			for i in 8:
				var a := TAU * i / 8.0
				var b := TAU * (i + 1) / 8.0
				pa(stoffa, Vector3(0.62 + cos(a) * 0.10, 1.30 + sin(a) * 0.14, 0.10), Vector3(0.62 + cos(b) * 0.10, 1.30 + sin(b) * 0.14, 0.10), 0.018, 0.018, 4, CORDA)


func f_legnaia() -> void:
	var file := 5
	for f in file:
		var n := 6 - (1 if f % 2 == 1 else 0)
		for i in n:
			var p := Vector3((i - (n - 1) * 0.5) * 0.268, 0.15 + f * 0.225, r.randf_range(-0.05, 0.05))
			var ra := r.randf_range(0.115, 0.138)
			var c := _v(LEGNO, 0.2) * 0.85
			var z := r.randf_range(0.62, 0.74)
			legno.palo(p - Vector3(0, 0, z), p + Vector3(r.randf_range(-0.03, 0.03), 0, z), ra, ra * r.randf_range(0.86, 1.0), 6, c, _v(Color(0.165, 0.118, 0.072), 0.14))
			if (i + f) % 3 == 0:      # la spaccatura nel ceppo
				pz(legno, p + Vector3(0, 0, z + 0.004), Vector3(0.015, ra * 1.3, 0.01), LEGNO * 0.3, Vector3(0, 0, r.randf_range(-60, 60)), 0.0)
	for e: float in [-1.0, 1.0]:
		for z: float in [-0.52, 0.52]:
			pa(legno, Vector3(e * 0.84, 0, z), Vector3(e * 0.86, 1.42, z), 0.050, 0.042, 5, LEGNO)
		pa(legno, Vector3(e * 0.86, 1.32, -0.62), Vector3(e * 0.86, 1.32, 0.62), 0.040, 0.040, 5, LEGNO * 0.85)
	match variante:
		2:      # la tettoia di cortecce, mezza andata
			for f in 4:
				for i in 6:
					if r.randf() < 0.14:
						continue
					pz(legno, Vector3(-0.78 + i * 0.31, 1.40 + absf(1.5 - f) * -0.02 + f * 0.05, -0.66 + f * 0.42), Vector3(0.29, 0.035, 0.46), LEGNO * r.randf_range(0.55, 0.85), Vector3(-9, r.randf_range(-3, 3), 0), 0.01)
		_:
			pa(legno, Vector3(0.12, 1.28, 0.10), Vector3(0.62, 1.70, 0.42), 0.028, 0.024, 5, LEGNO * 1.5)      # l'accetta piantata
			pz(ferro, Vector3(0.14, 1.27, 0.12), Vector3(0.26, 0.17, 0.04), FERRO * 2.2, Vector3(0, -32, 38))
			if variante == 3:
				gocce_a(Vector3(0.12, 1.24, 0.12), 0.06, 3)
	for i in 7:      # schegge
		pz(legno, Vector3(r.randf_range(-0.8, 0.8), 0.03, r.randf_range(0.70, 0.82)), Vector3(0.14, 0.03, 0.05), Color(0.150, 0.108, 0.066), Vector3(0, r.randf() * 180.0, 0), 0.005)


func f_assi_recinto() -> void:
	var y: Array = [[0.52, 0.94], [0.48], [0.56, 0.92], [0.48, 0.94], [0.50]][variante - 1]
	for i in (y as Array).size():
		var a: float = y[i] + r.randf_range(-0.04, 0.04)
		var b: float = y[i] + r.randf_range(-0.04, 0.04)
		var m := (a + b) * 0.5 - r.randf_range(0.0, 0.03)
		pz(legno, Vector3(-0.43, (a + m) * 0.5, 0.01), Vector3(0.88, 0.135, 0.045), LEGNO * r.randf_range(0.8, 1.1), Vector3(0, 0, rad_to_deg(atan2(m - a, 0.86))), 0.012)
		pz(legno, Vector3(0.43, (b + m) * 0.5, 0.012), Vector3(0.88, 0.125, 0.045), LEGNO * r.randf_range(0.8, 1.1), Vector3(0, 0, rad_to_deg(atan2(b - m, 0.86))), 0.012)
		pz(ferro, Vector3(0, m, 0.03), Vector3(0.15, 0.10, 0.035), RUGGINE.lerp(FERRO, 0.5), Vector3.ZERO, 0.008)      # la toppa di ferro
		for e: float in [-1.0, 1.0]:
			pa(ferro, Vector3(e * 0.79, a if e < 0 else b, 0.02), Vector3(e * 0.79, a if e < 0 else b, 0.06), 0.022, 0.012, 4, FERRO * 1.4)
	if variante in [2, 5]:      # l'altra asse e' marcita: resta un moncone e una catena
		pz(legno, Vector3(-0.60, 0.93, 0.01), Vector3(0.50, 0.12, 0.045), LEGNO * 0.8, Vector3(0, 0, -9), 0.012)
		rete_di(Vector3(-0.40, 0.90, 0.03), Vector3(1.24, 0.02, 0), 16, RUGGINE.lerp(FERRO, 0.4) * 1.3)
	else:
		for i in 4:
			var x := -0.64 + i * 0.43 + r.randf_range(-0.05, 0.05)
			pa(ferro, Vector3(x, float(y[-1]) + 0.05, 0.01), Vector3(x + r.randf_range(-0.03, 0.03), float(y[-1]) + 0.22, 0.01), 0.020, 0.002, 4, FERRO * 1.2)      # chiodi all'insu'


func f_muretto_rotto() -> void:
	var alta := [1.28, 0.95, 0.92, 0.66][variante - 1] as float
	var se := r.randf() * 50.0
	var cima := func(x: float) -> float: return alta * clampf(0.62 + 0.65 * no.get_noise_2d(x * 1.3 + se, 3.0) + 0.35 * cos((x + [0.8, -0.9, 0.2, 0.6][variante - 1]) * 1.4), 0.22, 1.0)
	var file := roundi(alta / 0.20)
	for lato: float in [-1.0, 1.0]:
		parete_di(muri, Vector3(0, 0, lato * 0.185), Vector3(3.06, file * 0.20, 0.37), file, 8, CONCIO * 0.92, func(x: float, y: float) -> bool: return y > cima.call(x))
	for i in 7:      # la copertina, dove il muro e' ancora intero
		var x := -1.32 + i * 0.44
		var y: float = cima.call(x)
		if y > alta * 0.88:
			pz(pietra, Vector3(x, minf(roundf(y / 0.2) * 0.2, file * 0.2) + 0.05, 0), Vector3(0.42, 0.12, 0.90), CONCIO * 1.15, Vector3(0, r.randf_range(-3, 3), 0), 0.04)
			lancia(Vector3(x, minf(roundf(y / 0.2) * 0.2, file * 0.2) + 0.08, 0), 0.50, 0.032)
	for i in 13:
		var p := Vector3(r.randf_range(-1.4, 1.4), 0, (0.62 + r.randf() * 0.65) * (1.0 if i % 3 else -1.0))
		var s := r.randf_range(0.12, 0.24)
		if i % 2 == 0:
			pz(muri, p + Vector3(0, s * 0.4, 0), Vector3(s * 1.7, s, s * 1.1), CONCIO * r.randf_range(0.7, 1.05), Vector3(r.randf_range(-20, 20), r.randf() * 180, r.randf_range(-20, 20)), 0.03)
		else:
			muri.roccia(p + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.7, s) * 0.8, _v(CONCIO, 0.16))
	edera(Vector3(-0.7, 0, 0.40), Vector3.BACK, alta * 0.75, 0.55)
	for i in 4:
		muschio(Vector3(-1.1 + i * 0.7, 0.03, 0.46), 0.15, 1)
	if variante == 1:
		teschio(Vector3(0.55, 0.12, 0.72), 0.4, 0.95)


func f_forca() -> void:
	var l := LEGNO * 0.92
	pz(legno, Vector3(0, 0.22, 0), Vector3(2.86, 0.40, 1.90), SCURO * 0.3, Vector3.ZERO, 0.0)
	for x: float in [-1.45, -0.48, 0.48, 1.45]:
		for z: float in [-1.02, 1.02]:
			pa(legno, Vector3(x, 0, z), Vector3(x, 0.46, z), 0.095, 0.085, 5, l * 0.75)
	for z: float in [-1.04, 1.04]:
		pz(legno, Vector3(0, 0.40, z), Vector3(3.20, 0.16, 0.12), l * 0.7)
		for i in 3:      # le croci di sant'Andrea sotto il palco
			pa(legno, Vector3(-1.40 + i * 0.97, 0.06, z), Vector3(-0.52 + i * 0.97, 0.36, z), 0.040, 0.040, 4, l * 0.6)
	for i in 10:
		var x := -1.46 + i * 0.325
		if i in [6, 7]:      # la botola
			continue
		pz(legno, Vector3(x, 0.52, r.randf_range(-0.05, 0.05)), Vector3(0.305, 0.075, 2.38 + r.randf_range(-0.10, 0.06)), l * r.randf_range(0.82, 1.18), Vector3(0, r.randf_range(-0.8, 0.8), 0), 0.012)
	for z: float in [-0.78, 0.78]:
		pz(legno, Vector3(0.655, 0.52, z), Vector3(0.62, 0.075, 0.80), l * r.randf_range(0.85, 1.05), Vector3.ZERO, 0.012)
	pz(legno, Vector3(0.655, 0.40, 0), Vector3(0.60, 0.03, 0.74), SCURO * 0.2, Vector3.ZERO, 0.0)
	pz(ferro, Vector3(0.655, 0.565, -0.40), Vector3(0.66, 0.03, 0.07), FERRO, Vector3.ZERO, 0.005)
	for i in 2:
		pz(legno, Vector3(1.78 + i * 0.27, 0.36 - i * 0.18, 0), Vector3(0.29, 0.07, 0.96), l * 1.05, Vector3(0, r.randf_range(-3, 3), 0), 0.012)
	# il palo e il braccio: travi squadrate, con le ferramenta
	catena(legno, [Vector3(-1.2, 0.4, 0), Vector3(-1.17, 1.8, 0.02), Vector3(-1.22, 3.1, 0), Vector3(-1.20, 4.22, 0)], 0.165, 0.125, 5, l)
	catena(legno, [Vector3(-1.48, 4.02, 0), Vector3(-0.2, 4.09, 0), Vector3(1.18, 3.99, 0)], 0.115, 0.090, 5, l * 1.1)
	catena(legno, [Vector3(-1.17, 2.95, 0), Vector3(-0.66, 3.38, 0), Vector3(-0.28, 3.98, 0)], 0.075, 0.065, 5, l * 0.9)
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		pa(legno, Vector3(-1.2 + cos(a) * 0.52, 0.56, sin(a) * 0.52), Vector3(-1.18, 1.22, 0), 0.060, 0.050, 4, l * 0.85)
	for y: float in [1.30, 3.06]:
		pa(ferro, Vector3(-1.18, y, 0), Vector3(-1.18, y + 0.09, 0), 0.185, 0.185, 6, FERRO)
	lancia(Vector3(-1.20, 4.18, 0), 0.52, 0.045)
	for i in 4:
		pa(stoffa, Vector3(0.62 + i * 0.045, 4.13, 0.12), Vector3(0.62 + i * 0.045, 3.90, -0.11), 0.026, 0.026, 4, CORDA * 1.1)
		pa(stoffa, Vector3(0.62 + i * 0.045, 4.13, -0.10), Vector3(0.62 + i * 0.045, 3.90, 0.11), 0.026, 0.026, 4, CORDA)
	corvo(Vector3(-0.55, 4.16, 0), r.randf_range(-0.4, 0.9))
	if variante == 1:      # l'impiccato: saio, cappuccio, il collo che ha ceduto
		posati.append([Vector3(0.70, 0, 0.02), 0.35, 0.62])      # si volta (Vita)
		var v := Color(0.105, 0.088, 0.072)
		pa(stoffa, Vector3(0.70, 3.95, 0), Vector3(0.70, 3.02, 0.01), 0.026, 0.026, 5, CORDA)
		qui = Transform3D(Basis.from_euler(Vector3(0.05, 0.35, 0)), Vector3(0.70, 1.42, 0.02))
		veste(stoffa, Vector3.ZERO, [Vector2(0.27, 0), Vector2(0.23, 0.32), Vector2(0.17, 0.72), Vector2(0.23, 1.10), Vector2(0.10, 1.32)], 9, 0.18, v, 0.74, 0.26)
		pa(stoffa, Vector3(0, 0.70, 0), Vector3(0, 0.75, 0), 0.20, 0.20, 7, CORDA)
		for e: float in [-1.0, 1.0]:
			catena(stoffa, [Vector3(e * 0.20, 1.18, 0), Vector3(e * 0.28, 0.86, 0.02), Vector3(e * 0.24, 0.60, 0.05)], 0.080, 0.072, 5, v * 1.1)
			mano(pietra, Vector3(e * 0.24, 0.60, 0.05), Vector3(0, -1, 0.1).normalized(), OSSO * 0.75, 1.3)
			catena(pietra, [Vector3(e * 0.09, 0.16, 0), Vector3(e * 0.09, -0.10, 0.01), Vector3(e * 0.10, -0.24, 0.10)], 0.046, 0.022, 5, OSSO * 0.6)
		qui = qui * Transform3D(Basis(Vector3.BACK, 0.34), Vector3(0.02, 1.32, 0.02))
		veste(stoffa, Vector3.ZERO, [Vector2(0.11, -0.04), Vector2(0.18, 0.10), Vector2(0.19, 0.24), Vector2(0.12, 0.38), Vector2(0.02, 0.45)], 7, 0.06, TELO * 1.25, 0.95)
		for e: float in [-1.0, 1.0]:
			pa(stoffa, Vector3(e * 0.068, 0.21, 0.16), Vector3(e * 0.068, 0.205, 0.195), 0.038, 0.032, 5, SCURO * 0.3)
		qui = Transform3D.IDENTITY
	else:      # la gabbia, con quel che resta di un altro
		var f := RUGGINE.lerp(FERRO, 0.5)
		rete_di(Vector3(0.70, 3.92, 0), Vector3(0.0, -0.52, 0), 6, f * 1.2)
		for y: Array in [[1.55, 0.26], [2.25, 0.34], [2.90, 0.28]]:
			for i in 10:
				var a := TAU * i / 10.0
				var b := TAU * (i + 1) / 10.0
				pa(ferro, Vector3(0.70 + cos(a) * y[1], y[0], sin(a) * y[1]), Vector3(0.70 + cos(b) * y[1], y[0], sin(b) * y[1]), 0.028, 0.028, 4, f)
		for i in 10:
			var a := TAU * i / 10.0
			var d := Vector3(cos(a), 0, sin(a))
			catena(ferro, [Vector3(0.70, 1.42, 0) + d * 0.04, Vector3(0.70, 1.55, 0) + d * 0.26, Vector3(0.70, 2.25, 0) + d * 0.34, Vector3(0.70, 2.90, 0) + d * 0.28, Vector3(0.70, 3.36, 0) + d * 0.02], 0.022, 0.022, 4, f)
		teschio(Vector3(0.72, 2.62, 0.05), 0.35, 1.0)
		pa(pietra, Vector3(0.70, 1.86, -0.04), Vector3(0.71, 2.50, 0), 0.035, 0.030, 5, OSSO * 0.8)
		for i in 5:
			for e: float in [-1.0, 1.0]:
				catena(pietra, [Vector3(0.70, 2.42 - i * 0.09, -0.03), Vector3(0.70 + e * 0.15, 2.38 - i * 0.09, 0.05), Vector3(0.70 + e * 0.08, 2.32 - i * 0.09, 0.14)], 0.020, 0.012, 3, OSSO * 0.85)
		for e: float in [-1.0, 1.0]:
			osso(Vector3(0.70 + e * 0.09, 1.84, 0), Vector3(0.70 + e * 0.13, 1.72, 0.20), 0.9)
			osso(Vector3(0.70 + e * 0.20, 2.40, 0.02), Vector3(0.70 + e * 0.30, 2.02, 0.22), 0.8)
	for i in 3:
		cero(Vector3(-0.72 + i * 0.11, 0.56, 0.96), r.randf_range(0.08, 0.2), false)
	teschio(Vector3(-0.30, 0.68, 0.88), 0.2, 0.9)


func f_spaventapasseri() -> void:
	posati.append([Vector3.ZERO, 0.0, 1.25])      # si volta (Vita)
	qui = Transform3D(Basis.from_euler(Vector3(0.04, 0, [0.07, -0.09, 0.05][variante - 1])), Vector3.ZERO)
	var base := qui
	catena(legno, [Vector3(0, -0.05, 0), Vector3(0.02, 0.8, 0), Vector3(-0.01, 2.0, 0)], 0.075, 0.055, 5, LEGNO)
	pa(legno, Vector3(-0.92, 1.56, -0.02), Vector3(0.92, 1.64, -0.02), 0.045, 0.040, 5, LEGNO * 1.1)
	var v := [Color(0.082, 0.070, 0.072), Color(0.115, 0.082, 0.055), Color(0.092, 0.040, 0.040)][variante - 1] as Color
	veste(stoffa, Vector3(0, 0.62, 0), [Vector2(0.36, 0), Vector2(0.27, 0.42), Vector2(0.17, 0.72), Vector2(0.23, 1.00), Vector2(0.09, 1.14)], 9, 0.22, v, 0.70, 0.34)
	pa(stoffa, Vector3(0, 1.32, 0), Vector3(0, 1.37, 0), 0.20, 0.20, 7, CORDA)
	for e: float in [-1.0, 1.0]:
		catena(stoffa, [Vector3(e * 0.12, 1.64, 0), Vector3(e * 0.46, 1.60, 0.01), Vector3(e * 0.76, 1.56, 0.02)], 0.115, 0.105, 6, v * 1.12)
		sudario(Vector3(e * 0.22, 1.56, 0.03), Vector3(e * 0.76, 1.52, 0.03), 0.52, Vector3.BACK)
		for i in 7:      # le mani di paglia, a rami
			var a := (i - 3) * 0.24
			pa(stoffa, Vector3(e * 0.74, 1.57, 0.02), Vector3(e * (0.74 + cos(a) * 0.30), 1.55 + sin(a) * 0.24, 0.02 + r.randf_range(-0.08, 0.10)), 0.026, 0.004, 3, PAGLIA)
	for i in 9:
		var a := TAU * i / 9.0
		pa(stoffa, Vector3(cos(a) * 0.12, 0.80, sin(a) * 0.09), Vector3(cos(a) * 0.24, 0.42, sin(a) * 0.18), 0.030, 0.005, 3, PAGLIA * r.randf_range(0.7, 1.0))
	qui = base * Transform3D(Basis.from_euler(Vector3(0.22, 0.12, [0.20, -0.24, 0.12][variante - 1])), Vector3(0, 1.72, 0.03))      # la testa ciondola
	if variante == 2:
		teschio_in(Vector3(0, 0.22, 0.02), 1.45)
	else:
		veste(stoffa, Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.20, 0.10), Vector2(0.215, 0.26), Vector2(0.15, 0.42), Vector2(0.03, 0.48)], 7, 0.05, TELO * 1.45, 0.95)
		for e: float in [-1.0, 1.0]:      # occhi bruciati nel sacco, bocca cucita
			pa(stoffa, Vector3(e * 0.080, 0.27, 0.17), Vector3(e * 0.080, 0.265, 0.215), 0.050, 0.040, 6, SCURO * 0.25)
		for i in 6:
			pa(stoffa, Vector3(-0.10 + i * 0.04, 0.155, 0.205), Vector3(-0.105 + i * 0.042, 0.09, 0.190), 0.009, 0.009, 3, SCURO * 0.4)
		pa(stoffa, Vector3(-0.12, 0.125, 0.198), Vector3(0.12, 0.125, 0.198), 0.008, 0.008, 3, SCURO * 0.4)
	if variante != 3:      # il cappellaccio
		tn(stoffa, Vector3(0, 0.36, 0), [Vector2(0.10, 0.0), Vector2(0.37, -0.03), Vector2(0.36, 0.0), Vector2(0.20, 0.05), Vector2(0.15, 0.22), Vector2(0.10, 0.36), Vector2(0.001, 0.42)], 9, STOFFA * 0.9)
	else:      # la corona di chiodi
		for i in 8:
			var a := TAU * i / 8.0
			pa(ferro, Vector3(cos(a) * 0.16, 0.36, sin(a) * 0.15), Vector3(cos(a) * 0.24, 0.60, sin(a) * 0.23), 0.020, 0.003, 4, RUGGINE)
	qui = Transform3D.IDENTITY
	corvo(Vector3(-0.60 if variante == 1 else 0.58, 1.68, 0), r.randf_range(-0.8, 0.8))
	sassi(5, 0.10, 0.26, 0.12)


func teschio_in(p: Vector3, s: float) -> void:      # come teschio(), ma nel posto di qui
	var g := qui * p
	teschio(g, qui.basis.get_euler().y, s)


func f_casotto_pedaggio() -> void:
	var l := LEGNO * 0.95
	for i in 5:      # lo zoccolo di pietra
		for e: float in [-1.0, 1.0]:
			pz(muri, Vector3(-1.32 + i * 0.66, 0.14, e * 1.36), Vector3(0.64, 0.34, 0.32), CONCIO * r.randf_range(0.75, 1.0), Vector3(0, r.randf_range(-2, 2), 0), 0.04)
			if i in [1, 2, 3]:
				pz(muri, Vector3(e * 1.50, 0.14, -1.32 + i * 0.66), Vector3(0.32, 0.34, 0.64), CONCIO * r.randf_range(0.75, 1.0), Vector3.ZERO, 0.04)
	pz(legno, Vector3(0, 1.1, 0), Vector3(2.80, 1.9, 2.52), SCURO * 0.3, Vector3.ZERO, 0.0)
	for g in 4:      # le pareti di assi in piedi, coi pali agli angoli
		var lx := 1.50 if g % 2 == 0 else 1.36
		var lz := 1.36 if g % 2 == 0 else 1.50
		qui = Transform3D(Basis(Vector3.UP, g * PI / 2), Vector3.ZERO)
		for i in 11:
			var x := (i - 5) * lx * 2.0 / 11.0
			if g == 0 and x > -1.05 and x < 0.30:      # lo sportello, da cui esce la luce
				pz(legno, Vector3(x, 0.66, lz), Vector3(lx * 2.0 / 11.0 - 0.015, 0.80, 0.07), l * r.randf_range(0.75, 1.1), Vector3.ZERO, 0.01)
				pz(legno, Vector3(x, 1.96, lz), Vector3(lx * 2.0 / 11.0 - 0.015, 0.40, 0.07), l * r.randf_range(0.75, 1.1), Vector3.ZERO, 0.01)
				continue
			pz(legno, Vector3(x, 1.20, lz), Vector3(lx * 2.0 / 11.0 - 0.015, 1.88 + r.randf_range(-0.04, 0.04), 0.07), l * r.randf_range(0.72, 1.12), Vector3(0, 0, r.randf_range(-0.6, 0.6)), 0.01)
		pa(legno, Vector3(-lx, 0.2, lz), Vector3(-lx, 2.28, lz), 0.105, 0.095, 6, l * 0.8)
		for y: float in [0.42, 2.10]:
			pz(legno, Vector3(0, y, lz + 0.05), Vector3(lx * 2.0, 0.13, 0.06), l * 0.75, Vector3.ZERO, 0.01)
	qui = Transform3D.IDENTITY
	pz(vetri, Vector3(-0.41, 1.42, 1.30), Vector3(1.24, 0.70, 0.02), Color(0.42, 0.17, 0.055, 0.80), Vector3.ZERO, 0.0)
	for i in 5:
		pa(ferro, Vector3(-0.93 + i * 0.26, 1.04, 1.40), Vector3(-0.93 + i * 0.26, 1.80, 1.40), 0.024, 0.024, 4, FERRO)
	pz(legno, Vector3(-0.41, 1.03, 1.58), Vector3(1.44, 0.07, 0.42), l * 1.25)      # il banco delle monete
	tn(ferro, Vector3(-0.62, 1.07, 1.62), [Vector2(0.06, 0), Vector2(0.15, 0.07), Vector2(0.13, 0.07), Vector2(0.001, 0.03)], 8, ORO)
	for i in 4:
		pa(ferro, Vector3(-0.66 + i * 0.03, 1.115, 1.60 + (i % 2) * 0.05), Vector3(-0.66 + i * 0.03, 1.13, 1.60 + (i % 2) * 0.05), 0.030, 0.030, 6, ORO * 1.5)
	teschio(Vector3(-0.12, 1.20, 1.62), 0.0, 0.85)
	for z: float in [-1.0, 1.0]:      # il tetto aguzzo, a scandole
		for f in 9:
			var u := (f + 0.5) / 9.0
			for i in 13:
				if r.randf() < 0.035:
					continue
				var x := -1.86 + (i + 0.5 * (1 + f % 2)) * 0.285
				if absf(x) > 1.86:
					continue
				pz(tetto_legno(), Vector3(x, lerpf(2.10, 3.52, u) + 0.05, z * lerpf(1.72, 0.10, u)), Vector3(0.27, 0.32, 0.036), LEGNO * r.randf_range(0.50, 0.78), Vector3(-z * 48.8, 0, r.randf_range(-2.5, 2.5)), 0.008)
	for e: float in [-1.0, 1.0]:      # i timpani
		for i in 7:
			var z := (i - 3) * 0.40
			var h := 1.34 * (1.0 - absf(z) / 1.62)
			pz(legno, Vector3(e * 1.50, 2.16 + h * 0.5, z), Vector3(0.06, h, 0.385), l * r.randf_range(0.70, 1.0), Vector3.ZERO, 0.0)
	cresta(Vector3(-1.80, 3.60, 0), Vector3(1.80, 3.60, 0), 0.42)
	lanterna(Vector3(1.02, 1.95, 1.40), Vector3.BACK, 0.5)
	bara_in_piedi(Vector3(1.60, 0.02, 0.30), Vector3.RIGHT)
	corvo(Vector3(-1.45, 3.62, 0.0), 0.6)


func tetto_legno() -> RefCounted:
	return legno


func f_sbarra_pedaggio() -> void:
	for e: float in [-1.0, 1.0]:      # i pilastri, col doccione in cima
		for i in 6:
			var s := 0.92 if i == 0 else (0.78 if i < 5 else 0.96)
			pz(muri, Vector3(e * 3.4 - s * 0.25, 0.17 + i * 0.32, 0), Vector3(s * 0.5 - 0.012, 0.31, s), CONCIO * r.randf_range(0.8, 1.08), Vector3(0, r.randf_range(-1, 1), 0), 0.04)
			pz(muri, Vector3(e * 3.4 + s * 0.25, 0.17 + i * 0.32, 0), Vector3(s * 0.5 - 0.012, 0.31, s), CONCIO * r.randf_range(0.8, 1.08), Vector3(0, r.randf_range(-1, 1), 0), 0.04)
		if e > 0:
			doccione(Vector3(3.4, 1.94, 0), 0.0, 1.1)
		muschio(Vector3(e * 3.4 + 0.2, 0.10, 0.46), 0.18, 3)
	var l := LEGNO * 1.05      # la sbarra e' alzata: di qui si passa
	var a := Vector3(-4.62, 1.02, 0)
	var b := Vector3(-0.35, 6.02, 0)
	var pt: Array = []
	for i in 7:
		pt.append(a.lerp(b, i / 6.0) + Vector3(0, sin(i / 6.0 * PI) * -0.08, 0))
	catena(legno, pt, 0.135, 0.080, 6, l)
	for i in 6:      # le fasce di ferro e gli spuntoni
		var p := a.lerp(b, 0.30 + i * 0.125) - Vector3(0, 0.06, 0)
		var d := (b - a).normalized()
		pa(ferro, p - d * 0.05, p + d * 0.05, 0.135, 0.130, 6, FERRO)
		var fu := Vector3(d.y, -d.x, 0)
		pa(ferro, p + fu * 0.08, p + fu * 0.44, 0.030, 0.003, 4, FERRO * 1.2)
	pa(ferro, Vector3(-3.4, 2.45, -0.34), Vector3(-3.4, 2.45, 0.34), 0.07, 0.07, 6, FERRO)
	for z: float in [-0.30, 0.30]:
		pa(legno, Vector3(-3.4, 1.9, z), Vector3(-3.4, 2.62, z), 0.10, 0.085, 5, l * 0.85)
	pz(pietra, a + Vector3(0.10, -0.12, 0), Vector3(0.56, 0.62, 0.50), CONCIO * 0.85, Vector3(0, 0, 49), 0.05)      # il contrappeso, legato
	for z: float in [-0.12, 0.12]:
		pa(stoffa, a + Vector3(-0.22, -0.32, z), a + Vector3(0.42, 0.24, z), 0.34, 0.34, 6, CORDA * 0.8)
