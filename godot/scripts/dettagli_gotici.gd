class_name DettagliGotici
extends RefCounted
## I DETTAGLI GOTICI degli edifici (grafica nuova): ferro battuto sui colmi (creste di lance e guglie), doccioni accucciati
## sulle gronde, pinnacoli di pietra, bare incatenate contro i muri, candele colate, lanterne a gabbia, sudari, corvi.
## Li mette tetti_fuori_costruisci.gd nelle scene di scenes/oggetti_nuovi/<tipo>/ (nodi Ferro, Pietra, Legno, Cera, Stoffa: da
## spostare o cancellare nell'editor). Sono sopra i tetti o addosso ai muri: niente collisioni nuove.

const Forme := preload("res://scripts/piazzetta_forme.gd")
const TIPI := ["casa", "carro", "fornace", "palo_recinto", "lampione"]      # oltre a quelli di TettiFuori
const FERRO := Color(0.060, 0.057, 0.064)
const PIETRA := Color(0.150, 0.150, 0.158)
const LEGNO := Color(0.120, 0.085, 0.066)
const CERA := Color(0.400, 0.360, 0.285)
const FUOCO := Color(0.95, 0.44, 0.13, 0.55)
const STOFFA := Color(0.075, 0.062, 0.070)

var r := RandomNumberGenerator.new()
var ferro: RefCounted = Forme.new()
var pietra: RefCounted = Forme.new()
var legno: RefCounted = Forme.new()
var cera: RefCounted = Forme.new()
var stoffa: RefCounted = Forme.new()


## {"Ferro": [forme, materiale], ...} per una scena di quel tipo
static func fai(tipo: String, root: Node3D, seme: int) -> Dictionary:
	var g := DettagliGotici.new()
	g.r.seed = seme * 7 + 3
	for f: RefCounted in [g.ferro, g.pietra, g.legno, g.cera, g.stoffa]:
		(f.rn as RandomNumberGenerator).seed = g.r.randi()
	if g.has_method("_" + tipo):
		g.call("_" + tipo, root)
	if tipo == "casa":
		g._insegna(root)
	var out := {}
	for q: Array in [["Ferro", g.ferro, 8.0], ["Pietra", g.pietra, 15.0], ["Legno", g.legno, 9.0], ["Cera", g.cera, 7.0], ["Stoffa", g.stoffa, 7.0]]:
		if (q[1].v as PackedVector3Array).size() > 0:
			out[q[0]] = [q[1], q[2]]
	return out


# ------------------------------------------------------------------ i pezzi
## una lancia di ferro: asta e punta a losanga
func lancia(p: Vector3, h: float, s := 0.042) -> void:
	ferro.palo(p, p + Vector3(0, h * 0.68, 0), s, s * 0.8, 3, FERRO)
	ferro.palo(p + Vector3(0, h * 0.62, 0), p + Vector3(0, h * 0.76, 0), s * 0.6, s * 2.3, 4, FERRO)
	ferro.palo(p + Vector3(0, h * 0.76, 0), p + Vector3(0, h, 0), s * 2.3, 0.004, 4, FERRO)


## la cresta di un colmo: lance alte e basse, legate da due correnti
func cresta(a: Vector3, b: Vector3, h := 0.40) -> void:
	var n := maxi(int(a.distance_to(b) / 0.44), 2)
	for i in n + 1:
		if r.randf() < 0.07 and i > 0 and i < n:
			continue      # qualcuna s'e' persa
		var p := a.lerp(b, float(i) / n)
		lancia(p + Vector3(r.randf_range(-0.012, 0.012), 0, 0), h * (1.0 if i % 2 == 0 else 0.66) * r.randf_range(0.94, 1.05))
	ferro.palo(a + Vector3(0, h * 0.14, 0), b + Vector3(0, h * 0.14, 0), 0.034, 0.034, 3, FERRO)
	ferro.palo(a + Vector3(0, h * 0.42, 0), b + Vector3(0, h * 0.42, 0), 0.026, 0.026, 3, FERRO)


## una guglia di ferro: asta a nodi, croce coi bracci appuntiti; pende un poco
func guglia(p: Vector3, h := 1.0) -> void:
	var su := Vector3(r.randf_range(-0.07, 0.07), 1.0, r.randf_range(-0.07, 0.07)).normalized()
	var at := func(u: float) -> Vector3: return p + su * h * u
	ferro.palo(at.call(-0.10), at.call(0.62), 0.080, 0.043, 5, FERRO)
	ferro.palo(at.call(0.12), at.call(0.20), 0.080, 0.152, 6, FERRO)
	ferro.palo(at.call(0.20), at.call(0.28), 0.152, 0.058, 6, FERRO)
	ferro.palo(at.call(0.58), at.call(1.0), 0.058, 0.004, 4, FERRO)
	var c: Vector3 = at.call(0.62)
	for e: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		ferro.palo(c, c + e * h * 0.15, 0.038, 0.058, 4, FERRO)
		ferro.palo(c + e * h * 0.15, c + e * h * 0.23 + Vector3(0, h * 0.03, 0), 0.061, 0.004, 4, FERRO)


## un pinnacolo di pietra: fusto quadro, cornice, cuspide coi germogli
func pinnacolo(p: Vector3, fusto: float, lato: float, cuspide: float) -> void:
	var q := PackedVector2Array([Vector2(-lato, -lato), Vector2(lato, -lato), Vector2(lato, lato), Vector2(-lato, lato)])
	var largo := PackedVector2Array()
	for x in q:
		largo.append(x * 1.32)
	pietra.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), p)
	var c := _v(PIETRA, 0.08)
	pietra.prisma(largo, -0.1, 0.34, 0.06, _v(PIETRA, 0.08))
	pietra.prisma(q, 0.30, fusto, 0.0, c)
	pietra.prisma(largo, fusto, fusto + 0.13, 0.04, _v(PIETRA, 0.08))
	pietra.palo(Vector3(0, fusto + 0.12, 0), Vector3(0, fusto + cuspide, 0), lato * 1.20, 0.012, 4, c)
	for u: float in [0.28, 0.56]:
		for a in 4:
			var d := Vector3(cos(a * PI / 2 + 0.785), 0, sin(a * PI / 2 + 0.785)) * lato * 1.05 * (1.0 - u)
			pietra.palo(Vector3(0, fusto + 0.12 + cuspide * u, 0) + d, Vector3(0, fusto + 0.12 + cuspide * (u + 0.09), 0) + d * 1.9, 0.040, 0.008, 3, c)
	pietra.t = Transform3D.IDENTITY


## un doccione: accucciato, ali chiuse a punta, muso in fuori con la bocca aperta. guarda = angolo (0 verso +Z)
func doccione(p: Vector3, guarda: float, s := 1.0) -> void:
	var c := _v(_k(PIETRA, 0.92), 0.06)
	var sc := Color(c.r * 0.55, c.g * 0.55, c.b * 0.55)
	pietra.t = Transform3D(Basis(Vector3.UP, guarda).scaled(Vector3.ONE * s), p)
	pietra.cassa(Vector3(0.44, 0.12, 0.50), c, 0.02, 0.01)
	pietra.palo(Vector3(0, 0.12, -0.12), Vector3(0, 0.50, 0.02), 0.17, 0.15, 6, c)      # la schiena curva
	pietra.palo(Vector3(0, 0.46, 0.0), Vector3(0, 0.60, 0.22), 0.14, 0.095, 5, c)      # il collo proteso
	pietra.palo(Vector3(0, 0.62, 0.16), Vector3(0, 0.60, 0.36), 0.115, 0.080, 5, c)      # la testa
	pietra.palo(Vector3(0, 0.635, 0.32), Vector3(0, 0.62, 0.56), 0.070, 0.028, 4, c)      # il muso
	pietra.palo(Vector3(0, 0.55, 0.30), Vector3(0, 0.47, 0.48), 0.048, 0.018, 4, sc)      # la mandibola
	for e: float in [-1.0, 1.0]:
		pietra.palo(Vector3(e * 0.07, 0.68, 0.18), Vector3(e * 0.15, 0.88, 0.06), 0.034, 0.004, 4, c)      # le corna
		pietra.palo(Vector3(e * 0.15, 0.44, 0.04), Vector3(e * 0.18, 0.16, 0.24), 0.052, 0.040, 4, c)      # le braccia
		pietra.palo(Vector3(e * 0.16, 0.24, -0.10), Vector3(e * 0.23, 0.30, 0.12), 0.085, 0.060, 4, c)      # le ginocchia
		var sp := Vector3(e * 0.12, 0.46, -0.08)      # l'ala: due piani a spigolo, la punta sopra la testa
		var pu := Vector3(e * 0.36, 0.98, -0.20)
		var go := Vector3(e * 0.46, 0.52, -0.22)
		var fi := Vector3(e * 0.24, 0.10, -0.30)
		for fuori: float in [-1.0, 1.0]:
			var den := Vector3(e * 0.28, 0.5, -0.2 + fuori * 0.6)
			pietra.faccia(PackedVector3Array([sp, pu, go]), den, Vector3.UP, c)
			pietra.faccia(PackedVector3Array([sp, go, fi]), den, Vector3.UP, sc if fuori > 0 else c)
	pietra.t = Transform3D.IDENTITY


## un corvo posato; guarda = angolo (0 verso +Z)
func corvo(p: Vector3, guarda: float) -> void:
	var c := Color(0.030, 0.029, 0.036)
	stoffa.t = Transform3D(Basis(Vector3.UP, guarda).scaled(Vector3.ONE * 1.35), p)
	stoffa.palo(Vector3(0, 0.10, -0.12), Vector3(0, 0.20, 0.07), 0.055, 0.085, 5, c)
	stoffa.palo(Vector3(0, 0.20, 0.04), Vector3(0, 0.30, 0.10), 0.070, 0.045, 5, c)
	stoffa.palo(Vector3(0, 0.27, 0.12), Vector3(0, 0.245, 0.23), 0.028, 0.004, 3, Color(0.055, 0.050, 0.050))
	stoffa.palo(Vector3(0, 0.12, -0.10), Vector3(0, 0.05, -0.32), 0.050, 0.030, 3, c)
	for e: float in [-1.0, 1.0]:
		stoffa.palo(Vector3(e * 0.03, 0.10, 0.0), Vector3(e * 0.035, -0.01, 0.02), 0.012, 0.010, 3, c)
	stoffa.t = Transform3D.IDENTITY


## un grappolo di candele colate: alte e basse nella stessa pozza di cera
func candele(p: Vector3, n := 6, largo := 0.24) -> void:
	var b := PackedVector2Array()
	for i in 9:
		b.append(Vector2.from_angle(TAU * i / 9.0) * largo * r.randf_range(0.85, 1.25))
	cera.t = Transform3D(Basis.IDENTITY, p)
	cera.prisma(b, -0.01, 0.045, 0.02, Color(CERA.r * 0.7, CERA.g * 0.66, CERA.b * 0.6))
	for i in n:
		var a := TAU * i / n + r.randf_range(-0.3, 0.3)
		var d := 0.0 if i == 0 else largo * r.randf_range(0.45, 0.85)
		var h := r.randf_range(0.30, 0.42) if i == 0 else r.randf_range(0.10, 0.28)
		var q := Vector3(cos(a) * d, 0.02, sin(a) * d)
		cera.palo(q, q + Vector3(0, h, 0), 0.058, 0.040, 5, _v(CERA, 0.10))
		if r.randf() < 0.8:
			cera.palo(q + Vector3(0, h, 0), q + Vector3(0, h + 0.13, 0), 0.030, 0.003, 4, FUOCO)
	cera.t = Transform3D.IDENTITY


## una bara: cassa a sei lati, coperchio, croce di ferro, catene. t: dove sta il fondo, +Y fuori dal coperchio, +Z verso i piedi
func bara(t: Transform3D, lunga := 1.85, incatenata := true) -> void:
	var sag := func(k: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for x: Vector2 in [Vector2(-0.17, 0.0), Vector2(0.17, 0.0), Vector2(0.31, 0.28), Vector2(0.19, 1.0), Vector2(-0.19, 1.0), Vector2(-0.31, 0.28)]:
			q.append(Vector2(x.x * k, (x.y - 0.5) * lunga * lerpf(1.0, k, 0.3)))
		return q
	legno.t = t
	var c := _v(LEGNO, 0.12)
	legno.prisma(sag.call(1.0), 0.0, 0.30, 0.0, c, Vector3.BACK)
	legno.prisma(sag.call(1.08), 0.30, 0.38, 0.035, Color(c.r * 1.22, c.g * 1.22, c.b * 1.22), Vector3.BACK)
	ferro.t = t
	ferro.palo(Vector3(0, 0.395, -lunga * 0.38), Vector3(0, 0.395, lunga * 0.10), 0.034, 0.034, 4, FERRO)
	ferro.palo(Vector3(-0.17, 0.395, -lunga * 0.24), Vector3(0.17, 0.395, -lunga * 0.24), 0.034, 0.034, 4, FERRO)
	if incatenata:
		for q: Array in [[-0.10, 0.22], [0.24, 0.02]]:
			var a := Vector3(-0.34, 0.36, lunga * float(q[0]))
			var b := Vector3(0.34, 0.36, lunga * float(q[1]))
			for i in 6:      # gli anelli: tratti corti, uno di piatto e uno di taglio
				var u0 := a.lerp(b, i / 6.0) + Vector3(0, 0.055, 0)
				var u1 := a.lerp(b, (i + 0.86) / 6.0) + Vector3(0, 0.055, 0)
				ferro.palo(u0, u1, 0.040 if i % 2 == 0 else 0.026, 0.040 if i % 2 == 0 else 0.026, 4, Color(0.092, 0.080, 0.074))
			ferro.palo(a + Vector3(0, 0.05, 0), Vector3(a.x, 0.0, a.z), 0.030, 0.030, 3, FERRO)
			ferro.palo(b + Vector3(0, 0.05, 0), Vector3(b.x, 0.0, b.z), 0.030, 0.030, 3, FERRO)
	legno.t = Transform3D.IDENTITY
	ferro.t = Transform3D.IDENTITY


## una bara in piedi, appoggiata a un muro: p = a terra contro il muro, fuori = verso cui guarda
func bara_in_piedi(p: Vector3, fuori: Vector3) -> void:
	const L := 1.85
	var y := (fuori * 0.98 + Vector3(0, 0.20, 0)).normalized()      # il coperchio, un po' all'insu': la testa tocca il muro
	var z := (Vector3.DOWN - y * Vector3.DOWN.dot(y)).normalized()
	var b := Basis(y.cross(z), y, z) * Basis(Vector3.UP, r.randf_range(-0.05, 0.05))
	bara(Transform3D(b, p + fuori * 0.24 - z * L * 0.5))


## una lanterna a gabbia su un braccio di ferro che esce dal muro
func lanterna(p: Vector3, fuori: Vector3, lungo := 0.62) -> void:
	var e := p + fuori * lungo
	ferro.palo(p, e + Vector3(0, 0.05, 0), 0.032, 0.022, 4, FERRO)
	ferro.palo(p - Vector3(0, 0.36, 0), p + fuori * lungo * 0.62, 0.022, 0.018, 3, FERRO)
	ferro.palo(e + Vector3(0, 0.03, 0), e + fuori * 0.10 + Vector3(0, 0.17, 0), 0.024, 0.004, 3, FERRO)
	var c := e - Vector3(0, 0.44, 0)
	ferro.palo(e, c + Vector3(0, 0.30, 0), 0.010, 0.010, 3, FERRO)
	ferro.palo(c + Vector3(0, 0.12, 0), c + Vector3(0, 0.32, 0), 0.150, 0.010, 6, FERRO)
	ferro.palo(c - Vector3(0, 0.13, 0), c - Vector3(0, 0.25, 0), 0.105, 0.006, 6, FERRO)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		ferro.palo(c + d * 0.105 - Vector3(0, 0.14, 0), c + d * 0.125 + Vector3(0, 0.13, 0), 0.013, 0.013, 3, FERRO)
	cera.palo(c - Vector3(0, 0.12, 0), c + Vector3(0, 0.10, 0), 0.052, 0.030, 5, FUOCO)


## un sudario strappato appeso fra a e b: strisce di lunghezza diversa
func sudario(a: Vector3, b: Vector3, h: float, fuori: Vector3) -> void:
	var n := maxi(int(a.distance_to(b) / 0.16), 3)
	var c := _v(STOFFA, 0.10)
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var l := h * (0.55 + 0.45 * sin(PI * (i + 0.5) / n)) * r.randf_range(0.55, 1.10)
		var pie := fuori * (0.05 if i % 2 == 0 else -0.01)
		var m0 := p0 - Vector3(0, l * 0.6, 0) + pie
		var m1 := p1 - Vector3(0, l * 0.6, 0) + pie * 0.4
		var f0 := p0.lerp(p1, r.randf_range(0.2, 0.8)) - Vector3(0, l, 0) + pie * 0.6
		var k := _v(c, 0.14)
		for lato: float in [-1.0, 1.0]:
			var den := (p0 + p1) * 0.5 - Vector3(0, l * 0.4, 0) - fuori * lato
			stoffa.faccia(PackedVector3Array([p0, p1, m1, m0]), den, Vector3.UP, k)
			stoffa.faccia(PackedVector3Array([m0, m1, f0]), den, Vector3.UP, k)


## Color * numero scala anche l'alpha, e alpha sotto 1 vuol dire luce propria
static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


func _v(c: Color, q: float) -> Color:
	var l := 1.0 + r.randf_range(-q, q)
	return Color(c.r * l, c.g * l, c.b * l)


# ------------------------------------------------------------------ dove vanno
static func _riquadro(root: Node3D, nome: String) -> AABB:
	var mi := root.get_node_or_null(nome) as MeshInstance3D
	return mi.transform * mi.get_aabb() if mi != null else AABB()


## gli estremi di un colmo, sulla copertura
static func _colmo_di(root: Node3D, nome: String) -> Array:
	var b := _riquadro(root, nome)
	var c := b.get_center()
	var y := b.end.y - 0.04
	if b.size.x > b.size.z:
		return [Vector3(b.position.x + 0.12, y, c.z), Vector3(b.end.x - 0.12, y, c.z)]
	return [Vector3(c.x, y, b.position.z + 0.12), Vector3(c.x, y, b.end.z - 0.12)]


## la porta delle case guarda +X, a z = dz: attorno restano libere le finestre ("busy") e il passaggio
func _casa(root: Node3D) -> void:
	var me: Dictionary = root.get_meta("casa", {})
	var w := float(me["w"]) * 0.5
	var d := float(me["d"]) * 0.5
	var dz := float(me["dz"])
	for nome: String in ["Colmo", "Colmo1", "Colmo2"]:
		if not root.has_node(nome):
			continue
		var q := _colmo_di(root, nome)
		q[0].y += 0.06
		q[1].y += 0.06
		cresta(q[0], q[1], 0.62)
		guglia(q[0], r.randf_range(1.45, 1.80))
		guglia(q[1], r.randf_range(1.45, 1.80))
		if nome != "Colmo2" and r.randf() < 0.6:
			var u := r.randf_range(0.2, 0.8)
			corvo((q[0] as Vector3).lerp(q[1], u) + Vector3(0, 0.14, 0), r.randf_range(-0.8, 0.8) + PI / 2)
	var forma := str(me.get("forma", ""))
	if forma == "portico" or forma == "sbalzo":      # davanti c'e' il portico o il piano sporgente: solo i ferri sul tetto
		return
	if r.randf() < 0.6:
		candele(Vector3(w + 0.42, 0.0, dz - 0.98), r.randi_range(5, 7))
	var posti: Array = []
	for z: float in [dz - 1.75, dz + 1.85, dz - 2.2]:
		var ok := absf(z) < d - 0.42
		for b: float in me.get("busy", []):
			ok = ok and absf(b - z) > 0.85
		if ok:
			posti.append(z)
	if not posti.is_empty() and r.randf() < 0.65:
		bara_in_piedi(Vector3(w + 0.10, 0.0, posti[0]), Vector3.RIGHT)


## l'insegna della bottega: una tavola a scudo appesa con due catene a un ferro che esce dal muro, col segno del mestiere
func _insegna(root: Node3D) -> void:
	var b := _riquadro(root, "Insegna")
	if b.size == Vector3.ZERO:
		return
	var c := b.get_center() + Vector3(0.12, 0, 0)
	var q := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))      # pianta = la tavola vista di fronte (z, y), spessore verso la strada
	var storta := Basis(Vector3.RIGHT, 0.07)
	var at := func(z: float, y: float, x := 0.0) -> Vector3: return c + storta * Vector3(x, y, z)
	legno.t = Transform3D(storta * q, c)
	legno.prisma(PackedVector2Array([Vector2(-0.36, 0.26), Vector2(-0.36, -0.16), Vector2(0.0, -0.46), Vector2(0.36, -0.16), Vector2(0.36, 0.26)]), -0.035, 0.035, 0.0, Color(0.155, 0.108, 0.078))
	legno.t = Transform3D.IDENTITY
	var su := c.y + 0.52
	ferro.palo(Vector3(c.x, su, c.z - 0.52), Vector3(c.x, su, c.z + 0.52), 0.030, 0.030, 4, FERRO)
	for e: float in [-1.0, 1.0]:
		ferro.palo(Vector3(c.x - 0.42, su + 0.02, c.z + e * 0.46), Vector3(c.x + 0.05, su, c.z + e * 0.46), 0.030, 0.022, 4, FERRO)
		ferro.palo(Vector3(c.x, su, c.z + e * 0.26), at.call(e * 0.26, 0.24), 0.014, 0.014, 3, FERRO)
		ferro.palo(at.call(e * 0.36, 0.26, 0.03), at.call(0.0 if e > 0 else -0.36, -0.46 if e > 0 else -0.16, 0.03), 0.018, 0.018, 3, FERRO) if e > 0 else ferro.palo(at.call(-0.36, 0.26, 0.03), at.call(0.36, 0.26, 0.03), 0.018, 0.018, 3, FERRO)
	var o := Color(0.36, 0.27, 0.13)      # ottone annerito
	var x := 0.055
	match ["casa_1", "casa_3", "casa_6", "casa_9", "casa_12"].find(root.scene_file_path.get_file().get_basename()):
		0:      # la chiave
			for i in 6:
				var a := TAU * i / 6.0
				ferro.palo(at.call(cos(a) * 0.10, 0.10 + sin(a) * 0.10, x), at.call(cos(a + TAU / 6.0) * 0.10, 0.10 + sin(a + TAU / 6.0) * 0.10, x), 0.026, 0.026, 4, o)
			ferro.palo(at.call(0, 0.0, x), at.call(0, -0.32, x), 0.026, 0.026, 4, o)
			ferro.palo(at.call(0, -0.28, x), at.call(0.12, -0.28, x), 0.028, 0.028, 4, o)
			ferro.palo(at.call(0, -0.20, x), at.call(0.08, -0.20, x), 0.026, 0.026, 4, o)
		1:      # il boccale
			ferro.palo(at.call(0, -0.20, x), at.call(0, 0.14, x), 0.13, 0.11, 6, o)
			ferro.palo(at.call(-0.12, 0.08, x), at.call(-0.23, 0.02, x), 0.024, 0.024, 4, o)
			ferro.palo(at.call(-0.23, 0.02, x), at.call(-0.13, -0.13, x), 0.024, 0.024, 4, o)
		2:      # il martello
			ferro.palo(at.call(0, -0.32, x), at.call(0, 0.08, x), 0.028, 0.028, 4, o)
			ferro.palo(at.call(-0.17, 0.10, x), at.call(0.10, 0.10, x), 0.070, 0.070, 4, o)
			ferro.palo(at.call(0.10, 0.10, x), at.call(0.22, 0.07, x), 0.070, 0.010, 4, o)
		3:      # il teschio dello speziale
			var osso := Color(0.34, 0.31, 0.25)
			ferro.palo(at.call(0, -0.06, x), at.call(0, 0.20, x), 0.15, 0.10, 6, osso)
			ferro.palo(at.call(0, -0.20, x), at.call(0, -0.06, x), 0.075, 0.10, 5, osso)
			for e: float in [-1.0, 1.0]:
				ferro.palo(at.call(e * 0.058, 0.0, x + 0.13), at.call(e * 0.058, 0.07, x + 0.13), 0.036, 0.030, 4, Color(0.03, 0.025, 0.025))
		_:      # le forbici del sarto
			for e: float in [-1.0, 1.0]:
				ferro.palo(at.call(e * 0.11, -0.28, x), at.call(-e * 0.13, 0.20, x), 0.034, 0.008, 4, o)
				ferro.palo(at.call(e * 0.11, -0.24, x), at.call(e * 0.11, -0.33, x), 0.060, 0.060, 5, o)


func _mausoleo(root: Node3D) -> void:
	var q := _colmo_di(root, "Colmo")
	q[0].y += 0.10
	q[1].y += 0.10
	cresta(q[0], (q[1] as Vector3).lerp(q[0], 0.06), 0.72)
	guglia(q[0], 1.7)
	for e: float in [-1.0, 1.0]:
		doccione(Vector3(e * 2.62, 3.98, 2.95), e * 0.65, 1.6)
	candele(Vector3(1.15, 0.30, 3.02), 7, 0.26)
	candele(Vector3(-1.95, 0.20, 3.36), 5, 0.20)


func _cappella(root: Node3D) -> void:
	var q := _colmo_di(root, "Colmo")
	cresta((q[0] as Vector3).lerp(q[1], 0.10) + Vector3(0, 0.05, 0), q[1] + Vector3(0, 0.05, 0), 0.78)
	guglia(q[1] + Vector3(0, 0.05, 0), 1.9)
	for z: float in [-2.65, -0.75, 1.10, 2.95]:
		for e: float in [-1.0, 1.0]:
			pinnacolo(Vector3(e * 3.02, 0.0, z), 2.75 + (0.45 if z > 2.0 else 0.0), 0.17, 1.25)
	for e: float in [-1.0, 1.0]:
		doccione(Vector3(e * 2.42, 2.92, 3.62), e * 0.5, 1.5)
		candele(Vector3(e * 1.75, 0.0, 3.85), 6, 0.24)
	bara_in_piedi(Vector3(-1.62, 0.0, 3.52), Vector3.BACK)


func _granaio(root: Node3D) -> void:
	var q := _colmo_di(root, "Colmo")
	guglia(q[0], 1.6)
	guglia(q[1], 1.6)
	corvo((q[0] as Vector3).lerp(q[1], 0.28) + Vector3(0, -0.12, 0), 0.4)
	corvo((q[0] as Vector3).lerp(q[1], 0.36) + Vector3(0, -0.16, 0), -0.5)
	corvo((q[0] as Vector3).lerp(q[1], 0.74) + Vector3(0, -0.12, 0), 0.1)
	bara_in_piedi(Vector3(2.12, 0.0, 2.62), Vector3.BACK)
	lanterna(Vector3(-1.75, 2.75, 2.6), Vector3.BACK)


func _stalla(root: Node3D) -> void:
	var q := _colmo_di(root, "Colmo")
	guglia(q[0], 1.35)
	guglia(q[1], 1.35)
	corvo((q[0] as Vector3).lerp(q[1], 0.6) + Vector3(0, -0.12, 0), 0.3)
	lanterna(Vector3(-3.0, 2.2, 1.35), Vector3.BACK, 0.55)
	sudario(Vector3(1.05, 1.98, 1.50), Vector3(2.95, 1.98, 1.56), 0.9, Vector3.BACK)


func _capanna_del_cacciatore(root: Node3D) -> void:
	var q := _colmo_di(root, "Colmo")
	guglia(q[0], 1.35)
	guglia(q[1], 1.35)
	corvo((q[0] as Vector3).lerp(q[1], 0.35) + Vector3(0, -0.10, 0), -0.3)
	candele(Vector3(0.95, 0.0, 1.95), 5, 0.20)
	bara_in_piedi(Vector3(-1.55, 0.0, 1.66), Vector3.BACK)


func _punta(tipo: String) -> Vector3:
	var q: Array = TettiFuori.CONI[tipo]
	return (q[0] as Vector3) + Vector3(0, float(q[2]), 0) + (q[3] as Vector3)


func _palafitta(_root: Node3D) -> void:
	guglia(_punta("palafitta") + Vector3(0, 0.12, 0), 1.4)
	candele(Vector3(1.45, 1.62, 1.25), 5, 0.18)
	sudario(Vector3(-1.55, 1.52, 1.50), Vector3(-0.55, 1.52, 1.54), 0.75, Vector3.BACK)
	const MARCIO := Color(0.112, 0.090, 0.070)
	const FANGO := Color(0.046, 0.050, 0.036)
	for sx: float in [-1.0, 1.0]:      # le zampe: due tronchi ritorti per angolo, nodosi, e le radici nel fango
		for sz: float in [-1.0, 1.0]:
			for q in 2:
				var go := Vector3(sx * (1.72 + 0.16 * q + r.randf_range(-0.1, 0.1)), 0.80 - 0.18 * q, sz * (1.28 + 0.14 * q))
				var pie := Vector3(sx * (1.40 + r.randf_range(-0.12, 0.12)), 0.0, sz * (1.40 + r.randf_range(-0.12, 0.12)))
				var pt := [Vector3(sx * (1.25 - 0.3 * q), 1.56, sz * (0.95 - 0.2 * q)), go.lerp(Vector3(sx * 1.25, 1.56, sz * 0.95), 0.45) + Vector3(sx * 0.10, 0, 0), go, pie.lerp(go, 0.45), pie]
				var ra := [0.15, 0.12, 0.155, 0.105, 0.12]
				for i in 4:
					var c := MARCIO.lerp(FANGO, clampf(i / 3.0, 0.0, 1.0))
					legno.palo(pt[i], pt[i + 1], ra[i] * (1.0 - 0.25 * q), ra[i + 1] * (1.0 - 0.25 * q), 6, _v(c, 0.10))
				for i in 3:
					var a := atan2(sz, sx) + (i - 1) * 0.65 + r.randf_range(-0.2, 0.2)
					var d := Vector3(cos(a), 0, sin(a))
					legno.palo(pie + Vector3(0, 0.12, 0), pie + d * 0.30 + Vector3(0, 0.09, 0), 0.075, 0.050, 5, FANGO)
					legno.palo(pie + d * 0.30 + Vector3(0, 0.09, 0), pie + d * r.randf_range(0.48, 0.66) - Vector3(0, 0.03, 0), 0.050, 0.010, 4, FANGO)
	for sz: float in [-1.0, 1.0]:      # crociere fra le zampe, legate
		legno.palo(Vector3(-1.62, 0.55, sz * 1.36), Vector3(1.50, 1.30, sz * 1.22), 0.058, 0.050, 5, _k(MARCIO, 0.75))
		legno.palo(Vector3(-1.50, 1.30, sz * 1.22), Vector3(1.62, 0.50, sz * 1.36), 0.050, 0.058, 5, _k(MARCIO, 0.70))
	for sz: float in [-1.02, 0.0, 1.10]:      # i travi sotto il tavolato, con le teste che sporgono
		legno.palo(Vector3(-2.02, 1.47, sz), Vector3(2.04, 1.46, sz + 0.05), 0.095, 0.085, 6, _k(MARCIO, 0.72))
	var x := -1.90
	while x < 1.86:      # il tavolato: assi di larghezza diversa, imbarcate, qualcuna spezzata
		var l := r.randf_range(0.20, 0.34)
		var z0 := -1.48 + r.randf_range(-0.10, 0.10)
		var z1 := 1.55 + r.randf_range(-0.16, 0.16)
		if r.randf() < 0.14 and absf(x) > 0.55:
			z1 -= r.randf_range(0.25, 0.45)
		legno.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.012, 0.012)) * Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)), Vector3(x + l * 0.5, 1.585 + r.randf_range(-0.012, 0.012), (z0 + z1) * 0.5))
		legno.cassa(Vector3(l - 0.035, 0.075, z1 - z0), _v(MARCIO, 0.17), 0.014, 0.012, Vector3.BACK)
		x += l
	var t := Transform3D(Basis(Vector3.BACK, 0.06) * Basis(Vector3.RIGHT, 0.03), Vector3(0, 1.6, -0.1))      # la casa pende (come in FabbricaEdifici)
	var tv := func(p: Vector3, m: Vector3, c: Color, giro: float) -> void:
		legno.t = t * Transform3D(Basis(Vector3.BACK if m.x > m.z else Vector3.RIGHT, giro), p)
		legno.cassa(m, _v(c, 0.17), 0.0, 0.010, Vector3.UP)
	for lato in 4:      # le pareti: assi in piedi, di altezza diversa, marce al piede; fra l'una e l'altra si vede il buio
		var lungo := 2.80 if lato < 2 else 1.96
		var u := -lungo * 0.5
		while u < lungo * 0.5 - 0.04:
			var l := minf(r.randf_range(0.17, 0.29), lungo * 0.5 - u)
			var ce := u + l * 0.5
			u += l
			var alto := 1.72 + r.randf_range(-0.06, 0.10)
			var piede := r.randf_range(0.0, 0.07)
			var c := MARCIO * r.randf_range(0.74, 1.02)
			c.a = 1.0
			if lato == 0 and absf(ce) < 0.44:      # la porta
				continue
			if lato == 0 and absf(ce - 0.92) < 0.24:      # la finestra: assi corte sotto e sopra
				tv.call(Vector3(ce, 0.34, 1.0), Vector3(l - 0.022, 0.68, 0.065), c, 0.0)
				tv.call(Vector3(ce, 1.60, 1.0), Vector3(l - 0.022, 0.30, 0.065), c, 0.0)
				continue
			var m := Vector3(l - 0.022, alto - piede, 0.065) if lato < 2 else Vector3(0.065, alto - piede, l - 0.022)
			var p := Vector3(ce, (alto + piede) * 0.5, 1.0 if lato == 0 else -1.0) if lato < 2 else Vector3(1.40 if lato == 2 else -1.40, (alto + piede) * 0.5, ce)
			tv.call(p, m, c, r.randf_range(-0.018, 0.018))
	legno.t = t
	for sx: float in [-1.0, 1.0]:      # i cantonali: tronchi storti
		for sz: float in [-1.0, 1.0]:
			legno.palo(Vector3(sx * 1.44, -0.06, sz * 1.03), Vector3(sx * 1.40, 0.9, sz * 1.07), 0.105, 0.080, 6, _k(MARCIO, 0.62))
			legno.palo(Vector3(sx * 1.40, 0.9, sz * 1.07), Vector3(sx * 1.46, 1.86, sz * 1.02), 0.080, 0.090, 6, _k(MARCIO, 0.66))
	for sx: float in [-1.0, 1.0]:      # le traverse
		legno.palo(Vector3(sx * 1.47, 0.42, -1.0), Vector3(sx * 1.47, 0.50, 1.0), 0.045, 0.040, 4, _k(MARCIO, 0.70))
		legno.palo(Vector3(sx * 1.47, 1.32, -1.0), Vector3(sx * 1.47, 1.26, 1.0), 0.040, 0.045, 4, _k(MARCIO, 0.70))
	for e: float in [-1.0, 1.0]:      # la porta: due stipiti storti che si chiudono a punta
		legno.palo(Vector3(e * 0.47, -0.02, 1.07), Vector3(e * 0.45, 0.98, 1.08), 0.075, 0.062, 5, _k(MARCIO, 0.62))
		legno.palo(Vector3(e * 0.46, 0.94, 1.08), Vector3(-e * 0.06, 1.62, 1.09), 0.064, 0.048, 5, _k(MARCIO, 0.62))
	legno.t = Transform3D.IDENTITY
	_battente(t * Transform3D(Basis(Vector3.UP, -0.55), Vector3(-0.40, 0.03, 1.08)), 0.72, 0.92, 0.40)
	var tf := t * Transform3D(Basis.IDENTITY, Vector3(0.92, 0.72, 1.03))
	_fondo(tf * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03)), 0.21, 0.36, 0.30, Color(0.255, 0.330, 0.135, 0.62))      # luce malata, verde di palude
	legno.t = tf
	for e: float in [-1.0, 1.0]:
		legno.palo(Vector3(e * 0.25, -0.06, 0.02), Vector3(e * 0.24, 0.40, 0.02), 0.045, 0.040, 4, _k(MARCIO, 0.62))
		legno.palo(Vector3(e * 0.25, 0.37, 0.02), Vector3(-e * 0.04, 0.74, 0.03), 0.040, 0.034, 4, _k(MARCIO, 0.62))
	legno.palo(Vector3(-0.32, -0.05, 0.05), Vector3(0.32, -0.04, 0.05), 0.050, 0.044, 4, _k(MARCIO, 0.8))
	legno.palo(Vector3(0.0, 0.0, 0.0), Vector3(0.01, 0.62, 0.0), 0.020, 0.018, 4, _k(MARCIO, 0.5))
	legno.palo(Vector3(-0.2, 0.26, 0.0), Vector3(0.2, 0.24, 0.0), 0.020, 0.018, 4, _k(MARCIO, 0.5))
	legno.t = Transform3D.IDENTITY
	# il parapetto: paletti storti, una corda molle, un teschio sul piu' alto
	var pali := [Vector3(-1.84, 1.60, 1.46), Vector3(-1.86, 1.60, 0.30), Vector3(-1.84, 1.60, -0.80), Vector3(1.86, 1.60, 0.60), Vector3(1.84, 1.60, -0.70)]
	var cime: Array = []
	for i in pali.size():
		var h := 0.92 if i == 0 else r.randf_range(0.58, 0.74)
		var ci: Vector3 = pali[i] + Vector3(r.randf_range(-0.10, 0.10), h, r.randf_range(-0.08, 0.08))
		legno.palo(pali[i] - Vector3(0, 0.12, 0), ci, 0.052, 0.036, 5, _v(_k(MARCIO, 0.72), 0.1))
		cime.append(ci - Vector3(0, 0.12 if i > 0 else 0.34, 0))
	for q: Array in [[0, 1], [1, 2], [3, 4]]:
		var a: Vector3 = cime[q[0]]
		var b: Vector3 = cime[q[1]]
		var m := (a + b) * 0.5 - Vector3(0, 0.16, 0)
		var pc := [a, a.lerp(m, 0.55) - Vector3(0, 0.04, 0), m, b.lerp(m, 0.55) - Vector3(0, 0.04, 0), b]
		for i in 4:
			stoffa.palo(pc[i], pc[i + 1], 0.020, 0.020, 4, Color(0.125, 0.105, 0.078))
	var te: Vector3 = cime[0] + Vector3(0, 0.40, 0)
	var os := Color(0.300, 0.275, 0.215)
	pietra.palo(te + Vector3(0, 0.02, -0.08), te + Vector3(0, 0.06, 0.06), 0.105, 0.095, 7, os)
	pietra.palo(te + Vector3(0, -0.05, 0.03), te + Vector3(0, -0.11, 0.08), 0.070, 0.050, 5, _k(os, 0.8))
	for e: float in [-1.0, 1.0]:
		pietra.palo(te + Vector3(e * 0.042, 0.035, 0.05), te + Vector3(e * 0.046, 0.03, 0.128), 0.030, 0.027, 5, Color(0.02, 0.018, 0.02))
	for e: float in [-1.0, 1.0]:      # la scala: due montanti nodosi, i pioli legati
		legno.palo(Vector3(e * 0.36, -0.05, 2.80), Vector3(e * 0.31, 0.85, 2.14), 0.060, 0.050, 5, _k(MARCIO, 0.70))
		legno.palo(Vector3(e * 0.31, 0.85, 2.14), Vector3(e * 0.33, 1.98, 1.32), 0.050, 0.038, 5, _k(MARCIO, 0.75))
	for i in 5:
		var ce := Vector3(0, 0.0, 2.75).lerp(Vector3(0, 1.62, 1.52), (i + 0.7) / 5.4)
		var st := r.randf_range(-0.05, 0.05)
		legno.t = Transform3D(Basis(Vector3.BACK, st), ce)
		legno.cassa(Vector3(0.86 + r.randf_range(-0.06, 0.08), 0.060, 0.19), _v(_k(MARCIO, 1.08), 0.14), 0.012, 0.012)
		legno.t = Transform3D.IDENTITY
		for e: float in [-1.0, 1.0]:
			stoffa.palo(ce + Vector3(e * 0.33 - 0.045, 0.04 + e * st * 0.33, 0), ce + Vector3(e * 0.33 + 0.045, 0.045 + e * st * 0.33, 0.01), 0.030, 0.030, 4, Color(0.125, 0.105, 0.078))


func _torre_di_vedetta(_root: Node3D) -> void:
	guglia(_punta("torre_di_vedetta") + Vector3(0, 0.12, 0), 1.8)
	corvo(Vector3(-0.75, 6.14, 1.27), 0.4)
	sudario(Vector3(-1.05, 5.72, 1.38), Vector3(0.25, 5.72, 1.38), 1.9, Vector3.BACK)
	bara_in_piedi(Vector3(-0.55, 0.0, 1.18), Vector3.BACK)


func _mulino(_root: Node3D) -> void:
	guglia(_punta("mulino") + Vector3(0, 0.12, 0), 2.1)
	candele(Vector3(1.05, 0.0, 2.45), 6, 0.22)
	const FR := PI / 2      # la porta guarda +Z
	var asse := func(y: float) -> Vector3: return Vector3(0.34 * pow(y / 5.6, 1.6), y, -0.1 * y / 5.6)
	var rag := func(y: float) -> float: return lerpf(2.12, 1.5, y / 5.6) + 0.1 * pow(1.0 - y / 5.6, 4.0)
	var buio := Color(0.022, 0.021, 0.024)
	for q in 6:      # l'anima, scura: si vede solo dove manca un concio
		var y0 := q * 0.93
		pietra.palo(asse.call(y0), asse.call(y0 + 0.93), rag.call(y0) - 0.24, rag.call(y0 + 0.93) - 0.24, 14, buio)
	var fin := [[FR - 0.46, 3.10, 0.34, 0.62, 0.50, true], [FR + 0.50, 3.20, 0.28, 0.50, 0.42, false], [FR + 2.2, 2.2, 0.20, 0.55, 0.32, false], [FR - 2.0, 3.4, 0.20, 0.55, 0.32, true]]
	var no := FastNoiseLite.new()
	no.seed = r.randi() % 1000
	no.frequency = 0.5
	var y := 0.0
	var fila := 0
	while y < 5.50:      # i conci, a file di altezza diversa: gobbi, scantonati, qualcuno rientrato o caduto
		var h := minf(r.randf_range(0.30, 0.47), 5.62 - y)
		var fascia := fila in [6, 13]
		if fascia:
			h = 0.20
		var rr: float = rag.call(y + h * 0.5)
		var n := roundi(TAU * rr / (0.92 if fascia else r.randf_range(0.66, 0.84)))
		for i in n:
			var a := TAU * (i + 0.5 * (fila % 2) + r.randf_range(-0.07, 0.07)) / n
			var salta := absf(angle_difference(a, FR)) < 0.36 and y < 2.0
			for w: Array in fin:
				salta = salta or (absf(angle_difference(a, w[0])) < float(w[2]) / rr + 0.10 and y + h * 0.7 > float(w[1]) and y + h * 0.3 < float(w[1]) + float(w[3]) + float(w[4]))
			if salta or (not fascia and r.randf() < 0.012):
				continue
			var fu := Vector3(cos(a), 0, sin(a))
			var ta := fu.cross(Vector3.UP)
			var rientra := -0.09 if r.randf() < 0.05 else r.randf_range(-0.03, 0.035)
			if fascia:
				rientra = 0.09
			var um := smoothstep(1.5, 0.0, y) * 0.55 + smoothstep(0.05, 0.4, no.get_noise_2d(a * 2.2, y * 0.35)) * 0.35      # umido: dal piede, e colato a strisce
			var c := _v(PIETRA * (1.12 if fascia else 0.96), 0.13).lerp(Color(0.062, 0.072, 0.052), um)
			c.a = 1.0
			pietra.t = Transform3D(Basis(ta, fu, ta.cross(fu)) * Basis(Vector3.UP, r.randf_range(-0.025, 0.025)), (asse.call(y + h * 0.5) as Vector3) + fu * (rr - 0.16 + rientra))
			pietra.cassa(Vector3(TAU * rr / n * 0.975, 0.40, h * 0.965), c, 0.05, 0.022)
		y += h
		fila += 1
	pietra.t = Transform3D.IDENTITY
	for a: float in [FR - 1.02, FR + 1.02, FR + 2.55, FR - 2.62]:      # i contrafforti: tre riseghe che salgono, tetto a scivolo
		var fu := Vector3(cos(a), 0, sin(a))
		var ta := fu.cross(Vector3.UP)
		for q: Array in [[0.0, 1.25, 0.34, 0.70], [1.25, 2.35, 0.24, 0.58], [2.35, 3.30, 0.13, 0.46]]:
			var ym: float = (q[0] + q[1]) * 0.5
			var pr: Vector3 = (asse.call(ym) as Vector3) + fu * (float(rag.call(ym)) + float(q[2]) - 0.25)
			var k := 3
			for s in k:
				pietra.t = Transform3D(Basis(ta, Vector3.UP, ta.cross(Vector3.UP)), Vector3(pr.x, lerpf(q[0], q[1], (s + 0.5) / k), pr.z))
				pietra.cassa(Vector3(float(q[3]) * r.randf_range(0.94, 1.04), (q[1] - q[0]) / k * 0.965, 0.56), _v(PIETRA * (0.80 if q[0] < 1.0 else 1.05), 0.12), 0.03, 0.02)
			pietra.t = Transform3D(Basis(ta, Vector3.UP, ta.cross(Vector3.UP)) * Basis(Vector3.RIGHT, -0.62 if (Basis(ta, Vector3.UP, ta.cross(Vector3.UP)) * Vector3.BACK).dot(fu) < 0.0 else 0.62), Vector3(pr.x, float(q[1]) + 0.02, pr.z) + fu * 0.12)
			pietra.cassa(Vector3(float(q[3]) * 1.14, 0.12, 0.46), _v(_k(PIETRA, 1.28), 0.06), 0.03, 0.012)
	pietra.t = Transform3D.IDENTITY
	for i in 16:      # i beccatelli sotto la gronda
		var a := TAU * (i + 0.5) / 16.0
		var fu := Vector3(cos(a), 0, sin(a))
		pietra.palo((asse.call(4.95) as Vector3) + fu * (float(rag.call(4.95)) - 0.05), (asse.call(5.42) as Vector3) + fu * (float(rag.call(5.42)) + 0.26), 0.07, 0.13, 4, _v(_k(PIETRA, 1.1), 0.1))
	for w: Array in fin:
		var fu := Vector3(cos(w[0]), 0, sin(w[0]))
		_vano(Transform3D(Basis(Vector3.UP.cross(fu), Vector3.UP, fu), (asse.call(float(w[1]) + 0.5) as Vector3) * Vector3(1, 0, 1) + Vector3(0, w[1], 0) + fu * (float(rag.call(float(w[1]) + 0.5)) + 0.04)), w[2], w[3], w[4], w[5])
	# il portale: due giri di conci ad arco acuto, il battente socchiuso
	var tp := Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.10))
	_arco(tp, 0.62, 1.25, 0.72, 0.21, 0.34, _k(PIETRA, 1.22))
	_arco(tp * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.14)), 0.84, 1.25, 0.96, 0.22, 0.34, _k(PIETRA, 0.86))
	_fondo(tp * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.26)), 0.66, 1.25, 0.76, Color(0.012, 0.011, 0.014))
	_battente(tp * Transform3D(Basis(Vector3.UP, -0.62), Vector3(-0.56, 0.02, 0.0)), 1.08, 1.22, 0.62)
	pietra.t = Transform3D(Basis(Vector3.UP, 0.03), Vector3(0.03, 0.05, 2.42))
	pietra.cassa(Vector3(1.55, 0.14, 0.55), _k(PIETRA, 0.9), 0.04, 0.03)
	pietra.t = Transform3D.IDENTITY
	doccione(Vector3(-0.86, 2.42, 2.0), -0.25, 0.80)
	doccione(Vector3(0.86, 2.42, 2.0), 0.25, 0.80)
	for q: Array in [[FR + 1.35, 3.9, 0.5], [FR - 1.45, 3.1, -0.4], [FR + 0.28, 2.9, 0.35]]:      # edera morta: solo i fusti, aggrappati
		var a: float = q[0]
		var p := Vector3(cos(a), 0, sin(a)) * (float(rag.call(0.0)) + 0.08)
		var s := 0.060
		for i in 9:
			var y1 := float(q[1]) * (i + 1) / 9.0
			a += r.randf_range(-0.11, 0.11) + float(q[2]) * 0.05
			var p1: Vector3 = (asse.call(y1) as Vector3) + Vector3(cos(a), 0, sin(a)) * (float(rag.call(y1)) + 0.07)
			legno.palo(p, p1, s, s * 0.88, 4, _v(_k(LEGNO, 0.62), 0.1))
			if i > 1:
				for e: float in [-1.0, 1.0]:
					var a2 := a + e * r.randf_range(0.12, 0.26)
					var y2 := y1 + r.randf_range(0.12, 0.45)
					legno.palo(p1, (asse.call(y2) as Vector3) + Vector3(cos(a2), 0, sin(a2)) * (float(rag.call(y2)) + 0.06), s * 0.6, 0.008, 3, _v(_k(LEGNO, 0.62), 0.1))
			p = p1
			s *= 0.88


## una finestra ad arco acuto: fondo (luce di candela o buio), piombi, cornice, davanzale. x destra, y su, z fuori
func _vano(t: Transform3D, a: float, vi: float, alto: float, accesa: bool) -> void:
	_fondo(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12)), a, vi, alto, Color(0.50, 0.215, 0.062, 0.62) if accesa else Color(0.014, 0.013, 0.017))
	_arco(t, a, vi, alto, 0.13, 0.26, _k(PIETRA, 1.2))
	ferro.t = t
	ferro.palo(Vector3(0, 0, -0.03), Vector3(0, vi + alto * 0.95, -0.03), 0.026, 0.024, 4, FERRO)
	for q: float in [0.30, 0.72]:
		ferro.palo(Vector3(-a, vi * q * 1.25, -0.03), Vector3(a, vi * q * 1.25, -0.03), 0.022, 0.022, 4, FERRO)
	ferro.t = Transform3D.IDENTITY
	pietra.t = t * Transform3D(Basis.IDENTITY, Vector3(0, -0.07, 0.06))
	pietra.cassa(Vector3(a * 2.0 + 0.42, 0.13, 0.34), _k(PIETRA, 1.05), 0.03, 0.015)
	pietra.t = Transform3D.IDENTITY
	if not accesa:      # due assi inchiodate di traverso
		legno.t = t
		legno.palo(Vector3(-a - 0.10, vi * 0.35, 0.10), Vector3(a + 0.12, vi * 0.75, 0.12), 0.060, 0.055, 4, _k(LEGNO, 0.85))
		legno.palo(Vector3(-a - 0.08, vi * 1.05, 0.10), Vector3(a + 0.08, vi * 0.80, 0.10), 0.055, 0.060, 4, _k(LEGNO, 0.7))
		legno.t = Transform3D.IDENTITY


func _fondo(t: Transform3D, a: float, vi: float, alto: float, c: Color) -> void:
	var q := PackedVector3Array([Vector3(-a, 0, 0)])
	for w in ArrediGotici.ogiva(a, vi, alto):
		q.append(Vector3(w.x, w.y, 0))
	q.append(Vector3(a, 0, 0))
	cera.t = t
	cera.faccia(q, Vector3(0, vi, -1.0), Vector3.UP, c)
	cera.t = Transform3D.IDENTITY


## la cornice di conci di un arco acuto, stipiti compresi
func _arco(t: Transform3D, a: float, vi: float, alto: float, largo: float, prof: float, c: Color) -> void:
	var pt := PackedVector2Array()
	var nv := maxi(roundi(vi / 0.34), 2)
	for i in nv:
		pt.append(Vector2(-a - largo * 0.4, vi * i / nv))
	for w in ArrediGotici.ogiva(a + largo * 0.4, vi, alto + largo * 0.4, 4):
		pt.append(w)
	for i in range(nv - 1, -1, -1):
		pt.append(Vector2(a + largo * 0.4, vi * i / nv))
	for i in pt.size() - 1:
		var d := pt[i + 1] - pt[i]
		if d.length() < 0.02:
			continue
		var m := (pt[i] + pt[i + 1]) * 0.5
		var bx := Vector3(d.x, d.y, 0).normalized()
		pietra.t = t * Transform3D(Basis(bx, Vector3.BACK, bx.cross(Vector3.BACK)), Vector3(m.x, m.y, 0))
		pietra.cassa(Vector3(d.length() + 0.012, prof, largo * r.randf_range(0.94, 1.12)), _v(c, 0.10), 0.03, 0.010)
	pietra.t = t * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, vi + alto + largo * 0.5, 0.03))      # la chiave
	pietra.cassa(Vector3(largo * 1.05, prof * 1.2, largo * 1.7), _v(_k(c, 1.1), 0.05), 0.04, 0.01)
	pietra.t = Transform3D.IDENTITY


## un battente di assi col taglio ad arco, cardini di ferro e anello. x = verso dove si apre, dal cardine
func _battente(t: Transform3D, largo: float, vi: float, alto: float) -> void:
	var n := maxi(roundi(largo / 0.20), 3)
	for i in n:
		var u := (i + 0.5) / n
		var h := vi + alto * sqrt(maxf(1.0 - pow(absf(u * 2.0 - 1.0), 1.5), 0.0)) - r.randf_range(0.0, 0.03)
		var piede := r.randf_range(0.0, 0.10) if r.randf() < 0.5 else 0.0
		legno.t = t * Transform3D(Basis(Vector3.BACK, r.randf_range(-0.006, 0.006)), Vector3(u * largo, (h + piede) * 0.5, r.randf_range(-0.008, 0.008)))
		legno.cassa(Vector3(largo / n * 0.94, h - piede, 0.065), _v(_k(LEGNO, 0.95), 0.16), 0.012, 0.006, Vector3.UP)
	legno.t = Transform3D.IDENTITY
	ferro.t = t
	for y: float in [0.28, vi * 0.95]:
		for z: float in [-0.045, 0.045]:
			ferro.palo(Vector3(0.0, y, z), Vector3(largo * 0.80, y, z), 0.044, 0.016, 4, FERRO)
	ferro.palo(Vector3(largo * 0.84, vi * 0.62, 0.06), Vector3(largo * 0.84, vi * 0.46, 0.08), 0.030, 0.024, 5, _k(FERRO, 1.3))
	ferro.t = Transform3D.IDENTITY


func _fornace(_root: Node3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			if z > 0.0:
				doccione(Vector3(x * 1.72, 1.82, 1.42), x * 0.6, 1.35)
			else:
				guglia(Vector3(x * 1.75, 1.82, -1.45), 1.7)
	bara_in_piedi(Vector3(1.55, 0.0, 1.70), Vector3.BACK)


## il carro porta una bara, non sacchi
func _carro(_root: Node3D) -> void:
	bara(Transform3D(Basis(Vector3.UP, PI / 2 + r.randf_range(-0.06, 0.06)), Vector3(-0.05, 0.72, -0.08)), 1.95)
	candele(Vector3(-0.95, 0.72, 0.42), 4, 0.13)


func _palo_recinto(root: Node3D) -> void:
	var b := _riquadro(root, "Palo")
	lancia(Vector3(b.get_center().x, b.end.y - 0.10, b.get_center().z), 0.52, 0.040)


## la torcia dei lampioni sta dentro una corona di lance che si chiude a punta
func _lampione(root: Node3D) -> void:
	var b := _riquadro(root, "Cesto")
	var c := b.get_center()
	var cima := Vector3(c.x, b.end.y + 0.95, c.z)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var p := Vector3(c.x, b.end.y - 0.12, c.z) + d * 0.34
		ferro.palo(p, p + d * 0.07 + Vector3(0, 0.45, 0), 0.026, 0.022, 3, FERRO)
		ferro.palo(p + d * 0.07 + Vector3(0, 0.45, 0), cima, 0.022, 0.016, 3, FERRO)
		ferro.palo(p + d * 0.07 + Vector3(0, 0.43, 0), p + d * 0.20 + Vector3(0, 0.66, 0), 0.026, 0.004, 3, FERRO)
	guglia(cima, 0.55)
	# la fiamma: lingue affusolate e storte, arancio cupo che si spegne in punta
	var tinte := [Color(0.60, 0.27, 0.085, 0.74), Color(0.56, 0.215, 0.06, 0.76), Color(0.42, 0.125, 0.035, 0.79), Color(0.25, 0.062, 0.025, 0.84), Color(0.11, 0.032, 0.02, 0.90)]
	for i in 7:
		var a := TAU * i / 6.0
		var dist := 0.0 if i == 6 else r.randf_range(0.09, 0.17)
		var alta := 0.78 if i == 6 else r.randf_range(0.30, 0.55)
		var p := Vector3(c.x + cos(a) * dist, b.end.y - 0.16, c.z + sin(a) * dist)
		var piega := Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)) * alta * 0.13
		var largo := alta * 0.15
		var pr := p
		var rp := largo * 0.6
		for g in 6:
			var u := (g + 1) / 6.0
			var q := p + Vector3(0, alta * u, 0) + piega * sin(u * 4.7) - Vector3(cos(a), 0, sin(a)) * dist * 0.6 * u
			var ra := largo * pow(sin(PI * (0.2 + 0.8 * u)), 0.9) + 0.002
			cera.palo(pr, q, rp, ra, 6, tinte[mini(g, 4)])
			pr = q
			rp = ra
