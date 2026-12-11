class_name PaesePalude
extends RefCounted
## IL PAESE SULLE PALAFITTE nella palude. Lo comanda scenes/mondo/paese_palude.tscn (punti in celle della mappa):
##   Marker3D "Acqua..."    uno specchio d'acqua: la scala x/z del nodo sono i due raggi (celle), il bordo e' frastagliato
##   Marker3D "Pontile..."  un tavolato rettangolare: la scala x/z sono le mezze misure
##   Path3D                 una passerella: meta "larghezza" (celle); meta "strada" = si vede sulla minimappa
## Spostando i punti cambiano insieme il disegno e dove si cammina. Le palafitte e gli arredi sono oggetti piazzati
## (scenes/mondo/piazzati/world.tscn).

const FILE := "res://scenes/mondo/paese_palude.tscn"
const ACQUA := 1
const TAVOLE := 2

static var _letto := false
static var laghi: Array = []        # [centro, raggi]
static var pontili: Array = []      # [centro, mezze misure]
static var vie: Array = []          # [punti, larghezza, strada]
static var celle := {}              # Vector2i -> ACQUA | TAVOLE (con ACQUA = tavole sopra l'acqua: ACQUA | TAVOLE)


static func leggi() -> void:
	if _letto:
		return
	_letto = true
	if not ResourceLoader.exists(FILE):
		return
	var root: Node = (load(FILE) as PackedScene).instantiate()
	for ch in root.get_children():
		if not (ch is Node3D) or not (ch as Node3D).visible:
			continue
		var n := ch as Node3D
		var at := Vector2(n.position.x, n.position.z)
		if ch is Path3D:
			var cv := (ch as Path3D).curve
			cv.bake_interval = 1.0
			var pts := PackedVector2Array()
			for p: Vector3 in cv.get_baked_points():
				var w: Vector3 = n.transform * p
				pts.append(Vector2(w.x, w.z))
			if pts.size() >= 2:
				vie.append([pts, float(n.get_meta("larghezza", 3.0)), bool(n.get_meta("strada", false))])
		elif str(ch.name).begins_with("Acqua"):
			laghi.append([at, Vector2(n.scale.x, n.scale.z)])
		elif str(ch.name).begins_with("Pontile"):
			pontili.append([at, Vector2(n.scale.x, n.scale.z)])
	root.free()
	_segna()


## in mezzo al lago, ad almeno `riva` celle dal bordo (vicino alla riva l'erba e i sassi restano)
static func in_mezzo(q: Vector2, riva := 2.5) -> bool:
	leggi()
	return _nel_lago(q, riva)


static func _nel_lago(q: Vector2, riva := 0.0) -> bool:
	for l: Array in laghi:
		var d: Vector2 = (q - (l[0] as Vector2)) / ((l[1] as Vector2) - Vector2.ONE * riva)
		var a := d.angle()
		if d.length() < 1.0 + sin(a * 3.0 + 1.3) * 0.07 + sin(a * 7.0) * 0.045:
			return true
	return false


static func _segna() -> void:
	for l: Array in laghi:
		var c: Vector2 = l[0]
		var r: Vector2 = (l[1] as Vector2) * 1.2
		for y in range(floori(c.y - r.y), ceili(c.y + r.y)):
			for x in range(floori(c.x - r.x), ceili(c.x + r.x)):
				if _nel_lago(Vector2(x + 0.5, y + 0.5)):
					celle[Vector2i(x, y)] = ACQUA
	for p: Array in pontili:
		var c: Vector2 = p[0]
		var h: Vector2 = p[1]
		for y in range(floori(c.y - h.y), ceili(c.y + h.y)):
			for x in range(floori(c.x - h.x), ceili(c.x + h.x)):
				var k := Vector2i(x, y)
				celle[k] = int(celle.get(k, 0)) | TAVOLE
	for v: Array in vie:
		var pts: PackedVector2Array = v[0]
		var half: float = float(v[1]) * 0.5
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			for y in range(floori(minf(a.y, b.y) - half), ceili(maxf(a.y, b.y) + half)):
				for x in range(floori(minf(a.x, b.x) - half), ceili(maxf(a.x, b.x) + half)):
					var q := Vector2(x + 0.5, y + 0.5)
					if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) <= half:
						var k := Vector2i(x, y)
						celle[k] = int(celle.get(k, 0)) | TAVOLE


## la cella e' del paese (acqua o tavole): niente alberi, case della logica o nemici
static func copre(c: Vector2i) -> bool:
	leggi()
	return celle.has(c)


static func acqua(c: Vector2i) -> bool:
	leggi()
	return (int(celle.get(c, 0)) & ACQUA) != 0


## vicino al paese non nascono mostri
static func al_sicuro(c: Vector2) -> bool:
	leggi()
	for l: Array in laghi:
		if ((c - (l[0] as Vector2)) / (l[1] as Vector2)).length() < 1.3:
			return true
	return false


## scava il lago e posa le passerelle nella mappa di gioco (dopo le strade, prima di generare il terreno)
static func scava(m) -> void:
	leggi()
	var strade := {}
	for v: Array in vie:
		if bool(v[2]):
			for p: Vector2 in v[0]:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						strade[Vector2i(p.floor()) + Vector2i(dx, dy)] = true
	for c: Vector2i in celle:
		if not m.inb(c):
			continue
		var i: int = m.idx(c)
		var k: int = celle[c]
		if (k & TAVOLE) != 0:
			m.grid[i] = 1
			m.ovr[i] = 1
			m.water[i] = 0
			m.bridge[i] = 1 if (k & ACQUA) != 0 else 0
			m.road[i] = 1 if strade.has(c) else 0
		else:
			m.grid[i] = 0
			m.ovr[i] = 2
			m.water[i] = 1
			m.bridge[i] = 0
			m.road[i] = 0


# ------------------------------------------------------------------ le assi in 3D
## costruisce le tavole che cadono nel blocco (x0, z0, lato) del mondo 3D
static func costruisci(o: W3DBuilder, x0: float, z0: float, lato: float, world_off: Vector2, lamps: Array) -> void:
	leggi()
	var area := Rect2(x0, z0, lato, lato)
	var legno := Color(0.15, 0.12, 0.09)
	var scuro := Color(0.09, 0.07, 0.05)
	var r := RandomNumberGenerator.new()
	var vi := 0
	for v: Array in vie:
		vi += 1
		var pts: PackedVector2Array = v[0]
		var larga: float = float(v[1]) * 0.8
		var alta := 0.22 if bool(v[2]) else 0.2        # sopra il pelo dell'acqua
		var passo := 0.46
		var corso := 0.0           # strada percorsa lungo la passerella
		var prossimo := 0.0
		var n := 0
		for i in pts.size() - 1:
			var a := pts[i] - world_off
			var b := pts[i + 1] - world_off
			var lungo := a.distance_to(b)
			if lungo < 0.001:
				continue
			var verso := (b - a) / lungo
			var fianco := Vector2(-verso.y, verso.x)
			var yaw := -atan2(verso.y, verso.x)
			while prossimo <= corso + lungo:
				var p := a + verso * (prossimo - corso)
				prossimo += passo
				n += 1
				if not area.has_point(p):
					continue
				r.seed = vi * 7919 + n
				var t := Transform3D(Basis(Vector3.UP, yaw + r.randf_range(-0.07, 0.07)), Vector3(p.x, 0.0, p.y))
				o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, alta + r.randf_range(-0.012, 0.012), r.randf_range(-0.09, 0.09))),
					Vector3(0.4, 0.07, larga * r.randf_range(0.9, 1.06)), legno.lerp(Color(0.21, 0.17, 0.11), r.randf()), 0.12, 8)
				if n % 5 != 0:
					continue
				for s in [-1.0, 1.0]:
					var q: Vector2 = p + fianco * s * (larga * 0.5 + 0.05)
					var pt := Transform3D(Basis(Vector3(1, 0, 0), r.randf_range(-0.08, 0.08)), Vector3(q.x, -0.4, q.y))
					o.cyl(pt, 0.13, 0.11, 0.4 + r.randf_range(0.3, 0.62), 5, scuro, 0.12)
				if n % 30 == 10:
					var q: Vector2 = p + fianco * (larga * 0.5 + 0.05) * (1.0 if n % 60 == 10 else -1.0)
					_lanterna(o, q, lamps)
			corso += lungo
	for pn: Array in pontili:
		var c: Vector2 = (pn[0] as Vector2) - world_off
		var h: Vector2 = pn[1]
		var righe := int(h.y * 2.0 / 0.46)
		for j in righe:
			var z := c.y - h.y + (j + 0.5) * 0.46
			var x := c.x - h.x
			var k := 0
			while x < c.x + h.x:
				r.seed = 401 + j * 131 + k
				k += 1
				var lungo := minf(r.randf_range(1.6, 3.2), c.x + h.x - x)
				var mezzo := Vector2(x + lungo * 0.5, z)
				x += lungo
				if area.has_point(mezzo):
					o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.02, 0.02)), Vector3(mezzo.x, 0.25, mezzo.y)),
						Vector3(lungo - 0.06, 0.07, 0.42), legno.lerp(Color(0.2, 0.16, 0.11), r.randf()), 0.12, 8)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var angolo: Vector2 = c + h * Vector2(sx, sz)
				if area.has_point(angolo):
					_lanterna(o, angolo, lamps)


static func _lanterna(o: W3DBuilder, q: Vector2, lamps: Array) -> void:
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(q.x, -0.4, q.y)), 0.11, 0.07, 2.0, 5, Color(0.12, 0.09, 0.06), 0.1)
	o.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 1.75, q.y)), Vector3(0.24, 0.3, 0.24), Color(0.7, 1.0, 0.55, 0.15), 0.0, 8)
	lamps.append(Vector4(q.x, 1.8, q.y, 0.8))
