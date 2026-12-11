class_name CaseCampioni
extends RefCounted
## FASE 3 DEL PIANO (PIANO.md): forme nuove di casa per Vespra, da vedere e approvare prima di metterle nel mondo.
## Stessi materiali, colori, finestre e facciate delle case di oggi (W3DFacade); cambiano le forme:
##   sbalzo   due piani, quello di sopra a graticcio e sporgente
##   elle     due corpi a L con i tetti che si incrociano
##   torre    stretta e alta, tetto ripido
##   portico  bassa e larga, tettoia sulla porta e legnaia di fianco
## Prova: -- --skinshot --casecampioni (scatti in user://skin_*.png)

const FORME := ["sbalzo", "elle", "torre", "portico"]
const MURI_COL := [Color(0.25, 0.235, 0.235), Color(0.21, 0.15, 0.11), Color(0.30, 0.27, 0.24)]
const TETTI_COL := [Color(0.22, 0.14, 0.12), Color(0.15, 0.155, 0.17), Color(0.19, 0.16, 0.13), Color(0.15, 0.18, 0.145)]
const BUIO := Color(0.04, 0.035, 0.04)
const ALZO := 0.32      # quanto il tetto sta sopra la cima dei muri (sotto, il buio della gronda)


## costruisce la forma `forma` in `t` (la porta guarda verso +x, come le case di oggi) e ne da' le misure come
## _house_corpo: w e d = ingombro (centrato in t), porta a x = w/2 e z = dz; wh/rh/ov = la falda davanti (insegne)
static func costruisci(o: W3DBuilder, forma: String, t: Transform3D, seme: int, lamps: Array) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var tetto: Color = TETTI_COL[r.randi() % TETTI_COL.size()]
	var info := {}
	match forma:
		"sbalzo":
			# sotto pietra, sopra intonaco a graticcio che sporge di un palmo su tutti i lati
			var w := r.randf_range(4.0, 4.5)
			var d := r.randf_range(5.0, 5.6)
			var h1 := 2.3
			var dz := r.randf_range(-0.8, 0.8)
			var c1 := _muri(o, t, w, d, 0.0, h1, 0.0, 0, MURI_COL[0], r)
			_facciata(o, c1, d, dz, 0, MURI_COL[0], tetto, r, true)
			o.parte("sbalzo")
			o.mat = W3DBuilder.M_WOOD
			for k in 7:      # testate delle travi del solaio
				var z := -d * 0.5 + 0.3 + k * (d - 0.6) / 6.0
				o.box(t * Transform3D(Basis.IDENTITY, Vector3(w * 0.5 + 0.12, h1 + 0.08, z)), Vector3(0.5, 0.18, 0.16), Color(0.13, 0.09, 0.06), 0.08, 8)
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h1 + 0.12, 0)), Vector3(w + 0.75, 0.16, d + 0.75), Color(0.15, 0.1, 0.07), 0.06, 8)
			var s := 0.35
			var h2 := 2.1
			var rh := (w + s * 2.0) * 0.62
			var c2 := _muri(o, t, w + s * 2.0, d + s * 2.0, h1 + 0.2, h2, rh, 2, MURI_COL[2], r)
			_piano_alto(o, c2, 2, MURI_COL[2], tetto, r, lamps)
			_tetto(o, t, w + s * 2.0, d + s * 2.0, h1 + 0.2 + h2, rh, tetto, r, lamps, Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-1.2, 1.2)))
			info = {"w": w, "d": d, "dz": dz, "style": 0, "wh": h1 + 0.2 + h2 + ALZO, "rh": rh, "ov": 0.55 + s}
		"elle":
			# corpo con la porta e un'ala piu' bassa sul retro, girata: da sopra i due colmi fanno una L
			var w := r.randf_range(3.8, 4.2)
			var d := r.randf_range(5.6, 6.2)
			var h := 2.5
			var rh := w * 0.6
			var stile := r.randi() % 3
			var aw := r.randf_range(2.8, 3.2)
			var ad := r.randf_range(2.4, 2.9)
			var tw := w + ad - 0.3
			var tm := t * Transform3D(Basis.IDENTITY, Vector3(tw * 0.5 - w * 0.5, 0, 0))
			var dz := d * 0.24
			var c := _muri(o, tm, w, d, 0.0, h, rh, stile, MURI_COL[stile], r)
			_facciata(o, c, d, dz, stile, MURI_COL[stile], tetto, r, false)
			_tetto(o, tm, w, d, h, rh, tetto, r, lamps, Vector2(0.0, -d * 0.3))
			var sl := 1.0 if r.randf() < 0.5 else -1.0      # l'ala da una parte o dall'altra
			var ta := tm * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-w * 0.5 - ad * 0.5 + 0.3, 0, sl * (d * 0.5 - aw * 0.5)))
			var ca := _muri(o, ta, aw, ad, 0.0, h - 0.4, aw * 0.6, stile, MURI_COL[stile].darkened(0.08), r)
			_piano_alto(o, ca, stile, MURI_COL[stile], tetto, r, lamps, false)
			_tetto(o, ta, aw, ad, h - 0.4, aw * 0.6, tetto, r, lamps)
			info = {"w": tw, "d": d, "dz": dz, "style": stile, "wh": h + ALZO, "rh": rh, "ov": 0.55}
		"torre":
			# stretta e alta: due piani e un tetto ripido che si vede da lontano
			var w := 3.3
			var d := 3.7
			var c1 := _muri(o, t, w, d, 0.0, 2.4, 0.0, 0, MURI_COL[0], r)
			_facciata(o, c1, d, 0.0, 0, MURI_COL[0], tetto, r, true)
			o.parte("cornice")
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.45, 0)), Vector3(w + 0.22, 0.14, d + 0.22), Color(0.2, 0.19, 0.19), 0.06, 8)
			var stile := 1 + r.randi() % 2
			var c2 := _muri(o, t, w, d, 2.52, 2.2, w * 0.95, stile, MURI_COL[stile], r)
			_piano_alto(o, c2, stile, MURI_COL[stile], tetto, r, lamps)
			_tetto(o, t, w, d, 4.72, w * 0.95, tetto, r, lamps, Vector2(0.5, 0.6))
			info = {"w": w, "d": d, "dz": 0.0, "style": 0, "wh": 4.72 + ALZO, "rh": w * 0.95, "ov": 0.55}
		"portico":
			# bassa e larga, una tettoia su quattro pali davanti alla porta con la legna impilata a un capo
			var w := 4.0
			var d := r.randf_range(5.8, 6.4)
			var h := 2.2
			var rh := w * 0.48
			var pd := 2.0
			var tb := t * Transform3D(Basis.IDENTITY, Vector3(-pd * 0.5, 0, 0))
			var stile := 1 if r.randf() < 0.6 else 0
			var c := _muri(o, tb, w, d, 0.0, h, rh, stile, MURI_COL[stile], r)
			_facciata(o, c, d, 0.0, stile, MURI_COL[stile], tetto, r, false)
			_tetto(o, tb, w, d, h, rh, tetto, r, lamps, Vector2(-0.6, d * 0.3))
			o.parte("portico")
			var legno := Color(0.2, 0.14, 0.09)
			o.mat = W3DBuilder.M_WOOD
			for z in [-d * 0.36, d * 0.36]:
				for x in [w * 0.5 + 0.15, w * 0.5 + pd - 0.2]:
					o.box(tb * Transform3D(Basis.IDENTITY, Vector3(x, 1.05, z)), Vector3(0.16, 2.1, 0.16), legno, 0.08, 8)
			o.box(tb * Transform3D(Basis.IDENTITY, Vector3(w * 0.5 + pd - 0.2, 2.05, 0)), Vector3(0.16, 0.16, d * 0.72 + 0.3), legno, 0.06, 8)
			o.box(tb * Transform3D(Basis.IDENTITY, Vector3(w * 0.5 + pd * 0.5, 0.06, 0)), Vector3(pd, 0.12, d * 0.72 + 0.2), Color(0.17, 0.12, 0.08), 0.1, 8)
			o.mat = W3DBuilder.M_TILE
			var a0: Vector3 = tb * Vector3(w * 0.5, h + ALZO * 0.5, -d * 0.4)
			var a1: Vector3 = tb * Vector3(w * 0.5, h + ALZO * 0.5, d * 0.4)
			var b0: Vector3 = tb * Vector3(w * 0.5 + pd + 0.1, 1.95, -d * 0.4)
			var b1: Vector3 = tb * Vector3(w * 0.5 + pd + 0.1, 1.95, d * 0.4)
			var pn := (t.basis * Vector3(0.3, 1.0, 0.0)).normalized()
			o.lattice(b0, b1, a0, a1, 1, 1, tetto * 0.75, 0.05, 0.0, pn)
			for fila in [0.33, 0.66]:
				var f0: Vector3 = b0.lerp(a0, fila) + pn * 0.04
				var f1: Vector3 = b1.lerp(a1, fila) + pn * 0.04
				o.quad(f0, f1, f1 + (a0 - b0).normalized() * 0.08, f0 + (a0 - b0).normalized() * 0.08, tetto * 0.4)
			o.quad(b0 + Vector3.DOWN * 0.08, b1 + Vector3.DOWN * 0.08, a1 + Vector3.DOWN * 0.08, a0 + Vector3.DOWN * 0.08, BUIO)
			var lp: Vector3 = tb * Vector3(w * 0.5 + pd - 0.4, 1.75, d * 0.2)
			o.box(Transform3D(t.basis, lp), Vector3(0.24, 0.32, 0.24), Color(0.95, 0.8, 0.55, 0.2), 0.0, 8)
			lamps.append(Vector4(lp.x, lp.y, lp.z, 1.0))
			# legna impilata contro il muro, a un capo del portico (lontano dalla porta)
			o.parte("legnaia")
			o.mat = W3DBuilder.M_WOOD
			var lz := -d * 0.3 if r.randf() < 0.5 else d * 0.3
			for row in 4:
				for k in 5:
					var xx := w * 0.5 + 0.3 + k * 0.29
					o.cyl(tb * Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(xx + (row % 2) * 0.1, 0.26 + row * 0.27, lz)), 0.13, 0.13, 0.9, 6, Color(0.3, 0.21, 0.13).lerp(Color(0.38, 0.28, 0.17), r.randf()), 0.12)
			info = {"w": w + pd, "d": d, "dz": 0.0, "style": stile, "wh": h + ALZO, "rh": rh, "ov": 0.55}
	o.mat = W3DBuilder.M_NONE
	info["busy"] = []
	info["forma"] = forma
	return info


## i quattro muri (base a quota y0, alti h) con gli spigoli un po' storti; rh > 0 = timpani sui lati corti
static func _muri(o: W3DBuilder, t: Transform3D, w: float, d: float, y0: float, h: float, rh: float, stile: int, col: Color, r: RandomNumberGenerator) -> Dictionary:
	var sx := [-1.0, 1.0, 1.0, -1.0]
	var sz := [-1.0, -1.0, 1.0, 1.0]
	var bc: Array = []
	var tc: Array = []
	for i in 4:
		var bx: float = sx[i] * w * 0.5 + r.randf_range(-0.12, 0.12)
		var bz: float = sz[i] * d * 0.5 + r.randf_range(-0.12, 0.12)
		bc.append(t * Vector3(bx, y0, bz))
		tc.append(t * Vector3(bx * 0.98, y0 + h + r.randf_range(-0.08, 0.08), bz * 0.98))
	o.parte("anima")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, y0 + h * 0.5, 0)), Vector3(w - 0.5, h - 0.1, d - 0.5), BUIO, 0.0, 0)
	o.parte("muri")
	o.mat = [W3DBuilder.M_STONE, W3DBuilder.M_WOOD, W3DBuilder.M_PLASTER][stile]
	o.grain = Vector3.UP if stile == 1 else Vector3.ZERO
	var apici := [t * Vector3(0, y0 + h + rh + ALZO, -d * 0.5), t * Vector3(0, y0 + h + rh + ALZO, d * 0.5)]      # fin sotto al colmo alzato
	for i in 4:
		var j := (i + 1) % 4
		var nrm := Vector3.UP.cross((bc[j] - bc[i]).normalized()).normalized()
		o.lattice(bc[i], bc[j], tc[i], tc[j], 1, 1, col, 0.06, 0.0, nrm)
		if rh > 0.0 and (i == 0 or i == 2):
			var ap: Vector3 = apici[0 if i == 0 else 1]
			var cen: Vector3 = (tc[i] + tc[j] + ap) / 3.0
			o.tri(tc[i], tc[j], cen, o.shade(col, 0.2))
			o.tri(tc[j], ap, cen, o.shade(col, 0.2))
			o.tri(ap, tc[i], cen, o.shade(col, 0.2))
	o.grain = Vector3.ZERO
	o.mat = W3DBuilder.M_NONE
	return {"b": bc, "t": tc, "a": apici, "rh": rh}


## piano terra come le case di oggi: zoccolo, graticcio, porta, finestre, oggetti appesi
static func _facciata(o: W3DBuilder, c: Dictionary, d: float, porta_z: float, stile: int, col: Color, tetto: Color, r: RandomNumberGenerator, senza_timpani: bool) -> void:
	o.parte("facciata")
	var fin: Array = []
	for wz in [-d * 0.28, d * 0.28]:
		if absf(wz - porta_z) > 1.4:
			fin.append([wz, r.randf() < 0.55])
	var apici: Array = c["a"]
	if senza_timpani:      # il piano di sopra copre i timpani: li si mette dentro al muro, non si vedono
		apici = [(c["t"][0] + c["t"][1]) * 0.5 + Vector3.DOWN * 0.05, (c["t"][2] + c["t"][3]) * 0.5 + Vector3.DOWN * 0.05]
	W3DFacade.decorate(o, c["b"], c["t"], apici, d, porta_z, fin, stile, col, tetto, r.randi())


## piano di sopra (o un'ala senza porta): graticcio e finestre su ogni muro, timpani decorati
static func _piano_alto(o: W3DBuilder, c: Dictionary, stile: int, col: Color, tetto: Color, r: RandomNumberGenerator, lamps: Array, tutti := true) -> void:
	o.parte("facciata")
	for i in 4:
		var j := (i + 1) % 4
		var wl := W3DFacade.Wall.new(c["b"][i], c["b"][j], c["t"][i], c["t"][j])
		W3DFacade.frame(o, wl, r, stile, col)
		if tutti or i != 1:
			var slots: Array = [wl.width * 0.28, wl.width * 0.72] if wl.width > 3.6 else [wl.width * 0.5]
			for u: float in slots:
				var lit := r.randf() < 0.35
				W3DFacade.window(o, wl, r, u, minf(1.25, wl.height - 0.6), lit, 0.7, 0.82)
				if lit:
					var wp: Vector3 = wl.at(u, minf(1.25, wl.height - 0.6), 0.6)
					lamps.append(Vector4(wp.x, wp.y, wp.z, 0.45))
		if float(c["rh"]) > 0.0 and (i == 0 or i == 2):
			W3DFacade.gable(o, wl, r, c["a"][0 if i == 0 else 1], stile, r.randf() < 0.3)


## tetto a due falde con il colmo lungo z, gronda sporgente, file di tegole, chiazze e camino (cam = dove sta)
static func _tetto(o: W3DBuilder, t: Transform3D, w: float, d: float, h: float, rh: float, col: Color, r: RandomNumberGenerator, lamps: Array, cam := Vector2(INF, INF)) -> void:
	o.parte("tetto")
	o.mat = W3DBuilder.M_TILE
	var ov := 0.55
	h += ALZO
	for sgn in [1.0, -1.0]:
		var e0: Vector3 = t * Vector3(sgn * (w * 0.5 + ov), h - 0.1 - ov * rh / (w * 0.5), -(d * 0.5 + ov))
		var e1: Vector3 = t * Vector3(sgn * (w * 0.5 + ov), h - 0.1 - ov * rh / (w * 0.5), d * 0.5 + ov)
		var r0: Vector3 = t * Vector3(0, h + rh + 0.06, -(d * 0.5 + ov))
		var r1: Vector3 = t * Vector3(0, h + rh + 0.06, d * 0.5 + ov)
		var nrm: Vector3 = (t.basis * Vector3(sgn * rh, w * 0.5 + ov, 0)).normalized()
		o.lattice(e0, e1, r0, r1, 1, 1, col, 0.05, 0.0, nrm, 0.0, 0.0)
		o.quad(e0 - nrm * 0.18, e1 - nrm * 0.18, r1 - nrm * 0.18, r0 - nrm * 0.18, BUIO)
		var lungo: Vector3 = (e1 - e0).normalized()
		var giu: Vector3 = (r0 - e0).normalized()
		for fila in [0.34, 0.67]:
			var q0: Vector3 = e0.lerp(r0, fila) + nrm * 0.05
			var q1: Vector3 = e1.lerp(r1, fila) + nrm * 0.05
			o.quad(q0, q1, q1 + giu * 0.08, q0 + giu * 0.08, col * 0.55)
		for k in r.randi_range(1, 2):
			var pu := r.randf_range(0.15, 0.85)
			var pv := r.randf_range(0.2, 0.8)
			var pc: Vector3 = e0.lerp(e1, pu).lerp(r0.lerp(r1, pu), pv) + nrm * 0.075
			var ph := r.randf_range(0.2, 0.4)
			var ax: Vector3 = lungo * ph * 1.4
			var ay: Vector3 = giu * ph * 0.6
			o.quad(pc - ax - ay, pc + ax - ay, pc + ax + ay, pc - ax + ay, o.shade(col * (0.62 if r.randf() < 0.5 else 1.35), 0.08))
	o.parte("colmo")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h + rh + 0.06, 0)), Vector3(0.34, 0.26, d + 2.0 * ov), col * 0.7, 0.12, 8)
	o.mat = W3DBuilder.M_NONE
	if cam.x == INF:
		return
	o.parte("camino")
	var cy := h + rh * (1.0 - absf(cam.x) / (w * 0.5 + ov))
	o.mat = W3DBuilder.M_STONE
	o.cyl(t * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(cam.x, h * 0.5, cam.y)), 0.5, 0.42, cy + 1.0 - h * 0.5, 5, Color(0.22, 0.2, 0.2), 0.16)
	o.mat = W3DBuilder.M_NONE
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(cam.x, cy + 1.06, cam.y)), Vector3(0.95, 0.14, 0.95), Color(0.12, 0.11, 0.11), 0.1, 8)
	var cp: Vector3 = t * Vector3(cam.x, cy + 1.2, cam.y)
	lamps.append(Vector4(cp.x, cp.y + 0.3, cp.z, 0.5))
	o.smokes.append(cp)
