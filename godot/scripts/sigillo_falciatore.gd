class_name SealOne
extends RefCounted
## IL PRIMO SIGILLO DELL'ATTO III (STORIA.md; piano approvato l'11 dic). Due tappe di data/atti.json:
##  "visore"  : il buio del Sanatorio chiede occhi nuovi. Il Cronotone porta da solo una MASCHERA DA SUB (alla prima
##              evocazione della tappa), i CRISTALLI LUMINOSI stanno nelle cripte del cimitero, le LENTI nell'Archivio dei
##              Sigilli (palude, aperto per l'occasione); al falo', forgia -> ANACRONISMI: la maschera diventa il VISORE.
##  "furtivo" : notte senza luna attorno al Sanatorio di Vetro (furtivo.gd), si scavalca il cancello col rampino e dentro,
##              stanza per stanza, si leggono le cartelle. L'ultima manda dal Falciatore.
## I reperti sono oggetti raccolti passandoci sopra; si salvano in persist (le cartelle lette) e in player.mats.

const MASK := "maschera_sub"
const CRYSTALS := 3
const LENSES := 2
const VISOR_COST := {"cristallo": CRYSTALS, "lente": LENSES}
const VISOR := "visore"                     # persist: il visore e' fatto
const FILES_READ := "cartelle_lette"        # persist: indici delle cartelle lette
const ZONE := 40.0                          # celle attorno al Sanatorio in cui c'e' la notte delle ronde
const PICK := 1.1 * 16.0                    # quanto vicino si raccoglie un reperto
const FILES := [
	["UNA CARTELLA INGIALLITA", "PAZIENTE: UN OROLOGIAIO DI VESPRA. GIURA CHE UN APPARECCHIO GLI HA RESTITUITO TRE SECONDI. ORA LI CONTA, E NON SA A CHI RIDARLI."],
	["UNA CARTELLA INGIALLITA", "PAZIENTE: KURT, SPEZIALE DI VESPRA. TOSSE DI CENERE. DICE DI AVER VISTO UN UOMO CON UN APPARECCHIO CHE FERMA LA MORTE."],
	["L'ULTIMA CARTELLA", "NON E' UNA DIAGNOSI. E' FIRMATA DAL FALCIATORE: CHI PORTA L'APPARECCHIO VIENE DA ME, PRIMA O POI. UNO SOLO NON E' ANCORA VENUTO, E PORTA IL CAPPUCCIO. LA MIA CRIPTA E' SOTTO IL CIMITERO."],
]
const COLORS := {"cristallo": Color(0.45, 0.85, 1.0), "lente": Color(0.85, 0.9, 1.0), "cartella": Color(1.0, 0.9, 0.65)}

static var items: Array = []                # {kind, pos, i, node}
static var _area := "-"
static var _wait := -1.0                    # secondi prima di sistemare l'area appena costruita
static var _box_said := false
static var _hint_t := 4.0
const HINT_EVERY := 75.0                    # secondi fra due suggerimenti della prima persona


static func reset() -> void:
	_clear()
	_area = "-"
	_wait = -1.0


static func kind(m) -> String:
	return str(Campaign.step(m).get("tipo", ""))


static func has_visor(m) -> bool:
	return bool(m.persist.get(VISOR, false))


static func files_read(m) -> Array:
	return m.persist.get(FILES_READ, [])


## al Cronotone: nella tappa del visore, se la maschera non c'e' ancora, arriva lei (come sempre, senza sceglierla)
static func forced_roll(m, r: Dictionary) -> Dictionary:
	if kind(m) == "visore" and not has_visor(m) and int(Chrono.owned.get(MASK, 0)) <= 0:
		return {"cls": "junk", "id": MASK}
	return r


## alla forgia: la maschera diventa il visore
static func give_visor(m) -> bool:
	m.persist[VISOR] = true
	m.say("IL VISORE NOTTURNO E' PRONTO: AL BUIO SI ACCENDE DA SOLO")
	m.popup(m.player.position + Vector2(0, -30), "VISORE NOTTURNO", Color(0.55, 1.0, 0.5))
	return true


## le porte che la tappa apre: l'Archivio (per le lenti) e il Sanatorio (col rampino)
static func door_open(m, dest: String) -> bool:
	if dest.begins_with("int|archive") and kind(m) == "visore" and int(m.player.mats.get("lente", 0)) < LENSES:
		return true
	if dest.begins_with("int|sanatorium") and kind(m) == "furtivo" and Campaign.has_grapple(m):
		return true
	return false


# ------------------------------------------------------------------ ogni fotogramma
static func update(m, dt: float) -> void:
	if m.player == null or not Campaign.on(m):
		return
	var k := kind(m)
	if m.area != _area:
		_area = m.area
		_clear()
		_wait = 0.4                      # i nemici dell'area nascono subito dopo la costruzione
	if _wait >= 0.0:
		_wait -= dt
		if _wait < 0.0:
			_populate(m, k)
	_pick(m)
	match k:
		"visore":
			if has_visor(m):
				Campaign.complete(m)
		"furtivo":
			_outside(m)
			_invite(m, dt)


static func _populate(m, k: String) -> void:
	if not m.area.begins_with("int|"):
		return
	var parts: PackedStringArray = m.area.split("|")
	if k == "visore":
		if parts[1] == "mausoleum" and m.biome_at(int(parts[2]), int(parts[3])) == 1:
			_scatter(m, "cristallo", CRYSTALS - int(m.player.mats.get("cristallo", 0)))
		elif parts[1] == "archive":
			_scatter(m, "lente", LENSES - int(m.player.mats.get("lente", 0)))
	elif k == "furtivo" and parts[1] == "sanatorium":
		_sanatorium(m)


## reperti nelle stanze, lontano dall'ingresso (la prima stanza resta per ultima)
static func _scatter(m, what: String, n: int) -> void:
	if n <= 0:
		return
	var order: Array = range(m.rooms.size())
	order.reverse()
	for j in n:
		var r: Rect2i = m.rooms[order[j % order.size()]]
		var c: Vector2i = m.rand_cell(r.grow(-1))
		if c.x < 0:
			continue
		_add(m, what, m.cell_pos(c), j)


static func _add(m, what: String, pos: Vector2, i: int) -> void:
	var it := {"kind": what, "pos": pos, "i": i, "node": null}
	if m.skin is W3DSkin:
		it["node"] = _model(m, what, pos)
	items.append(it)


static func _model(m, what: String, pos: Vector2) -> Node3D:
	var sk: W3DSkin = m.skin
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	var col: Color = COLORS[what]
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * (0.9 if what != "cartella" else 0.35)
	match what:
		"cristallo":
			var pm := PrismMesh.new()
			pm.size = Vector3(0.28, 0.6, 0.28)
			mi.mesh = pm
			mi.position.y = 0.35
		"lente":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.22
			cm.height = 0.05
			mi.mesh = cm
			mi.rotation.x = PI * 0.5
			mi.position.y = 0.3
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.7
		_:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.42, 0.04, 0.55)
			mi.mesh = bm
			mi.position.y = 0.1
	mi.material_override = mat
	root.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.2 if what != "cartella" else 0.7
	light.omni_range = 1.8
	light.position.y = 0.6
	root.add_child(light)
	var p := pos / 16.0
	root.position = Vector3(p.x, sk._disegno_y(p.x, p.y), p.y)
	root.set_meta("gira", what != "cartella")
	sk.vp.add_child(root)
	return root


static func _clear() -> void:
	for it: Dictionary in items:
		if is_instance_valid(it["node"]):
			(it["node"] as Node).queue_free()
	items.clear()


static func _pick(m) -> void:
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		var node = it["node"]
		if is_instance_valid(node) and bool(node.get_meta("gira", false)):
			(node as Node3D).rotation.y += 0.03
		if (it["pos"] as Vector2).distance_to(m.player.position) > PICK or m.state != "play":
			continue
		if is_instance_valid(node):
			(node as Node).queue_free()
		items.remove_at(i)
		_take(m, it)


static func _take(m, it: Dictionary) -> void:
	var what := str(it["kind"])
	m.burst(it["pos"], COLORS[what], 14, 40.0, 0.5)
	m.snd("level")
	if what == "cartella":
		var read: Array = files_read(m)
		var idx := int(it["i"])
		if not read.has(idx):
			read.append(idx)
		m.persist[FILES_READ] = read
		StoryBeats.speak(m, str(FILES[idx][0]), str(FILES[idx][1]))
		if read.size() >= FILES.size():
			m.persist["opened"]["lever:sanat"] = true      # d'ora in poi i cancelli sono aperti
			Stealth.reset()
			Campaign.complete(m)
		else:
			m.save_game()
		return
	m.player.mats[what] = int(m.player.mats.get(what, 0)) + 1
	var have := int(m.player.mats[what])
	var need: int = VISOR_COST[what]
	m.popup(m.player.position + Vector2(0, -26), "%s %d/%d" % [str(m.MAT_NAMES[what]), mini(have, need), need], COLORS[what])
	m.save_game()


# ------------------------------------------------------------------ il Sanatorio
static func site(m) -> Dictionary:
	return StealthTest.sanatorium(m)


## fuori: entrando nella zona comincia la notte delle ronde, uscendo finisce
static func _outside(m) -> void:
	if m.area != "world":
		return
	var s := site(m)
	if s.is_empty():
		return
	var tl: Vector2i = s["tl"]
	var fp: Vector2i = s["fp"]
	var door: Vector2i = s["door"]
	var c := (Vector2(tl) + Vector2(fp) * 0.5) * 16.0
	var d: float = m.player.position.distance_to(c) / 16.0
	if Stealth.on and d > ZONE + 12.0:
		Stealth.reset()
		return
	if Stealth.on or d > ZONE:
		return
	var gate := Stealth._free_spot(m, (Vector2(door) + Vector2(0.5, 17.0)) * 16.0)
	for e in m.enemies.duplicate():      # stanotte qui ci sono solo le ronde
		if is_instance_valid(e) and not e.is_boss and e.position.distance_to(c) < ZONE * 16.0:
			m.enemies.erase(e)
			e.queue_free()
	Stealth.has_box = true
	Stealth.visor = has_visor(m)
	Stealth.begin(m, c, gate, Stealth.sanatorium_routes(m, tl, fp, door), (ZONE + 6.0) * 16.0)
	if not _box_said:
		_box_said = true
		m.say("NOTTE SENZA LUNA. AL CANCELLO C'E' UNA CASSA DI CARTONE: %s PER NASCONDERTI" % _key(m, "interact"))


## dentro: buio, una ronda per stanza (non nella prima), una cartella per stanza
static func _sanatorium(m) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e.is_boss:
			m.enemies.erase(e)
			e.queue_free()
	m.spawns.clear()
	if m.rooms.is_empty():
		return
	m.say("SCAVALCHI IL CANCELLO COL RAMPINO. DENTRO, LE CARTELLE")
	var read: Array = files_read(m)
	var routes: Array = []
	for i in m.rooms.size():
		var r: Rect2i = m.rooms[i]
		if i > 0:
			var a := (Vector2(r.position) + Vector2(1.5, 1.5)) * 16.0
			var b := (Vector2(r.end) - Vector2(1.5, 1.5)) * 16.0
			var loop := [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]
			routes.append([Stealth._free_path(m, loop), 0.25 * i])
	var n := mini(FILES.size(), m.rooms.size())
	for j in n:
		var idx := j
		if read.has(idx):
			continue
		# una per stanza, dalla prima; l'ultima, quella del Falciatore, sempre nella stanza in fondo
		var room: Rect2i = m.rooms[m.rooms.size() - 1] if j == n - 1 else m.rooms[mini(j, m.rooms.size() - 1)]
		var c: Vector2i = m.rand_cell(room.grow(-1))
		if c.x >= 0:
			_add(m, "cartella", m.cell_pos(c), idx)
	var all := Rect2i(m.rooms[0])
	for r: Rect2i in m.rooms:
		all = all.merge(r)
	Stealth.has_box = true
	Stealth.visor = has_visor(m)
	Stealth.begin(m, Vector2(all.get_center()) * 16.0, m.player.position, routes, 400.0 * 16.0)


## fuori, di notte: ogni tanto il gioco suggerisce di guardare in prima persona (mai la cambia da solo)
static func _invite(m, dt: float) -> void:
	if not (Stealth.fpv_ok(m) and m.skin is W3DSkin) or (m.skin as W3DSkin).fpv:
		return
	_hint_t -= dt
	if _hint_t <= 0.0:
		_hint_t = HINT_EVERY
		m.say("DALL'ALTO SI VEDE POCO: %s PER GUARDARE IN PRIMA PERSONA" % _key(m, "view"))


static func _key(m, action: String) -> String:
	return Keybinds.pad_text(action) if m.use_pad else Keybinds.key_text(action)


# ------------------------------------------------------------------ testi e frecce
static func text(m, s: Dictionary) -> String:
	if str(s["tipo"]) == "visore":
		if has_visor(m):
			return "IL VISORE E' PRONTO"
		var mats: Dictionary = m.player.mats
		var mask := int(Chrono.owned.get(MASK, 0)) > 0
		var cr := mini(int(mats.get("cristallo", 0)), CRYSTALS)
		var le := mini(int(mats.get("lente", 0)), LENSES)
		if not mask:
			return "SERVONO OCCHI PER IL BUIO: EVOCA COL CRONOTONE (%s)" % _key(m, "summon")
		if cr < CRYSTALS:
			return "MASCHERA DA SUB PRESA. CERCA I CRISTALLI LUMINOSI NELLE CRIPTE DEL CIMITERO (%d/%d)" % [cr, CRYSTALS]
		if le < LENSES:
			return "CRISTALLI PRESI. CERCA LE LENTI NELL'ARCHIVIO DEI SIGILLI, NELLA PALUDE (%d/%d)" % [le, LENSES]
		return "AL FALO': FORGIA -> ANACRONISMI -> MASCHERA DA SUB"
	var read := files_read(m).size()
	if m.area.begins_with("int|sanatorium"):
		return "LEGGI LE CARTELLE SENZA FARTI VEDERE (%d/%d)" % [read, FILES.size()]
	return "ENTRA DI NOTTE NEL SANATORIO DI VETRO: SCAVALCA IL CANCELLO COL RAMPINO (%d/%d CARTELLE)" % [read, FILES.size()]


## dove punta la freccia (pixel del mondo), o null
static func target(m, s: Dictionary) -> Variant:
	if str(s["tipo"]) == "visore":
		var mats: Dictionary = m.player.mats
		if int(Chrono.owned.get(MASK, 0)) <= 0 or has_visor(m):
			return null
		var want := ""
		if int(mats.get("cristallo", 0)) < CRYSTALS:
			want = "mausoleum"
		elif int(mats.get("lente", 0)) < LENSES:
			want = "archive"
		if want == "":
			var fires: Array = []
			for p in m.props:
				if p.kind == "bonfire":
					fires.append(p.position)
			return Missions._nearest(m, fires)
		var doors: Array = []
		for d: Dictionary in m.doors:
			var parts := str(d["dest"]).split("|")
			if parts[1] != want:
				continue
			if want == "mausoleum" and m.biome_at(int(parts[2]), int(parts[3])) != 1:
				continue
			doors.append(d["pos"])
		return Missions._nearest(m, doors)
	var st := site(m)
	return m.cell_pos(st["door"]) if not st.is_empty() else null
