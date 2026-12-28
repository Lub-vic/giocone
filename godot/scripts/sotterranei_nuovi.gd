class_name SotterraneiNuovi
extends RefCounted
## SOTTERRANEI, MAUSOLEI, CAPPELLE, TORRI E FUCINE NELLA GRAFICA NUOVA (Impostazioni > GRAFICA): pavimenti e muri gotici a
## pezzi veri al posto delle scatole. Tinte, pianta, luci e arredi restano quelli della scena dell'area (look_*): qui cambia
## solo la forma. Lo chiama InterniStile quando CasaNuova.accesa; Castel Malora e le Celle del Risveglio hanno pezzi loro.

const PIETRA := 19 + 16      # pietra tagliata al chiuso (materiale 19 di w3d.gdshader; oltre 15 il numero porta il segno DISEGNO)
const COTTO := 8
const LISCIO := 7
const NERO := Color(0.014, 0.012, 0.016)
const OSSO := Color(0.46, 0.42, 0.33)
const FERRO := Color(0.10, 0.098, 0.105)
const SUDARIO := Color(0.34, 0.31, 0.27)

const PAVIMENTI := ["tombali", "marmo", "conci", "pietra", "nero", "piastrelle", "basalto", "terra", "roccia", "ghiaccio"]
const MURI := ["loculi", "navata", "nero", "secco", "mattoni", "vetro"]


static func h(x: float, y: float, s := 0.0) -> float:
	return InterniStile.h(x, y, s)


static func nz(x: float, y: float, s := 0.0) -> float:
	return InterniStile.nz(x, y, s)


static func k(c: Color, f: float) -> Color:
	return InterniStile.k(c, f)


# ------------------------------------------------------------------ attrezzi
## una faccia che guarda verso `fuori`, comunque siano dati i punti
static func _f(b: W3DBuilder, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, fuori: Vector3, col: Color) -> void:
	if (p2 - p0).cross(p3 - p1).dot(fuori) > 0.0:
		b.quad(p3, p2, p1, p0, col)
	else:
		b.quad(p0, p1, p2, p3, col)


## una pietra posata: il contorno (x, z), la faccia di sopra appena storta, gli smussi che scendono nella fuga
static func _posa(b: W3DBuilder, pts: Array, y: float, col: Color, s: float, fuga := 0.022, smusso := 0.03) -> void:
	var cen := Vector2.ZERO
	for p: Vector2 in pts:
		cen += p / pts.size()
	var su: Array = []
	var giu: Array = []
	for i in pts.size():
		var p: Vector2 = pts[i]
		var g := p.move_toward(cen, fuga)
		var t := p.move_toward(cen, fuga + smusso)
		su.append(Vector3(t.x, y + (h(s, i, 71) - 0.5) * 0.012, t.y))
		giu.append(Vector3(g.x, 0.0, g.y))
	var n0 := b.v.size()
	for i in range(1, pts.size() - 1):
		b.tri(su[0], su[i], su[i + 1], col)
	if (pts[0] as Vector2).distance_to(cen) > 0.9:      # il mondo e' curvo: una lastra grande tutta d'un pezzo affonda nel mezzo
		affina(b, n0, 1.15, 0.0, 0.0)
	for i in pts.size():
		var j := (i + 1) % pts.size()
		var d: Vector3 = (su[i] + su[j]) * 0.5 - Vector3(cen.x, y, cen.y)
		_f(b, giu[i], giu[j], su[j], su[i], Vector3(d.x, 0.3, d.z), k(col, 0.72))


static func _rett(r: Rect2) -> Array:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


## il concio di un muro: x0..x1, y0..y1 sulla faccia, sporge fino a z, con gli spigoli smussati
static func _concio(b: W3DBuilder, t: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, sx := true, dx := true) -> void:
	var g := 0.012
	var m := 0.03
	var a := x0 + (g if sx else 0.0)
	var e := x1 - (g if dx else 0.0)
	var a1 := a + (m if sx else 0.0)
	var e1 := e - (m if dx else 0.0)
	var d := z - 0.055
	var su := t.basis.y
	var la := t.basis.x
	b.quad(t * Vector3(a1, y1 - g - m, z), t * Vector3(e1, y1 - g - m, z), t * Vector3(e1, y0 + g + m, z), t * Vector3(a1, y0 + g + m, z), col)
	_f(b, t * Vector3(a1, y1 - g - m, z), t * Vector3(e1, y1 - g - m, z), t * Vector3(e, y1 - g, d), t * Vector3(a, y1 - g, d), su, k(col, 1.05))
	_f(b, t * Vector3(a1, y0 + g + m, z), t * Vector3(e1, y0 + g + m, z), t * Vector3(e, y0 + g, d), t * Vector3(a, y0 + g, d), -su, k(col, 0.78))
	if sx:
		_f(b, t * Vector3(a1, y0 + g + m, z), t * Vector3(a1, y1 - g - m, z), t * Vector3(a, y1 - g, d), t * Vector3(a, y0 + g, d), -la, k(col, 0.9))
	if dx:
		_f(b, t * Vector3(e1, y0 + g + m, z), t * Vector3(e1, y1 - g - m, z), t * Vector3(e, y1 - g, d), t * Vector3(e, y0 + g, d), la, k(col, 0.9))


## muratura a corsi: due conci per cella, sfalsati; quelli a cavallo di due celle combaciano. tono(u, y) -> moltiplicatore
static func _conci(b: W3DBuilder, t: Transform3D, i: int, s: float, y0: float, y1: float, passo: float, col: Color, sporge := 0.035, tono := Callable()) -> void:
	var n := maxi(1, roundi((y1 - y0) / passo))
	var al := (y1 - y0) / n
	for r in n:
		var y := y0 + r * al
		var pezzi: Array = []
		if r % 2 == 0:
			var m := (h(i, r, s) - 0.5) * 0.24
			pezzi = [[-0.5, m, true, true, i * 2.0], [m, 0.5, true, true, i * 2.0 + 1.0]]
		else:
			var m := 0.24 + 0.08 * h(i, r, s + 1)
			pezzi = [[-0.5, -m, false, true, i * 2.0 - 0.5], [-m, m, true, true, i * 2.0], [m, 0.5, true, false, i * 2.0 + 1.5]]
		for p: Array in pezzi:
			var hq := h(p[4], r, s + 2)
			var f := (0.90 + 0.16 * hq) * (0.86 + 0.24 * nz((i + float(p[0])) * 0.5, y * 0.7, s + 3))
			if tono.is_valid():
				f *= float(tono.call(i + float(p[0]), y))
			_concio(b, t, p[0], p[1], y, y + al, sporge * h(p[4], r, s + 4), k(col, f), p[2], p[3])


## mezza ogiva da sinistra alla punta e poi giu': punti (x, y) con la base a y = 0; pie = quanto scendono i piedritti
static func _ogiva(w: float, alt: float, n: int, pie := 0.0) -> Array:
	alt = maxf(alt, w * 0.5)
	var ra := (w * w * 0.25 + alt * alt) / w
	var fine := asin(clampf(alt / ra, 0.0, 1.0))
	var sin_: Array = []
	if pie > 0.0:
		sin_.append(Vector2(-w * 0.5, -pie))
	for q in n + 1:
		var a := fine * q / n
		sin_.append(Vector2(-w * 0.5 + ra - ra * cos(a), ra * sin(a)))
	var out := sin_.duplicate()
	for q in range(sin_.size() - 2, -1, -1):
		out.append(Vector2(-(sin_[q] as Vector2).x, (sin_[q] as Vector2).y))
	return out


## l'arco di pietra attorno a un vano: largo g, sporge da z0 a z1
static func _ghiera(b: W3DBuilder, t: Transform3D, cx: float, y: float, w: float, alt: float, g: float, z0: float, z1: float, col: Color, pie := 0.0, n := 4) -> void:
	var de := _ogiva(w, alt, n, pie)
	var fu := _ogiva(w + g * 2.0, alt + g * 1.35, n, pie)
	for i in de.size() - 1:
		var c := k(col, 0.9 + 0.22 * h(i, cx + y, t.origin.x + t.origin.z * 3.0))
		var a := Vector3(cx + de[i].x, y + de[i].y, z1)
		var a1 := Vector3(cx + de[i + 1].x, y + de[i + 1].y, z1)
		var e := Vector3(cx + fu[i].x, y + fu[i].y, z1)
		var e1 := Vector3(cx + fu[i + 1].x, y + fu[i + 1].y, z1)
		var giu := Vector3(0, 0, z0 - z1)
		var via := t.basis * ((e + e1 - a - a1) * 0.5)
		_f(b, t * a, t * a1, t * e1, t * e, t.basis.z, c)
		_f(b, t * e, t * e1, t * (e1 + giu), t * (e + giu), via, k(c, 1.1))
		_f(b, t * a, t * a1, t * (a1 + giu), t * (a + giu), -via, k(c, 0.62))


## il fondo di un vano a sesto acuto
static func _fondo(b: W3DBuilder, t: Transform3D, cx: float, y: float, w: float, alt: float, z: float, col: Color, pie := 0.0) -> void:
	var p := _ogiva(w, alt, 4, pie)
	for i in range(1, p.size() - 1):
		b.tri(t * Vector3(cx + p[0].x, y + p[0].y, z), t * Vector3(cx + p[i].x, y + p[i].y, z), t * Vector3(cx + p[i + 1].x, y + p[i + 1].y, z), col)


static func _teschio(o: W3DBuilder, p: Vector3, fu: Vector3, s: float) -> void:
	var la := Vector3.UP.cross(fu)
	o.mat = LISCIO
	o.palla(p, Vector3(0.5, 0.52, 0.5) * s, OSSO, 6, 4, 0.03)
	o.box(Transform3D(Basis(la, Vector3.UP, fu), p + fu * 0.26 * s - Vector3(0, 0.42 * s, 0)), Vector3(0.5, 0.3, 0.42) * s, k(OSSO, 0.85), 0.03)
	for e: float in [-1.0, 1.0]:
		o.box(Transform3D(Basis(la, Vector3.UP, fu), p + fu * 0.46 * s + la * e * 0.2 * s - Vector3(0, 0.05 * s, 0)), Vector3(0.2, 0.22, 0.12) * s, NERO, 0.0)


static func _asta(o: W3DBuilder, a: Vector3, e: Vector3, r0: float, r1: float, col: Color, lati := 5) -> void:
	var d := e - a
	var x := d.cross(Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	o.cyl(Transform3D(Basis(x, d.normalized(), x.cross(d.normalized())), a), r0, r1, d.length(), lati, col, 0.05)


## chi piange: una figura incappucciata a rilievo, a mani giunte
static func _dolente(b: W3DBuilder, t: Transform3D, x: float, y: float, alta: float, col: Color) -> void:
	var u := alta / 1.5
	var o := t * Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.75)), Vector3(x, y, 0.05))
	b.cyl(o, 0.27 * u, 0.17 * u, 0.95 * u, 7, col, 0.08)
	b.cyl(o * Transform3D(Basis.IDENTITY, Vector3(0, 0.88 * u, 0)), 0.23 * u, 0.09 * u, 0.32 * u, 7, k(col, 1.08), 0.06)
	b.palla(o * Vector3(0, 1.28 * u, 0.03), Vector3(0.14, 0.19, 0.15) * u, k(col, 1.1), 6, 4)
	b.box(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.24 * u, 0.165 * u)), Vector3(0.13, 0.17, 0.05) * u, NERO, 0.0)
	b.box(o * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.86 * u, 0.24 * u)), Vector3(0.10, 0.22, 0.09) * u, k(col, 1.25), 0.03)


## la cima del muro vista dall'alto: due lastroni di copertina per cella, qualcuno manca. Lontano dalle stanze si perde nel buio
static func _cima(b: W3DBuilder, c: Vector2i, y: float, col: Color, dentro: bool) -> void:
	var f := 0.62 if dentro else 0.24
	b.mat = PIETRA
	var m := 0.5 + (h(c.x, c.y, 31) - 0.5) * 0.3
	var lungo := h(c.x, c.y, 32) < 0.5
	for q in 2:
		var hq := h(c.x * 2 + q, c.y, 33)
		var r := Rect2(c.x, c.y + (0.0 if q == 0 else m), 1.0, m if q == 0 else 1.0 - m) if lungo else Rect2(c.x + (0.0 if q == 0 else m), c.y, m if q == 0 else 1.0 - m, 1.0)
		var su := y + 0.03 + 0.07 * hq
		if hq < 0.10 and dentro:      # la lastra caduta: sotto si vede il riempimento
			for v in 3:
				b.rock(Vector3(r.get_center().x + (h(c.x, q + v, 34) - 0.5) * r.size.x * 0.6, y - 0.02, r.get_center().y + (h(c.y, q + v, 35) - 0.5) * r.size.y * 0.6), Vector3(0.26, 0.18, 0.24), k(col, 0.5), 0.08, 0.3, hq * 9.0 + v)
			b.mat = PIETRA
			continue
		var tt := k(col, f * (0.86 + 0.3 * h(c.x * 2 + q, c.y, 36)))
		var p := _rett(r)
		var a: Array = []
		var e: Array = []
		for v: Vector2 in p:
			var i1 := v.move_toward(r.get_center(), 0.055)
			a.append(Vector3(i1.x, su, i1.y))
			var i0 := v.move_toward(r.get_center(), 0.012)
			e.append(Vector3(i0.x, y - 0.06, i0.y))
		b.quad(a[0], a[1], a[2], a[3], tt)
		for v in 4:
			var j := (v + 1) % 4
			var d: Vector3 = (a[v] + a[j]) * 0.5 - Vector3(r.get_center().x, su, r.get_center().y)
			_f(b, e[v], e[j], a[j], a[v], d, k(tt, 0.7 if v != 2 else 1.25))


static func _cornice(b: W3DBuilder, t: Transform3D, y: float, i: int, col: Color, dentelli := true) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y, 0.07)), Vector3(1.0, 0.13, 0.20), k(col, 1.15), 0.05, 40)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y - 0.11, 0.035)), Vector3(1.0, 0.09, 0.12), k(col, 0.85), 0.05, 40)
	if dentelli:
		for q in 3:
			b.box(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.333, y - 0.21, 0.05)), Vector3(0.13, 0.13, 0.10), k(col, 0.95 + 0.2 * h(i, q, 38)), 0.03, 36)


static func _zoccolo(b: W3DBuilder, t: Transform3D, col: Color) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.07)), Vector3(1.0, 0.24, 0.20), k(col, 0.78), 0.06, 40)
	_f(b, t * Vector3(-0.5, 0.24, 0.17), t * Vector3(0.5, 0.24, 0.17), t * Vector3(0.5, 0.33, 0.0), t * Vector3(-0.5, 0.33, 0.0), t.basis.y + t.basis.z, k(col, 1.0))


## il fascio di colonnine con base e capitello
static func _fascio(b: W3DBuilder, t: Transform3D, alto: float, r: float, col: Color, cap: Color) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0.13)), Vector3(r * 5.2, 0.34, 0.34), k(col, 0.85), 0.05, 40)
	for q in 3:
		var p := Vector3((q - 1) * r * 1.55, 0.34, 0.10 + (r * 0.9 if q == 1 else 0.0))
		b.cyl(t * Transform3D(Basis.IDENTITY, p), r * 1.3, r, 0.10, 7, k(col, 1.1), 0.04)
		b.cyl(t * Transform3D(Basis.IDENTITY, p + Vector3(0, 0.10, 0)), r, r * 0.92, alto - 0.72, 7, k(col, 1.02), 0.05, false)
	b.cyl(t * Transform3D(Basis(Vector3.UP, PI * 0.25).scaled(Vector3(1, 1, 0.8)), Vector3(0, alto - 0.30, 0.12)), r * 2.1, r * 3.9, 0.22, 4, cap, 0.05)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, alto - 0.04, 0.12)), Vector3(r * 5.6, 0.09, 0.40), k(cap, 1.15), 0.04, 32)


## niente facce enormi: da `da` in poi ogni lato piu' lungo di `lungo` si spezza a meta', e il punto nuovo esce o rientra di poco.
## Lo spostamento dipende solo da dove cade il punto: due triangoli vicini lo spostano uguale e non si aprono fessure
static func affina(b: W3DBuilder, da: int, lungo: float, quanto := 0.11, vario := 0.10) -> void:
	if da >= b.v.size():
		return
	var m := b.mats()
	var v := b.v.slice(da)
	var c := b.c.slice(da)
	var mm := m.slice(da * 4)
	b.v.resize(da)
	b.c.resize(da)
	b.mt.resize(da * 4)
	var l2 := lungo * lungo
	for i in range(0, v.size(), 3):
		var mat := mm.slice(i * 4, i * 4 + 4)
		var fila: Array = [v[i], v[i + 1], v[i + 2]]
		var intero := c[i].a < 0.99 or maxf(c[i].r, maxf(c[i].g, c[i].b)) < 0.05      # vetri e luci restano com'erano; e la roccia persa nel nero
		var spezzato := false
		while not fila.is_empty():
			var p2: Vector3 = fila.pop_back()
			var p1: Vector3 = fila.pop_back()
			var p0: Vector3 = fila.pop_back()
			var d0 := p0.distance_squared_to(p1)
			var d1 := p1.distance_squared_to(p2)
			var d2 := p2.distance_squared_to(p0)
			var mx := maxf(d0, maxf(d1, d2))
			if mx > l2 and not intero:
				spezzato = true
				if d1 == mx:
					var t := p0
					p0 = p1
					p1 = p2
					p2 = t
				elif d2 == mx:
					var t := p2
					p2 = p1
					p1 = p0
					p0 = t
				var q := (p0 + p1) * 0.5
				var g := sqrt(mx) * quanto * 2.0
				var kx := snappedf(q.x, 0.002)
				var ky := snappedf(q.y, 0.002)
				var kz := snappedf(q.z, 0.002)
				q += Vector3(h(kx, kz, ky) - 0.5, (h(kx, kz, ky + 3.7) - 0.5) * 0.7, h(kx, kz, ky + 7.1) - 0.5) * g
				fila.append_array([p0, q, p2, q, p1, p2])
				continue
			b.v.append(p0)
			b.v.append(p1)
			b.v.append(p2)
			var f := 1.0
			if spezzato:
				var ce := p0 + p1 + p2
				f = 1.0 - vario + 2.0 * vario * h(snappedf(ce.x, 0.01), snappedf(ce.z, 0.01), snappedf(ce.y, 0.01))
			for q in 3:
				b.c.append(k(c[i + q], f))
				b.mt.append_array(mat)


## colonna di basalto a tamburi: ogni tratto appena ruotato e largo diverso, qualcuno sbeccato
static func colonna(b: W3DBuilder, p: Vector2, r: float, alta: float, col: Color) -> void:
	b.mat = PIETRA
	if maxf(col.r, maxf(col.g, col.b)) < 0.06:      # in fondo, nel nero: un pezzo solo
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), r, r * 0.95, alta, 6, col, 0.05)
		return
	var n := clampi(roundi(alta / 0.75), 1, 4)
	var al := alta / n
	for q in n:
		var hq := h(p.x + q, p.y, 121)
		var o := Vector3(p.x + (hq - 0.5) * 0.05, q * al, p.y + (h(p.x, p.y + q, 122) - 0.5) * 0.05)
		var ra := r * (0.95 + 0.07 * hq)
		var cc := k(col, 0.86 + 0.28 * h(p.x + q, p.y, 123))
		b.cyl(Transform3D(Basis(Vector3.UP, (hq - 0.5) * 0.10), o), ra, ra, al - 0.05, 6, cc, 0.07, false)
		b.cyl(Transform3D(Basis(Vector3.UP, (hq - 0.5) * 0.10), o + Vector3(0, al - 0.05, 0)), ra, ra * 0.86, 0.05, 6, k(cc, 1.15), 0.05, q == n - 1)


## divide una costruzione in riquadri di `lato` celle: si disegna solo quello che la camera inquadra, non tutto il sotterraneo
static func a_riquadri(b: W3DBuilder, lato := 7.0) -> Array:
	var out := {}
	var mt := b.mats() if b.tagged else PackedFloat32Array()
	var da := 0
	var n := b.v.size()
	var qui := Vector2i(1 << 20, 0)
	for i in range(0, n + 3, 3):
		var q := Vector2i(floori(b.v[i].x / lato), floori(b.v[i].z / lato)) if i < n else Vector2i(1 << 21, 0)
		if q == qui:
			continue
		if i > da:      # un tratto di facce di fila nello stesso riquadro si copia tutto insieme
			if not out.has(qui):
				out[qui] = W3DBuilder.new()
			var o: W3DBuilder = out[qui]
			o.v.append_array(b.v.slice(da, i))
			o.c.append_array(b.c.slice(da, i))
			if b.tagged:
				o.tagged = true
				o.mt.append_array(mt.slice(da * 4, i * 4))
		da = i
		qui = q
	return out.values()


# ------------------------------------------------------------------ pavimenti
## chiama posa(rettangolo, seme) per ogni lastra sx per sz (file sfalsate di sf): intera se sotto ha tutto pavimento, se no a pezzi
static func _a_lastre(celle: Dictionary, sx: float, sz: float, sf: float, posa: Callable) -> void:
	var fatte := {}
	for c: Vector2i in celle:
		for r in range(floori(c.y / sz), ceili((c.y + 1) / sz)):
			var off := fposmod(r * sf, 1.0) * sx
			for i in range(floori((c.x - off) / sx), ceili((c.x + 1 - off) / sx)):
				if fatte.has(Vector2i(i, r)):
					continue
				fatte[Vector2i(i, r)] = true
				var q := Rect2(i * sx + off, r * sz, sx, sz)
				var dentro: Array = []
				var tutte := true
				for y in range(floori(q.position.y + 0.001), ceili(q.end.y - 0.001)):
					for x in range(floori(q.position.x + 0.001), ceili(q.end.x - 0.001)):
						if celle.has(Vector2i(x, y)):
							dentro.append(Rect2(x, y, 1, 1))
						else:
							tutte = false
				if tutte:
					posa.call(q, i * 13.0 + r * 7.0, true)
				else:
					for d: Rect2 in dentro:
						var z := q.intersection(d)
						if z.size.x > 0.1 and z.size.y > 0.1:
							posa.call(z, i * 13.0 + r * 7.0 + d.position.x, false)


static func pavimento(tp: String, celle: Dictionary, col: Color, look: Dictionary, fb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var acc: Color = look.get("colore_accento", Color(0.6, 0.45, 0.2))
	var tono := func(p: Vector2, s: float, vario: float) -> Color:
		return k(col, (1.0 - vario * 0.5 + vario * h(s, 1, 41)) * (0.80 + 0.40 * nz(p.x * 0.3, p.y * 0.3, 5)))
	fb.mat = PIETRA
	if not tp in ["terra", "roccia", "ghiaccio", "basalto"]:
		for c: Vector2i in celle:
			InterniStile._q(fb, c.x, c.y, c.x + 1, c.y + 1, -0.005, k(acc if tp == "nero" else col, 0.55 if tp == "nero" else 0.40))
	match tp:
		"tombali":
			_a_lastre(celle, 2.0, 1.0, 0.5, func(q: Rect2, s: float, intera: bool) -> void:
				var cc: Color = tono.call(q.get_center(), s, 0.26)
				var y := 0.024 + 0.016 * h(s, 2, 42)
				if intera and h(s, 3, 42) < 0.10:      # spaccata: le due meta' non sono piu' alla pari
					var m := q.position.x + q.size.x * (0.35 + 0.3 * h(s, 4, 42))
					_posa(fb, [q.position, Vector2(m + 0.12, q.position.y), Vector2(m - 0.10, q.end.y), Vector2(q.position.x, q.end.y)], y, cc, s)
					_posa(fb, [Vector2(m + 0.12, q.position.y), Vector2(q.end.x, q.position.y), q.end, Vector2(m - 0.10, q.end.y)], y * 0.5, k(cc, 0.88), s + 0.5)
					return
				_posa(fb, _rett(q), y, cc, s)
				if intera and h(s, 5, 42) < 0.24:
					_tomba(fb, q, y + 0.010, cc, s))
		"marmo":      # lastroni con gli angoli tagliati e il tassello scuro negli incroci
			_a_lastre(celle, 2.0, 2.0, 0.0, func(q: Rect2, s: float, intera: bool) -> void:
				var cc: Color = tono.call(q.get_center(), s, 0.24)
				var y := 0.026 + 0.012 * h(s, 2, 43)
				if not intera:
					_posa(fb, _rett(q), y, cc, s)
					return
				var a := q.position
				var e := q.end
				var g := 0.30
				_posa(fb, [Vector2(a.x + g, a.y), Vector2(e.x - g, a.y), Vector2(e.x, a.y + g), Vector2(e.x, e.y - g), Vector2(e.x - g, e.y), Vector2(a.x + g, e.y), Vector2(a.x, e.y - g), Vector2(a.x, a.y + g)], y, cc, s))
			for c: Vector2i in celle:
				if posmod(c.x, 2) == 0 and posmod(c.y, 2) == 0 and celle.has(c + Vector2i(-1, -1)) and celle.has(c + Vector2i(-1, 0)) and celle.has(c + Vector2i(0, -1)):
					var p := Vector2(c)
					_posa(fb, [p + Vector2(0, -0.27), p + Vector2(0.27, 0), p + Vector2(0, 0.27), p + Vector2(-0.27, 0)], 0.034, k(acc, 0.85), c.x + c.y * 3.0)
		"nero":
			_a_lastre(celle, 3.0, 3.0, 0.0, func(q: Rect2, s: float, _intera: bool) -> void:
				_posa(fb, _rett(q), 0.026, tono.call(q.get_center(), s, 0.30), s, 0.026, 0.05))
			fb.mat = LISCIO
			InterniStile._fratture(fb, celle, k(col, 1.5), 0.035)
		"piastrelle":
			fb.mat = LISCIO
			_a_lastre(celle, 0.5, 0.5, 0.0, func(q: Rect2, s: float, _intera: bool) -> void:
				if nz(q.position.x * 0.5, q.position.y * 0.5, 44) > 0.80 or h(q.position.x, q.position.y, 45) < 0.03:      # saltate
					return
				var scura := posmod(floori(q.position.x * 2.0) + floori(q.position.y * 2.0), 2) == 0
				_posa(fb, _rett(q), 0.018 + 0.012 * h(q.position.x, q.position.y, 46), k(tono.call(q.get_center(), q.position.x * 3.0 + q.position.y * 17.0, 0.20), 0.86 if scura else 1.0), s, 0.012, 0.016))
		"conci":
			_selci(fb, celle, celle, 1.25, 0.32, col, 0.26)
		"pietra":
			_selci(fb, celle, celle, 0.85, 0.24, col, 0.25)
		"basalto":
			_basalto(fb, celle, col, look, luci)
		_:
			# suolo naturale: la terra di sempre, e a chiazze le pietre che ne escono
			fb.mat = LISCIO if tp == "ghiaccio" else 6
			InterniStile._morbido(fb, celle, k(col, 0.85), k(col, 1.22), 0.3, 0.03)
			var dove := {}
			for c: Vector2i in celle:
				if nz(c.x * 0.24, c.y * 0.24, 47) > (0.46 if tp != "terra" else 0.58):
					dove[c] = true
			fb.mat = PIETRA if tp != "ghiaccio" else LISCIO
			_selci(fb, dove, celle, 1.5 if tp == "ghiaccio" else 0.95, 0.34 if tp == "ghiaccio" else 0.26, k(col, 1.16) if tp != "terra" else k(col.lerp(Color(col.v, col.v, col.v), 0.45), 0.92), 0.26, 0.05)
			if tp == "ghiaccio":
				InterniStile._fratture(fb, celle, k(col, 1.6), 0.05)
			else:
				var n0 := ob.v.size()
				InterniStile._sassi(ob, celle, k(col, 1.15), 0.09, 0.24)
				affina(ob, n0, 0.16)
			_resti(ob, celle)
	if not tp in ["terra", "roccia", "ghiaccio", "basalto"]:
		_calcinacci(ob, celle, col)
	fb.mat = 0
	ob.mat = 0


## lastre storte, ognuna diversa. `dove` = celle in cui posarle
static func _selci(b: W3DBuilder, dove: Dictionary, celle: Dictionary, passo: float, storto: float, col: Color, vario: float, larga := 0.026) -> void:
	var fatti := {}
	for c: Vector2i in dove:
		for j in range(floori((c.y - storto) / passo) - 1, ceili((c.y + 1 + storto) / passo) + 1):
			for i in range(floori((c.x - storto) / passo) - 1, ceili((c.x + 1 + storto) / passo) + 1):
				if fatti.has(Vector2i(i, j)):
					continue
				var p: Array = []
				var cen := Vector2.ZERO
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var n := Vector2(i + q.x, j + q.y)
					var v := n * passo + Vector2(h(n.x, n.y, 21) - 0.5, h(n.x, n.y, 22) - 0.5) * 2.0 * storto
					p.append(v)
					cen += v * 0.25
				if not dove.has(Vector2i(cen.floor())):
					continue
				fatti[Vector2i(i, j)] = true
				var otto: Array = []      # gli angoli spezzati: non quattro spigoli vivi
				for q in 4:
					var a: Vector2 = p[q]
					otto.append(a.lerp(p[(q + 3) % 4], 0.10 + 0.14 * h(i * 4 + q, j, 24)))
					otto.append(a.lerp(p[(q + 1) % 4], 0.10 + 0.14 * h(i * 4 + q, j, 25)))
				var f := (1.0 - vario * 0.5 + vario * h(i, j, 23)) * (0.8 + 0.4 * nz(cen.x * 0.3, cen.y * 0.3, 5))
				_posa(b, otto, 0.022 + h(i, j, 26) * 0.018, k(col, f), i * 13.0 + j, larga, 0.04)


static func _basalto(b: W3DBuilder, celle: Dictionary, col: Color, look: Dictionary, luci: Array) -> void:
	var r := 0.56
	var brace: Color = look.get("colore_accento", Color(1.0, 0.32, 0.05))
	var caldo := func(x: float, y: float) -> float:
		return smoothstep(0.5, 0.95, InterniStile._vicino_muro(look["_calpestabili"], Vector2i(roundi(x), roundi(y)))) * smoothstep(0.62, 0.74, nz(x * 0.2, y * 0.2, 31)) * float(look.get("brace", 1.0))
	for c: Vector2i in celle:
		var f: float = caldo.call(c.x + 0.5, c.y + 0.5)
		var cc := k(col, 0.32).lerp(Color(brace.r * 0.8, brace.g * 0.45, brace.b * 0.5), f)
		cc.a = 1.0 - 0.3 * f
		b.mat = PIETRA if f < 0.05 else 0
		InterniStile._q(b, c.x, c.y, c.x + 1, c.y + 1, -0.005, cc)
		if posmod(c.x, 4) == 1 and posmod(c.y, 4) == 2 and f > 0.55:
			luci.append([Vector3(c.x + 0.5, 0.7, c.y + 0.5), 1.1, brace])
	b.mat = PIETRA
	var fatti := {}
	for c: Vector2i in celle:
		for j in range(floori(c.y / (r * 1.5)) - 1, ceili((c.y + 1) / (r * 1.5)) + 1):
			for i in range(floori(c.x / (r * 1.732)) - 1, ceili((c.x + 1) / (r * 1.732)) + 1):
				var cen := Vector2(r * 1.732 * (i + 0.5 * posmod(j, 2)), r * 1.5 * j)
				if fatti.has(Vector2i(i, j)) or not celle.has(Vector2i(cen.floor())):
					continue
				fatti[Vector2i(i, j)] = true
				var f: float = caldo.call(cen.x, cen.y)
				var cc := k(col, (0.86 + 0.28 * h(i, j, 33)) * (0.88 + 0.24 * nz(cen.x * 0.4, cen.y * 0.4, 5))).lerp(Color(0.2, 0.06, 0.035), f * 0.5)
				var p: Array = []
				for s in 6:
					p.append(cen + Vector2.from_angle(PI / 6.0 + TAU * s / 6.0) * r * (0.97 + 0.05 * h(i * 6 + s, j, 34)))
				_posa(b, p, 0.018 + 0.03 * h(i, j, 35), cc, i * 7.0 + j, 0.012 + 0.02 * f, 0.035)


## l'effigie incisa sul coperchio: cornice, croce coi bracci patenti, e a volte una spada o un teschio
static func _tomba(b: W3DBuilder, q: Rect2, y: float, col: Color, s: float) -> void:
	var c := q.get_center()
	var scuro := k(col, 0.42)
	var chiaro := k(col, 1.16)
	for e: float in [-1.0, 1.0]:
		InterniStile._q(b, c.x - 0.86, c.y + e * 0.37 - 0.014, c.x + 0.86, c.y + e * 0.37 + 0.014, y, scuro)
		InterniStile._q(b, c.x + e * 0.86 - 0.014, c.y - 0.37, c.x + e * 0.86 + 0.014, c.y + 0.37, y, scuro)
	_f(b, Vector3(c.x - 0.62, y, c.y - 0.022), Vector3(c.x + 0.62, y, c.y - 0.05), Vector3(c.x + 0.62, y, c.y + 0.05), Vector3(c.x - 0.62, y, c.y + 0.022), Vector3.UP, scuro)
	if h(s, 6, 42) < 0.5:      # la spada: guardia dritta
		InterniStile._q(b, c.x + 0.30, c.y - 0.17, c.x + 0.36, c.y + 0.17, y + 0.001, scuro)
	else:
		for e: float in [-1.0, 1.0]:
			_f(b, Vector3(c.x + 0.26, y, c.y), Vector3(c.x + 0.36, y, c.y), Vector3(c.x + 0.40, y, c.y + e * 0.25), Vector3(c.x + 0.22, y, c.y + e * 0.25), Vector3.UP, scuro)
	InterniStile._q(b, c.x - 0.80, c.y - 0.30, c.x - 0.70, c.y + 0.30, y, chiaro)


## cio' che si e' staccato dai muri e nessuno ha spazzato: schegge piccole, solo al piede delle pareti
static func _calcinacci(ob: W3DBuilder, celle: Dictionary, col: Color) -> void:
	for c: Vector2i in celle:
		if h(c.x, c.y, 131) > 0.30:
			continue
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if celle.has(c + d):
				continue
			for q in 3 + int(h(c.x, c.y, 132) * 4.0):
				var u := h(c.x * 7 + q, c.y, 133) - 0.5
				var v := 0.26 - 0.22 * h(c.x, c.y * 7 + q, 134)      # quanto dista dal muro
				var g := 0.05 + 0.10 * pow(h(c.x + q, c.y - q, 135), 2.0)
				var p := Vector2(c.x + 0.5, c.y + 0.5) + Vector2(d) * v + Vector2(-d.y, d.x) * u
				ob.mat = 6
				ob.rock(Vector3(p.x, 0.03 + g * 0.3, p.y), Vector3(g, g * 0.7, g * 0.85) * 1.5, k(col, 0.70 + 0.5 * h(q, c.x, 136)), 0.06, 0.3, u * TAU)
			break


## ossa lasciate dove sono cadute: poche, mai in mezzo ai piedi a formare un ostacolo
static func _resti(ob: W3DBuilder, celle: Dictionary) -> void:
	for c: Vector2i in celle:
		if h(c.x, c.y, 48) > 0.018:
			continue
		var p := Vector3(c.x + 0.5, 0.05, c.y + 0.5)
		var a := h(c.x, c.y, 49) * TAU
		ob.mat = LISCIO
		for q in 4:
			var d := Vector3(cos(a + q * 0.5), 0.0, sin(a + q * 0.5))
			_asta(ob, p + d * 0.12 + Vector3(0, 0.02 * q, 0), p + d * (0.34 + 0.05 * q) + Vector3(0, 0.01, 0), 0.028, 0.022, k(OSSO, 0.8), 4)
		_teschio(ob, p + Vector3(-cos(a) * 0.18, 0.07, -sin(a) * 0.18), Vector3(sin(a), 0, cos(a)), 0.22)


# ------------------------------------------------------------------ muri
## facce: [[trasformata con z verso la stanza, indice lungo il muro, lato], ...]; muro = tutte le celle di muro
static func cella(tp: String, c: Vector2i, facce: Array, muro: Dictionary, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var alto: float = {"loculi": 2.9, "navata": 3.5, "nero": 3.2, "secco": 2.6, "mattoni": 2.6, "vetro": 2.95}[tp]
	var o := Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, 0, c.y + 0.5))
	wb.mat = PIETRA
	if not facce.is_empty():
		wb.box(o * Transform3D(Basis.IDENTITY, Vector3(0, alto * 0.5 - 0.03, 0)), Vector3(0.92, alto - 0.06, 0.92), k(col, 0.28), 0.03)      # il cuore, buio
	else:
		wb.box(o * Transform3D(Basis.IDENTITY, Vector3(0, alto * 0.5 - 0.03, 0)), Vector3(1.0, alto - 0.06, 1.0), k(col, 0.40), 0.03)
	_cima(wb, c, alto, col if tp != "mattoni" else k(col.lerp(Color(col.v, col.v, col.v), 0.5), 0.8), not facce.is_empty())
	for f: Array in facce:
		var t: Transform3D = f[0]
		var i := int(f[1])
		var lato: Vector2i = f[2]
		var s := float(lato.x * 3 + lato.y * 5) + (c.y if lato.x == 0 else c.x) * 7.0
		wb.mat = PIETRA
		if lato.y < 0:      # la faccia che la camera non vede mai: una lastra scura
			wb.quad(t * Vector3(-0.5, alto - 0.05, 0.0), t * Vector3(0.5, alto - 0.05, 0.0), t * Vector3(0.5, 0.0, 0.0), t * Vector3(-0.5, 0.0, 0.0), k(col, 0.45))
			continue
		var fila := func(n: int) -> bool:      # il muro prosegue dritto fino a n celle da qui?
			var d := Vector2i(1, 0) if lato.x == 0 else Vector2i(0, 1)
			for q in range(1, absi(n) + 1):
				var v := c + d * q * signi(n)
				if not muro.has(v) or muro.has(v + lato):
					return false
			return true
		var verso := 1.0 if (t.basis.x.x + t.basis.x.z) > 0.0 else -1.0      # le x della faccia vanno come le celle?
		match tp:
			"loculi":
				_loculi(t, i, s, c, col, wb, ob)
			"navata":
				_navata(t, i, s, col, wb, ob, luci, fila)
			"nero":
				_nero(t, i, s, col, acc, wb, ob, fila, verso)
			"vetro":
				_vetro(t, i, s, col, acc, wb, ob, luci)
			"secco":
				_secco(t, i, s, col, wb, ob, fila)
			_:
				_mattoni(t, i, s, c, lato, col, acc, wb, ob, luci)
	wb.mat = 0
	ob.mat = 0


## la parete delle nicchie: due file di vani a sesto acuto, chiusi, vuoti o abitati; fra uno e l'altro una lesena
static func _loculi(t: Transform3D, i: int, s: float, c: Vector2i, col: Color, wb: W3DBuilder, ob: W3DBuilder) -> void:
	col = k(col, 0.74)
	_conci(wb, t, i, s, 0.30, 2.72, 0.80, k(col, 0.80), 0.02)
	_zoccolo(wb, t, col)
	_cornice(wb, t, 2.82, i, col)
	var fu := t.basis.z
	for r in 2:
		var hh := h(i, r, c.x + c.y * 3)
		var y := 0.42 + r * 1.14
		wb.mat = PIETRA
		_ghiera(wb, t, 0.0, y + 0.42, 0.62, 0.42, 0.085, 0.0, 0.10, k(col, 1.18), 0.42, 3)
		wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y - 0.03, 0.08)), Vector3(0.86, 0.08, 0.20), k(col, 1.1), 0.05, 40)
		if hh < 0.32:      # murata: la lapide, con la croce a rilievo
			_fondo(wb, t, 0.0, y + 0.42, 0.60, 0.41, 0.055, k(col, 0.98 + hh * 0.4), 0.41)
			wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y + 0.40, 0.065)), Vector3(0.05, 0.46, 0.03), k(col, 0.5), 0.0, 40)
			wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y + 0.50, 0.066)), Vector3(0.25, 0.05, 0.03), k(col, 0.5), 0.0, 40)
			continue
		ob.mat = LISCIO
		_fondo(ob, t, 0.0, y + 0.42, 0.62, 0.42, 0.045, NERO, 0.42)
		if hh < 0.58:
			_teschio(ob, t * Vector3((hh - 0.45) * 0.6, y + 0.17, 0.10), fu, 0.27)
			ob.mat = LISCIO
			_asta(ob, t * Vector3(-0.24, y + 0.04, 0.11), t * Vector3(0.22, y + 0.07, 0.13), 0.026, 0.026, k(OSSO, 0.8), 4)
		elif hh < 0.80:      # il corpo nel sudario, coi piedi verso la stanza
			ob.mat = LISCIO
			ob.palla(t * Vector3(0, y + 0.17, 0.06), Vector3(0.24, 0.17, 0.11), SUDARIO, 7, 4, 0.05)
			for q in 2:
				ob.box(t * Transform3D(Basis(Vector3.BACK, 0.15 - 0.3 * q), Vector3(-0.07 + 0.14 * q, y + 0.17, 0.16)), Vector3(0.025, 0.33, 0.03), k(CUOIO, 1.0), 0.0)
		elif hh < 0.88:      # tre teschi a mucchio
			for q in 3:
				_teschio(ob, t * Vector3((q - 1) * 0.17 if q != 1 else 0.0, y + 0.10 + (0.17 if q == 1 else 0.0), 0.09), fu, 0.20)
	wb.mat = PIETRA
	if posmod(i, 2) == 0:
		var l := t * Transform3D(Basis.IDENTITY, Vector3(-0.5, 0, 0))
		wb.box(l * Transform3D(Basis.IDENTITY, Vector3(0, 1.38, 0.08)), Vector3(0.15, 2.3, 0.18), k(col, 1.12), 0.05, 40)
		wb.box(l * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0.10)), Vector3(0.23, 0.18, 0.24), k(col, 0.95), 0.05, 40)
		if posmod(i, 4) == 0:
			_teschio(ob, l * Vector3(0, 2.52, 0.20), fu, 0.30)

const CUOIO := Color(0.13, 0.085, 0.055)


## la navata allagata: campate di quattro celle, fasci di colonne e archi ciechi; nelle campate intere la bifora coi vetri
static func _navata(t: Transform3D, i: int, s: float, col: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array, fila: Callable) -> void:
	var m := posmod(i, 4)
	_conci(wb, t, i, s, 0.0, 3.30, 0.55, k(col, 0.78), 0.03, func(u: float, y: float) -> float:      # dove l'acqua e' arrivata il muro e' nero
		return 0.55 if y < 0.95 + 0.25 * nz(u * 0.6, 3.0, 9) else 1.0)
	_cornice(wb, t, 3.42, i, col)
	if m == 0:
		_fascio(wb, t, 2.15, 0.105, k(col, 1.12), k(col, 1.3))
		wb.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.15, 0.12)), 0.11, 0.09, 1.10, 6, k(col, 1.05), 0.05, false)
	if m != 2:
		return
	var intera: bool = fila.call(2) and fila.call(-2)
	if intera:
		_ghiera(wb, t, 0.0, 2.02, 3.30, 1.16, 0.17, 0.0, 0.17, k(col, 1.2), 0.0, 6)
	var rotta := h(i, s, 8) >= 0.72
	var w := 0.96
	var y0 := 1.00
	_ghiera(wb, t, 0.0, y0 + 0.95, w, 0.80, 0.11, 0.0, 0.14, k(col, 1.28), 0.95, 4)
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y0 - 0.05, 0.12)), Vector3(w + 0.36, 0.11, 0.30), k(col, 1.1), 0.05, 40)
	ob.mat = LISCIO
	_fondo(ob, t, 0.0, y0 + 0.95, w, 0.80, 0.045, NERO, 0.95)
	ob.mat = 0
	var vetri: Array = [Color(0.035, 0.17, 0.19, 0.74), Color(0.045, 0.115, 0.20, 0.74), Color(0.22, 0.05, 0.06, 0.76), Color(0.055, 0.21, 0.17, 0.74), Color(0.21, 0.16, 0.06, 0.76)]
	var og := _ogiva(w, 0.80, 4, 0.95)
	var mezza := func(y: float) -> float:      # mezza larghezza del vano a quell'altezza
		for q in 5:
			if y <= og[q + 1].y:
				return lerpf(absf(og[q].x), absf(og[q + 1].x), clampf((y - og[q].y) / maxf(0.001, og[q + 1].y - og[q].y), 0.0, 1.0))
		return 0.0
	var passo := 0.21
	for r in 8:
		var a := -0.93 + r * passo
		for e: float in [-1.0, 1.0]:
			for q in 2:
				if h(i * 4.0 + e + q, r, s) < (0.55 if rotta else 0.10):
					continue
				var la := float(mezza.call(a + 0.015)) - 0.03
				var lb := float(mezza.call(a + passo - 0.015)) - 0.03
				var x0 := 0.035 + q * 0.215
				var x1 := x0 + 0.195
				if minf(x1, lb) - x0 < 0.03:
					continue
				_f(ob, t * Vector3(e * x0, y0 + 0.95 + a + 0.015, 0.06), t * Vector3(e * minf(x1, la), y0 + 0.95 + a + 0.015, 0.06), t * Vector3(e * minf(x1, lb), y0 + 0.95 + a + passo - 0.015, 0.06), t * Vector3(e * x0, y0 + 0.95 + a + passo - 0.015, 0.06), t.basis.z, vetri[int(h(i * 4 + e + q, r, 12) * 4.99)])
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y0 + 0.80, 0.09)), Vector3(0.06, 1.62, 0.07), k(col, 1.2), 0.03, 40)      # il montante, e i due archetti
	for e: float in [-1.0, 1.0]:
		_ghiera(wb, t, e * 0.245, y0 + 0.95, 0.40, 0.36, 0.035, 0.06, 0.115, k(col, 1.2), 0.0, 3)
	luci.append([t * Vector3(0, 1.9, 0.9), 0.85, Color(0.42, 0.68, 0.74)])


## casa di lusso per un morto: marmo nero, specchi a sesto acuto filettati d'oro, e chi piange scolpito dentro
static func _nero(t: Transform3D, i: int, s: float, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, fila: Callable, verso: float) -> void:
	var m := posmod(i, 3)
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.60, -0.02)), Vector3(1.0, 3.1, 0.06), k(col, 0.86 + 0.16 * h(i, s, 51)), 0.03, 40)
	_zoccolo(wb, t, k(col, 1.05))
	_cornice(wb, t, 3.10, i, k(col, 1.25))
	ob.mat = LISCIO
	ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0.045)), Vector3(1.0, 0.035, 0.07), k(acc, 0.85), 0.04, 40)
	ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.00, 0.13)), Vector3(1.0, 0.03, 0.10), k(acc, 0.85), 0.04, 40)
	if m == 0:
		_fascio(wb, t, 2.92, 0.095, k(col, 1.45), k(acc, 0.72))
		_teschio(ob, t * Vector3(0, 2.44, 0.30), t.basis.z, 0.30)
		return
	if m == 2 and fila.call(-1):      # lo specchio grande l'ha gia' fatto la cella prima
		return
	var doppio: bool = m == 1 and fila.call(1)
	var x := 0.5 * verso if doppio else 0.0
	var w := 1.34 if doppio else 0.62
	_fondo(wb, t, x, 1.62, w, 1.0 if doppio else 0.8, 0.018, k(col, 0.50), 1.05)
	_ghiera(wb, t, x, 1.62, w, 1.0 if doppio else 0.8, 0.10, 0.0, 0.11, k(col, 1.5), 1.05, 4)
	ob.mat = LISCIO
	_ghiera(ob, t, x, 1.62, w - 0.07, 0.95 if doppio else 0.75, 0.03, 0.02, 0.07, k(acc, 0.85), 1.03, 4)
	if doppio:
		wb.box(t * Transform3D(Basis.IDENTITY, Vector3(x, 0.62, 0.10)), Vector3(0.62, 0.16, 0.24), k(col, 1.35), 0.04, 40)
		_dolente(wb, t, x, 0.70, 1.55, k(col, 1.75))


## pietra a mano: conci storti, un arco cieco ogni tanto con dentro chi veglia
static func _secco(t: Transform3D, i: int, s: float, col: Color, wb: W3DBuilder, ob: W3DBuilder, fila: Callable) -> void:
	col = k(col, 0.85)
	_conci(wb, t, i, s, 0.0, 2.46, 0.41, col, 0.075)
	_cornice(wb, t, 2.52, i, col, false)
	if posmod(i, 4) != 1 or not fila.call(1) or not fila.call(-1):
		return
	_fondo(wb, t, 0.0, 1.25, 0.86, 0.72, 0.09, k(col, 0.36), 0.75)
	_ghiera(wb, t, 0.0, 1.25, 0.86, 0.72, 0.13, 0.0, 0.17, k(col, 1.22), 0.75, 4)
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.46, 0.14)), Vector3(1.20, 0.12, 0.30), k(col, 1.1), 0.05, 40)
	if h(i, s, 52) < 0.6:
		_dolente(wb, t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.07)), 0.0, 0.52, 1.28, k(col, 1.3))
	else:
		for q in 3:
			_teschio(ob, t * Vector3((q - 1) * 0.24, 0.65, 0.22), t.basis.z, 0.24)


## le case di mattoni e le fucine: mattoni posati, catena di ferro, travi, e la finestra a piombo dove c'e' il fuori
static func _mattoni(t: Transform3D, i: int, s: float, c: Vector2i, lato: Vector2i, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var legno := Color(0.17, 0.115, 0.078)
	var finestra := lato == Vector2i(0, 1) and posmod(i, 3) == 1 and CasaNuova._finestra_qui(c)
	wb.mat = 6
	if not finestra:      # la malta, dietro i giunti
		wb.quad(t * Vector3(-0.5, 2.44, -0.022), t * Vector3(0.5, 2.44, -0.022), t * Vector3(0.5, 0.2, -0.022), t * Vector3(-0.5, 0.2, -0.022), k(col.lerp(Color(col.v, col.v, col.v), 0.5), 0.48))
	wb.mat = COTTO
	if finestra:
		_conci(wb, t, i, s, 0.24, 0.84, 0.20, col, 0.03)
		_conci(wb, t, i, s, 2.08, 2.44, 0.18, col, 0.03)
	else:
		_conci(wb, t, i, s, 0.24, 2.44, 0.20, col, 0.03)
	wb.mat = PIETRA
	_zoccolo(wb, t, k(col.lerp(Color(col.v, col.v, col.v), 0.7), 0.85))
	CasaNuova.trave(wb, t, Vector3(-0.5, 2.50, 0.02), Vector3(0.5, 2.50, 0.02), 0.20, 0.22, legno, i * 3.0 + s)
	if finestra:
		CasaNuova._finestra(wb, ob, t, i, legno)
		luci.append([t * Vector3(0, 1.75, 0.9), 0.16, Color(0.50, 0.60, 0.80)])
	elif posmod(i, 4) == 3:      # la chiave della catena: una croce di ferro
		ob.mat = COTTO
		for e: float in [-0.7, 0.7]:
			ob.box(t * Transform3D(Basis(Vector3.BACK, e), Vector3(0, 1.72, 0.06)), Vector3(0.06, 0.52, 0.05), FERRO, 0.04, 32)
	wb.mat = 0
	ob.mat = 0


## il Sanatorio: piastrelle scheggiate fino alla vita, sopra vetrate a lancetta nel ferro battuto, coi vetri lattiginosi e sporchi.
## Dietro qualche vetro c'e' qualcuno, fermo
static func _vetro(t: Transform3D, i: int, s: float, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	wb.mat = COTTO
	wb.quad(t * Vector3(-0.5, 1.2, -0.03), t * Vector3(0.5, 1.2, -0.03), t * Vector3(0.5, 0.2, -0.03), t * Vector3(-0.5, 0.2, -0.03), Color(0.085, 0.052, 0.043))
	for r in 4:
		for q in 4:
			var hq := h(i * 4 + q, r, s + 41)
			if hq < 0.10:
				continue
			var y := 0.26 + r * 0.23
			var x := -0.5 + q * 0.25
			var sporco := 0.62 + 0.38 * smoothstep(0.1, 1.0, y) - 0.30 * nz((i + x) * 1.3, y * 1.6, s)
			var pc := k(col, sporco * (0.80 + 0.22 * h(q, i + r, s)))
			if r == 3:      # la fascia scura
				pc = k(acc, 0.75 + 0.3 * hq)
			_concio(wb, t, x + 0.006, x + 0.244, y + 0.005, y + 0.225, 0.012 + (0.02 if hq > 0.93 else 0.0), pc)
	wb.mat = PIETRA
	_zoccolo(wb, t, k(col, 0.6))
	for q in 2:      # la ruggine che cola dal davanzale
		var hq := h(i * 2 + q, s, 42)
		if hq < 0.6:
			var x := -0.4 + q * 0.45 + hq * 0.4
			wb.mat = COTTO
			_f(wb, t * Vector3(x - 0.03, 1.18, 0.052), t * Vector3(x + 0.035, 1.18, 0.052), t * Vector3(x + 0.012, 1.10 - hq * 0.9, 0.052), t * Vector3(x - 0.008, 1.10 - hq * 0.9, 0.052), t.basis.z, Color(0.115, 0.068, 0.042))
	ob.mat = COTTO
	ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0.06)), Vector3(1.0, 0.09, 0.20), k(FERRO, 1.25), 0.05, 40)
	wb.mat = PIETRA
	wb.quad(t * Vector3(-0.5, 2.9, -0.02), t * Vector3(0.5, 2.9, -0.02), t * Vector3(0.5, 1.2, -0.02), t * Vector3(-0.5, 1.2, -0.02), k(col, 0.20))
	var figura := posmod(i, 5) == 2 and h(i, s, 43) < 0.75
	for q in 2:
		var cx := -0.25 + q * 0.5
		ob.mat = LISCIO
		for r in 4:
			for v in 2:
				var hq := h(i * 4 + q * 2 + v, r, s + 44)
				if hq < 0.13:      # rotto: ne resta una scheggia
					ob.tri(t * Vector3(cx + (v - 1) * 0.19, 1.29 + r * 0.22, 0.0), t * Vector3(cx + (v - 1) * 0.19, 1.29 + r * 0.22 + 0.16, 0.0), t * Vector3(cx + (v - 1) * 0.19 + 0.11, 1.29 + r * 0.22, 0.0), Color(0.12, 0.155, 0.14, 0.86))
					continue
				var vc := Color(0.150, 0.195, 0.168).lerp(Color(0.205, 0.200, 0.125), h(hq * 9.0, i, 45) * 0.8)
				vc = k(vc, (0.62 + 0.14 * r) * (0.75 + 0.5 * hq))
				vc.a = 0.84
				var x := cx + (v - 1) * 0.19
				ob.quad(t * Vector3(x, 1.49 + r * 0.22, 0.0), t * Vector3(x + 0.19, 1.49 + r * 0.22, 0.0), t * Vector3(x + 0.19, 1.27 + r * 0.22, 0.0), t * Vector3(x, 1.27 + r * 0.22, 0.0), vc)
		var tc := k(Color(0.185, 0.215, 0.165), 0.8 + 0.4 * h(i, q, 46))
		tc.a = 0.84
		_fondo(ob, t, cx, 2.15, 0.38, 0.34, 0.0, tc)
		if figura and q == posmod(i, 2):      # chi guarda da dietro il vetro
			ob.lastra(t * Transform3D(Basis.IDENTITY, Vector3(cx + 0.02, 1.26, 0.012)), [Vector2(-0.15, 0.0), Vector2(0.15, 0.0), Vector2(0.155, 0.40), Vector2(0.10, 0.52), Vector2(0.045, 0.56), Vector2(0.075, 0.68), Vector2(0.05, 0.80), Vector2(-0.02, 0.83), Vector2(-0.075, 0.76), Vector2(-0.07, 0.63), Vector2(-0.045, 0.56), Vector2(-0.11, 0.51), Vector2(-0.15, 0.38)], 0.006, Color(0.022, 0.026, 0.026))
		ob.mat = COTTO
		_ghiera(ob, t, cx, 2.15, 0.38, 0.36, 0.05, -0.02, 0.07, k(FERRO, 1.35), 0.88, 3)
		ob.box(t * Transform3D(Basis.IDENTITY, Vector3(cx, 1.80, 0.025)), Vector3(0.022, 1.20, 0.03), FERRO, 0.0, 40)
		for r in 4:
			ob.box(t * Transform3D(Basis.IDENTITY, Vector3(cx, 1.49 + r * 0.22, 0.022)), Vector3(0.38, 0.018, 0.026), FERRO, 0.0, 32)
	ob.mat = COTTO
	if posmod(i, 2) == 0:      # la colonnina di ghisa, col suo collare
		var l := t * Transform3D(Basis.IDENTITY, Vector3(-0.5, 0, 0.09))
		ob.cyl(l * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), 0.13, 0.085, 0.42, 7, k(FERRO, 1.2), 0.05)
		ob.cyl(l * Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), 0.060, 0.052, 2.10, 7, k(FERRO, 1.35), 0.05, false)
		ob.cyl(l * Transform3D(Basis.IDENTITY, Vector3(0, 1.20, 0)), 0.09, 0.09, 0.07, 7, k(FERRO, 1.5), 0.04)
		ob.cyl(l * Transform3D(Basis.IDENTITY, Vector3(0, 2.48, 0)), 0.055, 0.17, 0.22, 7, k(FERRO, 1.4), 0.04)
		for e: float in [-1.0, 1.0]:      # le mensole a ricciolo
			_asta(ob, l * Vector3(e * 0.05, 2.34, 0), l * Vector3(e * 0.32, 2.68, 0), 0.026, 0.020, k(FERRO, 1.3), 4)
	ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.76, 0.06)), Vector3(1.0, 0.12, 0.22), k(FERRO, 1.3), 0.05, 40)
	for q in 3:
		ob.box(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.33, 2.76, 0.18)), Vector3(0.045, 0.045, 0.03), k(FERRO, 1.8), 0.0, 32)
	if posmod(i, 5) == 0:
		luci.append([t * Vector3(0, 1.9, 0.8), 0.42, Color(0.60, 0.80, 0.62)])


# ------------------------------------------------------------------ grotte: cio' che la roccia si e' tenuta
## t = un punto del bordo della parete, con z verso la sala (InterniGrotta._orlo)
static func orlo(tp: String, t: Transform3D, x: float, y: float, col: Color, ob: W3DBuilder) -> void:
	var a := h(x, y, 111)
	var s := h(x, y, 112)
	var fu := t.basis.z
	if a > 0.20:
		return
	match tp:
		"radici":      # gli ex voto: teschi legati alle radici con lo spago
			for q in 2 + int(s * 2.0):
				var p := t * Vector3((q - 1) * 0.36, 1.9 - 0.35 * h(q, x, 113), 0.22)
				ob.mat = LISCIO
				_asta(ob, p + Vector3(0, 0.9, 0) - fu * 0.35, p + Vector3(0, 0.10, 0), 0.012, 0.012, CUOIO, 3)
				_teschio(ob, p, fu, 0.30)
		"basalto":      # catene coi ganci
			ob.mat = COTTO
			for q in 2:
				var p := t * Vector3((q - 0.5) * 0.5, 2.3, 0.05)
				var l := 0.8 + 0.7 * h(q, y, 114)
				for r in int(l / 0.14):
					ob.box(Transform3D(Basis(Vector3.UP, 1.2 * (r % 2)), p - Vector3(0, r * 0.14, 0)), Vector3(0.09, 0.13, 0.03), k(FERRO, 1.3), 0.03)
				_asta(ob, p - Vector3(0, l, 0), p - Vector3(0, l + 0.16, 0) + fu * 0.14, 0.03, 0.012, k(FERRO, 1.5), 4)
		"ghiaccio":      # qualcuno, dentro la lastra
			ob.mat = LISCIO
			var o := t * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0, 0.05))
			ob.cyl(o * Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.55)), Vector3.ZERO), 0.62, 0.34, 2.15, 6, k(col, 1.35), 0.07)
			var om := Color(0.045, 0.07, 0.10)
			_asta(ob, o * Vector3(0, 0.25, 0.30), o * Vector3(0, 1.20, 0.27), 0.12, 0.20, om, 6)
			ob.palla(o * Vector3(0, 1.45, 0.24), Vector3(0.12, 0.16, 0.10), om, 6, 4)
			for e: float in [-1.0, 1.0]:
				_asta(ob, o * Vector3(e * 0.18, 1.12, 0.27), o * Vector3(e * 0.27, 1.55, 0.27), 0.05, 0.04, om, 4)
		_:      # la gabbia di costole di qualcosa di grosso, mezza dentro la pietra
			ob.mat = LISCIO
			for q in 4:
				var z := (q - 1.5) * 0.30
				var g := 1.0 - 0.12 * absf(q - 1.5)
				_asta(ob, t * Vector3(z, 1.45 * g, -0.10), t * Vector3(z + 0.05, 1.15 * g, 0.42), 0.055, 0.050, k(OSSO, 0.85), 5)
				_asta(ob, t * Vector3(z + 0.05, 1.15 * g, 0.42), t * Vector3(z + 0.02, 0.35, 0.50), 0.050, 0.018, k(OSSO, 0.9), 5)
			_asta(ob, t * Vector3(-0.75, 1.45, -0.05), t * Vector3(0.75, 1.52, -0.05), 0.09, 0.07, k(OSSO, 0.75), 5)
	ob.mat = 0
