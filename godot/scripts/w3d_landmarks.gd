class_name W3DLandmarks
extends RefCounted
## Un solo mondo. Quello che il giocatore vede e quello che la logica considera occupato coincidono:
##  - le strutture composte dalla logica (luoghi, rovine, accampamenti, cimiteri, edifici) le disegna il 3D, con le
##    stesse celle, collisioni e porte; gli oggetti del motore 3D che vi si sovrappongono si spostano o spariscono;
##  - nel villaggio e sulla collina della prigione, e per gli oggetti sparsi a caso, comanda il 3D: della logica non si
##    disegna nulla e il suo ingombro resta solo dove in 3D c'e' davvero un ostacolo ("fantasmi");
##  - in ogni caso le collisioni 3D vengono segnate anche nella logica.

## edifici della mappa che hanno una porta (le case del villaggio ricevono la loro dal 3D)
const DOORED := ["roof_", "chapel_top", "mausoleum_top", "tower_top", "smithy_top", "archive_top", "sanatorium_top"]
## sul terreno ci si passa sopra: niente collisione
const FLAT := ["bone_", "pond_", "circle_top", "rug_top", "log_top", "stump_top", "grave_mound"]

const STONE := Color(0.29, 0.28, 0.31)
const DARK := Color(0.02, 0.015, 0.025)
const IRON := Color(0.11, 0.11, 0.13)
const SLATE := Color(0.14, 0.15, 0.19)


## area in cui il motore 3D non mette nulla di suo: il recinto del cimitero e la cattedrale con il suo sagrato
static func reserved_for_map(m, cell: Vector2i, margin := 0) -> bool:
	var yard := Rect2i((m.SEEDS[1] as Vector2i) + Vector2i(-10, -8), Vector2i(21, 20))
	return yard.grow(margin).has_point(cell) or (m.cathedral_rect() as Rect2i).grow(2 + margin).has_point(cell) or (m.rito_rect() as Rect2i).grow(2 + margin).has_point(cell) or (m.torre_rect() as Rect2i).grow(2 + margin).has_point(cell)


## zone dove l'aspetto e' quello del motore 3D: il villaggio (cinta di 28x22 celle) e la collina dell'uscita
static func keeps_3d_look(m, cell: Vector2i) -> bool:
	var d: Vector2i = cell - (m.SEEDS[0] as Vector2i)
	if absi(d.x) <= W3DSkin.VILLAGE_KEEP.x and absi(d.y) <= W3DSkin.VILLAGE_KEEP.y:
		return true
	return Vector2(cell - (m.ENTR["d0"] as Vector2i)).length() < W3DSkin.EXIT_KEEP


## che genere di bersaglio e' un oggetto della mappa ("" = non e' un pezzo: case, cappelle e mausolei hanno la loro
## distruzione con le macerie, le cose piatte sul terreno non si distruggono)
const PIECE_KINDS := [["fence_", "fence"], ["top_dead", "tree"], ["top_sick", "tree"], ["tbig_", "tree"], ["lamp_top", "lamp"],
	["barrel_top", "barrel"], ["crate_top", "crate"], ["hay_top", "hay"], ["woodpile", "woodpile"], ["cart_top", "cart"],
	["bush_", "bush"], ["log_top", "log"], ["grave_", "grave"], ["boulder", "rock"], ["mossy_rock", "rock"], ["well_top", "well"],
	["gibbet", "gallows"], ["cathedral_top", "cathedral"], ["ritual_top", ""], ["belltower_top", ""]]


static func piece_kind(name: String) -> String:
	if _starts(name, ["roof_", "chapel_top", "mausoleum_top"]):
		return ""
	for row in PIECE_KINDS:
		if name.begins_with(row[0]):
			return row[1]
	if name == "tree":
		return "tree"
	return "" if _starts(name, FLAT) else "thing"


static func _starts(name: String, prefixes: Array) -> bool:
	for prefix: String in prefixes:
		if name.begins_with(prefix):
			return true
	return false


## le vie principali restano libere da tutto l'arredo (dove una attraversa un recinto resta un varco); gli edifici restano


static func would_block_road(m, name: String, cell: Vector2i, footprint: Vector2i) -> bool:
	if m.placing_scatter or keeps_3d_look(m, cell) or _starts(name, DOORED) or name.begins_with("cathedral_top") or name.begins_with("ritual_top") or name.begins_with("belltower_top"):
		return false
	# tombe, massi e alberi in 3D sporgono dalla propria cella; i muretti no. Le cancellate lasciano un varco piu' largo:
	# a filo della carreggiata i paletti ci finivano dentro
	var reach := 0 if name.begins_with("wall_") else 1
	for y in range(cell.y - reach, cell.y + footprint.y + reach):
		for x in range(cell.x - reach, cell.x + footprint.x + reach):
			var q := Vector2i(x, y)
			if m.inb(q) and m.road[m.idx(q)] == 1 and not m.road_keep.has(q) and m.on_main_road(q):
				return true
	return false


## annota un oggetto che la logica sta piazzando nel mondo aperto
static func record(m, name: String, cell: Vector2i, footprint: Vector2i) -> void:
	var ghost: bool = m.placing_scatter or keeps_3d_look(m, cell)
	m.landmarks.append({"n": name, "c": cell, "f": footprint, "ghost": ghost})
	if ghost:
		return
	for y in footprint.y:
		for x in footprint.x:
			m.landmark_cells[cell + Vector2i(x, y)] = true
	if _starts(name, DOORED):
		m.register_door(name, cell, footprint, true)
		m.map_doors.append(m.doors.back())


## righe dei muri laterali in cui passa una via principale: li' si aprono i portali del transetto.
## Restituisce due insiemi (muro ovest, muro est) di righe relative all'ingombro.
static func transept_rows(m, cell: Vector2i, footprint: Vector2i) -> Array:
	var out: Array = [{}, {}]
	for side in 2:
		var x := 0 if side == 0 else footprint.x - 1
		for y in range(-1, footprint.y - 4):
			if m.on_main_road(cell + Vector2i(x, y)):
				for dy in range(-1, 2):
					if y + dy >= 1:
						out[side][y + dy] = true
	return out


## la cattedrale e' una rovina in cui si entra: nella logica restano occupati i muri e le colonne, come nel 3D
static func cathedral_cells(cell: Vector2i, footprint: Vector2i, openings: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var w := footprint.x
	var h := footprint.y
	for y in h:
		for x in w:
			var side: bool = (x == 0 and not openings[0].has(y)) or (x == w - 1 and not openings[1].has(y))
			var apse := y == 0
			var facade := y == h - 1 and absi(x - w / 2) > 1          # il portale resta aperto
			var tower := y >= h - 4 and (x <= 2 or x >= w - 3)
			var column := (x == 3 or x == w - 4) and y >= 4 and y <= h - 7 and (y - 4) % 3 == 0
			if side or apse or facade or tower or column:
				out.append(cell + Vector2i(x, y))
	return out


## centro dell'ingombro in coordinate del motore 3D: decide in quale blocco 3D viene costruito
static func anchor(entry: Dictionary, world_off: Vector2) -> Vector2:
	return Vector2(entry["c"]) + Vector2(entry["f"]) * 0.5 - world_off


static func build(sk, entry: Dictionary, o: W3DBuilder, cols: Array, lamps: Array) -> void:
	var name := str(entry["n"])
	var cell: Vector2i = entry["c"]
	var foot: Vector2i = entry["f"]
	var p := anchor(entry, sk.world_off)
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(cell.x, cell.y, foot.x * 31 + foot.y))
	o.rn.seed = r.seed + 1
	if name.begins_with("belltower_top"):
		_torre(o, Vector2(cell) - sk.world_off, cols, lamps)
	elif name.begins_with("ritual_top"):
		_rito(o, Vector2(cell) - sk.world_off + Vector2(sk.gm.RITO_CIMA), cols, lamps)
	elif name.begins_with("cathedral_top"):
		_cathedral(o, Vector2(cell) - sk.world_off, Vector2(foot), transept_rows(sk.gm, cell, foot), r, cols, lamps)
	elif name.begins_with("chapel_top"):
		# la facciata cade sul lato sud dell'ingombro, dove si trova la porta; il campanile sta a nord
		sk._chapel(o, p + Vector2(0.0, foot.y * 0.5 - 4.4), 0.0, r, cols, lamps)
	elif name.begins_with("mausoleum_top"):
		_scaled(sk, o, "mausoleum", p + Vector2(0.0, -0.4), Vector2(0.7, 0.7), 0.0, r, cols, lamps)
	elif name.begins_with("roof_"):
		# casa del motore con la porta a sud, adattata all'ingombro in larghezza e profondita' separatamente: non deve
		# sporgere, altrimenti copre la porta propria o quella della casa accanto
		_scaled(sk, o, "house", p + Vector2(0.0, -0.15), Vector2(foot.x, foot.y - 0.3), -PI * 0.5, r, cols, lamps)
	elif name.begins_with("grave_mound"):
		sk._bone(o, Vector3(p.x, 0.05, p.y))
		for i in 5:
			o.rock(Vector3(p.x + r.randf_range(-0.25, 0.25), 0.08, p.y + (i - 2) * 0.28), Vector3(0.55, 0.22, 0.34), Color(0.16, 0.12, 0.1), 0.16, 0.4, r.randf() * TAU)
	elif name.begins_with("grave_"):
		sk._grave_item(o, p + Vector2(r.randf_range(-0.12, 0.12), r.randf_range(-0.2, 0.2)), r, cols, lamps)
	elif name.begins_with("fence_"):
		_railing(o, p, name.begins_with("fence_h"), name.contains("iron"), r, cols)
	elif name.begins_with("top_dead") or name.begins_with("top_sick") or name.begins_with("tbig_") or name == "tree":
		sk._dead_tree(o, p, r, cols)
	elif name.begins_with("lamp_top"):
		sk._ed_make("lamp", o, p, 0.0, r, cols, lamps)
	elif name.begins_with("barrel_top"):
		sk._barrel(o, p, r, cols)
	elif name.begins_with("crate_top"):
		sk._crate(o, p, r, cols)
	elif name.begins_with("hay_top"):
		sk._hay(o, p, r, cols)
	elif name.begins_with("woodpile"):
		sk._woodpile(o, p, r.randf_range(-0.3, 0.3), r, cols)
	elif name.begins_with("cart_top"):
		sk._cart(o, p, r.randf() * TAU, r, cols)
	elif name.begins_with("well_top"):
		sk._well(o, p, r, cols)
	elif name.begins_with("gibbet"):
		sk._gallows(o, p, r, cols)
	elif name.begins_with("bush_"):
		sk._bush(o, p, r, cols)
	elif name.begins_with("log_top"):
		sk._fallen_log(o, p, r)
	elif name.begins_with("boulder") or name.begins_with("mossy_rock"):
		var s := 0.42 * maxf(foot.x, foot.y)
		var tone := STONE if name.begins_with("boulder") else Color(0.2, 0.28, 0.2)
		if RovineVere.nuova:
			RovineVere.masso(o, p, s, r, name)
			cols.append(["c", p, s * 0.85])
			return
		o.rock(Vector3(p.x, s * 0.55, p.y), Vector3(s * 1.9, s * 1.25, s * 1.7), tone * r.randf_range(0.75, 1.1), 0.18, 0.45, r.randf() * TAU)
		cols.append(["c", p, s * 0.85])
	elif name.begins_with("skullpile"):
		for i in r.randi_range(7, 11):
			sk._bone(o, Vector3(p.x + r.randf_range(-0.55, 0.55), 0.08 + r.randf() * 0.2, p.y + r.randf_range(-0.55, 0.55)))
		o.rock(Vector3(p.x, 0.22, p.y), Vector3(0.45, 0.38, 0.4), Color(0.6, 0.57, 0.48), 0.1, 0.25, r.randf() * TAU)
		cols.append(["c", p, 0.4])
	elif W3DMapProps.build(name, o, p, Vector2(foot), r, cols, lamps):
		pass
	else:
		_generic(sk, name, o, p, foot, r, cols)
	o.mat = W3DBuilder.M_NONE      # un materiale dimenticato non passa all'oggetto dopo
	o.grain = Vector3.ZERO


## oggetti con la sola versione "a oggetti": si usa la loro geometria 3D, dimensionata sull'ingombro
static func _generic(sk, name: String, o: W3DBuilder, p: Vector2, foot: Vector2i, r: RandomNumberGenerator, cols: Array) -> void:
	var t: Texture2D = Game.tex(name)
	var tw := float(t.get_width()) / 16.0
	var th := float(t.get_height()) / 16.0
	if "--generici" in OS.get_cmdline_user_args():
		print("GENERICO ", name)
	if RovineVere.build(name, o, p, tw, th, r):
		if not _starts(name, FLAT):
			cols.append(["b", p, Vector2(foot) * 0.42, 0.0])
		return
	var key := "map:" + name
	if not sk.map_mesh_cache.has(key):
		var mesh: ArrayMesh = sk._base_prop(name, tw, th, hash(name))
		if mesh == null and W3DProps.ok(name):
			mesh = W3DProps.build(name, tw, th, Color(0.4, 0.37, 0.34), hash(name))
		sk.map_mesh_cache[key] = mesh.surface_get_arrays(0) if mesh != null and mesh.get_surface_count() > 0 else []
	var arrays: Array = sk.map_mesh_cache[key]
	if arrays.is_empty():      # nessun modello: un cumulo di macerie grande quanto l'ingombro
		for i in 3 + foot.x * foot.y:
			var q := p + Vector2(r.randf_range(-0.4, 0.4) * foot.x, r.randf_range(-0.4, 0.4) * foot.y)
			var s := r.randf_range(0.25, 0.6)
			o.rock(Vector3(q.x, s * 0.4, q.y), Vector3(s * 1.4, s, s * 1.2), STONE * r.randf_range(0.6, 1.0), 0.16, 0.4, r.randf() * TAU)
	else:
		var at := Vector3(p.x, 0.0, p.y)
		var at0 := o.v.size()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			o.v.append(at + v)
		o.c.append_array(arrays[Mesh.ARRAY_COLOR])
		if arrays[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array:      # i materiali del modello, se ne ha
			var part := W3DBuilder.new()
			part.v = arrays[Mesh.ARRAY_VERTEX]
			part.mt = arrays[Mesh.ARRAY_CUSTOM0]
			part.tagged = true
			o.take_mats(part, at0)
	if not _starts(name, FLAT):
		cols.append(["b", p, Vector2(foot) * 0.42, 0.0])


## casa e mausoleo del motore sono piu' grandi degli ingombri della mappa: si costruiscono a parte e si rimpiccioliscono.
## La casa si costruisce spoglia (senza recinto e cataste, che uscirebbero dall'ingombro) e senza la sua porta: la porta
## e' quella registrata dalla mappa.
## Per la casa "size" e' l'ingombro da riempire (in celle); per il mausoleo e' il fattore di riduzione.
static func _scaled(sk, o: W3DBuilder, kind: String, p: Vector2, size: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var part := W3DBuilder.new()
	part.rn = o.rn
	part.sat = o.sat
	part.con = o.con
	part.gain = o.gain
	part.auto_mat = o.auto_mat
	var own_cols: Array = []
	var own_lamps: Array = []
	if kind == "house":
		var doors_before: Dictionary = sk.house_doors.duplicate()
		sk.plain_house = true
		sk.plain_size = size
		sk._house(part, p, yaw, r, own_cols, own_lamps)
		sk.plain_house = false
		sk.house_doors = doors_before
	else:
		sk._mausoleum(part, p, yaw, r, own_cols, own_lamps)
	var k := Vector3(size.x, 0.0, size.y)
	if kind == "house" and not own_cols.is_empty():
		# il corpo della casa e' l'ultimo collisore; con la porta a sud la sua x locale corre lungo la profondita'
		var half: Vector2 = own_cols[own_cols.size() - 1][2]
		k = Vector3(size.x * 0.5 / half.y, 0.0, size.y * 0.5 / half.x)
	k.y = clampf(sqrt(k.x * k.z), 0.6, 1.15)
	var centre := Vector3(p.x, 0.0, p.y)
	var at0 := o.v.size()
	for v in part.v:
		o.v.append(centre + (v - centre) * k)
	o.c.append_array(part.c)
	o.take_mats(part, at0)
	var turned := absf(sin(yaw)) > 0.7      # a 90 gradi gli assi locali dei collisori sono scambiati
	for cl: Array in own_cols:
		var at: Vector2 = p + ((cl[1] as Vector2) - p) * Vector2(k.x, k.z)
		if cl[0] == "c":
			cols.append(["c", at, float(cl[2]) * minf(k.x, k.z)])
		else:
			var scale := Vector2(k.z, k.x) if turned else Vector2(k.x, k.z)
			cols.append(["b", at, (cl[2] as Vector2) * scale, cl[3]])
	for l: Vector4 in own_lamps:
		var at3 := centre + (Vector3(l.x, l.y, l.z) - centre) * k
		lamps.append(Vector4(at3.x, at3.y, at3.z, l.w))


## una cella di cancellata: pali con punte, due correnti e sbarre, qualcuna storta o mancante
static func _railing(o: W3DBuilder, p: Vector2, horizontal: bool, iron: bool, r: RandomNumberGenerator, cols: Array) -> void:
	var along := Vector3(1, 0, 0) if horizontal else Vector3(0, 0, 1)
	var basis := Basis.IDENTITY if horizontal else Basis(Vector3.UP, PI * 0.5)
	var centre := Vector3(p.x, 0.0, p.y)
	var tone: Color = (IRON if iron else Color(0.23, 0.15, 0.09)) * r.randf_range(0.85, 1.2)
	var post := centre - along * 0.5
	o.box(Transform3D(basis, post + Vector3(0, 0.62, 0)), Vector3(0.18, 1.24, 0.18), tone * 1.25, 0.1, 8)
	o.cyl(Transform3D(Basis(Vector3.UP, PI * 0.25), post + Vector3(0, 1.24, 0)), 0.13, 0.0, 0.26, 4, tone * 1.5, 0.1, false)
	for rail_y in [0.34, 0.9]:
		o.box(Transform3D(basis, centre + Vector3(0, rail_y, 0)), Vector3(1.04, 0.09, 0.08), tone, 0.1, 8)
	for i in 3:
		if r.randf() < 0.1:
			continue
		var lean := Basis(Vector3.FORWARD, r.randf_range(-0.22, 0.22)) if r.randf() < 0.18 else Basis.IDENTITY
		var base := centre + along * (-0.26 + 0.3 * i)
		var top := r.randf_range(1.02, 1.14)
		o.box(Transform3D(basis * lean, base + Vector3(0, top * 0.5, 0)), Vector3(0.07, top, 0.07), tone, 0.1, 8)
		o.cyl(Transform3D(basis * lean, base + Vector3(0, top, 0)), 0.07, 0.0, 0.18, 4, tone * 1.7, 0.1, false)
	cols.append(["b", p, Vector2(0.5, 0.16) if horizontal else Vector2(0.16, 0.5), 0.0])


## IL CAMPANILE ALTO e' la torre della scalata (scenes/torre/scenario.tscn: muri a blocchi e passerelle), a meta' misura: sta
## esatta nell'ingombro 9x9. Si modifica quella scena in Godot e cambia anche questa. La cima non si vede mai: si perde
## nella foschia (la vetta dello scontro con Gigowatt e' una scena a parte)
const TORRE_SCENA := "res://scenes/torre/scenario.tscn"
const TORRE_SCALA := 0.5
const TORRE_TAGLIO := 70.0      # unita' della scena: i pezzi piu' in alto non si vedono e non si caricano

static var _torre_dati: Dictionary = {}
const CAMPANILE_NUOVO := "res://scenes/oggetti_nuovi/campanile_alto/campanile_alto_1.tscn"      # portale e sculture della grafica nuova


## la scena, se OggettiScene.prepara l'ha gia' fatta leggere in sottofondo si prende quella
static func _letta(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(path) as PackedScene
	return load(path) as PackedScene


## i triangoli di muri e passerelle, nelle misure del mondo e gia' con la foschia in alto. Sono centinaia di migliaia di vertici:
## ricalcolarli a ogni blocco fermava il gioco piu' di un secondo quando ci si avvicinava alla torre. Si preparano una volta
## sola, i conti su un altro thread (prepara), e chi arriva prima aspetta
static var _torre_lavoro := -1


static func _torre_pezzi() -> Dictionary:
	if _torre_dati.is_empty():
		_torre_leggi()
	if _torre_lavoro >= 0:
		WorkerThreadPool.wait_for_task_completion(_torre_lavoro)
		_torre_lavoro = -1
	return _torre_dati


static func _torre_leggi() -> void:
	var sc := (_letta(TORRE_SCENA) as PackedScene).instantiate()
	var pezzi: Array = []      # [trasformazione, array della superficie]
	for gruppo: String in ["Muri", "Passerelle"]:
		var g := sc.get_node_or_null(gruppo) as Node3D
		if g == null:
			continue
		for n in g.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var xf := mi.transform
			var p := mi.get_parent()
			while p != sc:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			if (xf * mi.mesh.get_aabb()).position.y > TORRE_TAGLIO:
				continue
			for surf in mi.mesh.get_surface_count():
				pezzi.append([xf, mi.mesh.surface_get_arrays(surf)])
	sc.free()
	_torre_dati = {"v": PackedVector3Array(), "c": PackedColorArray()}
	_torre_lavoro = WorkerThreadPool.add_task(_torre_conti.bind(pezzi))


static func _torre_conti(pezzi: Array) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for r: Array in pezzi:
		var xf: Transform3D = r[0]
		var a: Array = r[1]
		var pv: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var pc: PackedColorArray = a[Mesh.ARRAY_COLOR]
		if a[Mesh.ARRAY_INDEX] == null or (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			v.append_array(pv)
			c.append_array(pc)
		else:
			for i: int in a[Mesh.ARRAY_INDEX]:
				v.append(pv[i])
				c.append(pc[i])
	var nebbia := Color(0.09, 0.1, 0.15)
	v = Transform3D(Basis.from_scale(Vector3.ONE * TORRE_SCALA), Vector3.ZERO) * v
	for i in v.size():
		var y := v[i].y
		if y > 12.0:
			var col := c[i].lerp(nebbia, smoothstep(12.0, 34.0, y))
			col.a = 1.0
			c[i] = col
		elif c[i].a != 1.0:
			c[i] = Color(c[i], 1.0)
	_torre_dati["v"] = v
	_torre_dati["c"] = c
	# la grafica nuova: stessi blocchi, pietra coi suoi segni e legno con la vena; l'arancio delle passerelle diventa legno vecchio
	var cn := c.duplicate()
	var mt := PackedFloat32Array()
	mt.resize(v.size() * 4)
	for i in range(0, v.size(), 3):
		var q := c[i]
		var l := q.r * 0.3 + q.g * 0.59 + q.b * 0.11
		if q.r > q.b * 1.5 and q.r > q.g * 1.15:
			var g := VesteNuova._verso(v[i], v[i + 1], v[i + 2])
			for k in range(i, i + 3):
				cn[k] = Color(l * 1.05, l * 0.82, l * 0.62, q.a)
				mt[k * 4] = g.x
				mt[k * 4 + 1] = g.y
				mt[k * 4 + 2] = g.z
				mt[k * 4 + 3] = 10.0
		elif q.g < q.r * 1.12:
			for k in range(i, i + 3):
				mt[k * 4 + 3] = 15.0
	_torre_dati["cn"] = cn
	_torre_dati["mt"] = mt


static func _torre(o: W3DBuilder, origin: Vector2, cols: Array, lamps: Array) -> void:
	var cx := origin.x + 4.5
	var cz := origin.y + 4.5
	var d := _torre_pezzi()
	var pv: PackedVector3Array = d["v"]
	var pc: PackedColorArray = d["cn"] if RovineVere.nuova else d["c"]
	var n0 := o.v.size()
	o.mats()
	o.tagged = true
	o.v.append_array(Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz)) * pv)
	o.c.append_array(pc)
	var zeri := PackedFloat32Array()      # nessun materiale dipinto: i blocchi sono gia' modellati, come nella scalata
	zeri.resize(pv.size() * 4)
	o.mt.resize(n0 * 4)
	o.mt.append_array(d["mt"] if RovineVere.nuova else zeri)
	var piede: Dictionary = OggettiScene._nuovi.get(CAMPANILE_NUOVO, {}) if RovineVere.nuova else {}
	if not piede.is_empty():
		OggettiScene._aggiungi(o, piede, Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz)), [], [])
	# la porta a sud: il vano nero fra due stipiti e un architrave
	o.mat = W3DBuilder.M_STONE
	var z := cz + 4.45
	for sx: float in ([-1.0, 1.0] if piede.is_empty() else []):
		o.box(Transform3D(Basis.IDENTITY, Vector3(cx + sx * 1.1, 1.6, z)), Vector3(0.45, 3.2, 0.5), STONE * 0.75, 0.06, 8)
	if piede.is_empty():
		o.box(Transform3D(Basis.IDENTITY, Vector3(cx, 3.35, z)), Vector3(2.65, 0.4, 0.55), STONE * 0.75, 0.06, 8)
	o.mat = W3DBuilder.M_NONE
	if piede.is_empty():
		o.box(Transform3D(Basis.IDENTITY, Vector3(cx, 1.57, z - 0.05)), Vector3(1.8, 3.15, 0.3), Color(0.02, 0.015, 0.025), 0.0, 8)
	lamps.append(Vector4(cx - 2.2, 2.8, cz + 5.0, 0.8))
	lamps.append(Vector4(cx + 2.2, 2.8, cz + 5.0, 0.8))
	cols.append(["b", Vector2(cx, cz), Vector2(4.4, 4.4), 0.0])


## i muri della collina del rito, in unita' relative alla cima (x, z; larghezza, lunghezza): la collina si sale solo per la scalinata
## (x da -1.7 a 2.3, z da 4 a 20) fino alla piazzola dell'altare (x da -3 a 2, z da -1.9 a 4); dolmen e lati sono solidi
const RITO_MURI: Array[Rect2] = [Rect2(-8.0, -8.0, 16.0, 6.1), Rect2(-8.0, -1.9, 5.0, 5.9), Rect2(-8.0, 4.0, 6.3, 3.6),
	Rect2(-3.4, 7.6, 1.7, 12.9), Rect2(2.0, -1.9, 6.0, 5.9), Rect2(2.3, 4.0, 5.7, 3.6), Rect2(2.3, 7.6, 1.7, 12.9),
	Rect2(-1.7, -1.9, 3.7, 2.8)]


const RITO_CIMA_Y := 4.97      # dove la scena posa la cima della collina


## la quota di chi cammina sulla collina del rito (dx, dz dalla cima), SOPRA il terreno su cui e' posata (elev_at li somma): la scalinata e' quella della scena (gradini da 0.14 ogni
## 0.5 fra z=4 e z=20, W3DRitual.stair_y), poi la piazzola. Deve combaciare coi gradini: se e' piu' bassa l'eroe affonda nella pietra
static func rito_quota(dx: float, dz: float) -> float:
	if dx < -3.2 or dx > 2.5 or dz < -2.2 or dz > 20.6:
		return -1000.0
	if dz < 4.0:
		return RITO_CIMA_Y + 0.05      # la piazzola
	if dz > 20.0:
		return 0.0      # il piede della scalinata: il primo gradino sta 0.35 sopra il suolo
	return RITO_CIMA_Y + W3DRitual.stair_y(dz) + 0.01


static var _rito_dati: Dictionary = {}


## IL LUOGO DEL RITO nel mondo: la stessa scena della cutscene (scenes/rituale/scenario.tscn) senza cielo, orizzonte e
## boschetti. La base della collina sta alla quota del suolo (la valle e' 5 sotto la cima)
static func _rito_pezzi() -> void:
	if _rito_dati.is_empty():
		var sc := (_letta("res://scenes/rituale/scenario.tscn") as PackedScene).instantiate()
		for nome: String in ["Cielo", "Paesaggio", "Boschi"]:
			if sc.has_node(nome):
				sc.get_node(nome).free()
		_rito_dati = OggettiScene.appiattisci(sc)
		_rito_nuovo(sc)
		sc.free()
		var cc: PackedColorArray = _rito_dati["c"]
		for i in cc.size():
			cc[i] = Color(cc[i].r * 0.8, cc[i].g * 0.82, cc[i].b * 0.88, cc[i].a)
		_rito_dati["c"] = cc


## lo stesso luogo per la grafica nuova: il terreno lo rifa' RocceNuove.collina, il resto della scena e' quello
static var _rito_nuovi: Dictionary = {}


static func _rito_nuovo(sc: Node) -> void:
	var libero := PackedVector2Array()
	for g: String in ["Lapidi", "Obelischi", "Albero", "Sterpi"]:
		if sc.has_node(g):
			for n in sc.get_node(g).get_children():
				if n is Node3D:
					libero.append(Vector2((n as Node3D).position.x, (n as Node3D).position.z))
	var terra: PackedVector3Array = OggettiScene.appiattisci(sc.get_node("Terra"))["v"]
	sc.get_node("Terra").free()
	var og := RocceNuove.rito(sc, ["Lapidi", "Obelischi", "Albero", "Sterpi"], 0.5)      # nel mondo si vede dall'alto: rete piu' larga
	_rito_nuovi = OggettiScene.appiattisci(sc)
	var cc: PackedColorArray = _rito_nuovi["c"]
	for i in cc.size():      # pietra grigia, non blu
		var l := cc[i].r * 0.3 + cc[i].g * 0.59 + cc[i].b * 0.11
		cc[i] = Color(lerpf(cc[i].r, l * 1.02, 0.7) * 0.8, lerpf(cc[i].g, l, 0.7) * 0.8, lerpf(cc[i].b, l * 1.02, 0.7) * 0.8, cc[i].a)
	var b := RocceNuove.collina(terra, libero)
	var vv: PackedVector3Array = _rito_nuovi["v"]
	var mm: PackedFloat32Array = _rito_nuovi["mt"]
	for q: W3DBuilder in [b, og]:
		vv.append_array(q.v)
		cc.append_array(q.c)
		mm.append_array(q.mt)
	_rito_nuovi["v"] = vv
	_rito_nuovi["c"] = cc
	_rito_nuovi["mt"] = mm


## i due luoghi piu' pesanti si leggono durante il caricamento, non quando il giocatore ci arriva vicino
static func prepara() -> void:
	if _torre_dati.is_empty():
		_torre_leggi()
	_rito_pezzi()


static func _rito(o: W3DBuilder, cima: Vector2, cols: Array, lamps: Array) -> void:
	_rito_pezzi()
	OggettiScene._aggiungi(o, _rito_nuovi if RovineVere.nuova else _rito_dati, Transform3D(Basis.IDENTITY, Vector3(cima.x, RITO_CIMA_Y, cima.y)), cols, lamps)
	for muro: Rect2 in RITO_MURI:      # la collina non si attraversa, tranne per la scalinata
		cols.append(["b", cima + muro.get_center(), muro.size * 0.5, 0.0])


## cattedrale in rovina sull'ingombro della mappa: navata a cielo aperto, contrafforti, finestre ogivali, colonne,
## abside, due torri di altezza diversa e il portale a sud davanti all'ingresso del campanile
## LA CATTEDRALE (5 dic) e' una scena di Godot fatta su misura per il suo ingombro (lo decide la logica, una per mondo):
## scenes/oggetti/cattedrale/cattedrale_<larghezza>x<profondita'>_<aperture>.tscn, coi pezzi come nodi (facciata, torri,
## rosone, colonne, altare...). La scrive il gioco cuocendo (--cuoci) la prima volta; le collisioni stanno nella meta
## "cols" e coincidono con le celle della logica (cathedral_cells): spostando i muri in Godot restano dove sono.
static func _cathedral(o: W3DBuilder, origin: Vector2, size: Vector2, openings: Array, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var path := cattedrale_file(size, openings)
	if not ResourceLoader.exists(path) and _cuoci_cattedrali:
		var b := W3DBuilder.new()
		b.parti_on = true
		OggettiScene.costruttore_mondo(b)
		b.rn.seed = r.seed
		var rr := RandomNumberGenerator.new()
		rr.state = r.state
		var c2: Array = []
		var l2: Array = []
		_cathedral_codice(b, Vector2.ZERO, size, openings, rr, c2, l2)
		var root := OggettiScene.scena_da(b, "cattedrale", c2, l2)
		root.set_meta("ingombro", size)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var ps := PackedScene.new()
		if ps.pack(root) == OK:
			ResourceSaver.save(ps, ProjectSettings.globalize_path(path))
		root.free()
	var d := OggettiScene.dati_file(path) if ResourceLoader.exists(path) else {}
	if d.is_empty():
		_cathedral_codice(o, origin, size, openings, r, cols, lamps)
		return
	var scarto := W3DBuilder.new()          # il codice a vuoto: consuma gli stessi numeri a caso
	scarto.rn = o.rn
	_cathedral_codice(scarto, origin, size, openings, r, [], [])
	OggettiScene._aggiungi(o, d, Transform3D(Basis.IDENTITY, Vector3(origin.x, 0.0, origin.y)), cols, lamps)


static var _cuoci_cattedrali := OS.get_cmdline_user_args().has("--cuoci")


static func cattedrale_file(size: Vector2, openings: Array) -> String:
	var aperture := []
	for side in openings:
		aperture.append((side as Dictionary).keys())
	return "res://scenes/oggetti/cattedrale/cattedrale_%dx%d_%d.tscn" % [roundi(size.x), roundi(size.y), absi(hash(str(aperture))) % 100000]


static func _cathedral_codice(o: W3DBuilder, origin: Vector2, size: Vector2, openings: Array, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var w := size.x
	var h := size.y
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(origin.x + x, y, origin.y + z)
	o.parte("pavimento")
	# pavimento di lastre sconnesse
	for zi in int(h) - 1:
		for xi in int(w) - 1:
			if r.randf() < 0.86:
				o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), at.call(xi + 1.0, 0.03, zi + 1.0)),
					Vector3(0.92, 0.07, 0.92), STONE * r.randf_range(0.42, 0.66), 0.1, 8)
	o.parte("muri")
	# muri laterali e abside: blocchi di pietra a corsi, con altezze spezzate
	for side_x in [0.5, w - 0.5]:
		o.parte("muri")
		var gap: Dictionary = openings[0 if side_x < 1.0 else 1]
		var row := 0
		while row < int(h) - 4:
			if gap.has(row):
				row += 1
				continue
			var span := 1 if (gap.has(row + 1) or row + 1 >= int(h) - 4) else 2
			var high := r.randf_range(3.0, 6.4) if r.randf() < 0.34 else r.randf_range(5.8, 7.0)
			_masonry(o, at.call(side_x, 0.0, row + span * 0.5), Vector2(0.82, span), high, r)
			row += span
		if not gap.is_empty():
			var first: int = gap.keys().min()
			var last: int = gap.keys().max() + 1
			var middle := (first + last) * 0.5
			for jamb in [first - 0.2, last + 0.2]:
				_masonry(o, at.call(side_x, 0.0, jamb), Vector2(1.15, 0.5), 4.4, r)
			for sgn in [-1.0, 1.0]:      # arco a sesto acuto sopra il passaggio
				o.box(Transform3D(Basis(Vector3.RIGHT, -sgn * 0.62), at.call(side_x, 5.0, middle + sgn * (last - first) * 0.25)),
					Vector3(0.9, 0.46, (last - first) * 0.66), STONE * 1.14, 0.1, 0)
		o.parte("contrafforti")
		for i in 5:      # contrafforti esterni
			var bz := 2.0 + i * 3.1
			if gap.has(int(bz)) or gap.has(int(bz) - 1) or gap.has(int(bz) + 1):
				continue
			var out := -0.34 if side_x < 1.0 else 0.34
			for step in 3:
				o.box(Transform3D(Basis.IDENTITY, at.call(side_x + out * (1.9 - step * 0.45), 0.9 + step * 1.5, bz)),
					Vector3(0.72 - step * 0.12, 1.8, 0.66), STONE * (0.84 + step * 0.07), 0.12, 8)
		o.parte("finestre")
		for i in 4:      # finestre ogivali sulle due facce del muro
			var wz := 3.55 + i * 3.1
			if gap.has(int(wz)) or gap.has(int(wz) - 1) or gap.has(int(wz) + 1):
				continue
			for face in [-0.45, 0.45]:
				var lit := r.randf() < 0.45
				_lancet(o, at.call(side_x + face, 2.7, wz), Basis(Vector3.UP, PI * 0.5), 0.8, 2.2, lit)
				if lit and absf(face) > 0.0 and r.randf() < 0.4:
					lamps.append(Vector4(origin.x + side_x + face * 2.2, 2.4, origin.y + wz, 0.5))
	o.parte("abside")
	var x := 0.5
	while x < w - 0.5:
		var arch := 7.8 - absf(x + 0.65 - w * 0.5) * 0.42
		_masonry(o, at.call(x + 0.65, 0.0, 0.5), Vector2(1.3, 0.82), arch * r.randf_range(0.86, 1.0), r)
		x += 1.3
	for i in 3:
		_lancet(o, at.call(w * 0.5 + (i - 1) * 2.0, 4.0 - absf(i - 1) * 0.5, 0.96), Basis.IDENTITY, 0.9, 3.0 - absf(i - 1) * 0.6, i == 1)
	lamps.append(Vector4(origin.x + w * 0.5, 3.2, origin.y + 2.2, 0.9))
	o.parte("altare")
	# altare sotto l'abside
	o.box(Transform3D(Basis.IDENTITY, at.call(w * 0.5, 0.18, 2.3)), Vector3(4.2, 0.36, 2.0), STONE * 0.8, 0.12, 8)
	o.box(Transform3D(Basis.IDENTITY, at.call(w * 0.5, 0.78, 2.1)), Vector3(2.4, 0.84, 0.8), STONE * 1.15, 0.12, 8)
	for cx in [-0.85, 0.85]:
		o.box(Transform3D(Basis.IDENTITY, at.call(w * 0.5 + cx, 1.45, 2.1)), Vector3(0.1, 0.5, 0.1), Color(0.55, 0.5, 0.38), 0.1, 8)
		o.box(Transform3D(Basis.IDENTITY, at.call(w * 0.5 + cx, 1.78, 2.1)), Vector3(0.12, 0.17, 0.12), Color(1.0, 0.78, 0.42, 0.15), 0.0, 8)
	o.parte("colonne")
	# colonne della navata, alcune spezzate; stesse celle occupate nella logica
	for col_x in [3.5, w - 3.5]:
		var cy := 4
		while cy <= int(h) - 7:
			var broken := r.randf() < 0.34
			var high := r.randf_range(1.2, 2.6) if broken else 4.6
			o.cyl(Transform3D(Basis.IDENTITY, at.call(col_x, 0.0, cy + 0.5)), 0.55, 0.5, 0.35, 8, STONE * 0.78, 0.08)
			o.cyl(Transform3D(Basis.IDENTITY, at.call(col_x, 0.35, cy + 0.5)), 0.38, 0.33, high, 8, STONE * 1.08, 0.1)
			if broken:
				o.rock(at.call(col_x + r.randf_range(-0.6, 0.6), 0.25, cy + 1.4), Vector3(0.8, 0.45, 0.5), STONE, 0.15, 0.35, r.randf() * TAU)
			else:
				o.box(Transform3D(Basis.IDENTITY, at.call(col_x, high + 0.5, cy + 0.5)), Vector3(0.95, 0.3, 0.95), STONE * 0.9, 0.08, 8)
			cy += 3
	o.parte("facciata")
	# facciata: due torri, portale ad arco, rosone e frontone
	for t in 2:
		var tx := 1.55 if t == 0 else w - 1.55
		var th := 11.5 if t == 0 else 8.4        # la torre destra e' crollata a meta'
		var tz := h - 2.0
		_masonry(o, at.call(tx, 0.0, tz), Vector2(2.9, 3.8), th, r)
		for band in [th * 0.42, th * 0.74]:
			o.box(Transform3D(Basis.IDENTITY, at.call(tx, band, tz)), Vector3(3.15, 0.22, 4.05), STONE * 0.72, 0.1, 8)
		for level in [2.6, th * 0.58, th * 0.86]:
			_lancet(o, at.call(tx, level, h - 0.06), Basis.IDENTITY, 0.8, 1.7, level > 5.0 and t == 0)
		if t == 0:
			o.mat = W3DBuilder.M_TILE
			o.cyl(Transform3D(Basis(Vector3.UP, PI * 0.25), at.call(tx, th, tz)), 2.05, 0.0, 4.6, 4, SLATE * 1.15, 0.16, false)
			o.mat = W3DBuilder.M_NONE
			o.box(Transform3D(Basis.IDENTITY, at.call(tx, th + 5.0, tz)), Vector3(0.14, 1.0, 0.14), STONE * 1.3, 0.1, 8)
			o.box(Transform3D(Basis.IDENTITY, at.call(tx, th + 5.1, tz)), Vector3(0.62, 0.14, 0.14), STONE * 1.3, 0.1, 8)
		else:
			for i in 9:
				o.rock(at.call(tx + r.randf_range(-1.2, 1.2), th + r.randf_range(0.0, 0.5), tz + r.randf_range(-1.6, 1.6)),
					Vector3(0.7, r.randf_range(0.4, 1.3), 0.7), STONE * r.randf_range(0.75, 1.0), 0.2, 0.45, r.randf() * TAU)
	o.parte("fianchi del portale")
	# tratti di facciata ai lati del portale (aperto per tre celle al centro)
	var half := w * 0.5
	for sgn in [-1.0, 1.0]:
		var inner: float = half + sgn * 1.55
		var outer: float = 3.0 if sgn < 0.0 else w - 3.0
		_masonry(o, at.call((inner + outer) * 0.5, 0.0, h - 0.5), Vector2(absf(outer - inner), 0.82), 5.6, r)
		_lancet(o, at.call((inner + outer) * 0.5, 2.7, h - 0.06), Basis.IDENTITY, 0.75, 2.2, true)
		for k in 3:      # strombatura del portale
			o.box(Transform3D(Basis.IDENTITY, at.call(half + sgn * (1.62 + k * 0.16), 1.5 - k * 0.1, h - 0.1 + k * 0.1)),
				Vector3(0.18, 3.0 - k * 0.2, 0.2), STONE * (1.25 - k * 0.15), 0.08, 8)
	o.parte("arco e frontone")
	for sgn in [-1.0, 1.0]:      # arco a sesto acuto e frontone sopra il portale
		o.box(Transform3D(Basis(Vector3(0, 0, 1), sgn * 0.72), at.call(half + sgn * 0.85, 3.55, h - 0.35)), Vector3(0.42, 2.45, 0.8), STONE * 1.12, 0.1, 0)
		o.box(Transform3D(Basis(Vector3(0, 0, 1), sgn * 0.9), at.call(half + sgn * 1.65, 6.35, h - 0.5)), Vector3(0.4, 4.3, 0.7), STONE * 0.95, 0.1, 0)
	_masonry(o, at.call(half, 4.35, h - 0.55), Vector2(3.4, 0.7), 2.3, r)
	o.parte("rosone")
	for k in 12:      # rosone illuminato
		var a := TAU * k / 12.0
		o.box(Transform3D(Basis(Vector3(0, 0, 1), a), at.call(half + cos(a) * 0.92, 5.55 + sin(a) * 0.92, h - 0.12)), Vector3(0.2, 0.52, 0.16), STONE * 1.3, 0.08, 0)
		if k % 2 == 0:
			o.box(Transform3D(Basis(Vector3(0, 0, 1), a), at.call(half, 5.55, h - 0.14)), Vector3(1.75, 0.07, 0.07), STONE * 1.15, 0.08, 0)
	o.box(Transform3D(Basis(Vector3(0, 0, 1), PI * 0.25), at.call(half, 5.55, h - 0.22)), Vector3(1.15, 1.15, 0.08), Color(0.72, 0.45, 0.85, 0.2), 0.0, 8)
	lamps.append(Vector4(origin.x + half, 4.6, origin.y + h + 1.0, 0.8))
	o.parte("macerie")
	for i in 28:      # macerie
		var q := Vector2(r.randf_range(1.4, w - 1.4), r.randf_range(3.5, h - 5.0))
		if absf(q.x - 3.5) < 0.9 or absf(q.x - (w - 3.5)) < 0.9 or absf(q.x - half) < 1.2:
			continue
		var s := r.randf_range(0.18, 0.46)
		o.rock(at.call(q.x, s * 0.3, q.y), Vector3(s * 1.5, s * 0.75, s * 1.2), STONE * r.randf_range(0.6, 1.0), 0.18, 0.4, r.randf() * TAU)
	# collisioni: coincidono con le celle di cathedral_cells()
	var box := func(x0: float, z0: float, x1: float, z1: float) -> void:
		cols.append(["b", origin + Vector2(x0 + x1, z0 + z1) * 0.5, Vector2(x1 - x0, z1 - z0) * 0.5, 0.0])
	for side in 2:      # muri laterali, interrotti dai portali del transetto
		var x0 := 0.0 if side == 0 else w - 1.0
		var start := 0
		for row in int(h) + 1:
			if row == int(h) or openings[side].has(row):
				if row > start:
					box.call(x0, float(start), x0 + 1.0, float(row))
				start = row + 1
	box.call(0.0, 0.0, w, 1.0)
	box.call(0.0, h - 1.0, floorf(half) - 1.0, h)
	box.call(floorf(half) + 2.0, h - 1.0, w, h)
	box.call(0.0, h - 4.0, 3.0, h)
	box.call(w - 3.0, h - 4.0, w, h)
	for col_x in [3.5, w - 3.5]:
		var cz := 4
		while cz <= int(h) - 7:
			cols.append(["c", origin + Vector2(col_x, cz + 0.5), 0.45])
			cz += 3


## blocco di muratura a corsi sfalsati, con la malta scura nelle fughe; base al centro
static func _masonry(o: W3DBuilder, base: Vector3, foot: Vector2, high: float, r: RandomNumberGenerator) -> void:
	o.box(Transform3D(Basis.IDENTITY, base + Vector3(0, high * 0.5, 0)), Vector3(foot.x - 0.12, high, foot.y - 0.12), STONE * 0.42, 0.04, 8)
	var long_x := foot.x >= foot.y
	var length := foot.x if long_x else foot.y
	var y := 0.0
	var row := 0
	while y < high - 0.05:
		var rise := minf(0.72, high - y)
		var parts := maxi(1, roundi(length / 1.1)) + (row % 2)
		var step := length / parts
		for i in parts:
			var shift := -length * 0.5 + step * (i + 0.5)
			var size := Vector3(step - 0.07, rise - 0.07, foot.y) if long_x else Vector3(foot.x, rise - 0.07, step - 0.07)
			var offset := Vector3(shift, 0, 0) if long_x else Vector3(0, 0, shift)
			o.box(Transform3D(Basis.IDENTITY, base + offset + Vector3(0, y + rise * 0.5, 0)), size, STONE * r.randf_range(0.82, 1.18), 0.1, 8)
		y += rise
		row += 1


## finestra a sesto acuto: vano, vetro (acceso o spento), montante, punta e davanzale. basis volge la normale verso z
static func _lancet(o: W3DBuilder, centre: Vector3, basis: Basis, width: float, high: float, lit: bool) -> void:
	var glass: Color = Color(0.9, 0.72, 0.46, 0.2) if lit else Color(0.05, 0.06, 0.1)
	var tip := centre + Vector3(0, high * 0.5, 0)
	o.box(Transform3D(basis, centre), Vector3(width + 0.22, high, 0.12), DARK, 0.0, 8)
	o.box(Transform3D(basis * Basis(Vector3(0, 0, 1), PI * 0.25), tip), Vector3((width + 0.22) * 0.72, (width + 0.22) * 0.72, 0.11), DARK, 0.0, 8)
	o.box(Transform3D(basis, centre), Vector3(width - 0.12, high - 0.14, 0.15), glass, 0.0, 8)
	o.box(Transform3D(basis * Basis(Vector3(0, 0, 1), PI * 0.25), tip), Vector3(width * 0.58, width * 0.58, 0.14), glass, 0.0, 8)
	o.box(Transform3D(basis, centre), Vector3(0.08, high, 0.19), STONE * 1.2, 0.08, 8)
	o.box(Transform3D(basis, centre - Vector3(0, high * 0.5 + 0.08, 0)), Vector3(width + 0.42, 0.16, 0.26), STONE * 1.25, 0.08, 8)
