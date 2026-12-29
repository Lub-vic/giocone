class_name RocceNuove
extends RefCounted
## LE ROCCE della grafica nuova (28 dic): blocchi spaccati e stratificati, con gli spigoli consumati, al posto delle palle
## sfaccettate. masso() fa le scene di scenes/oggetti_nuovi/masso (alberi_costruisci.gd); collina() rifa' il terreno del
## luogo del rito nel mondo: terra liscia, lastre che affiorano dove e' ripido, erba, e il bordo che entra nel suolo vero.

const TERRA := 17.0      # materiale di w3d.gdshader: terra, muschio e roccia secondo la pendenza (la normale liscia sta in CUSTOM0)
const ROCCIA := 15.0
const PIETRA := Color(0.205, 0.198, 0.208)


## un contorno irregolare a n lati, raggio medio 1
static func contorno(r: RandomNumberGenerator, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a0 := r.randf() * TAU
	for i in n:
		var a := a0 + TAU * (i + r.randf_range(-0.34, 0.34)) / n
		p.append(Vector2.from_angle(a) * r.randf_range(0.70, 1.18))
	return p


## uno strato di roccia: il contorno alzato da y0 a y1, spigolo alto smussato e piu' chiaro, piede in ombra
static func strato(o: W3DBuilder, t: Transform3D, p: PackedVector2Array, y0: float, y1: float, sm: float, col: Color, r: RandomNumberGenerator) -> void:
	var n := p.size()
	var c := Vector2.ZERO
	for q in p:
		c += q / n
	var su := PackedVector3Array()
	var or_ := PackedVector3Array()
	var gi := PackedVector3Array()
	for q in p:
		var d := (q - c).normalized() * sm
		var y := y1 + r.randf_range(-0.5, 0.2) * sm
		gi.append(t * Vector3(q.x * 1.05, y0, q.y * 1.05))
		or_.append(t * Vector3(q.x, y - sm * r.randf_range(0.7, 1.3), q.y))
		su.append(t * Vector3(q.x - d.x, y, q.y - d.y))
	var cima := t * Vector3(c.x, y1, c.y)
	for i in n:
		var j := (i + 1) % n
		var f := r.randf_range(0.80, 1.0)
		var alto := _k(col, f)
		var basso := _k(col, f * 0.62)
		o.tri3(gi[i], or_[i], or_[j], basso, alto, alto)
		o.tri3(gi[i], or_[j], gi[j], basso, alto, basso)
		var filo := _k(col, r.randf_range(1.18, 1.34))
		o.tri3(or_[i], su[i], su[j], filo, filo, filo)
		o.tri3(or_[i], su[j], or_[j], filo, filo, filo)
		o.tri3(cima, su[j], su[i], _k(col, 1.06), _k(col, 1.10), _k(col, 1.10))


static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


## taglia il contorno con una retta: le due meta'
static func spacca(p: PackedVector2Array, dir: Vector2, d: float) -> Array:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in p.size():
		var q := p[i]
		var s := p[(i + 1) % p.size()]
		var dq := q.dot(dir) - d
		var ds := s.dot(dir) - d
		if dq >= 0.0:
			a.append(q)
		else:
			b.append(q)
		if (dq >= 0.0) != (ds >= 0.0):
			var m := q.lerp(s, dq / (dq - ds))
			a.append(m)
			b.append(m)
	return [a, b]


## un blocco: un corpo solo, e su un fianco uno o due scaglioni piu' bassi dove la roccia si e' sfaldata. Mai strati
## concentrici: vengono piramidi a gradoni
static func blocco(o: W3DBuilder, t: Transform3D, p: PackedVector2Array, h: float, col: Color, r: RandomNumberGenerator, strati := 2) -> void:
	var resto := p
	var dir := r.randf() * TAU
	var alto := h
	for i in strati:
		if i == strati - 1 or resto.size() < 4:
			strato(o, t, resto, -0.35, alto, minf(0.05 + 0.05 * h, 0.12), _k(col, r.randf_range(0.92, 1.08)), r)
			return
		# si stacca una fetta di lato: resta piu' bassa, il corpo continua a salire
		var d := Vector2.from_angle(dir + r.randf_range(-0.4, 0.4))
		var lungo := 0.0
		for q in resto:
			lungo = maxf(lungo, q.dot(d))
		var due := spacca(resto, d, lungo * r.randf_range(0.30, 0.62))
		var fetta: PackedVector2Array = due[0]
		if fetta.size() >= 3:
			strato(o, t * Transform3D(Basis(Vector3(d.y, 0, -d.x), r.randf_range(0.0, 0.12)), Vector3.ZERO), fetta, -0.35, h * r.randf_range(0.30, 0.68), minf(0.04 + 0.04 * h, 0.10), _k(col, r.randf_range(0.80, 0.98)), r)
			resto = due[1]
		dir += r.randf_range(1.6, 3.4)


static func masso(o: W3DBuilder, r: RandomNumberGenerator, _vec: Dictionary) -> void:
	var g := Color(0.5, 0.5, 0.5)
	var s := r.randf_range(0.95, 1.12)
	var giro := Basis(Vector3.UP, r.randf() * TAU)
	var p := contorno(r, 8)
	var pp := PackedVector2Array()
	for q in p:
		pp.append(q * Vector2(1.32, 1.02) * s)
	# il masso si e' spaccato: due o tre pezzi, fra l'uno e l'altro una fenditura buia
	var a := r.randf_range(-0.5, 0.5)
	var pezzi: Array = spacca(pp, Vector2.from_angle(a), r.randf_range(-0.15, 0.35))
	if r.randf() < 0.6:
		var i := 0 if (pezzi[0] as PackedVector2Array).size() >= (pezzi[1] as PackedVector2Array).size() else 1
		var due := spacca(pezzi[i], Vector2.from_angle(a + 1.4 + r.randf_range(-0.3, 0.3)), r.randf_range(-0.1, 0.25))
		pezzi.remove_at(i)
		pezzi.append_array(due)
	var n := 0
	for pz: PackedVector2Array in pezzi:
		if pz.size() < 3:
			continue
		var c := Vector2.ZERO
		for q in pz:
			c += q / pz.size()
		var loc := PackedVector2Array()
		for q in pz:
			loc.append((q - c) * 0.95)
		o.parte("masso")
		var pende := Basis(Vector3(c.y, 0, -c.x).normalized() if c.length() > 0.05 else Vector3.RIGHT, -r.randf_range(0.02, 0.15))
		blocco(o, Transform3D(giro * pende, giro * Vector3(c.x * 1.05, 0, c.y * 1.05)), loc, [1.28, 0.95, 0.66][mini(n, 2)] * s * r.randf_range(0.9, 1.08), g, r, 3 if n == 0 else 2)
		n += 1
	var ad := r.randf() * TAU
	for i in r.randi_range(3, 5):      # le schegge cadute ai piedi
		var z := r.randf_range(0.16, 0.36)
		var pic := PackedVector2Array()
		for q in contorno(r, 5):
			pic.append(q * z)
		o.parte("sasso")
		var dove := Vector3(cos(ad), 0, sin(ad)) * r.randf_range(1.35, 1.85)
		strato(o, Transform3D(Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), 0.25), dove), pic, -0.15, z * 0.7, z * 0.22, _k(g, r.randf_range(0.9, 1.1)), r)
		ad += r.randf_range(0.5, 1.5)
	o.segna_disegno(0)


## blocchi di ghiaccio: spaccati come i massi, azzurri e spenti; la neve sopra la posa lo shader. Qualche cristallo ai lati
static func ghiaccio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var gh := Color(0.36, 0.47, 0.56)
	var a := r.randf() * TAU
	for q in 4:
		var s := 1.15 if q == 0 else r.randf_range(0.45, 0.8)
		var p := PackedVector2Array()
		for v in contorno(r, 7):
			p.append(v * s)
		var c := Vector3.ZERO if q == 0 else Vector3(cos(a), 0, sin(a)) * r.randf_range(0.95, 1.35)
		o.parte("masso")
		blocco(o, Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), r.randf_range(0.0, 0.22)), c), p, s * r.randf_range(0.9, 1.25), _k(gh, r.randf_range(0.9, 1.1)), r, 3 if q == 0 else 2)
		a += r.randf_range(1.5, 2.6)
	for q in 3:
		a = TAU * q / 3.0 + r.randf()
		o.parte("cristallo")
		FabbricaOggetti.cristallo(o, Vector3(cos(a), 0, sin(a)) * 0.8, Vector3(cos(a) * 1.15, r.randf_range(1.0, 1.9), sin(a) * 1.15), r.randf_range(0.14, 0.24), Color(0.42, 0.56, 0.66))
	o.segna_disegno(0)


## il terreno del luogo del rito rifatto. `v`, `c`: i triangoli della scena (la cima sta a 0, il piano a -5). `libero`: punti
## da lasciare sgombri (lapidi, obelischi). Rende un costruttore pronto da aggiungere al mondo
static func collina(v: PackedVector3Array, libero: PackedVector2Array) -> W3DBuilder:
	var o := W3DBuilder.new()
	o.tagged = true
	var r := RandomNumberGenerator.new()
	r.seed = 4711
	# il piede della collina scende sotto il prato dove la sua quota e' bassa, piu' presto o piu' tardi secondo il rumore: se si
	# tagliasse e basta il confine seguirebbe le file di triangoli, una riga dritta
	var onda := FastNoiseLite.new()
	onda.seed = 31
	onda.frequency = 0.14
	for i in v.size():
		var p := v[i]
		var da := -4.35 + onda.get_noise_2d(p.x, p.z) * 1.5
		v[i].y = lerpf(minf(p.y, -5.5), p.y, smoothstep(da, da + 0.9, p.y))
	const PIANO := -4.62      # sotto questa quota c'e' il suolo del mondo, con la sua erba: li' il pezzo della scena si toglie
	var nn := {}
	for i in range(0, v.size(), 3):
		var n := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
		if n.y < 0.0:
			n = -n
		for q in 3:
			var ch := Vector3i((v[i + q] * 50.0).round())
			nn[ch] = (nn.get(ch, Vector3.ZERO) as Vector3) + n
	var tieni: Array = []
	var orlo := PackedVector3Array()
	for i in range(0, v.size(), 3):
		if maxf(v[i].y, maxf(v[i + 1].y, v[i + 2].y)) < PIANO:
			continue
		tieni.append(i)
		for q in 3:
			var p := v[i + q]
			var n: Vector3 = (nn[Vector3i((p * 50.0).round())] as Vector3).normalized()
			if p.y < PIANO:
				orlo.append(p)
				p.y = -5.5      # l'orlo entra nel suolo
			o.v.append(p)
			o.c.append(Color(0.13, 0.13, 0.14))
			o.mt.append_array(PackedFloat32Array([n.x, n.y, n.z, 16.0 + TERRA]))
	if tieni.is_empty():
		return o
	var sgombro := func(p: Vector3, ra: float) -> bool:
		if p.x > -2.5 - ra and p.x < 3.1 + ra and p.z > 3.0 and p.z < 21.0:
			return false      # la scalinata
		if p.x > -3.4 - ra and p.x < 3.2 + ra and p.z > -4.5 - ra and p.z < 4.2:
			return false      # la piazzola col dolmen
		for q in libero:
			if q.distance_to(Vector2(p.x, p.z)) < ra + 0.35:
				return false
		return true
	var posto := func() -> Array:
		var i: int = tieni[r.randi() % tieni.size()]
		var a := r.randf()
		var b := r.randf()
		if a + b > 1.0:
			a = 1.0 - a
			b = 1.0 - b
		var n := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		return [v[i] + (v[i + 1] - v[i]) * a + (v[i + 2] - v[i]) * b, n if n.y > 0.0 else -n]
	# le lastre: gradoni di roccia che escono dal pendio, a file, piu' grandi dove e' ripido
	var n0 := o.v.size()
	var messe := PackedVector3Array()
	var ru := FastNoiseLite.new()
	ru.seed = 9
	ru.frequency = 0.16
	for giro in 2600:
		var q: Array = posto.call()
		var p: Vector3 = q[0]
		var ny: float = (q[1] as Vector3).y
		if ny > 0.93 and r.randf() < 0.80:
			continue
		var folto := ru.get_noise_2d(p.x, p.z)      # a gruppi: qui la roccia affiora, li' c'e' solo terra ed erba
		if folto < -0.05 + r.randf() * 0.12:
			continue
		var ra := lerpf(0.30, 1.25, pow(r.randf(), 2.2)) * (1.0 + folto) * lerpf(1.25, 0.8, clampf((ny - 0.45) / 0.5, 0.0, 1.0))
		var ok: bool = sgombro.call(p, ra * 0.9)
		for m in messe:
			if Vector2(m.x, m.y).distance_to(Vector2(p.x, p.z)) < (m.z + ra) * 0.80:
				ok = false
				break
		if not ok:
			continue
		messe.append(Vector3(p.x, p.z, ra))
		var giu := Vector2(q[1].x, q[1].z)
		var verso := giu.angle() if giu.length() > 0.05 else r.randf() * TAU
		var c := PackedVector2Array()
		for s in contorno(r, r.randi_range(6, 8)):
			c.append((s * Vector2(0.72, 1.15) * ra).rotated(verso))      # larga di traverso al pendio
		var h := ra * r.randf_range(0.22, 0.62)
		blocco(o, Transform3D(Basis(Vector3(giu.y, 0, -giu.x).normalized() if giu.length() > 0.05 else Vector3.RIGHT, r.randf_range(0.05, 0.22)), p), c, h, _k(PIETRA, r.randf_range(0.85, 1.12)), r, 2)
	# ai piedi della collina: massi e lastre cadute, cosi' il confine col prato non e' una riga
	for p in orlo:
		var ra := lerpf(0.28, 1.25, pow(r.randf(), 1.8))
		var ok: bool = r.randf() < 0.55 and sgombro.call(p, ra)
		for m in messe:
			if Vector2(m.x, m.y).distance_to(Vector2(p.x, p.z)) < (m.z + ra) * 0.72:
				ok = false
				break
		if not ok:
			continue
		messe.append(Vector3(p.x, p.z, ra))
		var c := PackedVector2Array()
		for s in contorno(r, r.randi_range(5, 7)):
			c.append((s * Vector2(1.0, 0.8) * ra).rotated(p.x))
		blocco(o, Transform3D(Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), r.randf_range(0.0, 0.2)), Vector3(p.x, -5.0, p.z)), c, ra * r.randf_range(0.6, 1.0), _k(PIETRA, r.randf_range(0.85, 1.1)), r, 2)
	o.mats()
	for i in range(n0, o.v.size()):
		o.mt[i * 4 + 1] = 1.0
		o.mt[i * 4 + 3] = 16.0 + ROCCIA
	# l'erba sale dal prato e si infila fra le lastre
	n0 = o.v.size()
	const VERDI := [Color(0.045, 0.085, 0.045), Color(0.06, 0.105, 0.05), Color(0.10, 0.10, 0.055), Color(0.075, 0.07, 0.045)]
	for giro in 3400:
		var q: Array = posto.call()
		var p: Vector3 = q[0]
		if (q[1] as Vector3).y < 0.55 or not sgombro.call(p, 0.0):
			continue
		var base := r.randf() * TAU
		for i in r.randi_range(2, 4):
			var a := base + i * 2.1 + r.randf_range(-0.6, 0.6)
			var d := Vector3(cos(a), 0, sin(a))
			var lato := Vector3(-d.z, 0, d.x) * 0.055
			var h := r.randf_range(0.26, 0.66)
			var col: Color = VERDI[r.randi() % 4]
			o.tri3(p - lato, p + lato, p + d * h * 0.42 + Vector3(0, h, 0), _k(col, 0.6), _k(col, 0.6), _k(col, 1.5))
	o.mats()
	for i in range(n0, o.v.size()):
		o.mt[i * 4 + 1] = 1.0
		o.mt[i * 4 + 3] = 16.0 + 12.0
	return o


## I BLOCCHI SQUADRATI DIVENTANO PIETRA VERA (il dolmen e la scalinata del rito): ogni scatola della scena (36 vertici di
## fila) si rifa' con gli spigoli smangiati e le facce appena storte. "passo" = quanto e' fitta la rete
static func consuma(o: W3DBuilder, v: PackedVector3Array, c: PackedColorArray, passo: float, smusso := 0.09) -> void:
	o.tagged = true
	var f := FastNoiseLite.new()
	f.seed = 77
	f.frequency = 0.9
	for i in range(0, v.size() - 35, 36):
		var ce := Vector3.ZERO
		for q in 36:
			ce += v[i + q] / 36.0
		# gli assi: i due lati ad angolo retto del primo triangolo e la loro perpendicolare
		var l: Array = [v[i + 1] - v[i], v[i + 2] - v[i + 1], v[i] - v[i + 2]]
		l.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length_squared() < b.length_squared())
		var ax: Vector3 = (l[0] as Vector3).normalized()
		var ay: Vector3 = (l[1] as Vector3).normalized()
		var b := Basis(ax, ay, ax.cross(ay).normalized())
		var h := Vector3.ZERO
		for q in 36:
			var d := b.transposed() * (v[i + q] - ce)
			h = Vector3(maxf(h.x, absf(d.x)), maxf(h.y, absf(d.y)), maxf(h.z, absf(d.z)))
		var sm := minf(smusso, minf(h.x, minf(h.y, h.z)) * 0.42)
		var punto := func(q: Vector3) -> Vector3:
			var w := ce + b * q
			# lo spigolo resta vivo per lunghi tratti e qui e la' ne e' saltato un pezzo: mai limato tutto uguale, o sembra gomma
			var re := sm * (0.16 + 1.5 * smoothstep(0.02, 0.30, f.get_noise_3dv(w * 1.9)))
			var fondo := 0.045 * absf(f.get_noise_3dv(w * 3.7 + Vector3(9, 4, 1))) + 0.05 * smoothstep(0.12, 0.2, f.get_noise_3dv(w * 1.3 + Vector3(40, 0, 7)))      # scaglie staccate dalle facce
			fondo = minf(fondo, sm * 0.7)
			var nu := Vector3(clampf(q.x, -h.x + re, h.x - re), clampf(q.y, -h.y + re, h.y - re), clampf(q.z, -h.z + re, h.z - re))
			var r2 := (q - nu)
			var somma := absf(r2.x) + absf(r2.y) + absf(r2.z)
			var p2 := nu + r2 / somma * re if somma > re else q      # un taglio netto, non una curva
			return ce + b * Vector3(signf(p2.x) * maxf(absf(p2.x) - fondo, 0.0), signf(p2.y) * maxf(absf(p2.y) - fondo * 0.5, 0.0), signf(p2.z) * maxf(absf(p2.z) - fondo, 0.0))
		for asse in 3:
			var a1 := (asse + 1) % 3
			var a2 := (asse + 2) % 3
			var g1 := _tacche(h[a1], sm, passo)
			var g2 := _tacche(h[a2], sm, passo)
			for segno: float in [-1.0, 1.0]:
				for x in g1.size() - 1:
					for y in g2.size() - 1:
						var an: Array = []
						for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
							var q := Vector3.ZERO
							q[asse] = h[asse] * segno
							q[a1] = g1[x + e.x]
							q[a2] = g2[y + e.y]
							an.append(punto.call(q))
						# la tinta si calcola punto per punto e sfuma: per quadretto si leggeva una scacchiera
						var co: Array = []
						for m: Vector3 in an:
							var tono := 1.0 + 0.45 * f.get_noise_3dv(m * 2.6)
							tono *= 1.0 - 0.35 * smoothstep(0.05, 0.35, f.get_noise_3dv(m * Vector3(2.2, 0.35, 2.2) + Vector3(3, 0, 60)))      # colature d'acqua nera
							co.append(_k(c[i], tono))
						var giro: Array = [0, 2, 1, 0, 3, 2] if segno > 0.0 else [0, 1, 2, 0, 2, 3]
						for k in [0, 3]:
							o.tri3(an[giro[k]], an[giro[k + 1]], an[giro[k + 2]], co[giro[k]], co[giro[k + 1]], co[giro[k + 2]])


static func _tacche(h: float, sm: float, passo: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([-h])
	var n := maxi(1, int(round((h - sm) * 2.0 / passo)))
	for i in n + 1:
		out.append(lerpf(-h + sm, h - sm, float(i) / n))
	out.append(h)
	return out


## IL LUOGO DEL RITO con la grafica nuova, per il mondo e per la cutscene: lapidi, obelischi e alberi sono quelli rifatti
## (scenes/oggetti_nuovi), dolmen e gradini pietra consumata. I pezzi presi si tolgono dalla scena
static func rito(sc: Node, gruppi: Array, fitto := 0.30) -> W3DBuilder:
	OggettiScene.prepara()
	var o := W3DBuilder.new()
	o.mats()
	var prima := RovineVere.nuova
	RovineVere.nuova = true
	for g: String in gruppi:
		var n := sc.get_node_or_null(g) as Node3D
		if n == null:
			continue
		for ch in n.get_children():
			if not (ch is Node3D) or (ch as Node3D).scene_file_path == "":
				continue
			var d: Dictionary = OggettiScene.dati_file((ch as Node3D).scene_file_path)
			if d.is_empty():
				continue
			OggettiScene._aggiungi(o, d, n.transform * (ch as Node3D).transform, [], [])
			n.remove_child(ch)
			ch.free()
	RovineVere.nuova = prima
	for g: String in ["Dolmen", "Scalinata", "Lastre"]:
		if not sc.has_node(g):
			continue
		var d := OggettiScene.appiattisci(sc.get_node(g))
		var v: PackedVector3Array = d["v"]
		if v.is_empty() or v.size() % 36 != 0:
			push_warning("rito: %s non e' fatto di scatole" % g)
			continue
		var c: PackedColorArray = d["c"]
		for i in c.size():      # pietra grigia, non blu
			var l := c[i].get_luminance()
			c[i] = Color(lerpf(c[i].r, l * 1.02, 0.8) * 0.46, lerpf(c[i].g, l, 0.8) * 0.46, lerpf(c[i].b, l * 1.02, 0.8) * 0.45)
		o.mat = 15
		var n0 := o.v.size()
		consuma(o, v, c, fitto if g != "Scalinata" else 0.9, 0.12 if g == "Dolmen" else 0.05)
		o.mats()
		o.segna_disegno(n0)
		o.mat = 0
		for ch in sc.get_node(g).get_children():
			ch.free()
	return o
