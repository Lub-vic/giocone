class_name ArrediGotici
extends RovineGotiche
## Gli arredi degli interni della grafica nuova: stesso posto, stesso ingombro e stesse luci di InterniPezzi (che resta la
## grafica di sempre), forme gotiche a pezzi veri. Origine alla base, al centro dell'ingombro; fronte verso +Z.
## Li salva tetti_fuori_costruisci.gd in scenes/oggetti_nuovi/<tipo>/; si caricano con OggettiScene.assicura.

const ARREDI := ["camino", "letto_casa", "credenza", "tavolo_casa", "sedia_casa", "lume_casa", "guardaroba", "tappeto_casa", "paiolo", "culla",
	"ceri", "teschi", "catafalco", "ossario", "statua_velata", "cippo", "arca_ossa", "clessidra", "orologio_fermo", "candele_appese",
	"colonna_navata", "colonna_rotta", "acquasantiera", "angelo_sommerso", "banco_marcio", "leggio", "confessionale",
	"scoria", "crogiolo", "stampi", "fornace_muro", "cappio", "impiccato_sacco",
	"bara_signore", "specchio_signore", "trono_nero", "libro_debiti", "orologi_debito",
	"letto_ferro", "tavolo_operatorio", "armadio_vetri", "paravento", "poltrona_cinghie",
	"stalagmiti", "uova_melma", "funghi_luce", "carcassa_sciolta", "colonna_melma",
	"cristalli_ghiaccio", "congelato", "colonna_ghiaccio", "trono_ghiaccio", "lance_gelate",
	"mantice", "carrello_miniera", "vasca_tempra", "ceppaia", "banco_giudice", "campana_spezzata", "travi_crollate", "ingranaggio_rotto",
	"corda_campana", "rastrelliera_frecce", "scala_legno", "telaio", "madia_pane", "reti_pesca", "pelle_tesa", "banco_erbe",
	"banco_orologiaio", "banco_falegname", "attrezzi_miniera", "bare_nuove", "scrittoio", "organo",
	"angelo_piangente", "tomba_ringhiera", "disegni_gesso"]
const FORZA := {"Muri": 1.75, "Sculture": 1.75, "Legno": 1.85, "Ferro": 1.75, "Cera": 1.25, "Stoffa": 1.7, "Vetri": 1.6}
const ORO := Color(0.172, 0.118, 0.050)
const MARMO := Color(0.215, 0.212, 0.198)
const ALGA := Color(0.034, 0.058, 0.030)
const RUGGINE := Color(0.120, 0.056, 0.032)
const PAGLIA := Color(0.190, 0.148, 0.080)
const MATTONE := Color(0.140, 0.066, 0.046)
const EBANO := Color(0.046, 0.034, 0.036)
const LINO := Color(0.210, 0.190, 0.150)
const BRACE := Color(0.62, 0.15, 0.035, 0.72)
const FUSO := Color(0.40, 0.062, 0.010, 0.74)

const ACQUA := Color(0.030, 0.130, 0.130, 0.90)
const ROCCIA := Color(0.185, 0.192, 0.165)
const BILE := Color(0.095, 0.135, 0.038)
const BILE_VIVA := Color(0.110, 0.205, 0.036, 0.84)
const FUNGO := Color(0.070, 0.175, 0.130, 0.86)
const FUNGO_SCURO := Color(0.040, 0.085, 0.066)
const BRINA := Color(0.235, 0.265, 0.300)
const GELO_VIVO := Color(0.120, 0.270, 0.420, 0.86)
const ACCESI := [BILE_VIVA, FUNGO, GELO_VIVO, FUOCO, BRACE, FUSO, ACQUA, Color(0.30, 0.045, 0.008, 0.80), Color(0.55, 0.16, 0.10, 0.80), Color(0.70, 0.90, 0.82, 0.40)]      # solo queste fanno luce

var variante := 1
var qui := Transform3D.IDENTITY      # dove sta il pezzo che si sta facendo


static func arredo(tipo: String, seme: int, quale := 1) -> Dictionary:
	var g := ArrediGotici.new()
	g.variante = quale
	g.r.seed = seme
	g.no.seed = seme % 1000
	g.no.frequency = 0.5
	for f: RefCounted in [g.ferro, g.pietra, g.legno, g.cera, g.stoffa, g.muri, g.tetto, g.vetri]:
		(f.rn as RandomNumberGenerator).seed = g.r.randi()
	g.call("a_" + tipo)
	var out := {}
	for q: Array in [["Muri", g.muri, 35.0], ["Sculture", g.pietra, 35.0], ["Legno", g.legno, 9.0], ["Ferro", g.ferro, 8.0], ["Cera", g.cera, 7.0], ["Stoffa", g.stoffa, 7.0], ["Vetri", g.vetri, 7.0]]:
		if (q[1].v as PackedVector3Array).size() > 0:
			var k: float = FORZA[q[0]]
			for i in (q[1].c as PackedColorArray).size():
				var c: Color = q[1].c[i]
				if c.a > 0.915 or not q[0] in ["Cera", "Vetri"]:      # le cose accese hanno gia' la loro luce
					q[1].c[i] = Color(c.r * k, c.g * k, c.b * k)
			out[q[0]] = [q[1], q[2]]
	return out


# ------------------------------------------------------------------ attrezzi
## Color * numero scala anche l'alpha, e alpha sotto 1 vuol dire luce propria: qui si rimette a posto
func _o(c: Color, q := 0.0) -> Color:
	return c if c in ACCESI else _v(c, q)


## un pezzo squadrato: centro, misure, giro in gradi
func pz(f: RefCounted, p: Vector3, s: Vector3, c: Color, g := Vector3.ZERO, sm := 0.022) -> void:
	f.t = qui * Transform3D(Basis.from_euler(g * PI / 180.0), p)
	var asse := Vector3.RIGHT if s.x >= s.y and s.x >= s.z else (Vector3.UP if s.y >= s.z else Vector3.BACK)
	f.cassa(s, _o(c, 0.10), minf(sm, s.y * 0.4), minf(minf(s.x, s.z) * 0.05, 0.015), asse)
	f.t = Transform3D.IDENTITY


func pa(f: RefCounted, a: Vector3, b: Vector3, r0: float, r1: float, n: int, c: Color) -> void:
	f.t = qui
	f.palo(a, b, r0, r1, n, _o(c, 0.08))
	f.t = Transform3D.IDENTITY


func catena(f: RefCounted, pt: Array, r0: float, r1: float, n: int, c: Color) -> void:
	for i in pt.size() - 1:
		pa(f, pt[i], pt[i + 1], lerpf(r0, r1, float(i) / (pt.size() - 1)), lerpf(r0, r1, float(i + 1) / (pt.size() - 1)), n, c)


## tornito: profilo di [raggio, altezza] dal basso
func tn(f: RefCounted, p: Vector3, prof: Array, n: int, c: Color) -> void:
	f.t = qui * Transform3D(Basis.IDENTITY, p)
	f.tornito(prof, n, _o(c), 0.08)
	f.t = Transform3D.IDENTITY


func disco(f: RefCounted, p: Vector3, ra: float, n: int, c: Color, storto := 0.0) -> void:
	var q := PackedVector3Array()
	for i in n:
		q.append(p + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * ra * (1.0 + r.randf_range(-storto, storto)))
	f.t = qui
	f.faccia(q, p - Vector3.UP, Vector3.RIGHT, _o(c))
	f.t = Transform3D.IDENTITY


## stoffa panneggiata: anelli coi piedi delle pieghe piu' scuri. prof: [raggio, altezza]; schiaccia: quanto e' piatta davanti
func veste(f: RefCounted, p: Vector3, prof: Array, n: int, piega: float, c: Color, schiaccia := 0.8, strappi := 0.0) -> void:
	var anelli: Array = []
	for k in prof.size():
		var a := PackedVector3Array()
		var am := piega * (1.0 - float(k) / prof.size())
		for i in n * 2:
			var an := TAU * i / (n * 2)
			var ra: float = prof[k].x * (1.0 + (am if i % 2 == 0 else -am))
			var y: float = prof[k].y + (r.randf_range(0.0, strappi) if k == 0 else 0.0)
			a.append(p + Vector3(cos(an) * ra, y, sin(an) * ra * schiaccia))
		anelli.append(a)
	f.t = qui
	for k in prof.size() - 1:
		for i in n * 2:
			var j := (i + 1) % (n * 2)
			var q := PackedVector3Array([anelli[k][i], anelli[k][j], anelli[k + 1][j], anelli[k + 1][i]])
			f.faccia(q, p + Vector3(0, (prof[k].y + prof[k + 1].y) * 0.5, 0), Vector3.UP, _v(c * (1.10 if i % 2 == 0 else 0.80), 0.05).clamp())
	f.faccia(anelli[-1], p, Vector3.RIGHT, _v(c, 0.05))
	f.t = Transform3D.IDENTITY


## un telo steso su quello che c'e' sotto: fn(u, v) -> punto
func telo(fn: Callable, nu: int, nv: int, c: Color, buchi := 0.0, vario := 0.05) -> void:
	stoffa.t = qui
	for i in nu:
		for j in nv:
			if r.randf() < buchi:
				continue
			var q := PackedVector3Array([fn.call(float(i) / nu, float(j) / nv), fn.call(float(i + 1) / nu, float(j) / nv), fn.call(float(i + 1) / nu, float(j + 1) / nv), fn.call(float(i) / nu, float(j + 1) / nv)])
			var m := (q[0] + q[1] + q[2] + q[3]) * 0.25
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				stoffa.faccia(PackedVector3Array([q[tri[0]], q[tri[1]], q[tri[2]]]), Vector3(m.x * 0.6, m.y - 1.0, m.z * 0.4), Vector3.RIGHT, _v(c, vario))
	stoffa.t = Transform3D.IDENTITY


func cero(p: Vector3, h: float, acceso := true, s := 1.0) -> void:
	var c := _v(CERA, 0.08)
	pa(cera, p, p + Vector3(0, h, 0), 0.062 * s, 0.045 * s, 6, c)
	pa(cera, p + Vector3(0.045 * s, 0, 0.02), p + Vector3(0.04 * s, h * r.randf_range(0.5, 0.85), 0.015), 0.030 * s, 0.014 * s, 4, c * 0.9)      # la colata
	pa(cera, p, p + Vector3(0, 0.02, 0), 0.10 * s, 0.075 * s, 6, c * 0.8)
	if acceso:
		pa(cera, p + Vector3(0, h, 0), p + Vector3(0, h + 0.05 * s, 0), 0.014 * s, 0.032 * s, 4, FUOCO)
		pa(cera, p + Vector3(0, h + 0.05 * s, 0), p + Vector3(0.008, h + 0.17 * s, 0), 0.032 * s, 0.002, 4, FUOCO)


func fiamma(p: Vector3, h: float, ra: float) -> void:
	for i in 3:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a)) * ra * 0.4
		var hh := h * r.randf_range(0.65, 1.0)
		pa(cera, p + d, p + d * 1.3 + Vector3(0, hh * 0.4, 0), ra * 0.45, ra * 0.55, 5, BRACE)
		pa(cera, p + d * 1.3 + Vector3(0, hh * 0.4, 0), p + d * 0.4 + Vector3(r.randf_range(-0.05, 0.05), hh, 0), ra * 0.55, 0.003, 5, FUOCO)


func osso(a: Vector3, b: Vector3, s := 1.0) -> void:
	var c := _v(OSSO, 0.12)
	var d := (b - a).normalized() * 0.05 * s
	pa(pietra, a, b, 0.026 * s, 0.024 * s, 5, c)
	pa(pietra, a - d * 0.4, a + d, 0.050 * s, 0.028 * s, 5, c)
	pa(pietra, b - d, b + d * 0.4, 0.028 * s, 0.050 * s, 5, c)


## il profilo di un arco acuto, da sinistra a destra
static func ogiva(a: float, vi: float, alto: float, n := 4) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		q.append(Vector2(-a * (1.0 - pow(u, 1.7)), vi + alto * sin(u * PI * 0.5)))
	for i in range(n - 1, -1, -1):
		q.append(Vector2(-q[i].x, q[i].y))
	return q


## pannello ad arco acuto rivolto a +Z
func pannello(f: RefCounted, x: float, z: float, a: float, y0: float, vi: float, alto: float, c: Color) -> void:
	var q := PackedVector3Array([Vector3(x - a, y0, z)])
	for w in ogiva(a, vi, alto):
		q.append(Vector3(x + w.x, w.y, z))
	q.append(Vector3(x + a, y0, z))
	f.t = qui
	f.faccia(q, Vector3(x, vi, z - 1.0), Vector3.UP, _o(c))
	f.t = Transform3D.IDENTITY


## il cordone che lo incornicia
func cordone(f: RefCounted, x: float, z: float, a: float, y0: float, vi: float, alto: float, sp: float, c: Color, n := 4) -> void:
	var q := ogiva(a, vi, alto, n)
	var pt: Array = [Vector3(x - a, y0, z)]
	for w in q:
		pt.append(Vector3(x + w.x, w.y, z))
	pt.append(Vector3(x + a, y0, z))
	for i in pt.size() - 1:
		if (pt[i] as Vector3).distance_to(pt[i + 1]) > 0.01:
			pa(f, pt[i], pt[i + 1], sp, sp, 4, c)


func pomo(f: RefCounted, p: Vector3, s: float, c: Color) -> void:      # il giglio in cima ai montanti
	pa(f, p, p + Vector3(0, 0.10 * s, 0), 0.05 * s, 0.10 * s, 5, c)
	pa(f, p + Vector3(0, 0.10 * s, 0), p + Vector3(0, 0.34 * s, 0), 0.10 * s, 0.006, 5, c)


## una parete di conci: centro della base, misure, file e quanti per fila; vuoto(x, y) = qui non ce n'e'
func parete_di(f: RefCounted, p: Vector3, s: Vector3, file: int, per: int, c: Color, vuoto := Callable()) -> void:
	var h := s.y / file
	for y in file:
		var x := -s.x * 0.5
		var m := s.x / per
		var primo := y % 2 == 1
		while x < s.x * 0.5 - 0.02:
			var l := minf(m * (0.5 if primo else 1.0), s.x * 0.5 - x)
			primo = false
			var ce := Vector3(x + l * 0.5, (y + 0.5) * h, 0)
			x += l
			if vuoto.is_valid() and vuoto.call(ce.x, ce.y):
				continue
			pz(f, p + ce + Vector3(0, 0, r.randf_range(-0.018, 0.018)), Vector3(l - 0.022, h - 0.02, s.z), c * r.randf_range(0.80, 1.16), Vector3(0, 0, r.randf_range(-0.8, 0.8)), 0.03)


func assi(p: Vector3, s: Vector3, n: int, c: Color, lungo_x := true) -> void:      # un piano di assi
	for i in n:
		var u := (i + 0.5) / n - 0.5
		if lungo_x:
			pz(legno, p + Vector3(r.randf_range(-0.02, 0.02), 0, u * s.z), Vector3(s.x + r.randf_range(-0.05, 0.02), s.y, s.z / n - 0.014), c * r.randf_range(0.85, 1.15))
		else:
			pz(legno, p + Vector3(u * s.x, 0, 0), Vector3(s.x / n - 0.014, s.y, s.z + r.randf_range(-0.04, 0.02)), c * r.randf_range(0.85, 1.15))


func barattolo(p: Vector3, ra: float, h: float, c: Color) -> void:
	tn(vetri, p, [Vector2(0.001, 0), Vector2(ra, 0.01), Vector2(ra * 1.05, h * 0.6), Vector2(ra * 0.6, h * 0.86), Vector2(ra * 0.7, h), Vector2(0.001, h)], 6, c)


func gocce(p: Vector3, l: float, n: int) -> void:      # sangue vecchio, a terra o sulla stoffa
	for i in n:
		disco(stoffa, p + Vector3(r.randf_range(-l, l), 0.002 * i, r.randf_range(-l, l) * 0.6), r.randf_range(0.04, 0.15), 7, SANGUE, 0.3)


## una mano secca che esce verso d
func mano(f: RefCounted, p: Vector3, d: Vector3, c: Color, s := 1.0) -> void:
	pa(f, p, p + d * 0.09 * s, 0.040 * s, 0.045 * s, 5, c)
	var la := d.cross(Vector3.UP if absf(d.y) < 0.8 else Vector3.BACK).normalized()
	for i in 4:
		var q := p + d * 0.08 * s + la * (i - 1.5) * 0.022 * s
		pa(f, q, q + (d + la * (i - 1.5) * 0.12).normalized() * 0.12 * s, 0.013 * s, 0.006 * s, 3, c)


# ------------------------------------------------------------------ case
func a_camino() -> void:
	const A := 0.50
	parete_di(muri, Vector3(0, 0, -0.02), Vector3(2.0, 1.36, 0.84), 6, 5, CONCIO, func(x: float, y: float) -> bool: return absf(x) < 0.52 and y < 1.05)
	pannello(vetri, 0, -0.10, A + 0.06, 0.0, 0.62, 0.52, SCURO * 0.35)
	pz(muri, Vector3(0, 0.04, 0.16), Vector3(2.05, 0.08, 0.96), CONCIO * 0.8)
	cordone(pietra, 0, 0.42, A, 0.06, 0.60, 0.50, 0.075, CONCIO * 1.25)
	cordone(pietra, 0, 0.36, A - 0.10, 0.06, 0.60, 0.42, 0.045, CONCIO * 0.8)
	pz(pietra, Vector3(0, 1.41, 0.05), Vector3(2.16, 0.11, 1.0), CONCIO * 1.2, Vector3.ZERO, 0.04)
	for y in 4:      # la cappa, a corsi che rientrano
		parete_di(muri, Vector3(0, 1.46 + y * 0.27, -0.16 - y * 0.03), Vector3(1.55 - y * 0.24, 0.27, 0.62 - y * 0.05), 1, 4 - y / 2, CONCIO * 0.85)
	for e: float in [-1.0, 1.0]:
		for i in 2:      # le mensole che reggono la trave
			pz(pietra, Vector3(e * 0.86, 1.24 - i * 0.10, 0.44 - i * 0.05), Vector3(0.20 - i * 0.04, 0.12, 0.16), CONCIO * 1.1)
	for i in 4:
		pa(legno, Vector3(-0.32, 0.14 + (i / 2) * 0.12, 0.02 + (i % 2) * 0.17), Vector3(0.33, 0.14 + (i / 2) * 0.12, 0.05 + (i % 2) * 0.13), 0.065, 0.055, 6, LEGNO * 0.4)
	for i in 6:
		cera.roccia(Vector3(r.randf_range(-0.30, 0.30), 0.11, r.randf_range(0.0, 0.28)), Vector3(0.07, 0.05, 0.07), BRACE)
	fiamma(Vector3(-0.08, 0.18, 0.08), 0.60, 0.17)
	fiamma(Vector3(0.18, 0.18, 0.10), 0.42, 0.12)
	for e: float in [-1.0, 1.0]:      # gli alari
		pa(ferro, Vector3(e * 0.40, 0.08, 0.40), Vector3(e * 0.40, 0.46, 0.40), 0.028, 0.022, 5, FERRO)
		pomo(ferro, Vector3(e * 0.40, 0.46, 0.40), 0.55, FERRO)
	teschio(Vector3(0.05, 1.60, 0.24), r.randf_range(-0.2, 0.2), 0.95, true)
	cero(Vector3(-0.72, 1.46, 0.22), 0.26)
	cero(Vector3(-0.54, 1.46, 0.30), 0.14)
	cero(Vector3(0.70, 1.46, 0.26), 0.19, false)
	barattolo(Vector3(0.88, 1.46, 0.16), 0.075, 0.22, RUGGINE)


func a_letto_casa() -> void:
	var l := LEGNO * r.randf_range(0.80, 1.0)
	qui = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.93, 0, 0))      # la testata, con l'arco intagliato
	assi(Vector3(0, 0.55, 0), Vector3(0.80, 0.80, 0.07), 5, l, false)
	pannello(legno, 0, 0.045, 0.30, 0.52, 0.80, 0.34, l * 0.55)
	cordone(legno, 0, 0.05, 0.40, 0.40, 0.90, 0.42, 0.045, l * 1.3)
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.43, 0, 0), Vector3(e * 0.43, 1.08, 0), 0.062, 0.050, 6, l * 1.15)
		pomo(legno, Vector3(e * 0.43, 1.06, 0), 0.9, l * 1.3)
	pa(ferro, Vector3(0, 0.80, 0.07), Vector3(0, 1.08, 0.07), 0.018, 0.018, 4, FERRO)
	pa(ferro, Vector3(-0.08, 0.99, 0.07), Vector3(0.08, 0.99, 0.07), 0.018, 0.018, 4, FERRO)
	qui = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.93, 0, 0))
	assi(Vector3(0, 0.38, 0), Vector3(0.80, 0.42, 0.06), 5, l, false)
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.43, 0, 0), Vector3(e * 0.43, 0.70, 0), 0.058, 0.048, 6, l * 1.15)
		pomo(legno, Vector3(e * 0.43, 0.68, 0), 0.7, l * 1.3)
	qui = Transform3D.IDENTITY
	for e: float in [-1.0, 1.0]:
		pz(legno, Vector3(0, 0.30, e * 0.40), Vector3(1.82, 0.18, 0.07), l)
	pz(stoffa, Vector3(0, 0.40, 0), Vector3(1.76, 0.20, 0.76), LINO * 0.85, Vector3.ZERO, 0.05)
	telo(func(u: float, v: float) -> Vector3:      # il cuscino, con l'infossatura della testa
		var a := (u - 0.5) * 2.0
		var b := (v - 0.5) * 2.0
		return Vector3(-0.68 + a * 0.17, 0.50 + 0.13 * sqrt(maxf(0.0, (1.0 - a * a * a * a) * (1.0 - b * b * b * b))) * (0.72 + 0.28 * absf(b)), b * 0.31), 6, 7, LINO * 1.15)
	var tinta: Color = [Color(0.112, 0.036, 0.036), Color(0.064, 0.069, 0.090), Color(0.096, 0.078, 0.046)][r.randi() % 3]
	var se := r.randf() * 9.0
	telo(func(u: float, v: float) -> Vector3:      # la coperta: pieghe, e giu' ai lati
		var b := (v - 0.5) * 2.0
		var giu := smoothstep(0.78, 1.0, absf(b))
		var y := 0.56 + 0.10 * pow(maxf(0.0, 1.0 - b * b), 0.7) * (0.55 + 0.45 * sin(u * 4.4 + se)) + 0.022 * sin(u * 21.0 + b * 4.0 + se)
		return Vector3(-0.44 + u * 1.32 + 0.03 * sin(b * 5.0 + se), y - giu * (0.24 + 0.05 * sin(u * 13.0 + se)), b * (0.42 + 0.03 * sin(u * 9.0))), 13, 9, tinta)
	telo(func(u: float, v: float) -> Vector3: return Vector3(-0.50 + u * 0.16, 0.645 - 0.10 * pow(absf(v - 0.5) * 2.0, 3.0), (v - 0.5) * 0.86), 2, 8, LINO)      # il risvolto
	for i in 5:      # le toppe
		var x := r.randf_range(-0.1, 0.75)
		pz(stoffa, Vector3(x, 0.655, r.randf_range(-0.22, 0.22)), Vector3(0.17, 0.02, 0.16), tinta * r.randf_range(1.3, 1.8), Vector3(0, r.randf_range(-20, 20), 0), 0.004)


func a_credenza() -> void:
	var l := LEGNO * r.randf_range(0.85, 1.05)
	pz(legno, Vector3(0, 0.05, 0), Vector3(1.94, 0.10, 0.72), l * 0.6)
	pz(legno, Vector3(0, 0.48, -0.03), Vector3(1.82, 0.78, 0.60), l * 0.7)
	for i in 3:
		var x := (i - 1) * 0.60
		pz(legno, Vector3(x, 0.48, 0.285), Vector3(0.54, 0.74, 0.045), l)
		pannello(legno, x, 0.312, 0.17, 0.20, 0.46, 0.26, l * 0.45)
		cordone(legno, x, 0.315, 0.18, 0.20, 0.46, 0.28, 0.022, l * 1.35, 3)
		pa(ferro, Vector3(x + 0.22, 0.45, 0.31), Vector3(x + 0.22, 0.45, 0.36), 0.028, 0.022, 5, FERRO)
	assi(Vector3(0, 0.91, 0.0), Vector3(2.0, 0.07, 0.76), 3, l * 1.2)
	assi(Vector3(0, 1.38, -0.33), Vector3(1.80, 0.88, 0.05), 8, l * 0.55, false)
	for y: float in [1.28, 1.64]:
		pz(legno, Vector3(0, y, -0.19), Vector3(1.80, 0.045, 0.32), l * 1.15)
	for e: float in [-1.0, 1.0]:
		pz(legno, Vector3(e * 0.93, 1.38, -0.20), Vector3(0.07, 0.94, 0.34), l * 1.1)
		pomo(legno, Vector3(e * 0.93, 1.85, -0.20), 0.9, l * 1.3)
	for i in 8:      # la cimasa: denti a punta
		pa(legno, Vector3(-0.77 + i * 0.22, 1.84, -0.28), Vector3(-0.77 + i * 0.22, 2.0 + (0.10 if i in [3, 4] else 0.0), -0.28), 0.10, 0.012, 4, l * 1.1)
	pz(legno, Vector3(0, 1.84, -0.20), Vector3(1.94, 0.06, 0.40), l * 1.2)
	for riga: float in [0.945, 1.305, 1.665]:
		var x := -0.74 + r.randf_range(0.0, 0.1)
		while x < 0.78:
			var z := -0.16 if riga > 1.0 else r.randf_range(-0.12, 0.16)
			match r.randi() % 6:
				0: barattolo(Vector3(x, riga, z), 0.08, 0.22, RUGGINE * 0.8)
				1: barattolo(Vector3(x, riga, z), 0.055, 0.25, Color(0.045, 0.070, 0.050))
				2:
					teschio(Vector3(x, riga + 0.13, z), r.randf_range(-0.4, 0.4), 0.72)
				3:
					ferro.t = Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(x, riga + 0.13, z - 0.10))
					ferro.tornito([Vector2(0.001, 0.0), Vector2(0.09, -0.005), Vector2(0.135, 0.025), Vector2(0.10, 0.012), Vector2(0.001, 0.004)], 9, FERRO * 1.7, 0.05)
					ferro.t = Transform3D.IDENTITY
				4: cero(Vector3(x, riga, z), r.randf_range(0.10, 0.20), riga < 1.0)
				5:
					for q in 3:
						pz(stoffa, Vector3(x, riga + 0.03 + q * 0.055, z), Vector3(0.20, 0.05, 0.15), [VINO * 0.8, CUOIO * 0.8, Color(0.04, 0.05, 0.05)][q], Vector3(0, r.randf_range(-15, 15), 0))
			x += r.randf_range(0.23, 0.36)


func a_tavolo_casa() -> void:
	var l := LEGNO * r.randf_range(0.95, 1.15)
	assi(Vector3(0, 0.77, 0), Vector3(1.90, 0.075, 0.90), 5, l * 1.15)
	for e: float in [-1.0, 1.0]:      # i cavalletti, a croce di sant'Andrea
		pa(legno, Vector3(e * 0.72, 0, -0.34), Vector3(e * 0.72, 0.74, 0.26), 0.055, 0.050, 4, l * 0.75)
		pa(legno, Vector3(e * 0.72, 0, 0.34), Vector3(e * 0.72, 0.74, -0.26), 0.055, 0.050, 4, l * 0.70)
		pz(legno, Vector3(e * 0.72, 0.70, 0), Vector3(0.11, 0.07, 0.82), l * 0.8)
	pa(legno, Vector3(-0.72, 0.37, 0), Vector3(0.72, 0.37, 0), 0.04, 0.04, 4, l * 0.7)
	telo(func(u: float, v: float) -> Vector3:      # la passatoia macchiata, che pende davanti
		return Vector3((u - 0.5) * 0.46 + 0.02 * sin(v * 9.0), (0.818 if v < 0.82 else 0.818 - (v - 0.82) * 1.7), -0.42 + minf(v, 0.84) * 1.06), 4, 9, VINO * 0.62)
	for x: float in [-0.62, 0.58]:
		tn(ferro, Vector3(x, 0.81, 0.18), [Vector2(0.001, 0), Vector2(0.07, 0), Vector2(0.13, 0.03), Vector2(0.10, 0.022), Vector2(0.001, 0.014)], 8, FERRO * 1.6)
		pa(ferro, Vector3(x + 0.20, 0.82, 0.28), Vector3(x + 0.19, 0.82, 0.10), 0.016, 0.004, 3, FERRO * 1.9)
		osso(Vector3(x - 0.06, 0.845, 0.16), Vector3(x + 0.05, 0.845, 0.21), 0.6)
	teschio(Vector3(-0.02, 0.98, -0.18), r.randf_range(-0.3, 0.3), 0.85)      # il portacandele
	cero(Vector3(-0.02, 1.06, -0.20), 0.15, true, 0.9)
	cero(Vector3(0.20, 0.81, -0.26), 0.10)
	pa(stoffa, Vector3(0.36, 0.86, -0.20), Vector3(0.62, 0.86, -0.12), 0.085, 0.060, 6, Color(0.130, 0.076, 0.036))      # il pane nero
	barattolo(Vector3(-0.42, 0.81, -0.24), 0.075, 0.24, RUGGINE * 0.8)


func a_sedia_casa() -> void:
	var l := LEGNO * r.randf_range(0.95, 1.2)
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.20, 0, -0.20), Vector3(e * 0.19, 1.16, -0.27), 0.036, 0.028, 5, l)
		pomo(legno, Vector3(e * 0.19, 1.15, -0.27), 0.6, l * 1.2)
		pa(legno, Vector3(e * 0.21, 0, 0.20), Vector3(e * 0.20, 0.46, 0.18), 0.036, 0.034, 5, l)
		pa(legno, Vector3(e * 0.20, 0.20, -0.20), Vector3(e * 0.20, 0.20, 0.19), 0.020, 0.020, 4, l * 0.8)
	pa(legno, Vector3(-0.20, 0.24, 0.19), Vector3(0.20, 0.24, 0.19), 0.020, 0.020, 4, l * 0.8)
	for i in 5:      # la paglia, un po' sfondata
		pz(stoffa, Vector3(0, 0.46 - 0.018 * (2 - absf(i - 2.0)), -0.16 + i * 0.08), Vector3(0.44, 0.05, 0.075), PAGLIA * (0.72 + 0.10 * (i % 2)))
	qui = Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0, -0.21))
	cordone(legno, 0, 0, 0.17, 0.56, 0.86, 0.28, 0.024, l * 1.1, 3)
	for x: float in [-0.07, 0.0, 0.07]:
		pa(legno, Vector3(x, 0.60, 0), Vector3(x, 1.04 if x == 0.0 else 0.98, 0), 0.015, 0.015, 4, l * 0.85)
	pa(legno, Vector3(-0.19, 0.60, 0), Vector3(0.19, 0.60, 0), 0.024, 0.024, 4, l)


func a_lume_casa() -> void:
	var l := LEGNO * 0.95
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			pa(legno, Vector3(ex * 0.23, 0, ez * 0.23), Vector3(ex * 0.18, 0.58, ez * 0.18), 0.038, 0.032, 5, l * 0.8)
	pz(legno, Vector3(0, 0.46, 0), Vector3(0.44, 0.20, 0.44), l * 0.8)
	pa(ferro, Vector3(0, 0.46, 0.22), Vector3(0, 0.46, 0.26), 0.026, 0.022, 5, FERRO)
	assi(Vector3(0, 0.60, 0), Vector3(0.58, 0.05, 0.58), 3, l * 1.2)
	tn(ferro, Vector3(0.02, 0.625, -0.02), [Vector2(0.001, 0), Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0.06, 0.05), Vector2(0.10, 0.10), Vector2(0.001, 0.10)], 8, FERRO)
	for i in 6:      # la gabbia del lume
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		pa(ferro, Vector3(0.02, 0.72, -0.02) + d * 0.10, Vector3(0.02, 0.98, -0.02) + d * 0.085, 0.010, 0.010, 3, FERRO)
	pa(ferro, Vector3(0.02, 0.97, -0.02), Vector3(0.02, 1.12, -0.02), 0.13, 0.012, 6, FERRO)
	pa(cera, Vector3(0.02, 0.72, -0.02), Vector3(0.02, 0.82, -0.02), 0.045, 0.060, 5, FUOCO)
	pa(cera, Vector3(0.02, 0.82, -0.02), Vector3(0.02, 0.96, -0.02), 0.060, 0.010, 5, FUOCO)
	pz(stoffa, Vector3(-0.17, 0.655, 0.16), Vector3(0.20, 0.055, 0.15), VINO * 0.8, Vector3(0, 24, 0))
	cero(Vector3(0.21, 0.625, 0.18), 0.08, false, 0.8)


func a_guardaroba() -> void:
	var l := LEGNO * r.randf_range(0.70, 0.88)
	pz(legno, Vector3(0, 0.07, -0.04), Vector3(1.84, 0.14, 0.76), l * 0.65)
	pz(legno, Vector3(0, 1.00, -0.08), Vector3(1.66, 1.74, 0.60), l * 0.6)
	for e: float in [-1.0, 1.0]:
		var x := e * 0.40
		assi(Vector3(x, 1.00, 0.24), Vector3(0.72, 1.66, 0.05), 3, l, false)
		pannello(legno, x, 0.272, 0.22, 0.98, 1.34, 0.36, l * 0.42)
		cordone(legno, x, 0.275, 0.24, 0.96, 1.34, 0.40, 0.026, l * 1.4)
		pa(legno, Vector3(x, 0.98, 0.28), Vector3(x, 1.66, 0.28), 0.018, 0.018, 4, l * 1.3)      # il traforo
		pannello(legno, x, 0.272, 0.22, 0.26, 0.56, 0.24, l * 0.42)
		cordone(legno, x, 0.275, 0.24, 0.24, 0.56, 0.28, 0.024, l * 1.4, 3)
		pa(ferro, Vector3(e * 0.07, 0.98, 0.28), Vector3(e * 0.07, 0.84, 0.31), 0.020, 0.026, 4, FERRO)
		pz(legno, Vector3(e * 0.85, 1.00, 0.0), Vector3(0.12, 1.80, 0.70), l * 1.15)
		pomo(legno, Vector3(e * 0.85, 1.98, 0.20), 1.2, l * 1.3)
		pomo(legno, Vector3(e * 0.85, 1.98, -0.24), 1.2, l * 1.3)
	pz(legno, Vector3(0, 1.93, -0.04), Vector3(1.90, 0.12, 0.80), l * 1.2, Vector3.ZERO, 0.04)
	qui = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.26))      # il frontone
	pannello(legno, 0, 0, 0.62, 1.98, 2.0, 0.32, l)
	cordone(legno, 0, 0.01, 0.64, 1.98, 2.0, 0.36, 0.035, l * 1.35)
	qui = Transform3D.IDENTITY
	teschio(Vector3(0, 2.10, 0.28), 0.0, 0.75)
	pz(legno, Vector3(-0.36, 2.08, -0.20), Vector3(0.52, 0.18, 0.36), CUOIO, Vector3(0, r.randf_range(-12, 12), 0))
	pa(stoffa, Vector3(0.02, 0.90, 0.255), Vector3(0.03, 0.42, 0.30), 0.035, 0.055, 4, VINO * 0.7)      # un lembo di veste, rimasto fra le ante


func a_tappeto_casa() -> void:
	var tinte: Array = [[VINO * 0.72, Color(0.050, 0.038, 0.034)], [Color(0.046, 0.052, 0.062), Color(0.082, 0.066, 0.046)], [Color(0.058, 0.052, 0.034), Color(0.070, 0.026, 0.024)]]
	var q: Array = tinte[r.randi() % 3]
	var c: Color = q[0]
	var d: Color = q[1]
	var strato := func(a: Vector2, b: Vector2, y: float, col: Color, nx: int, nz: int) -> void:
		for i in nx:
			for j in nz:
				var x0 := lerpf(a.x, b.x, float(i) / nx)
				var x1 := lerpf(a.x, b.x, float(i + 1) / nx)
				var z0 := lerpf(a.y, b.y, float(j) / nz)
				var z1 := lerpf(a.y, b.y, float(j + 1) / nz)
				stoffa.faccia(PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]), Vector3(x0, -1, z0), Vector3.RIGHT, _v(col, 0.045))
	strato.call(Vector2(-1.35, -0.85), Vector2(1.35, 0.85), 0.050, d, 9, 6)
	strato.call(Vector2(-1.22, -0.73), Vector2(1.22, 0.73), 0.056, LINO * 0.42, 8, 5)
	strato.call(Vector2(-1.17, -0.68), Vector2(1.17, 0.68), 0.062, c, 9, 5)
	for i in 3:      # tre losanghe con la croce
		var x := (i - 1) * 0.74
		for g: Array in [[0.40, 0.068, d], [0.33, 0.073, LINO * 0.40], [0.29, 0.078, c * 0.75]]:
			var m: float = g[0]
			stoffa.faccia(PackedVector3Array([Vector3(x - m * 0.8, g[1], 0), Vector3(x, g[1], -m * 1.35), Vector3(x + m * 0.8, g[1], 0), Vector3(x, g[1], m * 1.35)]), Vector3(x, -1, 0), Vector3.RIGHT, _v(g[2], 0.05))
		pz(stoffa, Vector3(x, 0.082, 0), Vector3(0.045, 0.006, 0.44), LINO * 0.50, Vector3.ZERO, 0.001)
		pz(stoffa, Vector3(x, 0.083, -0.07), Vector3(0.24, 0.006, 0.045), LINO * 0.50, Vector3.ZERO, 0.001)
	for i in 3:      # dove e' consumato fino alla trama
		disco(stoffa, Vector3(r.randf_range(-1.0, 1.0), 0.086, r.randf_range(-0.5, 0.5)), r.randf_range(0.10, 0.18), 8, d * 0.75, 0.4)
	for e: float in [-1.0, 1.0]:
		for i in 14:
			if r.randf() < 0.85:
				pz(stoffa, Vector3(e * 1.40, 0.045, -0.78 + i * 0.12), Vector3(r.randf_range(0.08, 0.16), 0.012, 0.028), LINO * 0.45, Vector3(0, r.randf_range(-18, 18), 0), 0.002)


func a_paiolo() -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		pa(ferro, Vector3(cos(a) * 0.44, 0, sin(a) * 0.44), Vector3(cos(a) * 0.03, 1.36, sin(a) * 0.03), 0.030, 0.024, 5, FERRO)
	catena(ferro, [Vector3(0, 1.34, 0), Vector3(0, 1.08, 0)], 0.018, 0.018, 4, FERRO)
	for i in 7:
		var a := TAU * i / 7.0
		muri.roccia(Vector3(cos(a) * 0.34, 0.06, sin(a) * 0.34), Vector3(0.12, 0.10, 0.10), _v(CONCIO * 0.8, 0.2))
	for i in 5:
		cera.roccia(Vector3(r.randf_range(-0.16, 0.16), 0.06, r.randf_range(-0.16, 0.16)), Vector3(0.08, 0.05, 0.07), BRACE)
	tn(ferro, Vector3(0, 0.26, 0), [Vector2(0.001, 0), Vector2(0.17, 0.03), Vector2(0.31, 0.17), Vector2(0.34, 0.33), Vector2(0.29, 0.47), Vector2(0.35, 0.52), Vector2(0.35, 0.56), Vector2(0.28, 0.55), Vector2(0.27, 0.48)], 11, FERRO * 1.15)
	disco(vetri, Vector3(0, 0.765, 0), 0.28, 11, [Color(0.075, 0.034, 0.018), Color(0.050, 0.058, 0.022)][r.randi() % 2])
	for e: float in [-1.0, 1.0]:
		catena(ferro, [Vector3(e * 0.34, 0.76, 0), Vector3(e * 0.24, 0.98, 0), Vector3(0, 1.08, 0)], 0.018, 0.016, 4, FERRO)
	for i in 3:
		vetri.roccia(Vector3(r.randf_range(-0.14, 0.14), 0.77, r.randf_range(-0.14, 0.14)), Vector3(0.045, 0.025, 0.045), Color(0.11, 0.075, 0.03))
	osso(Vector3(0.10, 0.74, 0.06), Vector3(0.24, 0.95, 0.16), 0.8)


func a_culla() -> void:
	var l := LEGNO * 0.9
	for x: float in [-0.34, 0.36]:
		catena(legno, [Vector3(x, 0.17, -0.36), Vector3(x, 0.06, -0.17), Vector3(x, 0.03, 0), Vector3(x, 0.06, 0.17), Vector3(x, 0.17, 0.36)], 0.036, 0.036, 4, l * 0.7)
	for e: float in [-1.0, 1.0]:
		for i in 2:
			pz(legno, Vector3(0, 0.27 + i * 0.13, e * (0.21 + i * 0.022)), Vector3(0.78, 0.12, 0.04), l * (1.0 + i * 0.15), Vector3(e * 10, 0, 0))
	pz(legno, Vector3(0.38, 0.34, 0), Vector3(0.05, 0.36, 0.46), l)
	pomo(legno, Vector3(0.38, 0.52, 0.20), 0.5, l * 1.3)
	pomo(legno, Vector3(0.38, 0.52, -0.20), 0.5, l * 1.3)
	qui = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.38, 0, 0))      # il capotto ad arco acuto
	pannello(legno, 0, 0.0, 0.25, 0.16, 0.56, 0.34, l * 0.7)
	for z: float in [0.0, 0.14, 0.27]:
		cordone(legno, 0, z, 0.26, 0.48, 0.58, 0.36, 0.034, l * 1.15, 3)
	qui = Transform3D.IDENTITY
	telo(func(u: float, v: float) -> Vector3:      # la copertina smossa: sotto non c'e' nessuno
		var b := (v - 0.5) * 2.0
		return Vector3(-0.26 + u * 0.60, 0.40 + 0.05 * sin(u * 8.0) * (1.0 - b * b) + 0.02 * sin(b * 7.0 + u * 5.0), b * 0.20), 7, 6, VINO * 0.6)
	pz(stoffa, Vector3(-0.24, 0.42, 0), Vector3(0.18, 0.07, 0.28), LINO * 0.9)
	telo(func(u: float, v: float) -> Vector3:      # il velo strappato, sul capotto
		var b := (v - 0.5) * 2.0
		return Vector3(-0.36 + u * 0.34, 0.99 - 0.34 * pow(absf(b), 1.4) - u * 0.05, b * (0.30 + 0.02 * sin(u * 9.0))), 3, 8, LINO * 0.62, 0.16)


# ------------------------------------------------------------------ cripte
func a_ceri() -> void:
	tn(ferro, Vector3.ZERO, [Vector2(0.001, 0), Vector2(0.42, 0.0), Vector2(0.45, 0.07), Vector2(0.40, 0.055), Vector2(0.001, 0.05)], 10, FERRO)
	for i in 10:
		var a := TAU * i / 10.0
		pa(ferro, Vector3(cos(a) * 0.43, 0.05, sin(a) * 0.43), Vector3(cos(a) * 0.47, 0.19, sin(a) * 0.47), 0.022, 0.003, 4, FERRO)
	for i in 3:      # la cera di anni, a gobbe
		var a := TAU * i / 3.0 + r.randf()
		tn(cera, Vector3(cos(a) * 0.13, 0.04, sin(a) * 0.13), [Vector2(0.20, 0), Vector2(0.17, 0.04), Vector2(0.09, 0.08), Vector2(0.001, 0.09)], 7, CERA * 0.62)
	teschio(Vector3(0.18, 0.17, 0.20), r.randf_range(-0.3, 0.5), 0.75)
	cero(Vector3(0.18, 0.24, 0.19), 0.12)
	var h := [0.58, 0.44, 0.36, 0.30, 0.24, 0.18, 0.12, 0.34]
	for i in 8:
		var a := TAU * i / 7.0 + r.randf_range(-0.2, 0.2)
		var d := 0.02 if i == 0 else r.randf_range(0.16, 0.31)
		if i > 0 and Vector2(cos(a) * d - 0.18, sin(a) * d - 0.20).length() < 0.16:
			continue
		cero(Vector3(cos(a) * d, 0.07, sin(a) * d - 0.02), h[i] * r.randf_range(0.85, 1.1), i < 3 or r.randf() < 0.7)


func a_teschi() -> void:
	for i in 5:
		var a := r.randf() * TAU
		var p := Vector3(r.randf_range(-0.26, 0.26), 0.04, r.randf_range(-0.26, 0.26))
		osso(p - Vector3(cos(a), 0, sin(a)) * 0.20, p + Vector3(cos(a), 0.15, sin(a)) * 0.20)
	for i in 6:
		var a := TAU * i / 6.0 + r.randf_range(-0.25, 0.25)
		teschio(Vector3(cos(a) * 0.29, 0.15, sin(a) * 0.29), PI / 2 - a + r.randf_range(-0.7, 0.7), r.randf_range(0.80, 0.98))
	for i in 3:
		var a := TAU * i / 3.0 + r.randf()
		teschio(Vector3(cos(a) * 0.14, 0.36, sin(a) * 0.14), PI / 2 - a + r.randf_range(-0.6, 0.6), 0.88)
	teschio(Vector3(0.02, 0.56, 0), r.randf_range(-0.4, 0.4), 0.95, r.randf() < 0.4)


func a_catafalco() -> void:
	pz(muri, Vector3(0, 0.08, 0), Vector3(2.92, 0.16, 1.12), CONCIO * 0.75, Vector3.ZERO, 0.05)
	pz(muri, Vector3(0, 0.22, 0), Vector3(2.70, 0.12, 0.98), CONCIO * 0.9, Vector3.ZERO, 0.05)
	pz(muri, Vector3(0, 0.46, 0), Vector3(2.44, 0.42, 0.78), CONCIO * 0.55)
	for i in 6:      # gli archetti ciechi del fronte, con un teschio per uno
		var x := -1.0 + i * 0.40
		cordone(pietra, x, 0.42, 0.16, 0.28, 0.46, 0.17, 0.028, CONCIO * 1.15, 3)
		if i % 2 == 0:
			teschio(Vector3(x, 0.42, 0.40), 0.0, 0.62)
	pz(pietra, Vector3(0, 0.70, 0), Vector3(2.66, 0.09, 0.98), CONCIO * 1.15, Vector3.ZERO, 0.035)
	telo(func(u: float, v: float) -> Vector3:      # il sudario: testa, petto, mani giunte, piedi
		var x := -1.12 + u * 2.24
		var b := (v - 0.5) * 2.0
		var alto := 0.02 + 0.30 * exp(-pow((x + 0.90) / 0.15, 4.0)) + 0.25 * exp(-pow((x + 0.38) / 0.30, 4.0)) + 0.17 * exp(-pow((x - 0.42) / 0.50, 4.0)) + 0.31 * exp(-pow((x - 1.0) / 0.09, 2.0))
		var largo := 0.15 if x < -0.72 else (0.31 if x < -0.02 else 0.20)
		var y := 0.755 + alto * exp(-pow(b * 0.46 / largo, 4.0))
		var giu := smoothstep(0.80, 1.0, absf(b))
		return Vector3(x, y - giu * (0.20 + 0.07 * sin(x * 8.0)), b * (0.49 + giu * 0.03)), 30, 15, LINO * 0.80, 0.0, 0.02)
	pa(pietra, Vector3(-0.28, 0.84, 0.34), Vector3(-0.24, 0.52, 0.56), 0.040, 0.030, 5, OSSO * 0.8)      # il braccio e' scivolato fuori
	mano(pietra, Vector3(-0.24, 0.52, 0.56), Vector3(0.05, -1, 0.04).normalized(), OSSO * 0.8)
	for e: float in [-1.0, 1.0]:
		cero(Vector3(e * 1.27, 0.745, 0.36), 0.30 if e < 0 else 0.20)
		cero(Vector3(e * 1.27, 0.745, -0.34), 0.16 if e < 0 else 0.26)
	disco(stoffa, Vector3(-0.45, 1.0, 0.02), 0.09, 7, SANGUE * 0.9, 0.3)


func a_ossario() -> void:
	pz(muri, Vector3(0, 0.80, -0.32), Vector3(1.92, 1.60, 0.26), SCURO * 0.6)
	for e: float in [-1.0, 1.0]:
		parete_di(muri, Vector3(e * 0.90, 0, -0.08), Vector3(0.20, 1.60, 0.62), 5, 1, CONCIO)
		pinnacolo(Vector3(e * 0.90, 1.70, -0.08), 0.12, 0.20, 0.42)
	for y in 5:
		if y % 2 == 0:
			for i in 9:
				for q in 2:
					var p := Vector3(-0.70 + i * 0.175, 0.10 + y * 0.31 + q * 0.14, r.randf_range(-0.05, 0.05))
					pa(pietra, p, p + Vector3(0, 0, 0.12), 0.060, 0.076, 6, OSSO * r.randf_range(0.6, 0.95))
					pa(pietra, p + Vector3(0, 0, 0.115), p + Vector3(0, 0, 0.125), 0.040, 0.034, 5, OSSO * 0.4)
		else:
			for i in 5:
				teschio(Vector3(-0.64 + i * 0.32 + r.randf_range(-0.03, 0.03), 0.18 + y * 0.31, 0.04), r.randf_range(-0.25, 0.25), 1.0)
	pz(pietra, Vector3(0, 1.66, -0.10), Vector3(2.04, 0.11, 0.72), CONCIO * 1.1, Vector3.ZERO, 0.04)
	teschio(Vector3(-0.36, 1.85, 0.0), 0.2, 1.05)
	teschio(Vector3(0.05, 1.83, 0.04), -0.3, 0.9)
	cero(Vector3(0.42, 1.715, 0.05), 0.18, false)


## una figura velata: alta s, le mani giunte
func velata(f: RefCounted, p: Vector3, c: Color, s := 1.0, china := 0.10) -> void:
	qui = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), p)
	veste(f, Vector3.ZERO, [Vector2(0.44, 0), Vector2(0.36, 0.22), Vector2(0.27, 0.70), Vector2(0.25, 1.02), Vector2(0.29, 1.20), Vector2(0.17, 1.38)], 9, 0.13, c)
	veste(f, Vector3(0, 0, china * 0.6), [Vector2(0.31, 1.12), Vector2(0.24, 1.34), Vector2(0.175, 1.46), Vector2(0.165, 1.62), Vector2(0.10, 1.74), Vector2(0.015, 1.78)], 7, 0.07, c * 1.08, 0.95)
	pa(f, Vector3(0, 1.52, china + 0.10), Vector3(0, 1.50, china + 0.17), 0.085, 0.060, 6, c * 0.72)      # il viso sotto il velo: solo un'ombra
	for e: float in [-1.0, 1.0]:
		pa(f, Vector3(e * 0.25, 1.22, 0.02), Vector3(e * 0.24, 0.98, 0.22), 0.090, 0.095, 6, c)
		pa(f, Vector3(e * 0.24, 0.98, 0.22), Vector3(e * 0.03, 1.08, 0.36), 0.090, 0.045, 6, c)
	pa(f, Vector3(0, 1.04, 0.35), Vector3(0, 1.24, 0.37), 0.050, 0.018, 5, c * 1.15)
	qui = Transform3D.IDENTITY


func _basamento(c: Color, h: float, l := 0.92) -> void:
	pz(pietra, Vector3(0, h * 0.22, 0), Vector3(l, h * 0.44, l), c * 0.72, Vector3.ZERO, 0.04)
	pz(pietra, Vector3(0, h * 0.62, 0), Vector3(l * 0.80, h * 0.40, l * 0.80), c * 0.88)
	pz(pietra, Vector3(0, h * 0.92, 0), Vector3(l * 0.92, h * 0.20, l * 0.92), c, Vector3.ZERO, 0.03)


func a_statua_velata() -> void:
	_basamento(CONCIO * 1.05, 0.40)
	velata(pietra, Vector3(0, 0.40, 0), MARMO * 0.88, 1.0)
	for i in 3:
		cero(Vector3(r.randf_range(-0.34, 0.34), 0.40, 0.39), r.randf_range(0.06, 0.16), false, 0.8)


func a_cippo() -> void:
	pz(muri, Vector3(0, 0.08, 0), Vector3(0.98, 0.16, 0.84), CONCIO * 0.65, Vector3.ZERO, 0.05)
	pz(muri, Vector3(0, 0.21, -0.05), Vector3(0.80, 0.12, 0.52), CONCIO * 0.85)
	qui = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.09, 0.02), 0, r.randf_range(-0.07, 0.07))), Vector3(0, 0.24, -0.08))
	for z: float in [0.11, -0.11]:      # la stele ad arco acuto
		pannello(pietra, 0, z, 0.32, 0, 0.66, 0.40, CONCIO * (1.05 if z > 0 else 0.6))
	var q := ogiva(0.32, 0.66, 0.40)
	pietra.t = qui
	for i in q.size() - 1:
		pietra.faccia(PackedVector3Array([Vector3(q[i].x, q[i].y, -0.11), Vector3(q[i + 1].x, q[i + 1].y, -0.11), Vector3(q[i + 1].x, q[i + 1].y, 0.11), Vector3(q[i].x, q[i].y, 0.11)]), Vector3(0, 0.6, 0), Vector3.BACK, _v(CONCIO * 1.2, 0.05))
	for e: float in [-1.0, 1.0]:
		pietra.faccia(PackedVector3Array([Vector3(e * 0.32, 0, -0.11), Vector3(e * 0.32, 0.66, -0.11), Vector3(e * 0.32, 0.66, 0.11), Vector3(e * 0.32, 0, 0.11)]), Vector3(0, 0.3, 0), Vector3.UP, _v(CONCIO * 0.95, 0.05))
	pietra.t = Transform3D.IDENTITY
	cordone(pietra, 0, 0.12, 0.27, 0.05, 0.64, 0.34, 0.026, CONCIO * 1.3)
	pz(pietra, Vector3(0, 0.62, 0.125), Vector3(0.05, 0.40, 0.03), SCURO * 0.6)
	pz(pietra, Vector3(0, 0.70, 0.127), Vector3(0.24, 0.05, 0.03), SCURO * 0.6)
	for i in 3:
		pz(pietra, Vector3(r.randf_range(-0.02, 0.02), 0.34 - i * 0.08, 0.122), Vector3(0.34 - i * 0.06, 0.022, 0.02), SCURO * 0.7)
	qui = Transform3D.IDENTITY
	teschio(Vector3(0.26, 0.28, 0.26), -0.3, 0.8)
	cero(Vector3(-0.30, 0.16, 0.28), 0.12, false)
	for i in 4:
		pa(stoffa, Vector3(-0.08 + i * 0.05, 0.17, 0.32), Vector3(-0.02 + i * 0.03, 0.22, 0.14), 0.010, 0.030, 4, VINO * 0.8 if i % 2 == 0 else ALGA)


func a_arca_ossa() -> void:
	pz(pietra, Vector3(0, 0.05, 0), Vector3(1.04, 0.10, 0.70), CONCIO * 0.75, Vector3.ZERO, 0.03)
	pz(pietra, Vector3(0, 0.28, 0), Vector3(0.90, 0.38, 0.54), CONCIO * 0.9)
	for i in 3:
		cordone(pietra, -0.29 + i * 0.29, 0.285, 0.105, 0.12, 0.27, 0.13, 0.020, CONCIO * 1.3, 3)
	teschio(Vector3(0, 0.27, 0.26), 0, 0.6)
	pz(pietra, Vector3(0, 0.465, 0), Vector3(0.82, 0.02, 0.44), SCURO * 0.4)
	for i in 5:
		osso(Vector3(-0.30 + i * 0.11, 0.49, 0.18), Vector3(-0.22 + i * 0.12, 0.51 + r.randf() * 0.04, -0.12), 0.8)
	teschio(Vector3(-0.24, 0.58, 0.08), r.randf_range(-0.4, 0.2), 0.85)
	qui = Transform3D(Basis.from_euler(Vector3(0, r.randf_range(0.10, 0.30), -0.10)), Vector3(0.20, 0.57, -0.06))      # il coperchio smosso
	pz(pietra, Vector3.ZERO, Vector3(0.86, 0.09, 0.64), CONCIO * 1.15, Vector3.ZERO, 0.03)
	pz(pietra, Vector3(0, 0.06, 0), Vector3(0.62, 0.05, 0.36), CONCIO * 1.05, Vector3.ZERO, 0.03)
	pa(ferro, Vector3(-0.22, 0.095, 0), Vector3(0.22, 0.095, 0), 0.020, 0.020, 4, FERRO)
	pa(ferro, Vector3(-0.08, 0.095, -0.10), Vector3(-0.08, 0.095, 0.10), 0.020, 0.020, 4, FERRO)
	qui = Transform3D.IDENTITY


func a_clessidra() -> void:
	for y: float in [0.0, 1.86]:
		tn(legno, Vector3(0, y, 0), [Vector2(0.001, 0), Vector2(0.50, 0.0), Vector2(0.52, 0.07), Vector2(0.44, 0.13), Vector2(0.40, 0.17), Vector2(0.001, 0.17)], 8, EBANO * 1.4)
	for i in 4:      # le colonne: femori legati uno sull'altro
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a) * 0.42, 0, sin(a) * 0.42)
		for k in 3:
			osso(d + Vector3(0, 0.20 + k * 0.56, 0), d + Vector3(0, 0.72 + k * 0.56, 0), 1.35)
	var v := Color(0.070, 0.088, 0.086)
	tn(vetri, Vector3(0, 0.17, 0), [Vector2(0.30, 0.0), Vector2(0.33, 0.25), Vector2(0.22, 0.62), Vector2(0.05, 0.82), Vector2(0.05, 0.88), Vector2(0.22, 1.08), Vector2(0.33, 1.44), Vector2(0.30, 1.69)], 9, v)
	tn(vetri, Vector3(0, 0.17, 0), [Vector2(0.335, 0.0), Vector2(0.345, 0.25), Vector2(0.30, 0.38)], 9, OSSO * 0.85)
	tn(ferro, Vector3(0, 0.96, 0), [Vector2(0.07, 0), Vector2(0.09, 0.05), Vector2(0.07, 0.12)], 8, ORO)
	teschio(Vector3(0, 2.18, 0), 0.0, 1.15)
	for e: float in [-1.0, 1.0]:      # ali di pipistrello, piccole
		for i in 3:
			pa(ferro, Vector3(e * 0.14, 2.10, -0.05), Vector3(e * (0.50 - i * 0.08), 2.36 - i * 0.14, -0.08), 0.022, 0.006, 4, FERRO)


func a_orologio_fermo() -> void:
	var l := LEGNO * 0.8
	qui = Transform3D(Basis(Vector3.BACK, r.randf_range(-0.06, 0.06)), Vector3.ZERO)
	pz(legno, Vector3(0, 0.12, 0), Vector3(0.78, 0.24, 0.52), l * 0.7, Vector3.ZERO, 0.04)
	var sag := PackedVector2Array([Vector2(-0.20, 0.24), Vector2(-0.35, 1.12), Vector2(-0.24, 1.60), Vector2(0.24, 1.60), Vector2(0.35, 1.12), Vector2(0.20, 0.24)])
	for f: Array in [[1.0, 0.20, l], [0.72, 0.225, SCURO * 0.5]]:      # la cassa ha la sagoma di una bara
		var q := PackedVector3Array()
		for p in sag:
			q.append(Vector3(p.x * f[0], 0.92 + (p.y - 0.92) * lerpf(1.0, f[0], 0.5), f[1]))
		legno.t = qui
		legno.faccia(q, Vector3(0, 0.9, -1), Vector3.UP, _v(f[2], 0.05))
	for i in 6:
		var a := sag[i]
		var b := sag[(i + 1) % 6]
		legno.faccia(PackedVector3Array([Vector3(a.x, a.y, -0.20), Vector3(b.x, b.y, -0.20), Vector3(b.x, b.y, 0.20), Vector3(a.x, a.y, 0.20)]), Vector3(0, 0.9, 0), Vector3.UP, _v(l * 0.85, 0.06))
		legno.t = Transform3D.IDENTITY
		pa(legno, Vector3(a.x, a.y, 0.21), Vector3(b.x, b.y, 0.21), 0.024, 0.024, 4, l * 1.4)
		legno.t = qui
	legno.t = Transform3D.IDENTITY
	pa(ferro, Vector3(0.0, 1.45, 0.25), Vector3(0.09, 0.82, 0.25), 0.014, 0.014, 4, ORO)
	qui = qui * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.09, 0.76, 0.24))
	tn(ferro, Vector3.ZERO, [Vector2(0.11, 0), Vector2(0.09, 0.03), Vector2(0.001, 0.035)], 9, ORO)
	qui = Transform3D(qui.basis * Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	pz(legno, Vector3(0, 1.92, 0), Vector3(0.78, 0.66, 0.46), l)
	pannello(legno, 0, 0.24, 0.39, 2.24, 2.26, 0.42, l * 1.1)
	pannello(legno, 0, -0.10, 0.39, 2.24, 2.26, 0.42, l * 0.7)
	cordone(legno, 0, 0.24, 0.39, 2.22, 2.26, 0.44, 0.036, l * 1.4)
	for e: float in [-1.0, 1.0]:
		pomo(legno, Vector3(e * 0.36, 2.24, 0.18), 1.2, l * 1.4)
	var g := qui
	qui = g * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.93, 0.23))
	tn(ferro, Vector3.ZERO, [Vector2(0.31, 0), Vector2(0.31, 0.03), Vector2(0.27, 0.045)], 12, ORO)
	disco(cera, Vector3(0, 0.035, 0), 0.27, 12, CERA * 0.85)
	qui = g
	for i in 12:
		var a := TAU * i / 12.0
		pz(ferro, Vector3(cos(a) * 0.22, 1.93 + sin(a) * 0.22, 0.27), Vector3(0.05, 0.016, 0.012), SCURO * 0.4, Vector3(0, 0, rad_to_deg(a)), 0.001)
	pa(ferro, Vector3(0, 1.93, 0.28), Vector3(0, 2.13, 0.28), 0.014, 0.006, 3, SCURO * 0.3)      # mezzanotte meno cinque, sempre
	pa(ferro, Vector3(0, 1.93, 0.285), Vector3(-0.075, 2.07, 0.285), 0.017, 0.008, 3, SCURO * 0.3)
	qui = Transform3D.IDENTITY


func a_candele_appese() -> void:
	var l := LEGNO * 0.9
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.90, 0, -0.16), Vector3(e * 0.90, 1.72, -0.16), 0.050, 0.044, 5, l)
		pa(legno, Vector3(e * 0.90, 1.35, -0.16), Vector3(e * 0.90, 1.66, 0.02), 0.028, 0.028, 4, l * 0.8)
		pomo(legno, Vector3(e * 0.90, 1.70, -0.16), 0.7, l * 1.2)
	for z: float in [-0.28, -0.04]:
		pa(legno, Vector3(-0.96, 1.64, z), Vector3(0.96, 1.64, z), 0.026, 0.026, 5, l)
		for i in 11:
			if r.randf() < 0.12:
				continue
			var x := -0.76 + i * 0.152
			var h := r.randf_range(0.36, 0.52)
			pa(cera, Vector3(x, 1.63, z), Vector3(x, 1.54, z), 0.007, 0.007, 3, LINO)
			pa(cera, Vector3(x, 1.54, z), Vector3(x + r.randf_range(-0.01, 0.01), 1.54 - h, z), 0.024, 0.042, 5, CERA * 0.9)
	tn(ferro, Vector3(0, 0, 0.18), [Vector2(0.001, 0.02), Vector2(0.22, 0.04), Vector2(0.31, 0.20), Vector2(0.29, 0.42), Vector2(0.33, 0.46), Vector2(0.27, 0.46)], 10, FERRO)
	disco(cera, Vector3(0, 0.44, 0.18), 0.27, 10, CERA * 0.75)
	for i in 5:
		disco(cera, Vector3(r.randf_range(-0.7, 0.7), 0.045 + i * 0.002, r.randf_range(-0.2, 0.1)), r.randf_range(0.04, 0.09), 7, CERA * 0.55, 0.3)


# ------------------------------------------------------------------ cattedrale sommersa, cappelle
func _alghe(ra: float, y: float, n: int) -> void:
	for i in n:
		var a := TAU * i / n + r.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		catena(stoffa, [d * ra + Vector3(0, y * r.randf_range(0.7, 1.1), 0), d * (ra + 0.05) + Vector3(0, y * 0.45, 0), d * (ra + 0.10) + Vector3(0, 0.02, 0)], 0.045, 0.012, 4, ALGA * r.randf_range(0.8, 1.5))


func _fascio(alta: float, c: Color, rotta: bool) -> void:
	for q: Array in [[0.66, 0.0, 0.16], [0.56, 0.14, 0.13]]:
		pietra.t = Transform3D(Basis(Vector3.UP, PI / 8), Vector3(0, q[1], 0))
		pietra.tornito([Vector2(q[0] * 0.80, 0), Vector2(q[0] * 0.80, q[2] * 0.7), Vector2(q[0] * 0.70, q[2]), Vector2(0.001, q[2])], 8, c * 0.8, 0.05)
		pietra.t = Transform3D.IDENTITY
	var y := 0.26
	while y < alta - 0.05:      # i rocchi
		var h := minf(r.randf_range(0.42, 0.60), alta - y)
		pa(pietra, Vector3(0, y, 0), Vector3(0, y + h - 0.012, 0), 0.265, 0.262, 8, c * r.randf_range(0.82, 1.0))
		y += h
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.27
		var h := alta - (r.randf_range(0.05, 0.55) if rotta else 0.0)
		pa(pietra, d + Vector3(0, 0.26, 0), d + Vector3(0, h, 0), 0.066 if i % 2 == 0 else 0.046, 0.064 if i % 2 == 0 else 0.044, 5, c * 1.12)
		if not rotta or alta > 1.4:
			pa(pietra, d * 1.02 + Vector3(0, 1.30, 0), d * 1.02 + Vector3(0, 1.38, 0), 0.090, 0.090, 5, c * 0.9)


func a_colonna_navata() -> void:
	_fascio(2.62, MARMO * 0.92, false)
	for g: Array in [[0.30, 0.44, 2.60, 2.80], [0.46, 0.54, 2.80, 2.92]]:
		pietra.t = Transform3D(Basis(Vector3.UP, PI / 8), Vector3.ZERO)
		pietra.tornito([Vector2(g[0], g[2]), Vector2(g[1], g[3]), Vector2(0.001, g[3] + 0.01)], 8, MARMO, 0.05)
		pietra.t = Transform3D.IDENTITY
	for i in 8:      # le foglie del capitello
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		pa(pietra, d * 0.30 + Vector3(0, 2.56, 0), d * 0.47 + Vector3(0, 2.80, 0), 0.055, 0.075, 4, MARMO * 1.12)
		pa(pietra, d * 0.47 + Vector3(0, 2.80, 0), d * 0.55 + Vector3(0, 2.72, 0), 0.060, 0.020, 4, MARMO * 1.12)
	_alghe(0.30, 0.75, 7)


func a_colonna_rotta() -> void:
	var h := r.randf_range(0.95, 1.75)
	_fascio(h, MARMO * 0.85, true)
	for i in 5:
		var a := TAU * i / 5.0 + r.randf()
		var d := Vector3(cos(a), 0, sin(a)) * 0.14
		pa(pietra, d + Vector3(0, h - 0.08, 0), d * 1.2 + Vector3(0, h + r.randf_range(0.10, 0.42), 0), 0.14, r.randf_range(0.02, 0.07), 5, MARMO * r.randf_range(0.7, 0.95))
	for i in 5:
		var a := r.randf() * TAU
		pietra.roccia(Vector3(cos(a) * 0.44, 0.08, sin(a) * 0.44), Vector3(0.12, 0.09, 0.10) * r.randf_range(0.6, 1.2), _v(MARMO * 0.7, 0.15))
	_alghe(0.29, 0.65, 6)


func a_acquasantiera() -> void:
	var m := MARMO * 0.92
	pietra.t = Transform3D(Basis(Vector3.UP, PI / 8), Vector3.ZERO)
	pietra.tornito([Vector2(0.44, 0), Vector2(0.44, 0.09), Vector2(0.34, 0.12), Vector2(0.34, 0.19), Vector2(0.16, 0.24), Vector2(0.13, 0.46), Vector2(0.17, 0.52), Vector2(0.13, 0.58), Vector2(0.20, 0.76)], 8, m, 0.05)
	pietra.tornito([Vector2(0.20, 0.76), Vector2(0.40, 0.86), Vector2(0.49, 1.04), Vector2(0.50, 1.13), Vector2(0.40, 1.13), Vector2(0.38, 1.06)], 8, m * 1.08, 0.05)
	pietra.t = Transform3D.IDENTITY
	disco(vetri, Vector3(0, 1.095, 0), 0.40, 10, ACQUA)
	for i in 4:      # mani di pietra che reggono la vasca
		var a := TAU * i / 4.0 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		pa(pietra, d * 0.14 + Vector3(0, 0.42, 0), d * 0.36 + Vector3(0, 0.62, 0), 0.045, 0.040, 5, m * 0.85)
		pa(pietra, d * 0.36 + Vector3(0, 0.62, 0), d * 0.43 + Vector3(0, 0.80, 0), 0.040, 0.036, 5, m * 0.85)
		mano(pietra, d * 0.43 + Vector3(0, 0.80, 0), (d * 0.45 + Vector3.UP).normalized(), m * 0.95, 1.1)
	_alghe(0.45, 0.9, 5)


func a_angelo_sommerso() -> void:
	var m := MARMO * 0.92
	_basamento(m * 0.9, 0.32)
	var senza := variante % 2 == 0
	qui = Transform3D(Basis.IDENTITY, Vector3(0, 0.32, 0))
	veste(pietra, Vector3.ZERO, [Vector2(0.40, 0), Vector2(0.33, 0.20), Vector2(0.24, 0.66), Vector2(0.20, 0.92), Vector2(0.24, 1.16), Vector2(0.10, 1.32)], 9, 0.14, m, 0.8)
	if senza:
		pa(pietra, Vector3(0, 1.30, 0), Vector3(0.02, 1.40, 0.01), 0.085, 0.055, 6, m * 0.6)
		teschio(Vector3(0.32, 0.42, 0.36), 0.4, 0.95)
	else:      # si copre la faccia con le mani
		pa(pietra, Vector3(0, 1.28, 0.02), Vector3(0, 1.62, 0.10), 0.12, 0.125, 7, m)
		pa(pietra, Vector3(0, 1.58, 0.06), Vector3(0, 1.70, 0.04), 0.140, 0.060, 7, m * 0.8)
	for e: float in [-1.0, 1.0]:
		if senza:
			pa(pietra, Vector3(e * 0.21, 1.20, 0.0), Vector3(e * 0.28, 0.92, 0.12), 0.070, 0.060, 5, m)
			pa(pietra, Vector3(e * 0.28, 0.92, 0.12), Vector3(e * 0.16, 0.86, 0.38), 0.058, 0.040, 5, m)
			mano(pietra, Vector3(e * 0.16, 0.86, 0.38), Vector3(e * -0.2, 0.15, 1).normalized(), m)
		else:
			pa(pietra, Vector3(e * 0.21, 1.20, 0.0), Vector3(e * 0.23, 1.12, 0.28), 0.070, 0.060, 5, m)
			pa(pietra, Vector3(e * 0.23, 1.12, 0.28), Vector3(e * 0.06, 1.42, 0.25), 0.058, 0.042, 5, m)
			mano(pietra, Vector3(e * 0.06, 1.42, 0.25), Vector3(0, 1, -0.1).normalized(), m * 1.08, 1.25)
		var intera := e < 0.0 or not senza      # le ali: penne una per una
		for i in 7:
			if not intera and i > 2:
				continue
			var u := i / 6.0
			var sp := Vector3(e * (0.14 + u * 0.30), 1.28 + u * 0.32, -0.20 - u * 0.05)
			var pu := Vector3(e * (0.34 + u * 0.36), 0.42 + u * 0.50, -0.34)
			pa(pietra, sp, sp.lerp(pu, 0.6), 0.062, 0.070, 4, m * (0.85 + 0.25 * (i % 2)))
			pa(pietra, sp.lerp(pu, 0.6), pu, 0.070, 0.010, 4, m * (0.85 + 0.25 * (i % 2)))
		catena(pietra, [Vector3(e * 0.08, 1.16, -0.16), Vector3(e * 0.24, 1.48, -0.24), Vector3(e * (0.46 if intera else 0.32), 1.66, -0.26)], 0.075, 0.045, 5, m)
	qui = Transform3D.IDENTITY
	_alghe(0.40, 0.55, 6)


func a_banco_marcio() -> void:
	var l := LEGNO * 0.72
	for e: float in [-1.0, 1.0]:      # i fianchi, col giglio in cima
		qui = Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, r.randf_range(-0.04, 0.04)), Vector3(e * 1.33, 0, 0))
		pz(legno, Vector3(0, 0.32, 0), Vector3(0.62, 0.64, 0.10), l * 0.9)
		pannello(legno, 0.14, 0.055, 0.19, 0.62, 0.86, 0.34, l * 1.05)
		pannello(legno, 0.14, -0.045, 0.19, 0.62, 0.86, 0.34, l * 0.7)
		cordone(legno, 0.14, 0.0, 0.19, 0.60, 0.86, 0.36, 0.050, l * 1.3, 3)
		cordone(legno, 0, 0.055, 0.16, 0.10, 0.34, 0.20, 0.022, l * 1.3, 3)
		pomo(legno, Vector3(0.14, 1.20, 0), 1.0, l * 1.3)
	qui = Transform3D(Basis(Vector3.BACK, r.randf_range(-0.03, 0.03)), Vector3.ZERO)
	pz(legno, Vector3(0, 0.44, 0.14), Vector3(2.58, 0.07, 0.20), l)
	pz(legno, Vector3(-0.42, 0.44, -0.07), Vector3(1.70, 0.07, 0.19), l * 1.1)      # l'asse di dietro si e' spezzata
	pz(legno, Vector3(0.86, 0.30, -0.05), Vector3(0.70, 0.06, 0.18), l * 0.9, Vector3(0, 6, -24))
	pz(legno, Vector3(0, 0.68, -0.20), Vector3(2.58, 0.20, 0.05), l, Vector3(-9, 0, 0))
	pz(legno, Vector3(-0.15, 0.91, -0.24), Vector3(2.24, 0.19, 0.05), l * 1.12, Vector3(-9, 0, 1.5))
	pz(legno, Vector3(0, 1.05, -0.26), Vector3(2.62, 0.07, 0.10), l * 1.3, Vector3(-9, 0, 0))
	pz(legno, Vector3(0, 0.22, 0.05), Vector3(0.10, 0.44, 0.40), l * 0.7)
	qui = Transform3D.IDENTITY
	for i in 6:
		var x := r.randf_range(-1.15, 1.15)
		catena(stoffa, [Vector3(x, 1.08, -0.18), Vector3(x + 0.04, 0.72, -0.10), Vector3(x + r.randf_range(-0.1, 0.1), 0.48, 0.12), Vector3(x + 0.05, 0.22, 0.27)], 0.045, 0.010, 4, ALGA * r.randf_range(0.8, 1.5))
	pz(stoffa, Vector3(r.randf_range(-0.9, 0.1), 0.51, 0.08), Vector3(0.22, 0.06, 0.16), VINO * 0.6, Vector3(0, 20, 0))      # un libro di preghiere fradicio


func a_leggio() -> void:
	tn(ferro, Vector3.ZERO, [Vector2(0.36, 0), Vector2(0.36, 0.05), Vector2(0.18, 0.12), Vector2(0.06, 0.20), Vector2(0.05, 0.52), Vector2(0.10, 0.58), Vector2(0.05, 0.64), Vector2(0.05, 0.96)], 8, FERRO)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 6
		pa(ferro, Vector3(cos(a) * 0.30, 0.04, sin(a) * 0.30), Vector3(cos(a) * 0.40, 0.0, sin(a) * 0.40), 0.050, 0.030, 4, FERRO)
	pa(ferro, Vector3(0, 0.94, -0.10), Vector3(0, 1.10, 0.12), 0.10, 0.085, 6, FERRO)      # il corvo di ferro che regge il libro
	pa(ferro, Vector3(0, 1.08, 0.12), Vector3(0, 1.12, 0.30), 0.070, 0.050, 6, FERRO)
	pa(ferro, Vector3(0, 1.11, 0.30), Vector3(0, 1.06, 0.42), 0.034, 0.004, 4, FERRO * 1.4)
	for e: float in [-1.0, 1.0]:
		for i in 5:
			pa(ferro, Vector3(e * 0.08, 1.06, 0.0), Vector3(e * (0.48 - i * 0.05), 1.22 - i * 0.09, -0.12 + i * 0.05), 0.030, 0.016, 4, FERRO * (1.0 + 0.2 * (i % 2)))
		pz(stoffa, Vector3(e * 0.18, 1.24, -0.04), Vector3(0.36, 0.03, 0.46), CUOIO * 0.8, Vector3(28, 0, e * 7), 0.005)
		pz(cera, Vector3(e * 0.17, 1.27, -0.04), Vector3(0.32, 0.045, 0.42), CERA * 0.72, Vector3(28, 0, e * 9), 0.01)
		for i in 5:
			pz(stoffa, Vector3(e * 0.17, 1.36 - i * 0.037, -0.17 + i * 0.07), Vector3(0.22 - (i % 2) * 0.05, 0.008, 0.016), SCURO * 0.6 if i < 4 else SANGUE, Vector3(28, 0, e * 9), 0.001)
	cero(Vector3(0.42, 1.24, -0.16), 0.18)
	cero(Vector3(-0.42, 1.24, -0.16), 0.11)


func a_confessionale() -> void:
	var l := LEGNO * 0.75
	pz(legno, Vector3(0, 0.06, 0.02), Vector3(2.0, 0.12, 0.94), l * 0.7)
	assi(Vector3(0, 1.15, -0.36), Vector3(1.92, 2.06, 0.08), 7, l * 0.5, false)
	for x: float in [-0.95, -0.33, 0.33, 0.95]:
		pz(legno, Vector3(x, 1.14, 0.04), Vector3(0.09, 2.06, 0.82), l * 0.9)
		pa(legno, Vector3(x, 0.10, 0.46), Vector3(x, 2.24, 0.46), 0.052, 0.046, 6, l * 1.2)
		pomo(legno, Vector3(x, 2.36, 0.44), 1.3, l * 1.35)
	for x: float in [-0.64, 0.0, 0.64]:
		cordone(legno, x, 0.45, 0.27, 1.40, 1.62, 0.44, 0.038, l * 1.3)
		pz(legno, Vector3(x, 2.13, 0.43), Vector3(0.56, 0.18, 0.06), l)
	pz(legno, Vector3(0, 2.27, 0.04), Vector3(2.12, 0.12, 0.98), l * 1.15, Vector3.ZERO, 0.04)
	pannello(legno, 0, 0.30, 0.42, 2.32, 2.36, 0.50, l)
	cordone(legno, 0, 0.31, 0.43, 2.32, 2.36, 0.54, 0.042, l * 1.35)
	pz(legno, Vector3(0, 2.50, 0.05), Vector3(0.70, 0.36, 0.46), l * 0.8, Vector3.ZERO, 0.10)
	for i in 7:      # la tenda, socchiusa
		var x := -0.24 + i * 0.066
		pa(stoffa, Vector3(x, 1.72, 0.34), Vector3(x * 1.05, 0.16, 0.36 + 0.03 * (i % 2)), 0.036, 0.050, 5, VINO * (0.60 if i % 2 == 0 else 0.85))
	mano(pietra, Vector3(0.22, 1.02, 0.36), Vector3(-0.7, -0.2, 0.5).normalized(), OSSO * 0.8, 1.2)
	for e: float in [-1.0, 1.0]:
		pz(legno, Vector3(e * 0.64, 0.34, 0.12), Vector3(0.52, 0.08, 0.34), l * 1.1)
		pz(stoffa, Vector3(e * 0.64, 0.40, 0.14), Vector3(0.40, 0.07, 0.24), VINO * 0.55)


# ------------------------------------------------------------------ forge
func a_scoria() -> void:
	var p := Color(0.115, 0.105, 0.108)
	pietra.t = Transform3D.IDENTITY
	pietra.tornito([Vector2(0.42, 0), Vector2(0.42, 0.08), Vector2(0.28, 0.13), Vector2(0.24, 0.24), Vector2(0.44, 0.40), Vector2(0.49, 0.56), Vector2(0.47, 0.60), Vector2(0.38, 0.59), Vector2(0.36, 0.52)], 8, p, 0.08)
	for i in 4:      # gli artigli che lo stringono
		var a := TAU * i / 4.0 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		catena(ferro, [d * 0.34, d * 0.52 + Vector3(0, 0.30, 0), d * 0.52 + Vector3(0, 0.58, 0), d * 0.40 + Vector3(0, 0.76, 0)], 0.050, 0.008, 4, FERRO)
	disco(cera, Vector3(0, 0.55, 0), 0.40, 9, Color(0.30, 0.045, 0.008, 0.80))
	for i in 9:
		var a := TAU * i / 7.0 + r.randf()
		var d := r.randf_range(0.05, 0.30)
		var acceso := i % 3 == 0
		(cera if acceso else muri).roccia(Vector3(cos(a) * d, 0.60, sin(a) * d), Vector3(0.10, 0.075, 0.09), BRACE if acceso else _v(SCURO * 0.9, 0.2))


func a_crogiolo() -> void:
	for e: float in [-1.0, 1.0]:
		parete_di(muri, Vector3(e * 0.84, 0, 0), Vector3(0.28, 0.44, 1.30), 2, 1, CONCIO * 0.6)
		pz(ferro, Vector3(e * 0.84, 0.94, 0), Vector3(0.12, 1.00, 0.22), FERRO)
		pa(ferro, Vector3(e * 0.84, 0.46, 0.50), Vector3(e * 0.84, 1.18, 0.08), 0.050, 0.045, 4, FERRO)
		pa(ferro, Vector3(e * 0.84, 0.46, -0.50), Vector3(e * 0.84, 1.18, -0.08), 0.050, 0.045, 4, FERRO)
		pomo(ferro, Vector3(e * 0.84, 1.42, 0), 1.5, FERRO * 1.2)
		pa(ferro, Vector3(e * 0.72, 1.12, 0), Vector3(e * 0.95, 1.12, 0), 0.085, 0.085, 7, RUGGINE)
	tn(ferro, Vector3(0, 0.24, 0), [Vector2(0.001, 0), Vector2(0.30, 0.02), Vector2(0.54, 0.22), Vector2(0.70, 0.62), Vector2(0.74, 0.96), Vector2(0.80, 0.98), Vector2(0.80, 1.06), Vector2(0.68, 1.06), Vector2(0.66, 0.98)], 12, Color(0.080, 0.062, 0.058))
	for y: float in [0.62, 0.98]:
		tn(ferro, Vector3(0, 0.24, 0), [Vector2(0.60 + y * 0.12, y - 0.13), Vector2(0.64 + y * 0.125, y - 0.12), Vector2(0.66 + y * 0.125, y - 0.04), Vector2(0.62 + y * 0.125, y - 0.03)], 12, RUGGINE * 0.9)
	disco(cera, Vector3(0, 1.245, 0), 0.68, 12, FUSO)
	for i in 9:      # la crosta che si rompe
		disco(muri, Vector3(r.randf_range(-0.36, 0.36), 1.255 + i * 0.001, r.randf_range(-0.36, 0.36)), r.randf_range(0.08, 0.20), 6, SCURO * 0.7, 0.3)
	for i in 4:
		var a := 0.9 + i * 0.5
		pa(cera, Vector3(cos(a) * 0.79, 1.30, sin(a) * 0.79), Vector3(cos(a) * 0.76, 1.30 - r.randf_range(0.25, 0.75), sin(a) * 0.76), 0.050, 0.022, 4, FUSO)      # cola
	teschio(Vector3(0.12, 1.28, 0.20), 0.3, 1.1)


func a_stampi() -> void:
	parete_di(muri, Vector3(0, 0, 0), Vector3(1.86, 0.50, 0.80), 2, 4, CONCIO * 0.62)
	pz(ferro, Vector3(0, 0.545, 0), Vector3(1.94, 0.09, 0.88), FERRO, Vector3.ZERO, 0.025)
	for i in 5:      # stampi a forma di bara: qui si cola piombo
		var x := -0.72 + i * 0.36
		var acceso := i in [1, 3] or r.randf() < 0.3
		for g: Array in [[1.0, 0.594, ferro, FERRO * 1.8], [0.80, 0.600, cera if acceso else vetri, FUSO if acceso else SCURO * 0.35]]:
			var q := PackedVector3Array()
			for p: Vector2 in [Vector2(-0.07, -0.30), Vector2(0.07, -0.30), Vector2(0.13, -0.12), Vector2(0.08, 0.30), Vector2(-0.08, 0.30), Vector2(-0.13, -0.12)]:
				q.append(Vector3(x + p.x * g[0], g[1], 0.06 + p.y * (0.92 if g[0] < 1.0 else 1.0)))
			g[2].faccia(q, Vector3(x, -1, 0), Vector3.BACK, _o(g[3]))
	for i in 6:
		pz(ferro, Vector3(-0.66 + (i % 3) * 0.24 + (i / 3) * 0.10, 0.64 + (i / 3) * 0.09, -0.32), Vector3(0.21, 0.085, 0.13), FERRO * 1.7, Vector3(0, r.randf_range(-12, 12), 0), 0.03)
	pa(ferro, Vector3(0.45, 0.62, -0.34), Vector3(1.02, 0.70, 0.10), 0.020, 0.018, 4, FERRO)      # le tenaglie
	pa(ferro, Vector3(0.45, 0.62, -0.28), Vector3(0.98, 0.70, 0.18), 0.020, 0.018, 4, FERRO)
	for i in 3:
		cera.roccia(Vector3(-0.5 + i * 0.45, 0.02, 0.50), Vector3(0.06, 0.04, 0.05), BRACE)


func a_fornace_muro() -> void:
	parete_di(muri, Vector3(0, 0, 0), Vector3(1.92, 1.68, 0.84), 9, 6, MATTONE, func(x: float, y: float) -> bool: return absf(x) < 0.50 and y < 0.62 + 0.52 * (1.0 - absf(x) / 0.5))
	pannello(vetri, 0, -0.18, 0.56, 0.0, 0.60, 0.56, SCURO * 0.35)
	cordone(ferro, 0, 0.44, 0.52, 0.04, 0.60, 0.56, 0.062, FERRO)
	for i in 5:      # la bocca ha i denti
		var x := -0.36 + i * 0.18
		pa(ferro, Vector3(x, 1.14 - absf(x) * 0.75, 0.44), Vector3(x, 0.84 - absf(x) * 0.5, 0.46), 0.045, 0.004, 4, FERRO * 1.2)
		pa(ferro, Vector3(x, 0.04, 0.46), Vector3(x, 0.22, 0.48), 0.040, 0.004, 4, FERRO * 1.2)
	for i in 9:
		cera.roccia(Vector3(r.randf_range(-0.38, 0.38), 0.12, r.randf_range(0.0, 0.32)), Vector3(0.11, 0.08, 0.10), BRACE if i % 3 > 0 else FUSO)
	fiamma(Vector3(-0.18, 0.16, 0.14), 0.70, 0.16)
	fiamma(Vector3(0.16, 0.16, 0.14), 0.85, 0.17)
	for e: float in [-1.0, 1.0]:
		pannello(cera, e * 0.72, 0.435, 0.06, 1.10, 1.24, 0.12, BRACE)      # due occhi stretti
	pz(muri, Vector3(0, 1.72, 0), Vector3(2.0, 0.10, 0.92), MATTONE * 0.7)
	for y in 4:
		parete_di(muri, Vector3(0, 1.77 + y * 0.24, -0.08), Vector3(1.20 - y * 0.17, 0.24, 0.66 - y * 0.06), 1, 4 - y / 2, MATTONE * 0.8)


# ------------------------------------------------------------------ covo dell'impiccato
func _forca() -> void:
	var l := LEGNO * 0.8
	for g: float in [0.0, PI / 2]:
		pa(legno, Vector3(-0.38, 0.07, 0) + Vector3(cos(g), 0, sin(g)) * -0.36, Vector3(-0.38, 0.07, 0) + Vector3(cos(g), 0, sin(g)) * 0.36, 0.065, 0.060, 4, l * 0.7)
	catena(legno, [Vector3(-0.38, 0, 0), Vector3(-0.35, 1.0, 0.02), Vector3(-0.40, 2.0, 0), Vector3(-0.38, 3.0, 0)], 0.105, 0.080, 6, l)
	pa(legno, Vector3(-0.60, 2.86, 0), Vector3(0.42, 2.92, 0), 0.080, 0.065, 5, l * 1.1)
	pa(legno, Vector3(-0.37, 2.26, 0), Vector3(0.0, 2.86, 0), 0.050, 0.045, 5, l * 0.9)
	pomo(legno, Vector3(-0.38, 2.98, 0), 0.8, l)
	for i in 3:
		var y := 2.80 - i * 0.05
		pa(stoffa, Vector3(0.03, 2.97 - i * 0.02, 0.09 - i * 0.02), Vector3(0.17, y, -0.09), 0.024, 0.024, 4, PAGLIA * 0.8)
	if r.randf() < 0.5:
		corvo(Vector3(-0.46, 2.95, 0), r.randf_range(-0.6, 0.6))


func a_cappio() -> void:
	_forca()
	pa(stoffa, Vector3(0.10, 2.88, 0), Vector3(0.10, 1.98, 0), 0.026, 0.026, 5, PAGLIA * 0.85)
	for i in 5:
		pa(stoffa, Vector3(0.10, 1.98 - i * 0.045, 0), Vector3(0.10, 1.94 - i * 0.045, 0), 0.048, 0.048, 6, PAGLIA * (0.75 + 0.2 * (i % 2)))
	var pt: Array = []
	for i in 9:
		var a := PI / 2 + TAU * i / 8.0
		pt.append(Vector3(0.10 + cos(a) * 0.14, 1.56 + sin(a) * 0.20, 0))
	catena(stoffa, pt, 0.026, 0.026, 4, PAGLIA * 0.85)
	var giu := r.randf() < 0.65
	qui = Transform3D(Basis.from_euler(Vector3(0, r.randf() * 1.5, PI * 0.48 if giu else 0.0)), Vector3(0.14, 0.24 if giu else 0.0, 0.16))      # lo sgabello, quasi sempre rovesciato
	tn(legno, Vector3(0, 0.42, 0), [Vector2(0.21, 0), Vector2(0.22, 0.05), Vector2(0.001, 0.06)], 8, LEGNO * 1.1)
	for i in 3:
		var d := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		pa(legno, d * 0.20, d * 0.12 + Vector3(0, 0.43, 0), 0.030, 0.026, 5, LEGNO * 0.9)
	qui = Transform3D.IDENTITY


func a_impiccato_sacco() -> void:
	_forca()
	var v: Color = [Color(0.060, 0.054, 0.060), Color(0.092, 0.060, 0.044), Color(0.056, 0.064, 0.046)][r.randi() % 3]
	pa(stoffa, Vector3(0.10, 2.88, 0), Vector3(0.10, 1.92, 0.02), 0.026, 0.026, 5, PAGLIA * 0.85)
	qui = Transform3D(Basis.from_euler(Vector3(0.05, r.randf_range(-0.6, 0.6), 0)), Vector3(0.10, 0, 0.03))
	veste(stoffa, Vector3.ZERO, [Vector2(0.24, 0.62), Vector2(0.21, 0.85), Vector2(0.17, 1.12), Vector2(0.21, 1.36), Vector2(0.09, 1.52)], 8, 0.16, v, 0.72, 0.18)
	for e: float in [-1.0, 1.0]:
		pa(stoffa, Vector3(e * 0.18, 1.40, 0), Vector3(e * 0.25, 1.10, 0.02), 0.066, 0.056, 5, v)
		pa(stoffa, Vector3(e * 0.25, 1.10, 0.02), Vector3(e * 0.23, 0.86, 0.06), 0.056, 0.060, 5, v * 0.9)
		mano(pietra, Vector3(e * 0.23, 0.86, 0.06), Vector3(0, -1, 0.1).normalized(), OSSO * 0.75, 1.15)
		pa(stoffa, Vector3(e * 0.09, 0.80, 0), Vector3(e * 0.09, 0.36, 0.01), 0.062, 0.046, 5, v * 0.7)
		pa(pietra, Vector3(e * 0.09, 0.37, 0.01), Vector3(e * 0.10, 0.18, 0.08), 0.036, 0.024, 5, OSSO * 0.65)
	qui = qui * Transform3D(Basis(Vector3.BACK, 0.30), Vector3(0.02, 1.52, 0.02))      # la testa e' piegata: il collo ha ceduto
	veste(stoffa, Vector3.ZERO, [Vector2(0.10, -0.04), Vector2(0.17, 0.10), Vector2(0.18, 0.24), Vector2(0.12, 0.38), Vector2(0.03, 0.43)], 6, 0.06, TELO * 1.2, 0.95)
	for i in 3:
		pa(stoffa, Vector3(0, -0.02 + i * 0.035, 0), Vector3(0, 0.01 + i * 0.035, 0), 0.115, 0.115, 7, PAGLIA * 0.7)
	for e: float in [-1.0, 1.0]:
		pa(stoffa, Vector3(e * 0.065, 0.24, 0.15), Vector3(e * 0.065, 0.235, 0.178), 0.036, 0.030, 5, SCURO * 0.3)
	qui = Transform3D.IDENTITY


# ------------------------------------------------------------------ cripta del Signore
func a_bara_signore() -> void:
	pz(pietra, Vector3(0, 0.07, 0), Vector3(2.80, 0.14, 1.00), CONCIO * 0.55, Vector3.ZERO, 0.04)
	for e: float in [-1.0, 1.0]:
		for z: float in [-0.28, 0.28]:
			tn(ferro, Vector3(e * 0.95, 0.13, z), [Vector2(0.06, 0), Vector2(0.09, 0.05), Vector2(0.05, 0.12)], 7, ORO)
	var sag := func(k: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for p: Vector2 in [Vector2(-1.22, -0.20), Vector2(-1.22, 0.20), Vector2(-0.62, 0.42), Vector2(1.22, 0.24), Vector2(1.22, -0.24), Vector2(-0.62, -0.42)]:
			q.append(Vector2(p.x + (k - 1.0) * signf(p.x) * 0.5, p.y * k))
		return q
	legno.prisma(sag.call(1.0), 0.24, 0.72, 0.0, EBANO)
	for y: float in [0.28, 0.68]:
		var g: PackedVector2Array = sag.call(1.04)
		for i in 6:
			pa(ferro, Vector3(g[i].x, y, g[i].y), Vector3(g[(i + 1) % 6].x, y, g[(i + 1) % 6].y), 0.022, 0.022, 4, ORO)
	for i in 4:      # le maniglie
		catena(ferro, [Vector3(-0.85 + i * 0.52, 0.56, 0.40), Vector3(-0.80 + i * 0.52, 0.44, 0.46), Vector3(-0.68 + i * 0.52, 0.44, 0.45), Vector3(-0.63 + i * 0.52, 0.56, 0.40)], 0.016, 0.016, 4, ORO)
	if variante % 2 == 1:      # aperta e vuota: chi c'era si e' alzato
		telo(func(u: float, v: float) -> Vector3:
			var b := (v - 0.5) * 2.0
			var x := -1.14 + u * 2.28
			return Vector3(x, 0.735 - 0.14 * (1.0 - pow(absf(b), 3.0)) * (0.6 + 0.4 * sin(u * 3.0 + 0.4)) + 0.02 * sin(u * 24.0), b * (0.36 if x > -0.7 else 0.24)), 18, 7, VINO * 1.05)
		pz(stoffa, Vector3(-0.92, 0.68, 0), Vector3(0.34, 0.12, 0.38), VINO * 1.4, Vector3(0, 0, -6), 0.05)
		legno.t = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.06, 0.98, -0.42))
		legno.prisma(sag.call(1.0), -0.05, 0.05, 0.02, EBANO * 1.4)
		stoffa.t = legno.t
		stoffa.prisma(sag.call(0.86), 0.04, 0.07, 0.02, VINO)
		legno.t = Transform3D.IDENTITY
		stoffa.t = Transform3D.IDENTITY
	else:
		legno.prisma(sag.call(1.05), 0.72, 0.82, 0.05, EBANO * 1.4)
		legno.prisma(sag.call(0.72), 0.82, 0.90, 0.05, EBANO * 1.8)
		pa(ferro, Vector3(-0.80, 0.925, 0), Vector3(0.62, 0.925, 0), 0.034, 0.034, 4, ORO)
		pa(ferro, Vector3(-0.42, 0.93, -0.22), Vector3(-0.42, 0.93, 0.22), 0.034, 0.034, 4, ORO)
		teschio(Vector3(-0.42, 1.0, 0), PI / 2, 0.55)


func a_specchio_signore() -> void:
	pz(pietra, Vector3(0, 0.07, -0.08), Vector3(1.74, 0.14, 0.72), CONCIO * 0.5, Vector3.ZERO, 0.04)
	pz(legno, Vector3(0, 1.05, -0.34), Vector3(1.40, 1.86, 0.08), EBANO)
	pannello(vetri, 0, -0.285, 0.56, 0.22, 1.90, 0.74, Color(0.042, 0.048, 0.062))
	pannello(vetri, 0.0, -0.282, 0.30, 0.22, 1.10, 0.42, Color(0.026, 0.026, 0.036))      # dentro c'e' gia' qualcuno
	pannello(vetri, 0.0, -0.279, 0.14, 1.42, 1.62, 0.20, Color(0.030, 0.030, 0.040))
	for e: float in [-1.0, 1.0]:
		pa(vetri, Vector3(e * 0.05, 1.63, -0.28), Vector3(e * 0.05, 1.63, -0.27), 0.017, 0.015, 5, Color(0.55, 0.16, 0.10, 0.80))
	for g: Array in [[0.62, 0.075], [0.72, 0.045]]:
		cordone(ferro, 0, -0.25, g[0], 0.16, 1.90, 0.60 + g[0] * 0.35, g[1], ORO * (1.0 if g[0] < 0.7 else 0.7))
	for i in 7:      # spine lungo la cornice
		var q := ogiva(0.74, 1.90, 0.86)[clampi(1 + i, 0, 8)]
		pa(ferro, Vector3(q.x, q.y, -0.25), Vector3(q.x * 1.18, q.y + 0.18, -0.24), 0.045, 0.004, 4, ORO * 0.9)
	teschio(Vector3(0, 2.86, -0.18), 0.0, 1.0)
	for i in 5:      # la crepa
		var a := TAU * i / 5.0 + r.randf()
		pa(vetri, Vector3(0.22, 1.92, -0.276), Vector3(0.22 + cos(a) * 0.30, 1.92 + sin(a) * 0.38, -0.276), 0.010, 0.002, 3, Color(0.16, 0.17, 0.19))
	cero(Vector3(-0.66, 0.14, 0.10), 0.20, false)
	cero(Vector3(0.62, 0.14, 0.14), 0.12, false)


func a_trono_nero() -> void:
	var n := Color(0.056, 0.050, 0.060)
	for i in 3:
		pz(pietra, Vector3(0, 0.10 + i * 0.2, -0.05 - i * 0.12), Vector3(2.95 - i * 0.5, 0.2, 1.9 - i * 0.35), n * (1.1 + i * 0.25), Vector3.ZERO, 0.04)
		for x in 6 - i:      # teschi murati nelle alzate
			if (x + i) % 2 == 0:
				teschio(Vector3(-1.2 + i * 0.25 + x * 0.48, 0.10 + i * 0.2, 0.90 - i * 0.295), 0.0, 0.55)
	pz(pietra, Vector3(0, 0.98, -0.32), Vector3(1.0, 0.56, 0.80), n)
	cordone(pietra, 0, 0.10, 0.34, 0.72, 0.92, 0.26, 0.030, n * 1.7, 3)
	pz(stoffa, Vector3(0, 1.30, -0.27), Vector3(0.84, 0.12, 0.72), VINO, Vector3.ZERO, 0.05)
	for z: float in [-0.66, -0.84]:
		pannello(pietra, 0, z, 0.56, 1.0, 2.70, 1.0, n * (1.2 if z > -0.8 else 0.7))
	pannello(stoffa, 0, -0.645, 0.40, 1.30, 2.50, 0.62, VINO * 0.8)
	cordone(pietra, 0, -0.66, 0.44, 1.30, 2.50, 0.70, 0.040, n * 1.8)
	cordone(pietra, 0, -0.74, 0.58, 1.0, 2.70, 1.04, 0.075, n * 1.5)
	for e: float in [-1.0, 1.0]:
		pz(pietra, Vector3(e * 0.60, 1.18, -0.30), Vector3(0.20, 0.86, 0.92), n * 1.2)
		pa(pietra, Vector3(e * 0.60, 1.68, -0.70), Vector3(e * 0.60, 1.66, 0.14), 0.085, 0.080, 6, n * 1.6)
		mano(pietra, Vector3(e * 0.60, 1.66, 0.12), Vector3(0, -0.5, 1).normalized(), OSSO * 0.8, 1.9)      # i braccioli finiscono in mani
		pa(pietra, Vector3(e * 0.72, 0.6, -0.78), Vector3(e * 0.72, 2.95, -0.78), 0.100, 0.080, 8, n * 1.4)
		pa(pietra, Vector3(e * 0.72, 2.95, -0.78), Vector3(e * 0.80, 3.90, -0.80), 0.110, 0.006, 6, n * 1.7)
		for i in 3:
			pa(ferro, Vector3(e * 0.56, 2.80 + i * 0.26, -0.76), Vector3(e * (1.12 - i * 0.14), 3.10 + i * 0.34, -0.80), 0.040, 0.004, 4, ORO)
	qui = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 3.05, -0.64))      # sopra la testa, un quadrante senza lancette
	tn(ferro, Vector3.ZERO, [Vector2(0.30, 0), Vector2(0.30, 0.04), Vector2(0.25, 0.06)], 12, ORO)
	disco(cera, Vector3(0, 0.05, 0), 0.25, 12, CERA * 0.85)
	qui = Transform3D.IDENTITY


func a_libro_debiti() -> void:
	pz(pietra, Vector3(0, 0.07, 0), Vector3(0.86, 0.14, 0.76), CONCIO * 0.5, Vector3.ZERO, 0.04)
	for i in 3:      # tre mani lo tengono su
		var a := TAU * i / 3.0 + PI / 6
		var d := Vector3(cos(a), 0, sin(a))
		catena(pietra, [d * 0.20 + Vector3(0, 0.14, 0), d * 0.10 + Vector3(0, 0.55, 0), d * 0.26 + Vector3(0, 0.98, 0)], 0.075, 0.050, 6, EBANO * 1.8)
		mano(pietra, d * 0.26 + Vector3(0, 0.98, 0), (d * 0.5 + Vector3.UP).normalized(), OSSO * 0.8, 1.2)
	pz(legno, Vector3(0, 1.12, 0), Vector3(0.98, 0.06, 0.68), EBANO * 1.5, Vector3(24, 0, 0))
	for e: float in [-1.0, 1.0]:
		pz(stoffa, Vector3(e * 0.24, 1.17, 0), Vector3(0.46, 0.03, 0.60), CUOIO * 0.7, Vector3(24, 0, e * 5), 0.005)
		pz(cera, Vector3(e * 0.22, 1.215, 0), Vector3(0.41, 0.07, 0.54), CERA * 0.78, Vector3(24, 0, e * 8), 0.015)
		for i in 7:
			pz(stoffa, Vector3(e * 0.22, 1.345 - i * 0.031, -0.19 + i * 0.066), Vector3(0.30 - (i % 3) * 0.05, 0.010, 0.016), SANGUE * 1.3 if i == 6 and e > 0 else SCURO * 0.5, Vector3(24, 0, e * 8), 0.001)
		pa(ferro, Vector3(e * 0.46, 1.10, 0.24), Vector3(e * 0.43, 0.14, 0.34), 0.016, 0.016, 4, FERRO)      # e' incatenato
		cero(Vector3(e * 0.43, 1.24, -0.24), 0.20 if e < 0 else 0.13)


func a_orologi_debito() -> void:
	assi(Vector3(0, 0.73, 0), Vector3(1.94, 0.07, 0.82), 4, EBANO * 1.7)
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			tn(legno, Vector3(ex * 0.84, 0, ez * 0.30), [Vector2(0.07, 0), Vector2(0.05, 0.10), Vector2(0.075, 0.34), Vector2(0.04, 0.44), Vector2(0.06, 0.70)], 6, EBANO * 1.5)
	telo(func(u: float, v: float) -> Vector3: return Vector3(-0.84 + u * 1.68, 0.775 - v * (0.30 + 0.10 * absf(sin(u * 9.4))), 0.415 + 0.015 * sin(u * 30.0)), 18, 2, VINO * 0.75)
	for i in 8:
		var s := r.randf_range(0.10, 0.19)
		var p := Vector3(-0.78 + i * 0.22, 0.775 + s * 1.1, r.randf_range(-0.24, 0.18))
		var a := r.randf() * TAU
		qui = Transform3D(Basis.from_euler(Vector3(PI / 2 - 0.25, r.randf_range(-0.3, 0.3), 0)), p)
		tn(ferro, Vector3(0, -0.05, 0), [Vector2(s * 1.12, 0), Vector2(s * 1.15, 0.09), Vector2(s * 0.98, 0.11)], 9, ORO if i % 3 > 0 else FERRO * 1.5)
		disco(cera, Vector3(0, 0.055, 0), s, 9, CERA * r.randf_range(0.65, 0.9))
		pa(ferro, Vector3(0, 0.062, 0), Vector3(cos(a) * s * 0.8, 0.062, sin(a) * s * 0.8), 0.012, 0.005, 3, SCURO * 0.3)
		pa(ferro, Vector3(0, 0.064, 0), Vector3(cos(a + 2.0) * s * 0.55, 0.064, sin(a + 2.0) * s * 0.55), 0.014, 0.006, 3, SCURO * 0.3)
		qui = Transform3D.IDENTITY
		pa(ferro, p + Vector3(0, s * 1.05, 0), p + Vector3(0, s * 1.05 + 0.07, 0), 0.030, 0.012, 5, ORO)
	teschio(Vector3(0.10, 0.90, 0.24), 0.2, 0.75)


# ------------------------------------------------------------------ Sanatorio di Vetro
func a_letto_ferro() -> void:
	var f := Color(0.165, 0.170, 0.160)
	for e: float in [-1.0, 1.0]:
		var h := 0.86 if e < 0 else 0.62
		qui = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(e * 0.94, 0, 0))
		for z: float in [-0.39, 0.39]:
			pa(ferro, Vector3(z, 0, 0), Vector3(z, h + 0.08, 0), 0.030, 0.028, 6, f)
			pomo(ferro, Vector3(z, h + 0.07, 0), 0.6, f)
		cordone(ferro, 0, 0, 0.39, h - 0.10, h, 0.26, 0.024, f)
		pa(ferro, Vector3(-0.39, 0.40, 0), Vector3(0.39, 0.40, 0), 0.020, 0.020, 5, f)
		for i in 5:
			var x := -0.26 + i * 0.13
			pa(ferro, Vector3(x, 0.40, 0), Vector3(x, h + 0.20 - absf(x) * 0.55, 0), 0.014, 0.014, 4, RUGGINE if i == 3 else f * 0.85)
	qui = Transform3D.IDENTITY
	for z: float in [-0.38, 0.38]:
		pa(ferro, Vector3(-0.94, 0.36, z), Vector3(0.94, 0.36, z), 0.026, 0.026, 5, f)
	pz(stoffa, Vector3(0, 0.45, 0), Vector3(1.80, 0.16, 0.74), LINO * 0.85, Vector3.ZERO, 0.04)
	pz(stoffa, Vector3(-0.68, 0.565, 0), Vector3(0.34, 0.10, 0.52), LINO * 1.05, Vector3(0, r.randf_range(-6, 6), 0), 0.05)
	var se := r.randf() * 9.0
	telo(func(u: float, v: float) -> Vector3:
		var b := (v - 0.5) * 2.0
		var giu := smoothstep(0.80, 1.0, absf(b))
		return Vector3(-0.32 + u * 1.18 + 0.05 * sin(b * 3.0 + se), 0.555 + 0.030 * sin(u * 11.0 + b * 3.0 + se) + 0.02 * sin(b * 8.0) - giu * (0.18 + 0.08 * sin(u * 8.0 + se)), b * 0.42), 11, 8, Color(0.108, 0.122, 0.112))
	if r.randf() < 0.6:
		for x: float in [-0.25, 0.42]:      # le cinghie sono ancora allacciate
			telo(func(u: float, v: float) -> Vector3: return Vector3(x + (u - 0.5) * 0.10, 0.62 - 0.22 * pow(absf(v - 0.5) * 2.0, 6.0), (v - 0.5) * 0.90), 1, 8, CUOIO * 0.8)
			pz(ferro, Vector3(x, 0.625, 0.10), Vector3(0.13, 0.03, 0.08), FERRO * 1.8)
	else:
		gocce(Vector3(-0.10, 0.60, 0.05), 0.20, 6)


func a_tavolo_operatorio() -> void:
	var a := Color(0.185, 0.198, 0.192)
	tn(ferro, Vector3.ZERO, [Vector2(0.42, 0), Vector2(0.42, 0.05), Vector2(0.22, 0.12), Vector2(0.10, 0.18), Vector2(0.10, 0.46), Vector2(0.15, 0.50), Vector2(0.10, 0.54), Vector2(0.10, 0.74)], 9, FERRO * 1.5)
	pz(ferro, Vector3(0.10, 0.80, 0), Vector3(1.50, 0.09, 0.66), a, Vector3.ZERO, 0.02)
	pz(ferro, Vector3(-0.80, 0.87, 0), Vector3(0.40, 0.08, 0.42), a, Vector3(0, 0, -18), 0.02)
	for z: float in [-0.33, 0.33]:
		pa(ferro, Vector3(-0.64, 0.86, z), Vector3(0.84, 0.86, z), 0.020, 0.020, 4, FERRO * 2.0)
	telo(func(u: float, v: float) -> Vector3: return Vector3(-0.30 + u * 0.92, 0.856 + 0.010 * sin(u * 14.0 + v * 6.0) - 0.30 * maxf(0.0, v - 0.80), -0.30 + v * 0.70), 8, 7, LINO * 0.85)
	gocce(Vector3(0.10, 0.875, 0.02), 0.24, 9)
	for x: float in [-0.42, 0.66]:
		pz(stoffa, Vector3(x, 0.875, 0), Vector3(0.09, 0.03, 0.70), CUOIO * 0.8)
		pz(ferro, Vector3(x, 0.893, 0.16), Vector3(0.11, 0.02, 0.08), FERRO * 2.0)
	for i in 4:      # i ferri
		pa(ferro, Vector3(0.74 + i * 0.03, 0.87, -0.24), Vector3(0.70 + i * 0.05, 0.87, -0.06), 0.012, 0.004, 3, a * 1.2)
	catena(ferro, [Vector3(0.80, 0, -0.42), Vector3(0.82, 1.2, -0.42), Vector3(0.78, 2.05, -0.40), Vector3(0.42, 2.34, -0.12), Vector3(0.10, 2.20, 0)], 0.034, 0.022, 5, FERRO * 1.4)
	tn(ferro, Vector3(0.10, 2.04, 0), [Vector2(0.31, 0), Vector2(0.27, 0.10), Vector2(0.12, 0.18), Vector2(0.001, 0.20)], 10, FERRO * 1.6)
	pa(cera, Vector3(0.10, 2.05, 0), Vector3(0.10, 2.01, 0), 0.24, 0.24, 10, Color(0.70, 0.90, 0.82, 0.40))
	tn(ferro, Vector3(-0.72, 0, 0.32), [Vector2(0.12, 0), Vector2(0.17, 0.20), Vector2(0.14, 0.20)], 8, FERRO * 1.5)      # il secchio
	disco(stoffa, Vector3(-0.72, 0.17, 0.32), 0.14, 8, SANGUE)


func a_armadio_vetri() -> void:
	var f := Color(0.080, 0.086, 0.080)
	pz(ferro, Vector3(0, 0.09, -0.05), Vector3(1.80, 0.18, 0.66), f * 0.7)
	pz(ferro, Vector3(0, 1.05, -0.33), Vector3(1.70, 1.80, 0.06), f * 0.45)
	for x: float in [-0.86, 0.0, 0.86]:
		pz(ferro, Vector3(x, 1.05, -0.05), Vector3(0.07, 1.84, 0.62 if x != 0.0 else 0.10), f)
	for y: float in [0.20, 0.66, 1.10, 1.52]:
		pz(ferro, Vector3(0, y, -0.08), Vector3(1.70, 0.035, 0.50), f * 0.9)
		var x := -0.70
		while x < 0.76 and y < 1.6:
			var h := r.randf_range(0.24, 0.34)
			var c: Color = [Color(0.085, 0.100, 0.050), Color(0.115, 0.076, 0.040), Color(0.060, 0.085, 0.080), Color(0.095, 0.036, 0.030)][r.randi() % 4]
			if r.randf() < 0.16:
				teschio(Vector3(x, y + 0.16, -0.02), r.randf_range(-0.4, 0.4), 0.8)
			else:
				barattolo(Vector3(x, y + 0.018, 0.0), 0.085, h, c)
				vetri.roccia(Vector3(x, y + h * 0.40, 0.055), Vector3(0.045, 0.06, 0.045), _v(OSSO * 0.75, 0.1))      # quello che ci galleggia
			x += r.randf_range(0.21, 0.30)
	for e: float in [-1.0, 1.0]:
		cordone(ferro, e * 0.43, 0.27, 0.38, 0.20, 1.50, 0.40, 0.024, f * 1.25)
		pa(ferro, Vector3(e * 0.43, 0.20, 0.27), Vector3(e * 0.43, 1.90, 0.27), 0.014, 0.014, 4, f)
	pz(ferro, Vector3(0, 1.98, -0.04), Vector3(1.88, 0.09, 0.72), f * 1.15, Vector3.ZERO, 0.03)
	for i in 3:
		barattolo(Vector3(-0.60 + i * 0.52, 2.02, -0.06), 0.10, 0.26, Color(0.075, 0.066, 0.046))


func a_paravento() -> void:
	var f := Color(0.130, 0.120, 0.105)
	for i in 3:
		var a := 0.32 * (1 if i % 2 == 0 else -1)
		qui = Transform3D(Basis(Vector3.UP, a), Vector3((i - 1) * 0.63, 0, 0))
		for e: float in [-1.0, 1.0]:
			pa(ferro, Vector3(e * 0.31, 0, 0), Vector3(e * 0.31, 1.64, 0), 0.022, 0.020, 5, f)
		cordone(ferro, 0, 0, 0.31, 1.50, 1.60, 0.30, 0.020, f)
		pa(ferro, Vector3(-0.31, 0.18, 0), Vector3(0.31, 0.18, 0), 0.016, 0.016, 4, f)
		for k in 6:      # la tela, a pieghe, sfilacciata sotto
			var x0 := -0.28 + k * 0.0933
			var x1 := x0 + 0.0933
			var z0 := 0.025 * (1 if k % 2 == 0 else -1)
			if r.randf() < 0.07:
				continue
			var fo := r.randf_range(0.20, 0.42)
			for lato: float in [-1.0, 1.0]:
				stoffa.t = qui
				stoffa.faccia(PackedVector3Array([Vector3(x0, 1.62, z0 + lato * 0.003), Vector3(x1, 1.62, -z0 + lato * 0.003), Vector3(x1, fo, -z0 + lato * 0.003), Vector3(x0, fo + r.randf_range(-0.05, 0.05), z0 + lato * 0.003)]), Vector3(x0, 1, -lato), Vector3.UP, _v(LINO * (0.62 if k % 2 == 0 else 0.80), 0.06))
				stoffa.t = Transform3D.IDENTITY
		if i == 1:      # una mano sporca ci e' scesa sopra
			for k in 4:
				pa(stoffa, Vector3(-0.10 + k * 0.045, 1.18, 0.045), Vector3(-0.07 + k * 0.04, 0.78 + r.randf_range(-0.12, 0.08), 0.045), 0.020, 0.006, 4, SANGUE * 1.2)
	qui = Transform3D.IDENTITY


func a_poltrona_cinghie() -> void:
	var l := LEGNO * 0.75
	for ex: float in [-1.0, 1.0]:
		pa(legno, Vector3(ex * 0.32, 0, 0.30), Vector3(ex * 0.32, 0.78, 0.30), 0.042, 0.040, 5, l)
		pa(legno, Vector3(ex * 0.32, 0, -0.32), Vector3(ex * 0.32, 1.46, -0.40), 0.046, 0.036, 5, l)
		pomo(legno, Vector3(ex * 0.32, 1.44, -0.40), 0.8, l * 1.3)
		pz(legno, Vector3(ex * 0.32, 0.80, -0.02), Vector3(0.12, 0.05, 0.74), l * 1.25)
		pz(stoffa, Vector3(ex * 0.32, 0.835, 0.18), Vector3(0.18, 0.05, 0.08), CUOIO * 1.1)
		pz(ferro, Vector3(ex * 0.32, 0.865, 0.18), Vector3(0.06, 0.02, 0.10), FERRO * 2.0)
		pz(stoffa, Vector3(ex * 0.17, 0.20, 0.33), Vector3(0.16, 0.07, 0.06), CUOIO)
	assi(Vector3(0, 0.46, 0), Vector3(0.62, 0.06, 0.62), 4, l)
	pz(stoffa, Vector3(0, 0.51, 0), Vector3(0.54, 0.07, 0.52), CUOIO * 0.75, Vector3.ZERO, 0.03)
	assi(Vector3(0, 0.98, -0.37), Vector3(0.60, 0.78, 0.05), 4, l * 0.8, false)
	pz(stoffa, Vector3(0, 0.96, -0.33), Vector3(0.48, 0.60, 0.05), CUOIO * 0.75, Vector3(-4, 0, 0))
	pz(stoffa, Vector3(0, 0.90, -0.27), Vector3(0.66, 0.09, 0.04), CUOIO * 1.2)
	pz(ferro, Vector3(0.08, 0.90, -0.245), Vector3(0.10, 0.11, 0.03), FERRO * 2.0)
	tn(ferro, Vector3(0, 1.38, -0.24), [Vector2(0.17, 0), Vector2(0.18, 0.08), Vector2(0.15, 0.09)], 9, FERRO * 1.7)      # il cerchio per la testa
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		pa(ferro, Vector3(cos(a) * 0.24, 1.43, -0.24 + sin(a) * 0.24), Vector3(cos(a) * 0.10, 1.43, -0.24 + sin(a) * 0.10), 0.018, 0.005, 4, FERRO * 1.9)
	pa(ferro, Vector3(0, 1.44, -0.42), Vector3(0, 1.72, -0.40), 0.028, 0.020, 5, FERRO)
	gocce(Vector3(0, 0.55, 0.02), 0.16, 5)


# ------------------------------------------------------------------ caverne della melma
func _bava(p: Vector3, ra: float, n := 10) -> void:      # la pozza di melma, con un bordo irregolare
	disco(stoffa, p, ra, n, BILE * 0.55, 0.18)
	disco(stoffa, p + Vector3(0.02, 0.012, 0.01), ra * 0.72, n, BILE * 0.85, 0.2)


func a_stalagmiti() -> void:
	for i in 7:
		var a := TAU * i / 6.0 + r.randf() * 0.7
		var d := 0.0 if i == 0 else r.randf_range(0.22, 0.38)
		var h := r.randf_range(1.35, 2.05) if i == 0 else r.randf_range(0.30, 1.0)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var s := 0.24 if i == 0 else r.randf_range(0.11, 0.16)
		var y := 0.0
		var pt := p
		for k in 5:      # ad anelli colati, uno sull'altro
			var h1: float = h * [0.28, 0.24, 0.20, 0.16, 0.12][k]
			var s1: float = s * [0.80, 0.62, 0.44, 0.26, 0.04][k]
			var q := pt + Vector3(r.randf_range(-0.03, 0.03), h1, r.randf_range(-0.03, 0.03))
			pa(pietra, pt, q, s * [1.0, 0.86, 0.68, 0.50, 0.30][k], s1, 7, ROCCIA * r.randf_range(0.80, 1.15))
			pt = q
			y += h1
	teschio(Vector3(0.30, 0.13, 0.28), 0.5, 0.8)
	_bava(Vector3(0.05, 0.02, 0.22), 0.26)


func a_uova_melma() -> void:
	_bava(Vector3(0, 0.03, 0), 0.47)
	for i in 7:
		var a := TAU * i / 6.0
		var d := 0.0 if i == 6 else 0.28
		var s := r.randf_range(0.13, 0.19) * (1.25 if i == 6 else 1.0)
		var p := Vector3(cos(a) * d, 0.02, sin(a) * d)
		var aperto := i % 3 == 1
		tn(vetri, p, [Vector2(s * 0.62, 0), Vector2(s, s * 0.8), Vector2(s * 0.92, s * 1.5), Vector2(s * 0.52, s * 2.1), Vector2(0.001, s * (1.9 if aperto else 2.35))], 8, BILE_VIVA)
		for k in 4:      # le vene che lo tengono a terra
			var b := TAU * k / 4.0 + a
			var e := Vector3(cos(b), 0, sin(b))
			catena(stoffa, [p + e * s * 1.35, p + e * s * 1.03 + Vector3(0, s * 0.8, 0), p + e * s * 0.56 + Vector3(0, s * 2.05, 0)], 0.022, 0.012, 4, BILE * 0.42)
		if aperto:      # si e' schiuso: petali di pelle
			for k in 5:
				var b := TAU * k / 5.0
				var e := Vector3(cos(b), 0, sin(b))
				pa(stoffa, p + e * s * 0.5 + Vector3(0, s * 2.0, 0), p + e * s * 0.95 + Vector3(0, s * 2.5, 0), 0.045, 0.006, 4, BILE * 0.7)
	mano(pietra, Vector3(0.30, 0.16, 0.26), Vector3(0.3, 0.8, 0.5).normalized(), OSSO * 0.8, 1.2)


func a_funghi_luce() -> void:
	for i in 7:
		var a := TAU * i / 7.0 + r.randf() * 0.6
		var d := 0.06 if i == 0 else r.randf_range(0.20, 0.37)
		var h := r.randf_range(0.85, 1.2) if i == 0 else r.randf_range(0.20, 0.66)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var m := p + Vector3(r.randf_range(-0.06, 0.06), h * 0.55, r.randf_range(-0.06, 0.06))
		var t := m + Vector3(r.randf_range(-0.05, 0.05), h * 0.45, r.randf_range(-0.05, 0.05))
		catena(pietra, [p, m, t], 0.055 if i == 0 else 0.036, 0.034 if i == 0 else 0.022, 6, OSSO * 0.62)
		var s := 0.31 if i == 0 else r.randf_range(0.12, 0.20)
		tn(vetri, t, [Vector2(s, -s * 0.30), Vector2(s * 0.86, 0.02), Vector2(s * 0.45, s * 0.30), Vector2(0.001, s * 0.42)], 9, FUNGO)
		tn(stoffa, t, [Vector2(s * 0.12, -s * 0.05), Vector2(s * 0.98, -s * 0.31)], 9, OSSO * 0.30)      # le lamelle
		for k in 4:
			var b := TAU * k / 4.0 + a
			pa(stoffa, t + Vector3(cos(b) * s * 0.94, -s * 0.28, sin(b) * s * 0.94), t + Vector3(cos(b) * s * 0.94, -s * (0.55 + 0.3 * (k % 2)), sin(b) * s * 0.94), 0.012, 0.003, 3, FUNGO_SCURO)
	teschio(Vector3(-0.02, 0.12, 0.33), 0.1, 0.85)      # crescono da chi c'era


func a_carcassa_sciolta() -> void:
	qui = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.52)), Vector3.ZERO)
	_bava(Vector3(0, 0.03, 0), 0.96, 12)
	qui = Transform3D.IDENTITY
	var spina: Array = [Vector3(-0.72, 0.20, 0), Vector3(-0.45, 0.36, -0.03), Vector3(-0.10, 0.44, -0.05), Vector3(0.28, 0.40, -0.02), Vector3(0.62, 0.24, 0.04), Vector3(0.88, 0.09, 0.12)]
	for i in 5:
		for k in 3:      # le vertebre
			var p: Vector3 = (spina[i] as Vector3).lerp(spina[i + 1], (k + 0.5) / 3.0)
			pa(pietra, p - Vector3(0.05, 0, 0), p + Vector3(0.05, 0, 0), 0.050, 0.058, 5, OSSO * r.randf_range(0.7, 1.0))
			pa(pietra, p, p + Vector3(-0.02, 0.12, 0), 0.026, 0.006, 4, OSSO * 0.8)
	for i in 7:
		var x := -0.50 + i * 0.15
		for e: float in [-1.0, 1.0]:
			if r.randf() < 0.88:
				catena(pietra, [Vector3(x, 0.42, -0.03), Vector3(x + 0.02, 0.46, e * 0.16), Vector3(x + 0.04, 0.32, e * 0.31), Vector3(x + 0.06, 0.07, e * 0.33)], 0.030, 0.012, 5, OSSO * 0.85)
	teschio(Vector3(-0.86, 0.21, 0.06), -0.9, 1.3, true)
	for i in 4:      # quel che ne resta, a brandelli
		var x := r.randf_range(-0.45, 0.45)
		catena(stoffa, [Vector3(x, 0.47, -0.04), Vector3(x + 0.05, 0.36, 0.20), Vector3(x + 0.04, 0.10, 0.34)], 0.055, 0.016, 5, BILE * r.randf_range(0.6, 0.9))


func a_colonna_melma() -> void:
	var pt := Vector3.ZERO
	for q: Array in [[0.10, 0.50, 0.40], [0.40, 0.40, 0.27], [0.55, 0.27, 0.20], [0.60, 0.20, 0.21], [0.55, 0.21, 0.29], [0.55, 0.29, 0.44], [0.32, 0.44, 0.56]]:
		var p1 := pt + Vector3(r.randf_range(-0.03, 0.03), q[0], r.randf_range(-0.03, 0.03))
		pa(pietra, pt, p1, q[1], q[2], 9, ROCCIA * r.randf_range(0.82, 1.12))
		pt = p1
	for i in 8:
		var a := TAU * i / 8.0
		var e := Vector3(cos(a), 0, sin(a))
		var h := r.randf_range(1.5, 2.8)
		catena(stoffa, [e * 0.34 + Vector3(0, h, 0), e * 0.25 + Vector3(0, h - 0.5, 0), e * 0.25 + Vector3(0, h - 0.95, 0)], 0.036, 0.075, 5, BILE * r.randf_range(0.6, 1.0))
	pa(pietra, Vector3(0.10, 1.05, 0.22), Vector3(0.12, 1.28, 0.30), 0.10, 0.11, 6, OSSO * 0.7)      # qualcuno murato dentro
	teschio(Vector3(0.12, 1.42, 0.30), 0.2, 1.0)
	mano(pietra, Vector3(-0.14, 0.95, 0.24), Vector3(-0.2, -0.3, 1).normalized(), OSSO * 0.8, 1.2)
	_bava(Vector3(0, 0.03, 0.05), 0.55)


# ------------------------------------------------------------------ trono di ghiaccio
func ago(p: Vector3, d: Vector3, ra: float, c: Color) -> void:      # un cristallo: fusto a sei lati e punta
	pa(vetri, p, p + d * 0.72, ra, ra * 0.86, 6, c)
	pa(vetri, p + d * 0.72, p + d, ra * 0.86, 0.004, 6, c.lightened(0.10) if not c in ACCESI else c)


func _nevischio(ra: float) -> void:
	tn(stoffa, Vector3.ZERO, [Vector2(ra, 0), Vector2(ra * 0.82, 0.07), Vector2(ra * 0.45, 0.13), Vector2(0.001, 0.15)], 9, BRINA)


func a_cristalli_ghiaccio() -> void:
	_nevischio(0.46)
	for i in 9:
		var a := TAU * i / 8.0 + r.randf() * 0.4
		var h := r.randf_range(1.3, 1.8) if i == 0 else r.randf_range(0.40, 1.05)
		var d := 0.02 if i == 0 else 0.19
		ago(Vector3(cos(a) * d, 0, sin(a) * d), Vector3(cos(a) * h * (0.06 if i == 0 else 0.34), h, sin(a) * h * (0.06 if i == 0 else 0.34)), 0.135 if i == 0 else r.randf_range(0.06, 0.10), GELO_VIVO if i % 3 == 0 else GHIACCIO * r.randf_range(0.75, 1.1))


func a_congelato() -> void:
	_nevischio(0.50)
	var f := Color(0.082, 0.098, 0.122)
	for e: float in [-1.0, 1.0]:
		pa(ferro, Vector3(e * 0.14, 0.05, 0), Vector3(e * 0.13, 0.48, 0.03), 0.075, 0.085, 6, f * 0.8)
		pa(ferro, Vector3(e * 0.13, 0.46, 0.03), Vector3(e * 0.10, 0.92, 0), 0.090, 0.105, 6, f)
		tn(ferro, Vector3(e * 0.27, 1.38, 0), [Vector2(0.13, -0.06), Vector2(0.12, 0.05), Vector2(0.001, 0.12)], 7, f * 1.3)
	pa(ferro, Vector3(0, 0.86, 0), Vector3(0, 1.10, 0), 0.20, 0.17, 7, f)
	pa(ferro, Vector3(0, 1.08, 0), Vector3(0, 1.46, 0), 0.18, 0.25, 7, f * 1.1)
	pa(ferro, Vector3(0, 1.48, 0.02), Vector3(0, 1.72, 0.05), 0.13, 0.145, 7, f * 1.2)      # l'elmo chiuso
	pa(ferro, Vector3(0, 1.72, 0.05), Vector3(0, 1.90, 0.02), 0.145, 0.02, 7, f * 1.35)
	pz(ferro, Vector3(0, 1.65, 0.185), Vector3(0.19, 0.030, 0.03), SCURO * 0.3)
	catena(ferro, [Vector3(0.28, 1.38, 0), Vector3(0.44, 1.60, 0.14), Vector3(0.38, 1.94, 0.22)], 0.075, 0.055, 6, f)
	pa(ferro, Vector3(0.24, 1.98, 0.22), Vector3(0.52, 1.98, 0.22), 0.028, 0.028, 4, ORO * 0.8)
	pa(ferro, Vector3(0.38, 1.84, 0.22), Vector3(0.36, 2.74, 0.16), 0.040, 0.010, 4, f * 2.2)
	catena(ferro, [Vector3(-0.28, 1.38, 0), Vector3(-0.38, 1.10, 0.12), Vector3(-0.18, 0.98, 0.28)], 0.075, 0.055, 6, f)
	veste(stoffa, Vector3(0, 0, -0.10), [Vector2(0.34, 0.25), Vector2(0.29, 0.80), Vector2(0.20, 1.40)], 7, 0.15, VINO * 0.55, 0.55, 0.22)
	for i in 10:
		var a := TAU * i / 10.0
		var h := r.randf_range(0.55, 1.05) + (0.55 if i in [4, 5, 6, 7] else 0.0)
		ago(Vector3(cos(a) * 0.36, 0, sin(a) * 0.32), Vector3(-cos(a) * 0.08, h, -sin(a) * 0.06), r.randf_range(0.07, 0.13), GHIACCIO * r.randf_range(0.65, 1.0))
	for i in 5:      # ghiaccioli sotto il braccio alzato
		var u := i / 4.0
		var p := Vector3(0.28, 1.36, 0).lerp(Vector3(0.44, 1.58, 0.14), u)
		pa(vetri, p, p - Vector3(0, r.randf_range(0.14, 0.32), 0), 0.026, 0.003, 4, GHIACCIO)


func a_colonna_ghiaccio() -> void:
	_nevischio(0.54)
	for i in 7:
		var a := TAU * i / 7.0
		var h := r.randf_range(2.1, 3.2)
		ago(Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), Vector3(cos(a) * -0.05, h, sin(a) * -0.05), r.randf_range(0.15, 0.21), GHIACCIO * r.randf_range(0.55, 0.95))
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		ago(Vector3(cos(a) * 0.38, 0, sin(a) * 0.38), Vector3(cos(a) * 0.14, r.randf_range(0.4, 0.8), sin(a) * 0.14), 0.08, GHIACCIO * 1.1)
	teschio(Vector3(0.03, 1.30, 0.32), 0.0, 1.0)
	mano(pietra, Vector3(-0.17, 0.98, 0.30), Vector3(0, 0.4, 1).normalized(), OSSO * 0.8, 1.2)


func a_trono_ghiaccio() -> void:
	for i in 3:
		pz(pietra, Vector3(0, 0.1 + i * 0.2, -0.1 - i * 0.12), Vector3(2.9 - i * 0.5, 0.2, 1.8 - i * 0.35), GHIACCIO * (0.55 + i * 0.12), Vector3.ZERO, 0.05)
	pz(vetri, Vector3(0, 0.95, -0.32), Vector3(1.06, 0.54, 0.84), GHIACCIO * 0.65, Vector3.ZERO, 0.05)
	teschio(Vector3(-0.28, 0.92, 0.10), 0.0, 0.95)      # nel blocco del sedile
	teschio(Vector3(0.04, 0.86, 0.10), 0.1, 0.95)
	teschio(Vector3(0.32, 0.94, 0.10), -0.1, 0.95)
	for e: float in [-1.0, 1.0]:
		pz(vetri, Vector3(e * 0.63, 1.12, -0.28), Vector3(0.20, 0.86, 0.92), GHIACCIO * 0.8, Vector3.ZERO, 0.04)
		teschio(Vector3(e * 0.63, 1.66, 0.10), 0.0, 1.15, true)
		cordone(vetri, e * 0.98, -0.50, 0.26, 0.5, 1.15, 0.6, 0.050, GHIACCIO * 1.0)
	for i in 15:
		var u := (i - 7) / 7.0
		var h := 2.65 - absf(u) * 1.25 + (0.40 if i == 7 else r.randf_range(-0.20, 0.20))
		ago(Vector3(u * 0.62, 0.8, -0.74 - 0.08 * (i % 2)), Vector3(u * 0.80, h, -0.12), 0.115 if i % 2 == 0 else 0.080, GELO_VIVO if i in [3, 7, 11] else GHIACCIO * r.randf_range(0.6, 1.1))
	telo(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.98 + 0.05 * sin(v * 14.0)), 1.25 + 0.03 * sin(u * 9.0 + v * 7.0) - maxf(0.0, v - 0.70) * 1.5, -0.66 + minf(v, 0.74) * 1.05), 7, 8, CUOIO * 0.8)
	for i in 8:
		var x := -1.2 + i * 0.34
		pa(vetri, Vector3(x, 0.20, 0.81), Vector3(x, 0.20 - r.randf_range(0.10, 0.19), 0.82), 0.036, 0.004, 4, GHIACCIO)


func a_lance_gelate() -> void:
	_nevischio(0.48)
	for i in 5:
		var a := TAU * i / 5.0 + r.randf() * 0.5
		var p := Vector3(cos(a) * 0.13, 0, sin(a) * 0.13)
		var t := Vector3(cos(a) * 0.42, r.randf_range(1.6, 2.2), sin(a) * 0.42)
		pa(legno, p, t, 0.026, 0.022, 5, LEGNO * 0.8)
		var d := (t - p).normalized()
		pa(ferro, t, t + d * 0.12, 0.030, 0.062, 4, FERRO * 2.0)
		pa(ferro, t + d * 0.12, t + d * 0.44, 0.062, 0.003, 4, FERRO * 2.2)
		for k in 2:
			var g := p.lerp(t, 0.45 + 0.28 * k)
			pa(vetri, g, g - Vector3(0, r.randf_range(0.12, 0.28), 0), 0.022, 0.003, 4, GHIACCIO)
	sudario(Vector3(-0.20, 1.52, 0.24), Vector3(0.38, 1.60, 0.20), 0.95, Vector3.BACK)
	teschio(Vector3(0.42, 2.02, 0.05), 0.4, 0.95)      # infilato su un'asta
	ago(Vector3(-0.28, 0, 0.18), Vector3(-0.08, 0.7, 0.05), 0.10, GHIACCIO)


# ------------------------------------------------------------------ officine e magazzini
func a_mantice() -> void:
	var l := LEGNO * 0.9
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.72, 0, -0.34), Vector3(e * 0.70, 0.62, -0.22), 0.06, 0.055, 4, l * 0.8)
		pa(legno, Vector3(e * 0.72, 0, 0.34), Vector3(e * 0.70, 0.62, 0.22), 0.06, 0.055, 4, l * 0.8)
	var goccia := func(k: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.74, -0.08), Vector2(-0.40, -0.26), Vector2(0.15, -0.40), Vector2(0.62, -0.30), Vector2(0.72, 0.0), Vector2(0.62, 0.30), Vector2(0.15, 0.40), Vector2(-0.40, 0.26), Vector2(-0.74, 0.08)]:
			q.append(Vector2(p.x * lerpf(1.0, k, 0.4), p.y * k))
		return q
	legno.prisma(goccia.call(1.0), 0.60, 0.69, 0.02, _v(l, 0.05))
	for i in 5:      # la pelle, a soffietto
		stoffa.t = Transform3D(Basis(Vector3.BACK, 0.055 * i), Vector3(0, 0.02 * i, 0))
		stoffa.prisma(goccia.call(0.96 if i % 2 == 0 else 0.84), 0.69 + i * 0.075, 0.765 + i * 0.075, 0.03, _v(CUOIO * (1.0 if i % 2 == 0 else 0.6), 0.04))
		stoffa.t = Transform3D.IDENTITY
	legno.t = Transform3D(Basis(Vector3.BACK, 0.29), Vector3(0, 0.12, 0))
	legno.prisma(goccia.call(1.0), 1.06, 1.14, 0.02, _v(l * 1.2, 0.05))
	legno.t = Transform3D.IDENTITY
	for i in 9:
		var q: Vector2 = goccia.call(1.0)[i]
		pa(ferro, Vector3(q.x, 0.69, q.y), Vector3(q.x, 0.72, q.y), 0.024, 0.016, 5, FERRO * 1.8)
	pa(ferro, Vector3(-0.70, 0.74, 0), Vector3(-1.02, 0.66, 0), 0.10, 0.045, 7, FERRO)
	pa(legno, Vector3(0.55, 1.34, 0), Vector3(0.98, 1.66, 0), 0.040, 0.034, 5, l * 1.3)
	teschio(Vector3(0.12, 1.33, 0), PI / 2, 0.8, true)


func a_carrello_miniera() -> void:
	for z: float in [-0.32, 0.32]:
		pa(ferro, Vector3(-1.0, 0.09, z), Vector3(1.0, 0.09, z), 0.042, 0.042, 4, FERRO * 1.4)
	for i in 5:
		pz(legno, Vector3(-0.8 + i * 0.4, 0.03, 0), Vector3(0.17, 0.06, 0.98), LEGNO * 0.65, Vector3(0, r.randf_range(-6, 6), 0))
	for x: float in [-0.40, 0.40]:
		for z: float in [-0.36, 0.36]:
			qui = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0.27, z - 0.04))
			tn(ferro, Vector3.ZERO, [Vector2(0.17, 0), Vector2(0.17, 0.04), Vector2(0.14, 0.07), Vector2(0.05, 0.08), Vector2(0.001, 0.10)], 9, FERRO)
			qui = Transform3D.IDENTITY
	for y in 3:      # la cassa: assi di traverso, che si allargano
		var k := 1.0 + y * 0.07
		for z: float in [-1.0, 1.0]:
			pz(legno, Vector3(0, 0.50 + y * 0.18, z * 0.33 * k), Vector3(1.18 * k, 0.165, 0.055), LEGNO * r.randf_range(0.8, 1.1), Vector3(z * 8, 0, 0))
		for x: float in [-1.0, 1.0]:
			pz(legno, Vector3(x * 0.58 * k, 0.50 + y * 0.18, 0), Vector3(0.055, 0.165, 0.66 * k), LEGNO * r.randf_range(0.75, 1.0), Vector3(0, 0, -x * 8))
	for x: float in [-0.42, 0.42]:
		for z: float in [-1.0, 1.0]:
			pa(ferro, Vector3(x, 0.40, z * 0.35), Vector3(x, 0.98, z * 0.43), 0.032, 0.032, 4, RUGGINE)
	pz(legno, Vector3(0, 0.42, 0), Vector3(1.12, 0.05, 0.62), LEGNO * 0.4)
	for i in 14:
		var caldo := i % 5 == 0
		(cera if caldo else muri).roccia(Vector3(r.randf_range(-0.46, 0.46), 0.86 + r.randf() * 0.14, r.randf_range(-0.24, 0.24)), Vector3(0.15, 0.12, 0.13) * r.randf_range(0.7, 1.1), BRACE if caldo else _v(SCURO * 1.3, 0.25))
	teschio(Vector3(0.24, 1.08, 0.18), 0.3, 0.9)
	mano(pietra, Vector3(-0.30, 0.98, 0.26), Vector3(-0.1, 0.5, 0.8).normalized(), OSSO * 0.8, 1.1)


func a_vasca_tempra() -> void:
	for y in 4:
		var c := LEGNO * r.randf_range(0.65, 0.9)
		for z: float in [-0.38, 0.38]:
			pz(legno, Vector3(0, 0.10 + y * 0.175, z), Vector3(1.80, 0.165, 0.08), c)
		for x: float in [-0.88, 0.88]:
			pz(legno, Vector3(x, 0.10 + y * 0.175, 0), Vector3(0.08, 0.165, 0.72), c)
	for x: float in [-0.55, 0.0, 0.55]:
		for z: float in [-0.43, 0.43]:
			pz(ferro, Vector3(x, 0.36, z), Vector3(0.09, 0.76, 0.025), FERRO)
			for y: float in [0.12, 0.60]:
				pa(ferro, Vector3(x, y, z), Vector3(x, y, z * 1.07), 0.026, 0.018, 5, FERRO * 1.8)
	pz(vetri, Vector3(0, 0.57, 0), Vector3(1.70, 0.03, 0.70), Color(0.022, 0.034, 0.038), Vector3.ZERO, 0.001)
	pa(ferro, Vector3(-0.10, 0.50, 0.06), Vector3(0.50, 1.02, 0.12), 0.050, 0.030, 4, FERRO * 1.8)      # la lama messa a temprare
	pa(cera, Vector3(-0.17, 0.44, 0.05), Vector3(0.02, 0.605, 0.07), 0.045, 0.052, 4, BRACE)
	pa(ferro, Vector3(0.38, 1.02, 0.02), Vector3(0.60, 0.98, 0.26), 0.026, 0.026, 4, ORO * 0.8)
	pa(ferro, Vector3(0.52, 1.04, 0.13), Vector3(0.68, 1.18, 0.15), 0.030, 0.034, 5, CUOIO)
	pa(ferro, Vector3(-0.62, 0.72, 0.30), Vector3(-0.96, 0.92, 0.42), 0.018, 0.018, 4, FERRO)
	teschio(Vector3(-0.55, 0.62, -0.12), 0.4, 0.85)      # galleggia


func a_ceppaia() -> void:
	var l := Color(0.078, 0.056, 0.044)
	for q: Array in [[0.0, 0.62, 0.50], [0.30, 0.50, 0.43]]:
		pa(legno, Vector3(0, q[0], -0.1), Vector3(0, q[0] + 0.42, -0.1), q[1], q[2], 9, l * 1.2)
	disco(legno, Vector3(0, 0.735, -0.1), 0.40, 9, LEGNO * 1.2, 0.08)
	for k in 3:      # gli anelli del ceppo
		disco(legno, Vector3(0.02, 0.742 + k * 0.004, -0.1), 0.30 - k * 0.09, 9, LEGNO * (0.75 if k % 2 == 0 else 1.2), 0.08)
	for i in 11:      # radici come braccia
		var a := TAU * i / 11.0 + r.randf_range(-0.15, 0.15)
		var g := r.randf_range(0.72, 1.05)
		catena(legno, [Vector3(cos(a) * 0.34, 0.48, -0.1 + sin(a) * 0.28), Vector3(cos(a) * 0.56, 0.26, -0.1 + sin(a) * 0.40), Vector3(cos(a) * g * 0.86, 0.10, -0.1 + sin(a) * 0.52), Vector3(cos(a) * g, 0.02, -0.1 + sin(a) * 0.58)], 0.115, 0.028, 5, l * r.randf_range(0.8, 1.4))
	for e: float in [-1.0, 1.0]:      # due mani di legno che si alzano
		catena(legno, [Vector3(e * 0.24, 0.66, -0.22), Vector3(e * 0.38, 1.05, -0.26), Vector3(e * 0.44, 1.38, -0.08)], 0.085, 0.050, 5, l)
		mano(legno, Vector3(e * 0.44, 1.38, -0.08), Vector3(-e * 0.35, 0.8, 0.4).normalized(), l * 1.4, 2.0)
	pa(legno, Vector3(0, 0.44, 0.28), Vector3(0, 0.44, 0.37), 0.15, 0.10, 7, SCURO * 0.35)      # una bocca
	for i in 6:
		var a := TAU * i / 6.0
		pa(legno, Vector3(cos(a) * 0.13, 0.44 + sin(a) * 0.12, 0.36), Vector3(cos(a) * 0.05, 0.44 + sin(a) * 0.04, 0.42), 0.020, 0.003, 4, LEGNO * 1.3)


func a_banco_giudice() -> void:
	var l := LEGNO * 0.8
	pz(legno, Vector3(0, 0.12, 0), Vector3(2.96, 0.24, 1.0), l * 0.6, Vector3.ZERO, 0.03)
	pz(legno, Vector3(0, 0.32, -0.02), Vector3(2.76, 0.16, 0.90), l * 0.75, Vector3.ZERO, 0.03)
	pz(legno, Vector3(0, 0.95, 0.10), Vector3(2.54, 1.10, 0.42), l * 0.6)
	for i in 5:
		var x := -1.0 + i * 0.5
		pannello(legno, x, 0.315, 0.17, 0.50, 1.04, 0.32, l * 0.4)
		cordone(legno, x, 0.32, 0.19, 0.48, 1.04, 0.36, 0.028, l * 1.35)
	for i in 6:
		pa(legno, Vector3(-1.25 + i * 0.5, 0.42, 0.33), Vector3(-1.25 + i * 0.5, 1.46, 0.33), 0.040, 0.036, 6, l * 1.1)
	pz(legno, Vector3(0, 1.54, 0.12), Vector3(2.82, 0.10, 0.64), l * 1.3, Vector3.ZERO, 0.03)
	for z: float in [-0.36, -0.46]:      # lo schienale, alto come una lapide
		pannello(legno, 0, z, 0.50, 0.40, 2.10, 0.80, l * (0.8 if z > -0.4 else 0.5))
	cordone(legno, 0, -0.34, 0.50, 0.40, 2.10, 0.84, 0.052, l * 1.35)
	for e: float in [-1.0, 1.0]:
		pomo(legno, Vector3(e * 0.50, 2.12, -0.36), 1.1, l * 1.4)
	pa(stoffa, Vector3(0, 2.78, -0.30), Vector3(0, 2.44, -0.30), 0.020, 0.020, 4, PAGLIA * 0.8)      # il cappio sopra la sedia
	var pt: Array = []
	for i in 9:
		var a := PI / 2 + TAU * i / 8.0
		pt.append(Vector3(cos(a) * 0.12, 2.27 + sin(a) * 0.17, -0.30))
	catena(stoffa, pt, 0.020, 0.020, 4, PAGLIA * 0.8)
	teschio(Vector3(0, 1.86, -0.28), 0.0, 1.05)
	pz(cera, Vector3(0.10, 1.61, 0.16), Vector3(0.42, 0.03, 0.30), CERA * 0.75, Vector3(0, 12, 0), 0.005)
	pz(stoffa, Vector3(-0.42, 1.64, 0.14), Vector3(0.32, 0.10, 0.24), VINO * 0.8, Vector3(0, -14, 0))
	pa(legno, Vector3(0.56, 1.64, 0.10), Vector3(0.56, 1.64, 0.32), 0.022, 0.020, 5, l * 1.2)      # il martelletto
	pa(legno, Vector3(0.46, 1.65, 0.10), Vector3(0.66, 1.65, 0.10), 0.055, 0.055, 6, l * 0.9)
	cero(Vector3(-0.80, 1.59, 0.10), 0.25)
	cero(Vector3(-0.95, 1.59, 0.18), 0.12)
	cero(Vector3(1.05, 1.59, 0.10), 0.16, false)


func a_campana_spezzata() -> void:
	var br := Color(0.105, 0.092, 0.054)
	var t := Transform3D(Basis.from_euler(Vector3(0, 0.4, 1.15)), Vector3(0.45, 0.62, 0))
	var prof: Array = [Vector2(0.88, 0.0), Vector2(0.80, 0.10), Vector2(0.68, 0.30), Vector2(0.60, 0.62), Vector2(0.54, 0.95), Vector2(0.44, 1.16), Vector2(0.24, 1.28), Vector2(0.06, 1.32)]
	ferro.t = t
	for i in 16:
		if i in [5, 6]:
			continue      # la spaccatura
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		for q in prof.size() - 1:
			if i in [4, 7] and q in [1, 4]:
				continue
			var c0: Vector2 = prof[q]
			var c1: Vector2 = prof[q + 1]
			for dentro: float in [0.0, 0.05]:
				var f := func(a: float, w: Vector2) -> Vector3: return Vector3(cos(a) * (w.x - dentro), w.y, sin(a) * (w.x - dentro))
				var me: Vector3 = f.call((a0 + a1) * 0.5, (c0 + c1) * 0.5)
				var verso := Vector3(me.x, 0, me.z) * (0.4 if dentro == 0.0 else 1.6) + Vector3(0, me.y, 0)
				ferro.faccia(PackedVector3Array([f.call(a0, c0), f.call(a1, c0), f.call(a1, c1), f.call(a0, c1)]), verso, Vector3.UP, _v(br * (1.0 if dentro == 0.0 else 0.35) * (1.35 if q in [0, 3] else 1.0), 0.08))
	ferro.t = Transform3D.IDENTITY
	qui = t
	for y: float in [0.34, 0.92]:      # le fasce in rilievo
		tn(ferro, Vector3(0, y, 0), [Vector2(0.665 if y < 0.5 else 0.545, -0.02), Vector2(0.70 if y < 0.5 else 0.58, 0.02), Vector2(0.655 if y < 0.5 else 0.53, 0.06)], 16, br * 1.4)
	for e: float in [-1.0, 1.0]:
		catena(ferro, [Vector3(e * 0.10, 1.30, 0), Vector3(e * 0.16, 1.44, 0), Vector3(0, 1.52, 0)], 0.045, 0.045, 5, br)
	qui = Transform3D.IDENTITY
	catena(ferro, [Vector3(0.05, 0.55, 0.25), Vector3(0.34, 0.34, 0.60), Vector3(0.55, 0.20, 0.78)], 0.045, 0.055, 5, FERRO)
	tn(ferro, Vector3(0.58, 0.02, 0.80), [Vector2(0.08, 0), Vector2(0.18, 0.12), Vector2(0.14, 0.28), Vector2(0.001, 0.34)], 8, FERRO)
	for i in 6:
		pz(ferro, Vector3(r.randf_range(-0.85, 0.85), 0.05, r.randf_range(-0.8, 0.8)), Vector3(r.randf_range(0.16, 0.32), 0.05, r.randf_range(0.12, 0.24)), br, Vector3(r.randf_range(-12, 12), r.randf() * 180, 0), 0.01)
	mano(pietra, Vector3(-0.62, 0.05, 0.34), Vector3(-0.6, 0.1, 0.8).normalized(), OSSO * 0.8, 1.3)      # ci e' rimasto sotto il campanaro
	pa(stoffa, Vector3(-0.42, 0.10, 0.10), Vector3(-0.62, 0.05, 0.34), 0.08, 0.05, 5, STOFFA * 1.2)


func a_travi_crollate() -> void:
	for i in 5:
		var y := 0.12 + i * 0.17
		qui = Transform3D(Basis.from_euler(Vector3(0, r.randf_range(-0.55, 0.55), r.randf_range(-0.13, 0.13))), Vector3(r.randf_range(-0.1, 0.1), y, r.randf_range(-0.14, 0.14)))
		var g := r.randf_range(0.80, 1.05)
		var c := LEGNO * r.randf_range(0.6, 1.0)
		pz(legno, Vector3.ZERO, Vector3(g * 2.0, 0.17, 0.19), c, Vector3.ZERO, 0.02)
		for k in 4:      # le schegge dove si e' spezzata
			pa(legno, Vector3(g - 0.02, (k % 2 - 0.5) * 0.09, (k / 2 - 0.5) * 0.10), Vector3(g + r.randf_range(0.10, 0.26), (k % 2 - 0.5) * 0.12, (k / 2 - 0.5) * 0.10), 0.042, 0.003, 4, c * 1.5)
		pz(ferro, Vector3(-g * 0.6, 0, 0), Vector3(0.10, 0.19, 0.21), FERRO, Vector3.ZERO, 0.01)
	qui = Transform3D.IDENTITY
	for i in 7:
		muri.roccia(Vector3(r.randf_range(-0.85, 0.85), 0.10, r.randf_range(-0.40, 0.40)), Vector3(0.19, 0.14, 0.16) * r.randf_range(0.6, 1.15), _v(CONCIO * 0.95, 0.2))
	mano(pietra, Vector3(0.42, 0.08, 0.40), Vector3(0.2, 0.3, 1).normalized(), OSSO * 0.85, 1.3)


func a_ingranaggio_rotto() -> void:
	var br := Color(0.115, 0.090, 0.048)
	qui = Transform3D(Basis.from_euler(Vector3(PI / 2 - 0.35, 0, 0)), Vector3(0, 0.78, -0.1))
	for i in 18:
		if i in [3, 4]:
			continue
		var a0 := TAU * i / 18.0
		var a1 := TAU * (i + 1) / 18.0
		var q := PackedVector2Array()
		for w: Array in [[a0, 0.56], [a1, 0.56], [a1, 0.74], [a0, 0.74]]:
			q.append(Vector2(cos(w[0]), sin(w[0])) * float(w[1]))
		ferro.t = qui
		ferro.prisma(q, -0.06, 0.06, 0.015, _v(br * r.randf_range(0.8, 1.1), 0.04))
		var am := (a0 + a1) * 0.5
		pz(ferro, Vector3(cos(am) * 0.80, 0, sin(am) * 0.80), Vector3(0.14, 0.11, 0.13), br * 1.2, Vector3(0, -rad_to_deg(am), 0), 0.02)
	for i in 6:
		var a := TAU * i / 6.0
		if i != 1:
			catena(ferro, [Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), Vector3(cos(a + 0.16) * 0.34, 0, sin(a + 0.16) * 0.34), Vector3(cos(a) * 0.58, 0, sin(a) * 0.58)], 0.050, 0.042, 4, br * 0.8)
	tn(ferro, Vector3(0, -0.10, 0), [Vector2(0.17, 0), Vector2(0.17, 0.14), Vector2(0.10, 0.20), Vector2(0.10, 0.28), Vector2(0.001, 0.29)], 9, FERRO * 1.3)
	qui = Transform3D.IDENTITY
	pz(legno, Vector3(0, 0.08, 0.20), Vector3(1.7, 0.14, 0.16), LEGNO * 0.7)
	for i in 4:
		pz(ferro, Vector3(r.randf_range(-0.8, 0.8), 0.04, r.randf_range(0.28, 0.46)), Vector3(0.13, 0.07, 0.12), br, Vector3(0, r.randf() * 90, 0))


func a_corda_campana() -> void:
	for y in 5:
		var pt: Array = []
		for i in 13:
			var a := TAU * i / 12.0 + y
			pt.append(Vector3(cos(a) * (0.37 - y * 0.022), 0.05 + y * 0.085, sin(a) * (0.37 - y * 0.022)))
		catena(stoffa, pt, 0.050, 0.050, 5, PAGLIA * r.randf_range(0.55, 0.80))
	catena(stoffa, [Vector3(0.28, 0.46, 0), Vector3(0.44, 0.30, 0.22), Vector3(0.38, 0.06, 0.40), Vector3(0.14, 0.04, 0.48)], 0.046, 0.044, 5, PAGLIA * 0.7)
	for i in 3:
		pa(stoffa, Vector3(0.14, 0.04, 0.48), Vector3(0.02 - i * 0.02, 0.03, 0.44 + i * 0.05), 0.020, 0.004, 3, PAGLIA * 0.9)
	pz(stoffa, Vector3(-0.36, 0.28, 0.12), Vector3(0.07, 0.42, 0.13), VINO * 0.8)      # l'impugnatura di panno


func a_rastrelliera_frecce() -> void:
	var l := LEGNO * 0.8
	for e: float in [-1.0, 1.0]:
		pz(legno, Vector3(e * 0.90, 0.72, -0.2), Vector3(0.10, 1.44, 0.30), l * 0.8)
		pomo(legno, Vector3(e * 0.90, 1.44, -0.2), 1.1, l * 1.3)
	for y: float in [0.24, 0.92]:
		pz(legno, Vector3(0, y, -0.2), Vector3(1.78, 0.08, 0.32), l)
	for i in 5:
		cordone(legno, -0.70 + i * 0.35, -0.04, 0.15, 0.30, 0.62, 0.22, 0.020, l * 1.3, 3)
	for i in 15:
		var x := -0.78 + i * 0.111
		var t := Vector3(x + r.randf_range(-0.04, 0.04), r.randf_range(1.36, 1.56), -0.22)
		pa(legno, Vector3(x, 0.28, -0.14), t, 0.012, 0.012, 4, PAGLIA * 0.9)
		for k in 3:
			var a := TAU * k / 3.0
			pa(stoffa, t - Vector3(0, 0.20, 0), t - Vector3(cos(a) * -0.045, 0.06, sin(a) * -0.045), 0.012, 0.030, 3, STOFFA * 1.6 if i % 4 else VINO)
	for x: float in [-0.44, 0.44]:
		catena(legno, [Vector3(x - 0.36, 0.52, 0.0), Vector3(x - 0.20, 0.72, 0.03), Vector3(x, 0.76, 0.05), Vector3(x + 0.20, 0.72, 0.03), Vector3(x + 0.36, 0.52, 0.0)], 0.018, 0.018, 5, l * 1.5)
		pa(stoffa, Vector3(x - 0.36, 0.52, 0.0), Vector3(x + 0.36, 0.52, 0.0), 0.006, 0.006, 3, LINO)


func a_scala_legno() -> void:
	var l := LEGNO * 0.95
	for e: float in [-1.0, 1.0]:
		catena(legno, [Vector3(e * 0.30, 0, 0.16), Vector3(e * 0.28, 1.6, -0.15), Vector3(e * 0.25, 3.15, -0.46)], 0.050, 0.040, 5, l)
	for i in 8:
		var y := 0.28 + i * 0.37
		var z := 0.16 - y * 0.194
		pa(legno, Vector3(-0.33, y, z), Vector3(0.33, y + r.randf_range(-0.03, 0.03), z), 0.030, 0.028, 5, l * 1.15)
		if i in [2, 6]:
			for e: float in [-1.0, 1.0]:
				pa(stoffa, Vector3(e * 0.28 - 0.045, y - 0.03, z), Vector3(e * 0.28 + 0.045, y + 0.03, z), 0.062, 0.062, 6, PAGLIA * 0.7)


func a_telaio() -> void:
	var l := LEGNO
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			pa(legno, Vector3(ex * 0.88, 0, ez * 0.36), Vector3(ex * 0.88, 1.70, ez * 0.36), 0.055, 0.048, 5, l)
			pomo(legno, Vector3(ex * 0.88, 1.68, ez * 0.36), 0.8, l * 1.3)
		cordone(legno, ex * 0.88, 0.36, 0.02, 1.6, 1.62, 0.1, 0.02, l)
		pz(legno, Vector3(ex * 0.88, 1.56, 0), Vector3(0.08, 0.10, 0.72), l * 1.1)
		pz(legno, Vector3(ex * 0.88, 0.40, 0), Vector3(0.07, 0.08, 0.72), l * 0.8)
	for q: Vector2 in [Vector2(0.80, 0.38), Vector2(1.65, -0.34), Vector2(0.75, -0.34)]:
		pa(legno, Vector3(-0.94, q.x, q.y), Vector3(0.94, q.x, q.y), 0.058, 0.058, 7, l * 1.2)
	for i in 21:
		var x := -0.70 + i * 0.07
		pa(stoffa, Vector3(x, 0.84, 0.36), Vector3(x, 0.82, -0.32), 0.007, 0.007, 3, LINO * 0.9)
		pa(stoffa, Vector3(x, 0.82, -0.32), Vector3(x, 1.62, -0.34), 0.007, 0.007, 3, LINO * 0.7)
	for i in 7:
		pz(stoffa, Vector3(0, 0.852, 0.36 - i * 0.052), Vector3(1.46, 0.02, 0.048), [VINO, LINO * 0.55, STOFFA * 1.3][i % 3], Vector3.ZERO, 0.004)
	telo(func(u: float, v: float) -> Vector3: return Vector3(-0.72 + u * 1.44, 0.84 - v * 0.52 - 0.05 * absf(sin(u * 11.0)) * v, 0.43 + 0.02 * sin(u * 17.0)), 14, 3, VINO * 0.85)      # il panno finito, che pende
	pz(legno, Vector3(0, 1.16, -0.02), Vector3(1.60, 0.07, 0.05), l * 0.8)
	pz(legno, Vector3(0, 0.92, -0.02), Vector3(1.60, 0.07, 0.05), l * 0.8)
	pz(legno, Vector3(0.30, 0.875, 0.10), Vector3(0.26, 0.04, 0.06), l * 1.5, Vector3(0, 14, 0))


func a_madia_pane() -> void:
	var l := LEGNO * 0.95
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.76, 0, -0.26), Vector3(e * 0.68, 0.46, -0.20), 0.050, 0.045, 5, l * 0.8)
		pa(legno, Vector3(e * 0.76, 0, 0.26), Vector3(e * 0.68, 0.46, 0.20), 0.050, 0.045, 5, l * 0.8)
		pz(legno, Vector3(e * 0.86, 0.64, 0), Vector3(0.07, 0.42, 0.74), l * 1.1)
		for i in 2:
			pz(legno, Vector3(0, 0.54 + i * 0.18, e * (0.30 + i * 0.035)), Vector3(1.70, 0.17, 0.05), l * r.randf_range(0.8, 1.05), Vector3(e * 10, 0, 0))
	for i in 5:
		pannello(legno, -0.64 + i * 0.32, 0.385, 0.09, 0.50, 0.66, 0.12, l * 0.45)
	pz(stoffa, Vector3(0, 0.80, 0), Vector3(1.62, 0.04, 0.62), LINO * 0.6)
	for i in 7:
		var p := Vector3(-0.62 + (i % 4) * 0.40 + r.randf_range(-0.05, 0.05), 0.88, -0.14 + (i / 4) * 0.28)
		qui = Transform3D(Basis(Vector3.UP, r.randf() * 0.8).scaled(Vector3(1.0, 1.0, 0.75)), p)
		tn(stoffa, Vector3(0, -0.06, 0), [Vector2(0.13, 0), Vector2(0.17, 0.05), Vector2(0.12, 0.12), Vector2(0.001, 0.14)], 7, Color(0.125, 0.074, 0.036) * r.randf_range(0.6, 1.15))
		qui = Transform3D.IDENTITY
		pz(stoffa, p + Vector3(0, 0.085, 0), Vector3(0.16, 0.012, 0.022), SCURO, Vector3(0, r.randf_range(-20, 20), 0), 0.002)
	pa(legno, Vector3(0.80, 0.06, -0.30), Vector3(0.76, 1.70, -0.38), 0.026, 0.024, 5, l * 1.2)
	pz(legno, Vector3(0.755, 1.92, -0.39), Vector3(0.30, 0.46, 0.03), l * 1.2, Vector3(-3, 0, 1.5))
	pa(ferro, Vector3(-0.50, 0.88, 0.22), Vector3(-0.20, 0.90, 0.28), 0.030, 0.004, 3, FERRO * 1.9)


func a_reti_pesca() -> void:
	var l := LEGNO * 0.85
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.90, 0, -0.25), Vector3(e * 0.88, 2.0, -0.25), 0.048, 0.040, 5, l)
		pa(legno, Vector3(e * 0.90, 0, 0.12), Vector3(e * 0.89, 1.2, -0.25), 0.036, 0.030, 5, l * 0.8)
	pa(legno, Vector3(-1.0, 1.95, -0.25), Vector3(1.0, 1.93, -0.25), 0.040, 0.040, 5, l)
	var nodo := func(i: int, j: int) -> Vector3:      # la rete: maglie vere, a rombi
		var v := j / 6.0
		return Vector3(-0.82 + (i + 0.5 * (j % 2)) * 0.205, 1.92 - v * 1.75 + 0.10 * sin(i * 0.8) * v, -0.17 + v * v * 0.46)
	for j in 6:
		for i in 8:
			for e: int in ([0, 1] if j % 2 == 1 else [-1, 0]):
				if i + e >= 0 and i + e < 9 and r.randf() < 0.94:
					pa(stoffa, nodo.call(i, j), nodo.call(i + e, j + 1), 0.009, 0.009, 3, PAGLIA * 0.65)
	for i in 5:      # il pesce secco, appeso per la coda
		var p := Vector3(-0.68 + i * 0.34, 1.90, 0.02)
		var h := r.randf_range(0.36, 0.52)
		pa(stoffa, p, p - Vector3(0, 0.10, 0), 0.055, 0.016, 4, Color(0.090, 0.092, 0.080))
		pa(stoffa, p - Vector3(0, 0.10, 0), p - Vector3(0, h * 0.65, 0), 0.018, 0.070, 5, Color(0.120, 0.122, 0.105))
		pa(stoffa, p - Vector3(0, h * 0.65, 0), p - Vector3(0, h, 0), 0.070, 0.012, 5, Color(0.100, 0.102, 0.088))
		pa(stoffa, p - Vector3(0, h * 0.82, -0.035), p - Vector3(0, h * 0.82, -0.05), 0.016, 0.014, 5, OSSO)
	tn(stoffa, Vector3(0.60, 0, 0.28), [Vector2(0.001, 0.01), Vector2(0.15, 0), Vector2(0.20, 0.16), Vector2(0.17, 0.30), Vector2(0.14, 0.29)], 9, PAGLIA * 0.6)
	pa(ferro, Vector3(-0.60, 0.03, 0.30), Vector3(-0.60, 0.44, 0.02), 0.022, 0.020, 4, RUGGINE)      # un'ancora
	for e: float in [-1.0, 1.0]:
		catena(ferro, [Vector3(-0.60, 0.05, 0.30), Vector3(-0.60 + e * 0.18, 0.08, 0.30), Vector3(-0.60 + e * 0.24, 0.22, 0.22)], 0.026, 0.008, 4, RUGGINE)


func a_pelle_tesa() -> void:
	var l := LEGNO * 0.85
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.85, 0, -0.25), Vector3(e * 0.84, 1.95, -0.25), 0.050, 0.040, 5, l)
	for y: float in [0.18, 1.82]:
		pa(legno, Vector3(-0.98, y, -0.25), Vector3(0.98, y + r.randf_range(-0.03, 0.03), -0.25), 0.042, 0.042, 5, l * 1.1)
	for e: float in [-1.0, 1.0]:
		for y: float in [0.18, 1.82]:
			pa(stoffa, Vector3(e * 0.85 - 0.07, y - 0.05, -0.25), Vector3(e * 0.85 + 0.07, y + 0.05, -0.25), 0.066, 0.066, 6, PAGLIA * 0.6)
	var bordo: Array = [Vector2(-0.12, 0.72), Vector2(-0.32, 0.60), Vector2(-0.66, 0.66), Vector2(-0.54, 0.34), Vector2(-0.55, -0.22), Vector2(-0.68, -0.62), Vector2(-0.34, -0.58), Vector2(0.0, -0.70), Vector2(0.34, -0.58), Vector2(0.68, -0.62), Vector2(0.55, -0.22), Vector2(0.54, 0.34), Vector2(0.66, 0.66), Vector2(0.32, 0.60), Vector2(0.12, 0.72)]
	var c: Color = [Color(0.120, 0.072, 0.046), Color(0.100, 0.086, 0.074)][(variante - 1) % 2]
	stoffa.t = Transform3D(Basis.IDENTITY, Vector3(0, 1.02, -0.20))
	for k: Array in [[1.0, 0.0, 0.74], [0.86, 0.012, 1.0]]:
		var ce := Vector3(0, 0, k[1] + 0.02)
		for i in bordo.size():
			var a: Vector2 = bordo[i] * float(k[0])
			var b: Vector2 = bordo[(i + 1) % bordo.size()] * float(k[0])
			stoffa.faccia(PackedVector3Array([ce, Vector3(a.x, a.y, k[1]), Vector3(b.x, b.y, k[1])]), Vector3(0, 0, -1), Vector3.UP, _v(c * float(k[2]), 0.015))
	stoffa.t = Transform3D.IDENTITY
	for i: int in [2, 5, 9, 12, 4, 10]:
		var q: Vector2 = bordo[i]
		pa(stoffa, Vector3(q.x, 1.02 + q.y, -0.20), Vector3(signf(q.x) * 0.85, 1.02 + q.y * 1.15, -0.24), 0.011, 0.011, 3, PAGLIA)
	teschio(Vector3(0, 0.15, 0.20), 0.0, 1.0, true)
	gocce(Vector3(0, 0.03, 0.05), 0.35, 4)
	pa(ferro, Vector3(0.55, 0.04, 0.24), Vector3(0.84, 0.04, 0.32), 0.024, 0.004, 3, FERRO * 1.9)


func a_banco_erbe() -> void:
	var l := LEGNO * 0.95
	assi(Vector3(0, 0.78, 0), Vector3(1.92, 0.07, 0.74), 4, l * 1.1)
	for e: float in [-1.0, 1.0]:
		for z: float in [-0.28, 0.28]:
			pa(legno, Vector3(e * 0.82, 0, z), Vector3(e * 0.80, 0.75, z), 0.050, 0.044, 5, l * 0.8)
		pa(legno, Vector3(e * 0.92, 0.80, -0.30), Vector3(e * 0.92, 1.96, -0.28), 0.036, 0.032, 5, l)
		pomo(legno, Vector3(e * 0.92, 1.95, -0.28), 0.7, l * 1.3)
	pz(legno, Vector3(0, 0.26, 0), Vector3(1.60, 0.05, 0.54), l * 0.7)
	pa(legno, Vector3(-0.98, 1.88, -0.26), Vector3(0.98, 1.88, -0.26), 0.030, 0.030, 5, l)
	for i in 8:      # mazzi secchi a testa in giu'
		var x := -0.80 + i * 0.228
		var c: Color = [Color(0.056, 0.066, 0.034), Color(0.088, 0.056, 0.074), Color(0.105, 0.080, 0.036)][r.randi() % 3]
		pa(stoffa, Vector3(x, 1.88, -0.25), Vector3(x, 1.76, -0.24), 0.010, 0.026, 4, PAGLIA * 0.8)
		if i == 3:
			pa(stoffa, Vector3(x, 1.78, -0.24), Vector3(x, 1.52, -0.22), 0.03, 0.07, 5, CUOIO * 0.7)      # un corvo appeso per le zampe
			for e: float in [-1.0, 1.0]:
				pa(stoffa, Vector3(x, 1.62, -0.22), Vector3(x + e * 0.12, 1.32, -0.18), 0.05, 0.008, 4, Color(0.030, 0.029, 0.036))
			continue
		for k in 6:
			var a := TAU * k / 6.0
			pa(stoffa, Vector3(x, 1.77, -0.24), Vector3(x + cos(a) * 0.09, r.randf_range(1.34, 1.48), -0.24 + sin(a) * 0.09), 0.014, 0.032, 4, c * r.randf_range(0.7, 1.3))
	tn(pietra, Vector3(-0.56, 0.815, 0.08), [Vector2(0.10, 0), Vector2(0.08, 0.04), Vector2(0.15, 0.15), Vector2(0.12, 0.15), Vector2(0.09, 0.07)], 9, CONCIO)
	pa(pietra, Vector3(-0.54, 0.90, 0.08), Vector3(-0.38, 1.12, 0.10), 0.030, 0.022, 5, CONCIO * 1.2)
	barattolo(Vector3(-0.20, 0.815, 0.0), 0.10, 0.30, Color(0.050, 0.074, 0.036))
	barattolo(Vector3(0.50, 0.815, 0.12), 0.07, 0.20, RUGGINE)
	barattolo(Vector3(0.70, 0.815, -0.02), 0.08, 0.26, Color(0.070, 0.036, 0.034))
	barattolo(Vector3(-0.40, 0.29, 0.0), 0.12, 0.30, RUGGINE * 0.7)
	barattolo(Vector3(0.30, 0.29, 0.05), 0.12, 0.26, Color(0.045, 0.055, 0.050))
	teschio(Vector3(0.18, 0.95, 0.04), -0.2, 0.9)
	cero(Vector3(0.86, 0.815, 0.20), 0.14)


func _orologio(p: Vector3, s: float, ora: float, c: Color) -> void:      # un quadrante rivolto alla stanza
	qui = Transform3D(Basis(Vector3.RIGHT, PI / 2), p)
	tn(ferro, Vector3.ZERO, [Vector2(s * 1.15, 0), Vector2(s * 1.18, 0.04), Vector2(s * 0.98, 0.055)], 10, c)
	disco(cera, Vector3(0, 0.045, 0), s, 10, CERA * r.randf_range(0.65, 0.85))
	qui = Transform3D.IDENTITY
	for q: Array in [[ora, 0.80, 0.010], [ora * 12.0, 0.55, 0.014]]:
		pa(ferro, p + Vector3(0, 0, 0.055), p + Vector3(sin(q[0]) * s * q[1], cos(q[0]) * s * q[1], 0.055), q[2], 0.004, 3, SCURO * 0.3)


func a_banco_orologiaio() -> void:
	var l := LEGNO * 0.9
	assi(Vector3(0, 0.80, 0), Vector3(1.92, 0.07, 0.78), 4, l * 1.15)
	pz(legno, Vector3(0, 0.40, -0.05), Vector3(1.72, 0.74, 0.54), l * 0.55)
	for i in 4:
		for y: float in [0.24, 0.56]:
			pz(legno, Vector3(-0.63 + i * 0.42, y, 0.235), Vector3(0.38, 0.27, 0.03), l * r.randf_range(0.8, 1.0))
			pa(ferro, Vector3(-0.63 + i * 0.42, y, 0.25), Vector3(-0.63 + i * 0.42, y, 0.285), 0.024, 0.018, 5, ORO)
	assi(Vector3(0, 1.56, -0.36), Vector3(1.88, 1.42, 0.05), 9, l * 0.6, false)
	for e: float in [-1.0, 1.0]:
		pa(legno, Vector3(e * 0.95, 0.82, -0.34), Vector3(e * 0.95, 2.30, -0.34), 0.050, 0.044, 6, l * 1.1)
		pomo(legno, Vector3(e * 0.95, 2.28, -0.34), 1.0, l * 1.35)
	for i in 6:      # segnano tutti la stessa ora
		_orologio(Vector3(-0.64 + (i % 3) * 0.64, 1.28 + (i / 3) * 0.56, -0.32), r.randf_range(0.14, 0.21), 0.5, [ORO, FERRO * 1.6, EBANO * 2.0][i % 3])
	for i in 7:
		tn(ferro, Vector3(-0.70 + i * 0.19, 0.838, r.randf_range(-0.08, 0.28)), [Vector2(0.065, 0), Vector2(0.065, 0.02), Vector2(0.02, 0.03), Vector2(0.001, 0.05)], 8, ORO if i % 2 == 0 else FERRO * 1.6)
	teschio(Vector3(0.58, 0.97, 0.08), -0.35, 0.85)      # un quadrante al posto di un occhio
	qui = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.60, 1.01, 0.20))
	tn(ferro, Vector3.ZERO, [Vector2(0.050, 0), Vector2(0.045, 0.02), Vector2(0.001, 0.022)], 8, ORO)
	qui = Transform3D.IDENTITY
	cero(Vector3(0.82, 0.838, 0.14), 0.24)
	cero(Vector3(-0.84, 0.838, -0.12), 0.14)


func a_banco_falegname() -> void:
	var l := LEGNO * 1.0
	assi(Vector3(0, 0.80, 0), Vector3(1.96, 0.12, 0.76), 3, l * 1.15)
	for e: float in [-1.0, 1.0]:
		for z: float in [-0.27, 0.27]:
			pa(legno, Vector3(e * 0.82, 0, z * 1.15), Vector3(e * 0.78, 0.74, z), 0.072, 0.066, 4, l * 0.8)
		pz(legno, Vector3(e * 0.80, 0.22, 0), Vector3(0.10, 0.09, 0.56), l * 0.7)
	pz(legno, Vector3(0, 0.22, 0), Vector3(1.56, 0.09, 0.10), l * 0.7)
	bara(Transform3D(Basis(Vector3.UP, PI / 2 + 0.06), Vector3(-0.28, 0.86, -0.02)), 1.15, false)      # quella di un bambino
	pz(legno, Vector3(0.56, 0.93, 0.14), Vector3(0.34, 0.11, 0.10), l * 0.7, Vector3(0, 12, 0))
	pa(legno, Vector3(0.66, 0.98, 0.12), Vector3(0.70, 1.08, 0.11), 0.026, 0.022, 5, l * 1.3)
	pz(ferro, Vector3(0.62, 0.875, -0.18), Vector3(0.52, 0.015, 0.15), FERRO * 1.9, Vector3(0, 24, 0), 0.002)
	pz(legno, Vector3(0.88, 0.885, -0.30), Vector3(0.14, 0.03, 0.18), l * 1.2, Vector3(0, 24, 0))
	for i in 12:
		pz(stoffa, Vector3(r.randf_range(-0.85, 0.85), 0.03, r.randf_range(0.10, 0.48)), Vector3(0.11, 0.03, 0.045), PAGLIA * r.randf_range(0.7, 1.2), Vector3(0, r.randf() * 180, r.randf_range(-12, 12)), 0.008)
	for i in 5:
		pz(legno, Vector3(-0.82 + i * 0.13, 1.10, -0.37), Vector3(0.10, 2.0 + r.randf_range(0, 0.3), 0.045), l * r.randf_range(0.8, 1.3), Vector3(-4, 0, r.randf_range(-3, 3)))


func a_attrezzi_miniera() -> void:
	var l := LEGNO * 0.95
	pz(legno, Vector3(0, 1.22, -0.38), Vector3(1.90, 0.13, 0.07), l * 0.8)
	for i in 5:
		pa(ferro, Vector3(-0.8 + i * 0.4, 1.24, -0.35), Vector3(-0.8 + i * 0.4, 1.28, -0.26), 0.018, 0.012, 4, FERRO)
	for x: float in [-0.68, -0.18]:
		var t := Vector3(x + 0.07, 1.42, -0.30)
		pa(legno, Vector3(x, 0.04, -0.08), t, 0.034, 0.028, 5, l * 1.15)
		for e: float in [-1.0, 1.0]:
			catena(ferro, [t, t + Vector3(e * 0.20, -0.04, 0.01), t + Vector3(e * 0.40, -0.20, 0.03)], 0.046, 0.006, 4, FERRO * 1.6)
	catena(stoffa, [Vector3(0.22, 1.26, -0.28), Vector3(0.12, 0.98, -0.26), Vector3(0.24, 0.80, -0.26), Vector3(0.36, 0.98, -0.26), Vector3(0.22, 1.26, -0.28)], 0.034, 0.034, 5, PAGLIA * 0.7)
	for i in 12:
		muri.roccia(Vector3(0.60 + r.randf_range(-0.30, 0.30), 0.10 + r.randf() * 0.20, r.randf_range(-0.18, 0.28)), Vector3(0.13, 0.11, 0.12) * r.randf_range(0.7, 1.2), _v(CONCIO * 0.7 if i % 4 else ORO * 0.9, 0.2))
	tn(ferro, Vector3(0.56, 1.24, -0.26), [Vector2(0.24, 0), Vector2(0.17, 0.03), Vector2(0.15, 0.12), Vector2(0.001, 0.18)], 9, RUGGINE)      # l'elmetto col mozzicone
	cero(Vector3(0.56, 1.36, -0.14), 0.08, true, 0.8)
	teschio(Vector3(0.44, 0.40, 0.22), 0.2, 0.85)
	lanterna(Vector3(0.90, 1.30, -0.36), Vector3.BACK, 0.28)


func a_bare_nuove() -> void:
	for q: Array in [[-0.50, 0.03], [0.40, -0.05]]:
		qui = Transform3D.IDENTITY
		var su := Vector3(0, 0.16, 1).normalized()
		var giu := (Vector3.DOWN - su * Vector3.DOWN.dot(su)).normalized()
		bara(Transform3D(Basis(su.cross(giu), su, giu) * Basis(Vector3.UP, q[1]), Vector3(q[0], 0.96, -0.32)), 1.9, q[0] > 0.0)
	pa(legno, Vector3(0.94, 0.30, 0.18), Vector3(0.90, 1.40, -0.18), 0.026, 0.024, 5, LEGNO * 1.2)
	pz(ferro, Vector3(0.945, 0.16, 0.22), Vector3(0.23, 0.32, 0.03), FERRO * 1.5, Vector3(-18, 0, 2))
	for i in 3:
		pz(legno, Vector3(-0.1 + i * 0.03, 0.05 + i * 0.06, 0.36), Vector3(1.3, 0.05, 0.16), LEGNO * r.randf_range(0.9, 1.3), Vector3(0, r.randf_range(-6, 6), 0))
	cero(Vector3(-0.92, 0.02, 0.32), 0.16, false)


func a_scrittoio() -> void:
	var l := LEGNO * 0.85
	assi(Vector3(0, 0.80, 0), Vector3(1.84, 0.07, 0.78), 3, l * 1.2)
	for e: float in [-1.0, 1.0]:
		pz(legno, Vector3(e * 0.70, 0.40, 0), Vector3(0.38, 0.74, 0.66), l * 0.7)
		for y: float in [0.22, 0.56]:
			pz(legno, Vector3(e * 0.70, y, 0.34), Vector3(0.32, 0.28, 0.03), l)
			pa(ferro, Vector3(e * 0.70, y, 0.35), Vector3(e * 0.70, y, 0.39), 0.022, 0.018, 5, ORO)
	pz(legno, Vector3(0, 1.02, -0.30), Vector3(1.80, 0.38, 0.16), l * 0.65)      # l'alzata coi casellari
	for i in 6:
		pannello(legno, -0.70 + i * 0.28, -0.215, 0.10, 0.90, 1.04, 0.12, SCURO * 0.5)
		if r.randf() < 0.6:
			pa(cera, Vector3(-0.72 + i * 0.28, 0.93, -0.30), Vector3(-0.72 + i * 0.28, 0.93, -0.17), 0.030, 0.030, 6, CERA * 0.6)
	for i in 6:
		pz(cera, Vector3(r.randf_range(-0.55, 0.30), 0.845 + i * 0.006, r.randf_range(-0.05, 0.24)), Vector3(0.25, 0.008, 0.32), CERA * r.randf_range(0.6, 0.8), Vector3(0, r.randf_range(-35, 35), 0), 0.001)
	for i in 4:
		pz(stoffa, Vector3(0.62, 0.875 + i * 0.075, 0.02), Vector3(0.34, 0.068, 0.25), [VINO, ALGA, EBANO * 1.5, CUOIO][i], Vector3(0, r.randf_range(-16, 16), 0), 0.008)
	teschio(Vector3(0.62, 1.24, 0.02), -0.3, 0.85)
	tn(ferro, Vector3(0.26, 0.838, -0.10), [Vector2(0.05, 0), Vector2(0.055, 0.05), Vector2(0.03, 0.08)], 7, SCURO)
	catena(stoffa, [Vector3(0.26, 0.92, -0.10), Vector3(0.32, 1.10, -0.10), Vector3(0.42, 1.26, -0.12)], 0.010, 0.030, 3, STOFFA * 1.4)
	disco(stoffa, Vector3(-0.18, 0.885, 0.16), 0.07, 8, SANGUE, 0.3)
	cero(Vector3(-0.78, 0.838, 0.10), 0.22)
	cero(Vector3(-0.66, 0.838, 0.22), 0.10)


func a_organo() -> void:
	var l := LEGNO * 0.62
	pz(legno, Vector3(0, 0.10, 0), Vector3(3.92, 0.20, 0.98), l * 0.7, Vector3.ZERO, 0.03)
	pz(legno, Vector3(0, 0.72, -0.10), Vector3(3.72, 1.04, 0.70), l * 0.8)
	for i in 8:
		var x := -1.61 + i * 0.46
		if absf(x) > 0.75:
			pannello(legno, x, 0.262, 0.16, 0.30, 0.80, 0.28, l * 0.45)
			cordone(legno, x, 0.265, 0.18, 0.28, 0.80, 0.32, 0.026, l * 1.7)
	pz(legno, Vector3(0, 0.92, 0.36), Vector3(1.62, 0.08, 0.34), l * 1.3)
	for i in 15:
		pz(cera, Vector3(-0.70 + i * 0.10, 0.985, 0.38), Vector3(0.088, 0.035, 0.26), OSSO * 0.95 if r.randf() > 0.15 else SCURO, Vector3(0, 0, r.randf_range(-3, 3)), 0.006)
	mano(pietra, Vector3(-0.32, 1.07, 0.30), Vector3(0, -0.2, 1).normalized(), OSSO * 0.9, 1.5)      # suona ancora
	pa(pietra, Vector3(-0.32, 1.07, 0.30), Vector3(-0.32, 1.09, 0.14), 0.040, 0.034, 5, OSSO * 0.8)
	for i in 17:
		var u := absf(i - 8.0) / 8.0
		var hh := 1.45 + 1.15 * (1.0 - absf(u - 0.55) * 1.5)
		if r.randf() < 0.13:
			hh *= 0.5
		var x := -1.70 + i * 0.2125
		var c := Color(0.112, 0.116, 0.104).lerp(Color(0.052, 0.086, 0.070), r.randf() * 0.7)
		var st := r.randf_range(-0.03, 0.03)
		pa(ferro, Vector3(x, 1.22, -0.12), Vector3(x, 1.42, -0.12), 0.030, 0.088, 8, c * 0.8)
		pa(ferro, Vector3(x, 1.42, -0.12), Vector3(x + st, 1.22 + hh, -0.12), 0.088, 0.092, 8, c)
		pa(ferro, Vector3(x + st, 1.22 + hh, -0.12), Vector3(x + st, 1.24 + hh, -0.12), 0.075, 0.074, 8, SCURO * 0.3)
		pannello(ferro, x, -0.022, 0.045, 1.46, 1.52, 0.07, SCURO * 0.4)
	for x: float in [-1.90, 1.90]:
		pa(legno, Vector3(x, 0.20, 0.10), Vector3(x, 2.95, 0.10), 0.10, 0.085, 8, l * 1.4)
		pomo(legno, Vector3(x, 2.95, 0.10), 2.0, l * 1.8)
	cordone(legno, 0, 0.02, 1.88, 1.30, 2.05, 1.15, 0.065, l * 1.6, 6)
	pz(legno, Vector3(0, 1.24, -0.02), Vector3(3.80, 0.10, 0.56), l * 1.3)
	teschio(Vector3(0, 3.24, 0.04), 0.0, 1.5)
	for i in 6:
		var x := r.randf_range(-1.7, 1.7)
		catena(stoffa, [Vector3(x, 1.28, 0.28), Vector3(x + 0.04, 0.80, 0.30), Vector3(x + 0.02, 0.24, 0.42)], 0.045, 0.012, 4, ALGA * r.randf_range(0.8, 1.4))
	cero(Vector3(-1.05, 1.29, 0.16), 0.14, false)
	cero(Vector3(1.10, 1.29, 0.16), 0.20, false)


# ------------------------------------------------------------------ Castel Malora: i tre che mancavano
## l'angelo che si copre gli occhi (variante 2: ha tolto una mano, e guarda): ali a tre ordini di penne, lacrime nere
func a_angelo_piangente() -> void:
	var c := MARMO * 0.80
	_basamento(CONCIO * 0.70, 0.44, 0.90)
	qui = Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0))
	veste(pietra, Vector3.ZERO, [Vector2(0.39, 0), Vector2(0.33, 0.16), Vector2(0.235, 0.52), Vector2(0.185, 0.80), Vector2(0.215, 1.02), Vector2(0.10, 1.17)], 10, 0.14, c, 0.80)
	catena(pietra, [Vector3(-0.19, 0.80, 0.05), Vector3(-0.05, 0.75, 0.165), Vector3(0.12, 0.78, 0.13), Vector3(0.19, 0.82, 0.02)], 0.026, 0.022, 5, c * 1.15)      # la cintola, col capo che pende
	pa(pietra, Vector3(-0.05, 0.75, 0.165), Vector3(-0.08, 0.36, 0.255), 0.028, 0.040, 4, c * 1.05)
	pa(pietra, Vector3(0, 1.12, 0.0), Vector3(0, 1.25, 0.045), 0.065, 0.055, 6, c)
	pa(pietra, Vector3(0, 1.22, 0.055), Vector3(0, 1.46, 0.075), 0.085, 0.105, 7, c * 1.12)      # il capo chino
	pa(pietra, Vector3(0, 1.24, 0.115), Vector3(0, 1.32, 0.125), 0.052, 0.070, 6, c * 1.15)
	for i in 9:      # i capelli: ciocche che scendono sulle spalle
		var a := PI * (0.02 + 0.96 * i / 8.0) + PI
		var d := Vector3(cos(a), 0, sin(a) * 0.95)
		catena(pietra, [Vector3(0, 1.49, 0.06) + d * 0.03, Vector3(0, 1.41, 0.055) + d * 0.125, Vector3(0, 1.24, 0.01) + d * 0.135, Vector3(0, r.randf_range(0.98, 1.10), -0.02) + d * 0.175], 0.045, 0.018, 4, c * 0.66)
	for s: float in [-1.0, 1.0]:
		var co := c * 1.08
		if variante == 1 or s < 0.0:
			catena(pietra, [Vector3(s * 0.20, 1.06, 0.0), Vector3(s * 0.265, 0.90, 0.215), Vector3(s * 0.115, 1.27, 0.20)], 0.078, 0.036, 6, co)
			mano(pietra, Vector3(s * 0.115, 1.27, 0.20), Vector3(-s * 0.42, 0.86, 0.10).normalized(), co * 1.08, 0.95)
			veste(pietra, Vector3(s * 0.25, 0.70, 0.17), [Vector2(0.085, 0), Vector2(0.072, 0.14), Vector2(0.055, 0.26)], 5, 0.16, c * 0.92, 0.8)      # la manica che casca dal gomito
		else:
			catena(pietra, [Vector3(s * 0.20, 1.06, 0.0), Vector3(s * 0.31, 0.80, 0.16), Vector3(s * 0.23, 0.78, 0.42)], 0.078, 0.036, 6, co)
			mano(pietra, Vector3(s * 0.23, 0.78, 0.42), Vector3(-s * 0.2, 0.15, 1.0).normalized(), co * 1.08, 1.05)
			veste(pietra, Vector3(s * 0.30, 0.56, 0.17), [Vector2(0.090, 0), Vector2(0.075, 0.16), Vector2(0.055, 0.28)], 5, 0.16, c * 0.92, 0.8)
			pa(pietra, Vector3(0.042, 1.375, 0.13), Vector3(0.044, 1.373, 0.178), 0.026, 0.020, 6, SCURO * 0.35)      # l'occhio che guarda
			pa(stoffa, Vector3(0.045, 1.35, 0.182), Vector3(0.055, 1.22, 0.176), 0.012, 0.006, 3, SCURO * 0.4)
		for i in 3:      # le lacrime, nere, giu' per la veste
			pa(stoffa, Vector3(s * (0.05 + 0.03 * i), 1.10 - 0.05 * i, 0.165), Vector3(s * (0.055 + 0.035 * i), 0.90 - 0.13 * i, 0.185), 0.010, 0.005, 3, SCURO * 0.55)
		# l'ala: l'osso, poi penne lunghe, mezzane e corte che si sormontano
		var spalla := Vector3(s * 0.09, 1.04, -0.13)
		var gomito := Vector3(s * 0.40, 1.50, -0.24)
		var punta := Vector3(s * 0.62, 1.40, -0.27)
		catena(pietra, [spalla, spalla.lerp(gomito, 0.5) + Vector3(s * 0.02, 0.05, 0), gomito, punta], 0.070, 0.035, 5, c * 1.10)
		for o: Array in [[9, 0.96, 0.086, 0.0, 0.70], [8, 0.60, 0.078, 0.030, 0.88], [7, 0.32, 0.068, 0.055, 1.08]]:
			for i in int(o[0]):
				var u := float(i) / (int(o[0]) - 1)
				var p := (spalla.lerp(gomito, u / 0.7) if u < 0.7 else gomito.lerp(punta, (u - 0.7) / 0.3)) + Vector3(0, 0, float(o[3]))
				var d := Vector3(s * lerpf(0.02, 0.34, u), -1.0, -0.05).normalized()
				var lu: float = float(o[1]) * lerpf(0.72, 1.0, sin(u * PI * 0.85)) * r.randf_range(0.94, 1.04)
				if r.randf() < 0.06:
					lu *= 0.45      # una penna spezzata
				var la := d.cross(Vector3.BACK).normalized() * float(o[2]) * 0.5
				var cc := _v(c * (float(o[4]) * r.randf_range(0.90, 1.08)), 0.04)
				cc.a = 1.0
				pietra.t = qui
				for f: float in [-1.0, 1.0]:
					var q := PackedVector3Array([p - la, p + la, p + la * 1.15 + d * lu * 0.78, p + d * lu, p - la * 1.15 + d * lu * 0.78])
					pietra.faccia(q, p + d * lu * 0.5 - Vector3(0, 0, f), Vector3.UP, cc if f > 0.0 else Color(cc.r * 0.7, cc.g * 0.7, cc.b * 0.7))
				pietra.t = Transform3D.IDENTITY
				pa(pietra, p + Vector3(0, 0, 0.008), p + d * lu * 0.92 + Vector3(0, 0, 0.008), 0.011, 0.004, 3, c * 1.2)
	qui = Transform3D.IDENTITY
	for i in 4:
		cero(Vector3(r.randf_range(-0.36, 0.36), 0.44, 0.37), r.randf_range(0.05, 0.14), false, 0.8)


## la tomba nella sua ringhiera: 1 = la dama giacente col crespo sul volto; 2 = il coperchio spostato, e qualcosa ne esce
func a_tomba_ringhiera() -> void:
	var c := MARMO * 0.72
	pz(muri, Vector3(0, 0.08, 0), Vector3(2.76, 0.16, 1.80), CONCIO * 0.52, Vector3.ZERO, 0.04)
	pz(muri, Vector3(0, 0.20, 0), Vector3(2.36, 0.10, 1.26), CONCIO * 0.70, Vector3.ZERO, 0.03)
	pz(muri, Vector3(0, 0.44, 0), Vector3(1.96, 0.40, 0.88), CONCIO * 0.55)
	for s: float in [-1.0, 1.0]:      # i fianchi: archetti acuti con le colonnine
		for i in 5:
			var x := -0.78 + i * 0.39
			qui = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3.ZERO)
			pannello(muri, x, 0.445, 0.135, 0.27, 0.42, 0.16, SCURO * 0.6)
			cordone(pietra, x, 0.455, 0.150, 0.27, 0.42, 0.17, 0.020, c, 3)
			qui = Transform3D.IDENTITY
		for e: float in [-1.0, 1.0]:
			tn(pietra, Vector3(e * 1.02, 0.25, s * 0.47), [Vector2(0.075, 0), Vector2(0.075, 0.05), Vector2(0.045, 0.08), Vector2(0.042, 0.30), Vector2(0.080, 0.38), Vector2(0.080, 0.42)], 7, c)
	if variante == 1:
		pz(pietra, Vector3(0, 0.70, 0), Vector3(2.22, 0.10, 1.10), c * 0.86, Vector3.ZERO, 0.04)
		pz(stoffa, Vector3(-0.78, 0.80, 0), Vector3(0.44, 0.11, 0.46), c * 0.80, Vector3(0, 4, 0), 0.04)      # il cuscino
		var no2 := FastNoiseLite.new()
		no2.seed = r.randi() % 999
		no2.frequency = 1.6
		telo(func(u: float, v: float) -> Vector3:      # la veste distesa: le pieghe corrono verso i piedi
			var x := lerpf(-0.58, 0.96, u)
			var w := (v - 0.5) * 2.0
			var largo := lerpf(0.30, 0.38, u)
			var corpo := (0.235 - 0.10 * u + 0.06 * smoothstep(0.84, 0.95, u)) * sqrt(maxf(1.0 - w * w, 0.0))
			return Vector3(x, 0.755 + corpo + 0.020 * sin(v * 34.0 + no2.get_noise_2d(u * 3.0, 0.0) * 4.0) * (1.0 - absf(w)), w * largo), 9, 14, c, 0.0, 0.04)
		pa(pietra, Vector3(-0.68, 0.90, 0), Vector3(-0.90, 0.92, 0), 0.105, 0.095, 8, c * 1.10)
		telo(func(u: float, v: float) -> Vector3:      # il crespo sul volto, nero
			var w := (v - 0.5) * 2.0
			var g := (u - 0.45) * 2.0
			return Vector3(lerpf(-1.02, -0.52, u), 0.765 + 0.275 * sqrt(maxf(1.0 - w * w * 0.92 - g * g * 0.55, 0.0)), w * 0.29), 7, 8, STOFFA * 0.75, 0.03, 0.10)
		for s: float in [-1.0, 1.0]:      # le mani giunte, in mezzo una rosa secca
			catena(pietra, [Vector3(-0.46, 0.95, s * 0.21), Vector3(-0.22, 1.00, s * 0.20), Vector3(-0.26, 1.05, s * 0.03)], 0.058, 0.032, 6, c * 1.05)
		mano(pietra, Vector3(-0.26, 1.05, 0.0), Vector3(-0.75, 0.55, 0.0).normalized(), c * 1.1, 0.9)
		pa(legno, Vector3(-0.30, 1.09, 0.04), Vector3(-0.02, 1.02, 0.14), 0.010, 0.008, 3, Color(0.040, 0.044, 0.026))
		pa(stoffa, Vector3(-0.30, 1.09, 0.04), Vector3(-0.37, 1.13, 0.02), 0.022, 0.042, 6, SANGUE)
	else:
		pz(muri, Vector3(0, 0.655, 0), Vector3(1.66, 0.03, 0.62), SCURO * 0.22, Vector3.ZERO, 0.0)
		for q: Array in [[Vector3(0, 0.68, 0.40), Vector3(2.02, 0.09, 0.12)], [Vector3(0, 0.68, -0.40), Vector3(2.02, 0.09, 0.12)], [Vector3(0.94, 0.68, 0), Vector3(0.14, 0.09, 0.70)], [Vector3(-0.94, 0.68, 0), Vector3(0.14, 0.09, 0.70)]]:
			pz(pietra, q[0], q[1], c * 0.86)
		qui = Transform3D(Basis(Vector3.UP, 0.24) * Basis(Vector3.RIGHT, 0.05), Vector3(0.20, 0.78, 0.30))      # il coperchio di traverso
		pz(pietra, Vector3.ZERO, Vector3(2.04, 0.12, 0.84), c * 0.95, Vector3.ZERO, 0.05)
		pz(pietra, Vector3(-0.08, 0.085, 0), Vector3(1.30, 0.06, 0.11), c * 1.12)
		pz(pietra, Vector3(-0.42, 0.085, 0), Vector3(0.11, 0.06, 0.54), c * 1.12)
		for i in 4:      # la crepa
			pa(stoffa, Vector3(0.44 + 0.07 * i, 0.064, -0.40 + 0.2 * i), Vector3(0.51 + 0.05 * i, 0.064, -0.20 + 0.2 * i), 0.012, 0.009, 3, SCURO * 0.4)
		qui = Transform3D.IDENTITY
		mano(pietra, Vector3(-0.62, 0.64, -0.26), Vector3(0.05, 0.62, -0.78).normalized(), OSSO * 0.72, 1.35)      # quattro dita sul bordo
		mano(pietra, Vector3(-0.36, 0.62, -0.25), Vector3(-0.1, 0.70, -0.70).normalized(), OSSO * 0.65, 1.25)
	# la ringhiera: lance alte e basse, pilastrini col giglio, un cancelletto che non chiude piu'
	var fe := FERRO * 1.35
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			pa(ferro, Vector3(e * 1.38, 0.12, s * 0.88), Vector3(e * 1.38, 1.02, s * 0.88), 0.040, 0.034, 6, fe)
			pomo(ferro, Vector3(e * 1.38, 1.00, s * 0.88), 0.72, fe)
		for i in 11:
			var x := -1.15 + i * 0.23
			if s > 0.0 and i in [4, 5, 6]:
				continue
			_lancia_r(Vector3(x, 0.14, s * 0.88), 0.80 if i % 2 == 0 else 0.66, fe)
		for y: float in [0.30, 0.68]:
			if s < 0.0:
				pa(ferro, Vector3(-1.38, y, s * 0.88), Vector3(1.38, y, s * 0.88), 0.017, 0.017, 4, fe)
			else:
				pa(ferro, Vector3(-1.38, y, s * 0.88), Vector3(-0.36, y, s * 0.88), 0.017, 0.017, 4, fe)
				pa(ferro, Vector3(0.36, y, s * 0.88), Vector3(1.38, y, s * 0.88), 0.017, 0.017, 4, fe)
		for i in 6:
			_lancia_r(Vector3(s * 1.38, 0.14, -0.63 + i * 0.252), 0.80 if i % 2 == 0 else 0.66, fe)
		for y: float in [0.30, 0.68]:
			pa(ferro, Vector3(s * 1.38, y, -0.88), Vector3(s * 1.38, y, 0.88), 0.017, 0.017, 4, fe)
	qui = Transform3D(Basis(Vector3.UP, -0.30), Vector3(-0.36, 0, 0.88))
	for i in 4:
		_lancia_r(Vector3(0.02 + i * 0.21, 0.16, 0), [0.62, 0.76, 0.80, 0.70][i], fe)
	for y: float in [0.30, 0.68]:
		pa(ferro, Vector3(0, y, 0), Vector3(0.66, y - 0.02, 0), 0.017, 0.017, 4, fe)
	qui = Transform3D.IDENTITY
	for i in 5:
		cero(Vector3(r.randf_range(-1.0, 1.0), 0.25, 0.56), r.randf_range(0.05, 0.14), false, 0.75)


func _lancia_r(p: Vector3, h: float, c: Color) -> void:
	pa(ferro, p, p + Vector3(0, h * 0.84, 0), 0.015, 0.013, 4, c)
	pa(ferro, p + Vector3(0, h * 0.80, 0), p + Vector3(0, h * 0.87, 0), 0.013, 0.034, 4, c)
	pa(ferro, p + Vector3(0, h * 0.87, 0), p + Vector3(0, h, 0), 0.034, 0.002, 4, c)


## la famiglia disegnata per terra: papa', mamma, Fedele con l'orologio. La figura piccola e' stata cancellata, e resta il nastro.
## Il gesso e' tratti corti e rotti, ora calcati ora appena posati
func a_disegni_gesso() -> void:
	const GESSO := Color(0.200, 0.192, 0.176)
	var tr := func(a: Vector2, b: Vector2, forte := 1.0) -> void:
		var n := maxi(int(a.distance_to(b) / 0.055), 1)
		var la := (b - a).orthogonal().normalized()
		for i in n:
			if r.randf() < 0.13:
				continue
			var p0 := a.lerp(b, (i - 0.05) / n) + la * r.randf_range(-0.008, 0.008)
			var p1 := a.lerp(b, (i + r.randf_range(0.80, 1.08)) / n) + la * r.randf_range(-0.008, 0.008)
			var w := la * r.randf_range(0.010, 0.019) * minf(forte + 0.2, 1.1)
			stoffa.faccia(PackedVector3Array([Vector3(p0.x - w.x, 0.05, p0.y - w.y), Vector3(p1.x - w.x * 0.8, 0.05, p1.y - w.y * 0.8), Vector3(p1.x + w.x, 0.05, p1.y + w.y), Vector3(p0.x + w.x * 0.8, 0.05, p0.y + w.y * 0.8)]),
				Vector3(p0.x, -1.0, p0.y), Vector3.RIGHT, _o(GESSO * (forte * r.randf_range(0.62, 1.0)), 0.05))
	var cer := func(c: Vector2, ra: float, forte := 1.0) -> void:
		for i in 11:      # non si chiude mai del tutto
			tr.call(c + Vector2.from_angle(TAU * i / 11.0) * ra * (1.0 + 0.07 * sin(i * 2.3)), c + Vector2.from_angle(TAU * (i + 1.1) / 11.0) * ra * (1.0 + 0.07 * sin(i * 2.3 + 2.3)), forte)
	for e: Array in [[-1.18, 1.0, 0], [-0.50, 0.88, 1], [1.12, 1.28, 2]]:
		var x: float = e[0]
		var s: float = e[1]
		cer.call(Vector2(x, -0.62 * s), 0.17 * s)
		for o: float in [-1.0, 1.0]:      # occhi: due croci
			for d: float in [-1.0, 1.0]:
				tr.call(Vector2(x + o * 0.065 * s - 0.022, -0.65 * s - d * 0.022), Vector2(x + o * 0.065 * s + 0.022, -0.65 * s + d * 0.022))
			tr.call(Vector2(x, -0.30 * s), Vector2(x + o * 0.29 * s, -0.10 * s))
			for k in 3:
				tr.call(Vector2(x + o * 0.29 * s, -0.10 * s), Vector2(x + o * (0.33 + 0.02 * k) * s, (-0.06 + 0.035 * (1 - k)) * s), 0.8)
			if e[2] == 1:
				tr.call(Vector2(x + o * 0.03, -0.22), Vector2(x + o * 0.26, 0.38))
				tr.call(Vector2(x + o * 0.10, 0.40), Vector2(x + o * 0.11, 0.56))
			else:
				tr.call(Vector2(x, 0.18 * s), Vector2(x + o * 0.17 * s, 0.56 * s))
		tr.call(Vector2(x - 0.07 * s, -0.55 * s), Vector2(x + 0.07 * s, -0.55 * s), 0.8)
		tr.call(Vector2(x, -0.45 * s), Vector2(x, 0.18 * s) if e[2] != 1 else Vector2(x, -0.22))
		if e[2] == 1:
			tr.call(Vector2(x - 0.26, 0.38), Vector2(x + 0.26, 0.38))
	cer.call(Vector2(1.62, -0.10), 0.15)      # l'orologio di Fedele, fermo
	tr.call(Vector2(1.62, -0.10), Vector2(1.62, -0.21))
	tr.call(Vector2(1.62, -0.10), Vector2(1.68, -0.07))
	for i in 34:      # la piccola: strofinata via, resta l'alone e qualche tratto della testa
		var a := Vector2(0.24 + r.randf_range(-0.24, 0.24), r.randf_range(-0.42, 0.42))
		tr.call(a, a + Vector2(r.randf_range(0.10, 0.24), r.randf_range(-0.06, 0.02)), r.randf_range(0.16, 0.34))
	for i in [1, 2, 5, 6, 9]:
		tr.call(Vector2(0.24, -0.38) + Vector2.from_angle(TAU * i / 11.0) * 0.13, Vector2(0.24, -0.38) + Vector2.from_angle(TAU * (i + 1) / 11.0) * 0.13, 0.55)
	for i in 14:      # i giorni contati
		var x := -1.42 + i * 0.085 + 0.09 * (i / 5)
		if i % 5 == 4:
			tr.call(Vector2(x - 0.37, 0.96), Vector2(x - 0.02, 0.80))
		else:
			tr.call(Vector2(x, 0.79), Vector2(x + 0.012, 0.97))
	for s: float in [-1.0, 1.0]:      # il nastro, vero, col nodo; dentro non c'e' nessuno
		catena(stoffa, [Vector3(0.24, 0.075, -0.56), Vector3(0.24 + s * 0.10, 0.085, -0.63), Vector3(0.24 + s * 0.19, 0.080, -0.58), Vector3(0.24 + s * 0.10, 0.075, -0.53), Vector3(0.24, 0.075, -0.56)], 0.022, 0.018, 4, SANGUE)
		catena(stoffa, [Vector3(0.24, 0.075, -0.56), Vector3(0.24 + s * 0.05, 0.07, -0.44), Vector3(0.24 + s * 0.13, 0.065, -0.36)], 0.020, 0.012, 4, SANGUE)
	pa(stoffa, Vector3(0.21, 0.08, -0.56), Vector3(0.27, 0.08, -0.56), 0.032, 0.030, 5, SANGUE)
	pa(cera, Vector3(0.80, 0.075, 0.70), Vector3(0.90, 0.075, 0.74), 0.018, 0.016, 5, GESSO)      # il gessetto rimasto li'
	disco(stoffa, Vector3(0.86, 0.049, 0.71), 0.09, 9, GESSO * 0.4, 0.3)
