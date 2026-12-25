class_name CosaPezzi
extends RefCounted
## LA COSA a pezzi netti (15 dic, quarta prova): la scultura a campo (cosa_scultura.gd) fondeva tutto in un grumo.
## Qui ogni parte e' un pezzo low poly suo, con spigoli voluti: placche della schiena con speroni, costole a lama con
## brandelli di pelle tesa e il buio dentro, vita stretta, arti magri a segmenti dritti con le articolazioni a nodo,
## facce umane leggibili (arcata, naso, orbite e bocca nere). Stessa identita': corona di braccia con le mani, testa di carne
## con la mandibola slogata e la faccia dell'husky strappata, testa d'uomo capovolta sulla spalla, tentacoli, coda con la mano.
## Ogni pezzo seguira' un osso: niente pelle che si deforma male nelle pose.
## Unita': 1 = circa 1 m del modello; in gioco si scala.

const SKIN := Color(0.3, 0.15, 0.16)
const FLESH := Color(0.45, 0.12, 0.13)
const DEAD := Color(0.38, 0.42, 0.33)
const PALLIDO := Color(0.44, 0.43, 0.37)
const TENTACOLO := Color(0.36, 0.14, 0.16)
const FUR_DARK := Color(0.20, 0.21, 0.24)
const FUR_GREY := Color(0.42, 0.43, 0.46)
const FUR_WHITE := Color(0.80, 0.79, 0.75)
const BUIO := Color(0.025, 0.01, 0.012)
const DENTE := Color(0.82, 0.78, 0.66)
const EYE := Color(0.55, 0.85, 1.0)
const GIALLO := Color(0.95, 0.8, 0.35)
const PENNA := Color(0.06, 0.05, 0.07)

const HC := Vector3(0.2, 1.95, 2.6)          # la testa
## true: versione ricca (piu poligoni, tavolozza varia, UV a riposo per la trama dello shader), approvata il 16 dic
static var ricco := true
var hb := Basis.from_euler(Vector3(0.55, 0.3, 0.4))      # piegata di lato: un cane non la tiene cosi'
var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var rng_g := RandomNumberGenerator.new()      # il tremolio di facce e anelli: separato, cosi la versione ricca non sposta i perni delle ossa
var pelo := false          # le facce dei pezzi che seguono hanno chiazze del pelo dell'husky
var tinta := true          # false: colore esatto (buchi, occhi)
## lo scheletro: [nome, genitore, perno nel modello]; ogni pezzo segue un osso solo (osso), i pezzi morbidi
## (tentacoli, coda) passano da un osso all'altro lungo la loro linea (peso)
var ossa: Array = []
var ix := {}
var osso := 0
var peso := Callable()
var linee := {}      # le linee degli arti fatti a caso (braccia, coda, tentacoli): cosa_carne.gd ci modella sopra


func _init() -> void:
	rng.seed = 11
	rng_g.seed = 29
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	osso_nuovo("radice", -1, Vector3.ZERO)
	osso = osso_nuovo("corpo", 0, Vector3(0, 2.3, -1.4))      # perno sui fianchi: ci si impenna attorno


func osso_nuovo(nome: String, genitore: int, perno: Vector3) -> int:
	ossa.append([nome, genitore, perno])
	ix[nome] = ossa.size() - 1
	return ossa.size() - 1


## peso morbido lungo una linea di punti: fra un nodo e il successivo si passa da un osso all'altro
func _peso_catena(pts: Array, nodi: Array, bones: Array) -> Callable:
	return func(v: Vector3) -> Array:
		var best := 1e9
		var u := 0.0
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var ab: Vector3 = (pts[i + 1] as Vector3) - a
			var t := clampf((v - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			var d := v.distance_squared_to(a + ab * t)
			if d < best:
				best = d
				u = i + t
		if u >= nodi[-1]:
			return [PackedInt32Array([bones[-1], 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0])]
		var k := 0
		while k + 1 < nodi.size() - 1 and u >= nodi[k + 1]:
			k += 1
		var fr := clampf((u - nodi[k]) / float(nodi[k + 1] - nodi[k]), 0.0, 1.0)
		return [PackedInt32Array([bones[k], bones[k + 1], 0, 0]), PackedFloat32Array([1.0 - fr, fr, 0, 0])]


func _r() -> RandomNumberGenerator:
	return rng_g if ricco else rng


func h(v: Vector3) -> Vector3:
	return HC + hb * v


func dorso(z: float) -> float:
	return _interp(z, [-2.0, -1.4, -0.7, 0.0, 0.6, 1.15], [2.0, 2.55, 3.1, 3.4, 3.35, 3.05])


# ------------------------------------------------------------------ pezzi
## un triangolo che guarda lontano da "dentro"; Godot: davanti = in senso orario visto da fuori
func _f(a: Vector3, b: Vector3, c: Vector3, col: Color, dentro: Vector3) -> void:
	var nr := (b - a).cross(c - a)
	if nr.length_squared() < 1e-12:
		return
	nr = nr.normalized()
	var mid := (a + b + c) / 3.0
	if nr.dot(mid - dentro) < 0.0:
		var t := b
		b = c
		c = t
		nr = -nr
	var cc := col
	if tinta:
		if pelo and _noise(mid, 1.7, 9) > 0.55 and nr.y > -0.35:
			cc = FUR_WHITE.lerp(FUR_GREY, clampf(nr.y + 0.4, 0.0, 1.0)).lerp(FUR_DARK, clampf((nr.y - 0.3) * 2.0, 0.0, 1.0))
		if ricco and col != DENTE and col != EYE and not (pelo and cc != col):
			cc = _tavolozza(cc, mid)
		cc = cc * _r().randf_range(0.88, 1.1) * lerpf(0.55, 1.0, clampf(mid.y / 2.6, 0.0, 1.0))
	cc.a = 1.0
	for v in [a, c, b]:
		st.set_color(cc)
		st.set_normal(nr)
		if ricco:      # posizione a riposo: lo shader dipinge la pelle senza che scorra quando si muove
			st.set_uv(Vector2(v.x, v.y))
			st.set_uv2(Vector2(v.z, 0.0))
		if peso.is_valid():
			var bw: Array = peso.call(v)
			st.set_bones(bw[0])
			st.set_weights(bw[1])
		else:
			st.set_bones(PackedInt32Array([osso, 0, 0, 0]))
			st.set_weights(PackedFloat32Array([1, 0, 0, 0]))
		st.add_vertex(v)


## la tavolozza ricca: lividi viola, carne morta giallo-verde, osso scoperto, carne viva piu accesa; a chiazze larghe
func _tavolozza(c: Color, p: Vector3) -> Color:
	var a := _noise(p, 0.8, 3)
	var b := _noise(p, 2.1, 5)
	var d := _noise(p, 4.0, 8)
	if a > 0.55:
		c = c.lerp(Color(0.24, 0.12, 0.32), clampf((a - 0.55) * 5.0, 0.0, 0.8))      # livido
	elif a < 0.36:
		c = c.lerp(Color(0.33, 0.36, 0.16), clampf((0.36 - a) * 4.0, 0.0, 0.7))      # carne morta, verdastra
	if b > 0.68:
		c = c.lerp(Color(0.56, 0.47, 0.28), clampf((b - 0.68) * 4.0, 0.0, 0.5))      # osso scoperto, giallastro
	if d > 0.72:
		c = c.lerp(Color(0.62, 0.1, 0.12), 0.45)      # carne viva
	return c


## un blocco: ellissoide a poche facce, ogni anello girato un poco: sfaccettato ma non regolare
func gem(c: Vector3, r: Vector3, col: Color, bas := Basis.IDENTITY, lon := 7, lat := 5, jit := 0.12) -> void:
	if ricco:
		lon = int(round(lon * 1.7))
		lat = int(round(lat * 1.7))
	var top := c + bas * Vector3(0, r.y * (1.0 + _r().randf_range(-jit, jit)), 0)
	var bot := c + bas * Vector3(0, -r.y * (1.0 + _r().randf_range(-jit, jit)), 0)
	var rings: Array = []
	for i in range(1, lat):
		var th := PI * i / lat
		var off := _r().randf_range(-0.5, 0.5) * TAU / lon
		var ring: Array = []
		for j in lon:
			var ph := TAU * j / lon + off
			var v := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * (1.0 + _r().randf_range(-jit, jit))
			ring.append(c + bas * (v * r))
		rings.append(ring)
	for j in lon:
		_f(top, rings[0][j], rings[0][(j + 1) % lon], col, c)
		_f(bot, rings[-1][j], rings[-1][(j + 1) % lon], col, c)
	for i in rings.size() - 1:
		for j in lon:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][(j + 1) % lon]
			var c2: Vector3 = rings[i + 1][j]
			var d: Vector3 = rings[i + 1][(j + 1) % lon]
			_f(a, b, d, col, c)
			_f(a, d, c2, col, c)


## un arto: segmenti dritti fra i punti, spigoli netti alle articolazioni; raggio 0 = punta
func limb(pts: Array, radii: Array, col: Color, sides := 5, piatto := 1.0) -> void:
	if ricco:
		if sides >= 4:
			sides += 3
	var nn := pts.size() - 1
	var rings: Array = []
	var dirs: Array = []
	var normal := Vector3.ZERO
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, nn)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if normal == Vector3.ZERO:
			normal = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		normal = (normal - d * normal.dot(d)).normalized()
		var side := d.cross(normal)
		var r := _interp(float(i) / nn, _lin(radii.size()), radii)
		var off := _r().randf_range(-0.25, 0.25)
		var ring: Array = []
		for j in sides:
			var a := TAU * j / sides + off
			ring.append((pts[i] as Vector3) + normal * cos(a) * r * piatto + side * sin(a) * r)
		rings.append(ring)
		dirs.append(d)
	for i in nn:
		var dentro: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for j in sides:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][(j + 1) % sides]
			var c: Vector3 = rings[i + 1][j]
			var d: Vector3 = rings[i + 1][(j + 1) % sides]
			_f(a, c, b, col, dentro)
			_f(b, c, d, col, dentro)
	for j in sides:
		_f(pts[0], rings[0][j], rings[0][(j + 1) % sides], col, (pts[0] as Vector3) + dirs[0] * 0.5)
		_f(pts[nn], rings[nn][j], rings[nn][(j + 1) % sides], col, (pts[nn] as Vector3) - dirs[nn] * 0.5)


func spina(base: Vector3, punta: Vector3, r: float, col: Color) -> void:
	limb([base, punta], [r, 0.0], col, 3)


## un buco o una macchia piatta (orbite, bocche): ellisse a tinta esatta, rx lungo il lato, ry lungo "su"
func disco(c: Vector3, nrm: Vector3, rx: float, ry: float, col: Color, su: Vector3, lati := 7) -> void:
	nrm = nrm.normalized()
	var u := su.cross(nrm).normalized()
	var v := nrm.cross(u)
	var t := tinta
	tinta = false
	for j in lati:
		var a := TAU * j / lati
		var b := TAU * (j + 1) / lati
		_f(c, c + u * cos(a) * rx + v * sin(a) * ry, c + u * cos(b) * rx + v * sin(b) * ry, col, c - nrm)
	tinta = t


## pelle tesa fra due file di punti, strappata qua e la'
func membrana(a: Array, b: Array, col: Color, buchi: float, dentro: Vector3) -> void:
	for i in a.size() - 1:
		if rng.randf() < buchi:
			continue
		_f(a[i], a[i + 1], b[i + 1], col, dentro)
		_f(a[i], b[i + 1], b[i], col, dentro)


## una mano: palmo a blocco e dita lunghe a tre falangi, storte, a punta
func mano(wr: Vector3, fwd: Vector3, size: float, col: Color) -> void:
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.1 else side.normalized()
	var giu := fwd.cross(side).normalized()
	if giu.y > 0.0:
		giu = -giu
	var palmo := wr + fwd * size * 0.22
	gem(palmo, Vector3(size * 0.26, size * 0.09, size * 0.28), col, Basis(side, -giu, fwd), 5, 3, 0.1)
	for i in 5:
		var pollice := i == 0
		var a := lerpf(-0.6, 0.6, i / 4.0) + rng.randf_range(-0.12, 0.12)
		var base := palmo + fwd * size * 0.2 + side * size * lerpf(-0.22, 0.22, i / 4.0)
		var dir := (fwd * cos(a) + side * sin(a)).normalized()
		if pollice:
			base = palmo - side * size * 0.2
			dir = (side * -0.8 + fwd * 0.4 + giu * 0.3).normalized()
		var l := size * (0.62 if pollice else rng.randf_range(0.85, 1.2))
		var curl := rng.randf_range(0.3, 0.7)
		var k1 := base + dir * l * 0.4
		var k2 := k1 + (dir + giu * curl).normalized() * l * 0.33
		var k3 := k2 + (dir + giu * curl * 2.2).normalized() * l * 0.3
		limb([base, k1, k2, k3], [size * 0.085, size * 0.07, size * 0.05, 0.0], col, 3)


## una faccia d'uomo leggibile anche da lontano: cranio, arcata, naso, zigomi, orbite e bocca nere, mandibola che pende
func faccia(c: Vector3, b: Basis, k: float, col: Color, mascella := "") -> void:
	var P := func(x: float, y: float, z: float) -> Vector3: return c + b * (Vector3(x, y, z) * k)
	gem(c, Vector3(0.3, 0.36, 0.3) * k, col, b, 8, 6, 0.04)
	limb([P.call(-0.2, 0.13, 0.25), P.call(0.0, 0.16, 0.29), P.call(0.2, 0.13, 0.25)], [0.045 * k, 0.055 * k, 0.045 * k], col * 0.9, 4)
	for s in [-1.0, 1.0]:
		disco(P.call(s * 0.11, 0.04, 0.3), b * Vector3(s * 0.3, 0, 1), 0.065 * k, 0.05 * k, BUIO, b.y)
		gem(P.call(s * 0.15, -0.06, 0.23), Vector3(0.08, 0.06, 0.07) * k, col, b, 5, 3)
		gem(P.call(s * 0.3, 0.0, 0.0), Vector3(0.04, 0.08, 0.06) * k, col * 0.9, b, 4, 3)
	limb([P.call(0.0, 0.05, 0.3), P.call(0.0, -0.08, 0.37)], [0.05 * k, 0.035 * k], col, 3)
	disco(P.call(0.0, -0.21, 0.28), b * Vector3(0, -0.2, 1), 0.1 * k, 0.12 * k, BUIO, b.y)
	var prima := osso
	if mascella != "":
		osso = osso_nuovo(mascella, osso, P.call(0.0, -0.26, -0.02))
	gem(P.call(0.0, -0.38, 0.08), Vector3(0.18, 0.1, 0.18) * k, col * 0.95, b, 6, 4)
	osso = prima
	for i in 5:
		var a: Vector3 = P.call(lerpf(-0.07, 0.07, i / 4.0), -0.1, 0.29)
		spina(a, a + b * Vector3(0, -0.06, 0.01) * k, 0.018 * k, DENTE)


func _base_faccia(zf: Vector3, su: Vector3) -> Basis:
	zf = zf.normalized()
	var yf := (su - zf * zf.dot(su)).normalized()
	return Basis(yf.cross(zf), yf, zf)


# ------------------------------------------------------------------ la forma
func corpo() -> void:
	# il buio dentro: carne viva che si vede fra le costole
	gem(Vector3(0, 2.6, 0.35), Vector3(0.3, 0.42, 0.62), FLESH * 0.55, Basis.IDENTITY, 7, 5, 0.15)
	gem(Vector3(0.05, 2.25, -0.15), Vector3(0.18, 0.24, 0.3), FLESH * 0.75, Basis.IDENTITY, 6, 4, 0.2)
	# la schiena: placche che si sovrappongono come tegole, ognuna con uno sperone
	var z := -1.85
	while z < 1.2:
		var w := _interp(z, [-1.8, -1.4, -0.8, -0.3, 0.4, 1.1], [0.22, 0.36, 0.2, 0.3, 0.42, 0.32])
		var y := dorso(z)
		pelo = true
		gem(Vector3(0, y - 0.14, z), Vector3(w, 0.17, 0.24), SKIN, Basis(Vector3.RIGHT, -0.25 + rng.randf_range(-0.1, 0.1)), 6, 4)
		pelo = false
		spina(Vector3(0, y - 0.05, z), Vector3(rng.randf_range(-0.06, 0.06), y + 0.22 + rng.randf() * 0.14, z - 0.2), 0.07, FLESH * 0.5)
		z += 0.27
	# la vita stretta e il bacino
	pelo = true
	limb([Vector3(0, 2.95, -0.2), Vector3(0, 2.75, -0.75), Vector3(0, 2.45, -1.25)], [0.26, 0.17, 0.24], SKIN, 5)
	gem(Vector3(0, 2.3, -1.45), Vector3(0.36, 0.3, 0.42), SKIN)
	for s in [-1.0, 1.0]:
		gem(Vector3(s * 0.34, 2.4, -1.5), Vector3(0.15, 0.2, 0.2), SKIN, Basis.IDENTITY, 5, 4, 0.2)
		gem(Vector3(s * 0.32, 3.05, 0.8), Vector3(0.22, 0.3, 0.3), SKIN, Basis(Vector3.FORWARD, s * 0.3), 6, 4)
	pelo = false
	# le costole a lama, aperte sotto; fra l'una e l'altra pelle tesa e strappata
	for s in [-1.0, 1.0]:
		var prev: Array = []
		for i in 7:
			var zz := lerpf(-0.15, 1.0, i / 6.0)
			var yt := dorso(zz)
			var p0 := Vector3(s * 0.16, yt - 0.2, zz)
			var p1 := Vector3(s * 0.6, yt - 0.6, zz + 0.06)
			var p2 := Vector3(s * 0.52, 2.05, zz + 0.12)
			var p3 := Vector3(s * 0.24, 1.85, zz + 0.08)
			limb([p0, p1, p2, p3], [0.06, 0.055, 0.04, 0.0], SKIN * 1.3, 3)
			var cur := [p0, p0.lerp(p1, 0.5), p1, p1.lerp(p2, 0.45)]
			if not prev.is_empty():
				pelo = true
				membrana(prev, cur, SKIN * 0.9, 0.3, Vector3(0, 2.6, zz))
				pelo = false
			prev = cur
	# il collo lungo che scende: la testa pende piu' bassa delle spalle
	var collo := [Vector3(0.08, 3.0, 1.1), Vector3(0.14, 2.72, 1.65), Vector3(0.18, 2.42, 2.05), h(Vector3(0, 0.02, -0.3))]
	var b1 := osso_nuovo("collo", ix["corpo"], collo[0])
	var b2 := osso_nuovo("collo2", b1, collo[1])
	pelo = true
	osso = b1
	limb([collo[0], collo[1]], [0.3, 0.22], SKIN, 6)
	osso = b2
	limb([collo[1], collo[2], collo[3]], [0.22, 0.19, 0.2], SKIN, 6)
	gem(collo[1], Vector3.ONE * 0.22, SKIN, Basis.IDENTITY, 6, 4, 0.1)       # il nodo del collo
	pelo = false
	for t in [0.2, 0.45, 0.7]:
		osso = b1 if t < 0.33 else b2
		var p := _lungo(collo, t)
		spina(p + Vector3(0, 0.12, 0), p + Vector3(rng.randf_range(-0.05, 0.05), 0.4, -0.15), 0.06, FLESH * 0.5)
	osso = ix["corpo"]
	# penne nere, poche e storte, fra le placche
	for i in 7:
		var zz := lerpf(-1.3, 0.9, i / 6.0)
		var s := -1.0 if i % 2 else 1.0
		var b := Vector3(s * 0.18, dorso(zz) - 0.1, zz)
		spina(b, b + Vector3(s * rng.randf_range(0.25, 0.55), rng.randf_range(0.45, 0.8), rng.randf_range(-0.4, 0.0)), 0.045, PENNA)


func testa() -> void:
	# la testa di carne: cranio e muso a blocchi, orbite nere con la luce in fondo
	var bt := osso_nuovo("testa", ix["collo2"], h(Vector3(0, 0.02, -0.3)))
	osso = bt
	gem(HC, Vector3(0.3, 0.26, 0.36), FLESH, hb, 7, 5, 0.1)
	limb([h(Vector3(0, -0.02, 0.18)), h(Vector3(0, -0.07, 0.6)), h(Vector3(0, -0.12, 0.95))], [0.19, 0.14, 0.085], FLESH, 4)
	for s in [-1.0, 1.0]:
		gem(h(Vector3(s * 0.15, 0.15, 0.22)), Vector3(0.09, 0.05, 0.08), FLESH * 1.1, hb, 5, 3)
		disco(h(Vector3(s * 0.15, 0.05, 0.33)), hb * Vector3(s * 0.5, 0.2, 1), 0.07, 0.055, BUIO, hb.y)
		tinta = false
		gem(h(Vector3(s * 0.15, 0.05, 0.34)), Vector3.ONE * 0.025, EYE, hb, 4, 3, 0.0)
		tinta = true
	disco(h(Vector3(0, -0.08, 1.0)), hb.z, 0.06, 0.05, BUIO, hb.y)
	# la mandibola slogata, aperta troppo e storta
	var jb := hb * Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)
	var jo := h(Vector3(0, -0.22, 0.0))
	for i in 7:
		var uu := lerpf(-0.12, 0.12, i / 6.0)
		var a := h(Vector3(uu, -0.16, 0.45 + 0.4 * (1.0 - absf(uu) * 6.0)))
		spina(a, a + hb * Vector3(0, -0.17, 0.02), 0.028, DENTE)
	pelle_husky()
	osso = osso_nuovo("mandibola", bt, jo)
	limb([jo, jo + jb * Vector3(0, 0, 0.45), jo + jb * Vector3(0, 0.02, 0.85)], [0.12, 0.09, 0.06], FLESH, 4)
	for i in 6:
		var a := jo + jb * Vector3(lerpf(-0.08, 0.08, i / 5.0), 0.07, 0.25 + i * 0.1)
		spina(a, a + jb * Vector3(0, 0.16, 0), 0.026, DENTE)
	osso = ix["corpo"]


## la faccia dell'husky strappata: un lembo di pelle col pelo attaccato al fianco del cranio, che pende floscio e sfilacciato;
## sopra la maschera scura, l'orecchio ancora dritto, l'occhio vuoto, in fondo il naso nero
func pelle_husky() -> void:
	var col := 6
	var rows := 5
	var grid: Array = []
	for v in rows:
		var fv := float(v) / (rows - 1)
		var row: Array = []
		for u in col:
			var fu := float(u) / (col - 1)
			var attacco := h(Vector3(0.29 + 0.03 * sin(fu * PI), 0.12 - 0.08 * fu, lerpf(-0.15, 0.55, fu)))
			var giu := 0.75 * fv * (0.75 + 0.35 * sin(fu * PI)) * (1.0 + (rng.randf_range(-0.35, 0.1) if v == rows - 1 else 0.0))
			var p := attacco + Vector3(0, -giu, 0) + hb.x * (0.12 * sin(fv * 2.4)) + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))
			row.append(p)
		grid.append(row)
	var dentro := HC - hb.x * 0.3
	for v in rows - 1:
		for u in col - 1:
			if v == rows - 2 and rng.randf() < 0.3:
				continue          # sfilacciato in fondo
			var cc := FUR_DARK if v == 0 else (FUR_GREY if v == 1 else FUR_WHITE * 0.72)
			_f(grid[v][u], grid[v][u + 1], grid[v + 1][u + 1], cc, dentro)
			_f(grid[v][u], grid[v + 1][u + 1], grid[v + 1][u], cc, dentro)
	var fuori := func(v: int, u: int) -> Vector3:
		return ((grid[v][u + 1] - grid[v][u]).cross(grid[v + 1][u] - grid[v][u])).normalized()
	var n_occhio: Vector3 = fuori.call(1, 3)
	if n_occhio.dot(hb.x) < 0.0:
		n_occhio = -n_occhio
	var occhio: Vector3 = (grid[1][3] + grid[2][4]) * 0.5 + n_occhio * 0.02
	disco(occhio, n_occhio, 0.05, 0.09, BUIO, Vector3.UP)          # l'occhio, stirato verso il basso
	var naso: Vector3 = (grid[3][4] + grid[3][5]) * 0.5 + n_occhio * 0.03
	tinta = false
	gem(naso, Vector3(0.06, 0.045, 0.05), BUIO, Basis.IDENTITY, 5, 3, 0.1)
	tinta = true
	spina(grid[0][1], grid[0][1] + (hb.x * 0.35 + Vector3.UP * 0.75 - hb.z * 0.2).normalized() * 0.38, 0.11, FUR_GREY)      # l'orecchio


func zampe() -> void:
	var cp: int = ix["corpo"]
	# davanti: trampoli di carne viva con il ginocchio a nodo e uno sperone; finiscono in mani
	for s in [-1.0, 1.0]:
		var lato := "s" if s < 0.0 else "d"
		var top := Vector3(s * 0.4, 2.85, 1.0)
		var el := Vector3(s * 0.98, 1.62, 1.5)
		var wr := Vector3(s * 0.8, 0.28, 1.95)
		var bz := osso_nuovo("zampa_" + lato, cp, top)
		var bs := osso_nuovo("stinco_" + lato, bz, el)
		osso = bz
		limb([top, Vector3(s * 0.72, 2.3, 1.28), el], [0.24, 0.19, 0.11], FLESH * 0.85, 5)
		osso = bs
		limb([el, Vector3(s * 0.92, 0.95, 1.72), wr], [0.11, 0.1, 0.07], FLESH * 0.85, 5)
		gem(el, Vector3.ONE * 0.13, FLESH * 0.7, Basis.IDENTITY, 5, 4, 0.2)
		spina(el, el + Vector3(s * 0.25, 0.3, -0.2), 0.07, FLESH * 0.5)
		osso = osso_nuovo("mano_zampa_" + lato, bs, wr)
		mano(wr, Vector3(s * 0.2, 0, 1), 0.36, TENTACOLO if s > 0 else DEAD)
	# dietro: la zampa del cane, col pelo che resta
	var ginocchio := Vector3(0.6, 1.1, -0.95)
	var cav := Vector3(0.6, 0.12, -1.55)
	var bc := osso_nuovo("coscia", cp, Vector3(0.45, 1.75, -1.3))
	var bg := osso_nuovo("garretto", bc, ginocchio)
	pelo = true
	osso = bc
	gem(Vector3(0.45, 1.8, -1.35), Vector3(0.22, 0.45, 0.32), SKIN, Basis(Vector3.RIGHT, 0.5), 6, 4)
	limb([Vector3(0.48, 1.55, -1.2), ginocchio], [0.18, 0.13], SKIN, 5)
	osso = bg
	limb([ginocchio, Vector3(0.56, 0.5, -1.75), cav], [0.13, 0.1, 0.1], SKIN, 5)
	gem(ginocchio, Vector3.ONE * 0.14, SKIN, Basis.IDENTITY, 5, 4, 0.15)
	pelo = false
	osso = osso_nuovo("piede", bg, cav)
	gem(Vector3(0.6, 0.08, -1.45), Vector3(0.15, 0.07, 0.24), SKIN * 0.8, Basis.IDENTITY, 6, 3)
	# e una gamba di morto, col ginocchio al contrario
	var gm := Vector3(-0.8, 1.0, -2.25)
	var cm := Vector3(-0.7, 0.12, -1.6)
	var bm := osso_nuovo("gamba_morto", cp, Vector3(-0.4, 1.95, -1.5))
	var bsm := osso_nuovo("stinco_morto", bm, gm)
	osso = bm
	limb([Vector3(-0.4, 1.95, -1.5), gm], [0.2, 0.13], DEAD, 5)
	osso = bsm
	limb([gm, cm], [0.13, 0.09], DEAD, 5)
	gem(gm, Vector3.ONE * 0.12, DEAD * 0.9, Basis.IDENTITY, 5, 4)
	osso = osso_nuovo("piede_morto", bsm, cm)
	gem(Vector3(-0.7, 0.07, -1.48), Vector3(0.1, 0.06, 0.22), DEAD, Basis.IDENTITY, 5, 3)
	osso = cp


func braccia() -> void:
	var cp: int = ix["corpo"]
	# la corona di braccia: escono dalla schiena dove la carne e' aperta, gomiti a nodo con lo sperone, mani aperte
	var arms := [
		[Vector3(0.2, 3.3, 0.6), Vector3(0.9, 4.2, 1.0), Vector3(1.0, 4.9, 1.8)],
		[Vector3(-0.2, 3.3, 0.5), Vector3(-1.0, 4.0, 0.6), Vector3(-1.5, 4.6, 1.3)],
		[Vector3(0.25, 3.2, -0.1), Vector3(1.2, 3.8, -0.4), Vector3(1.7, 4.4, 0.2)],
		[Vector3(-0.25, 3.15, -0.2), Vector3(-0.9, 4.35, -0.5), Vector3(-0.6, 5.1, 0.1)],
		[Vector3(0.0, 3.25, 0.1), Vector3(0.2, 4.4, 0.2), Vector3(0.1, 5.3, 0.9)],
		[Vector3(0.15, 2.8, -0.9), Vector3(0.9, 3.5, -1.5), Vector3(1.3, 3.2, -2.2)],
	]
	for i in arms.size():
		var a: Array = arms[i]
		var col := DEAD if i % 3 != 2 else TENTACOLO
		var su: Vector3 = a[1] - a[0]
		var giu: Vector3 = a[2] - a[1]
		var lato := su.cross(Vector3.UP)
		lato = Vector3.RIGHT if lato.length() < 0.1 else lato.normalized()
		var bic: Vector3 = a[0] + su * 0.45 + lato * rng.randf_range(0.1, 0.2) + Vector3(0, 0.05, 0)
		var gom: Vector3 = a[1] + lato * rng.randf_range(-0.08, 0.08)
		var torc: Vector3 = a[1] + giu * 0.45 - lato * rng.randf_range(0.08, 0.16) + Vector3(0, 0.06, 0)
		var pol: Vector3 = a[2] - giu.normalized() * 0.08
		linee["braccio_%d" % i] = [a[0], bic, gom, torc, a[2]]
		osso = cp
		gem(a[0], Vector3(0.2, 0.16, 0.2), FLESH, Basis.IDENTITY, 6, 4, 0.2)
		var bb := osso_nuovo("braccio_%d" % i, cp, a[0])
		var ba := osso_nuovo("avambraccio_%d" % i, bb, gom)
		osso = bb
		limb([a[0], bic, gom], [0.13, 0.16, 0.1], col, 5)
		osso = ba
		limb([gom, torc, pol, a[2]], [0.1, 0.11, 0.065, 0.06], col, 5)
		gem(gom, Vector3.ONE * 0.11, col * 0.85, Basis.IDENTITY, 5, 4, 0.2)
		spina(gom, gom + (su.normalized() * 0.5 - giu.normalized() * 0.6 + lato * 0.3).normalized() * 0.28, 0.06, col * 0.6)
		osso = osso_nuovo("mano_%d" % i, ba, a[2])
		mano(a[2], (a[2] - a[1]).normalized(), 0.52, col)
	osso = cp


func coda() -> void:
	var cp: int = ix["corpo"]
	var tail := _spline([Vector3(0, 1.95, -1.9), Vector3(0.1, 1.5, -2.6), Vector3(0.3, 0.9, -2.8), Vector3(0.5, 0.35, -2.6)], 6)
	var b0 := osso_nuovo("coda_0", cp, tail[0])
	var b1 := osso_nuovo("coda_1", b0, tail[2])
	var b2 := osso_nuovo("coda_2", b1, tail[4])
	peso = _peso_catena(tail, [0, 2, 4], [b0, b1, b2])
	linee["coda"] = tail
	limb(tail, [0.2, 0.15, 0.1, 0.06], TENTACOLO, 5)
	peso = Callable()
	osso = osso_nuovo("mano_coda", b2, tail[-1])
	mano(tail[-1], Vector3(0.3, -0.3, 0.5), 0.28, DEAD)
	osso = cp


## tentacoli sottili: escono dalla carne e si torcono; quelli "a terra" strisciano: la parte stesa a terra
## dipende dalla radice dello scheletro, non dal corpo, cosi' quando il corpo si abbassa non affonda nel suolo
func tentacoli() -> void:
	var cp: int = ix["corpo"]
	var radici := [
		[Vector3(0.55, 2.2, -0.3), Vector3(1, -0.2, 0.1), false], [Vector3(0.5, 2.5, 0.5), Vector3(1, 0.3, 0.3), false],
		[Vector3(-0.5, 2.1, -0.5), Vector3(-1, -0.3, -0.2), false], [Vector3(-0.35, 3.1, 0.3), Vector3(-0.6, 1, 0.2), false],
		[Vector3(0.3, 3.2, -0.6), Vector3(0.4, 1, -0.4), false], [Vector3(0.2, 2.6, 1.6), Vector3(0.5, -0.4, 1), false],
		[Vector3(-0.2, 2.5, 1.7), Vector3(-0.6, -0.5, 0.8), false], [Vector3(0.0, 1.95, -0.6), Vector3(0.3, -1, 0.2), true],
		[Vector3(0.15, 1.9, 0.2), Vector3(-0.4, -1, 0.4), true], [Vector3(-0.15, 2.0, -1.1), Vector3(-0.3, -1, -0.5), true],
		[Vector3(0.1, 2.0, -1.8), Vector3(0.2, -0.6, -1), true], [Vector3(0.3, 2.9, 0.9), Vector3(1, 0.6, 0.6), false],
		[Vector3(-0.1, 2.0, 2.2), Vector3(0, -1, 0.5), true], [Vector3(-0.45, 2.7, -0.2), Vector3(-1, 0.2, -0.4), false],
	]
	for ti in radici.size():
		var r: Array = radici[ti]
		var p: Vector3 = r[0]
		var d: Vector3 = (r[1] as Vector3).normalized()
		var a_terra: bool = r[2]
		var pts := [p]
		var lung := rng.randf_range(1.6, 2.8) if a_terra else rng.randf_range(1.1, 2.2)
		var passo := lung / 7.0
		for i in 7:
			if a_terra:
				d = (d + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))).normalized()
				if p.y < 0.25:
					d.y = 0.0
					d = d.normalized()
			else:
				d = (d + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.7, 0.7))).normalized()
			p = p + d * passo
			p.y = maxf(p.y, 0.06)
			pts.append(p)
		var r0 := rng.randf_range(0.045, 0.07)
		var sp := _spline(pts, 10)
		var t0 := osso_nuovo("tent_%d_0" % ti, cp, sp[0])
		var t1 := osso_nuovo("tent_%d_1" % ti, 0 if a_terra else t0, sp[4])
		var t2 := osso_nuovo("tent_%d_2" % ti, t1, sp[7])
		peso = _peso_catena(sp, [0, 4, 7], [t0, t1, t2])
		linee["tent_%d" % ti] = [sp, r0]
		limb(sp, [r0, r0 * 0.7, r0 * 0.35, 0.0], TENTACOLO, 3)
		peso = Callable()
		osso = cp
		gem(pts[0], Vector3.ONE * r0 * 1.8, FLESH, Basis.IDENTITY, 5, 3, 0.2)


func facce() -> void:
	var cp: int = ix["corpo"]
	# la grande testa d'uomo capovolta sulla spalla destra, spinta fuori da un collo di carne; la mascella si apre
	var c := Vector3(0.95, 2.95, 0.85)
	osso = osso_nuovo("testa2", cp, Vector3(0.45, 2.85, 0.6))
	limb([Vector3(0.45, 2.85, 0.6), c], [0.3, 0.24], FLESH, 6)
	faccia(c, _base_faccia(Vector3(1.0, -0.15, 0.55), Vector3(0.15, -1.0, 0.0)), 1.45, PALLIDO, "testa2_mascella")
	osso = cp
	# un uomo assimilato a meta' sul fianco sinistro: testa, spalla, un braccio teso
	var u := Vector3(-0.7, 2.6, 0.55)
	faccia(u, _base_faccia(Vector3(-1, 0.35, 0.25), Vector3.UP), 0.62, PALLIDO * 0.85)
	gem(u + Vector3(0.12, -0.3, -0.05), Vector3(0.28, 0.14, 0.18), DEAD, Basis.IDENTITY, 6, 4)
	var b0 := u + Vector3(-0.05, -0.3, 0.15)
	var b1 := u + Vector3(-0.4, -0.38, 0.42)
	var b2 := u + Vector3(-0.62, -0.62, 0.62)
	limb([b0, b1, b2], [0.08, 0.06, 0.05], DEAD, 5)
	mano(b2, b2 - b1, 0.26, DEAD)
	# facce piu' piccole che premono da sotto la pelle
	for t in [[Vector3(0.4, 2.3, -1.55), Vector3(1, 0.1, -0.3), 0.5], [Vector3(-0.4, 2.25, -1.3), Vector3(-1, 0, 0.1), 0.45],
			[Vector3(-0.5, 3.15, 0.95), Vector3(-1, 0.4, 0.3), 0.42]]:
		faccia(t[0], _base_faccia(t[1], Vector3(rng.randf_range(-0.3, 0.3), 1, 0)), t[2], PALLIDO * 0.8)
	# occhi gialli sparsi sulla carne
	tinta = false
	for p in [Vector3(-0.42, 3.05, 1.0), Vector3(0.4, 3.0, -0.45), Vector3(0.32, 2.25, -1.25), Vector3(-0.3, 3.32, -0.6), Vector3(0.3, 2.8, 1.25)]:
		gem(p, Vector3.ONE * 0.04, GIALLO, Basis.IDENTITY, 4, 3, 0.0)
	tinta = true


# ------------------------------------------------------------------ utili
func _lungo(pts: Array, t: float) -> Vector3:
	var u := t * (pts.size() - 1)
	var i := mini(int(u), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], u - i)


func _interp(x: float, xs: Array, ys: Array) -> float:
	for i in xs.size() - 1:
		if x <= xs[i + 1]:
			return lerpf(ys[i], ys[i + 1], clampf((x - xs[i]) / maxf(xs[i + 1] - xs[i], 1e-6), 0.0, 1.0))
	return ys[-1]


func _lin(cnt: int) -> Array:
	var out := []
	for i in cnt:
		out.append(float(i) / maxf(1.0, cnt - 1))
	return out


func _spline(pts: Array, steps: int) -> Array:
	var p := [pts[0] * 2.0 - pts[1]] + pts + [pts[-1] * 2.0 - pts[-2]]
	var out := []
	var segs := p.size() - 3
	for i in steps + 1:
		var u := float(i) / steps * segs
		var s := mini(int(u), segs - 1)
		var t := u - s
		out.append((p[s + 1] as Vector3).cubic_interpolate(p[s + 2], p[s], p[s + 3], t))
	return out


func _noise(p: Vector3, sc: float, sd: int) -> float:
	var q := p * sc + Vector3.ONE * sd * 17.31
	var i := Vector3i(q.floor())
	var fr := q - Vector3(i)
	fr = fr * fr * (Vector3(3, 3, 3) - 2.0 * fr)
	var r := 0.0
	for di in 2:
		for dj in 2:
			for dk in 2:
				var hh := hash(Vector3i(i.x + di, i.y + dj, i.z + dk) + Vector3i(sd, sd, sd)) % 65536 / 65535.0
				var w := (fr.x if di else 1.0 - fr.x) * (fr.y if dj else 1.0 - fr.y) * (fr.z if dk else 1.0 - fr.z)
				r += w * hh
	return r


## la Cosa con lo scheletro: s.st ha la mesh, s.ossa le ossa
static func crea() -> CosaPezzi:
	var s := CosaPezzi.new()
	s.corpo()
	s.testa()
	s.zampe()
	s.braccia()
	s.coda()
	s.tentacoli()
	s.facce()
	return s


static func costruisci() -> ArrayMesh:
	return crea().st.commit()
