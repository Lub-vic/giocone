class_name FuturoMondo
extends RefCounted
## IL FUTURO CHE RESTA (30 dicembre): dall'Atto II il mondo aperto si riempie piano piano di cose moderne, e quelle non se ne
## vanno. Due sorgenti: i pezzi lasciati dagli squarci (persist["moderni"]) e quelli "seminati" lungo le strade, sempre gli
## stessi per la stessa partita, tanti quanti ne chiede Sorprese.avanza. Vespra la cambia gia' W3DEighties. I pezzi si
## costruiscono solo vicino a Kilgore e fuori dallo schermo; si tolgono lontano.

const RESTANO := "moderni"
const SETTORE := 22              # celle
const LONTANO := 50.0
const NASCOSTO := 21.0           # oltre questa distanza non si vede comparire
## tipo -> [da quanto futuro, mezze misure, spazio libero (celle), colore della luce, quota, raggio]
const TIPI := {
	"lampione": [0.10, Vector2(0.3, 0.3), 0.7, Color(0.80, 0.86, 0.80), 3.6, 8.0],
	"auto_morta": [0.12, Vector2(1.05, 2.0), 2.2, null, 0.0, 0.0],
	"cabina": [0.20, Vector2(0.55, 0.55), 1.0, Color(0.95, 0.86, 0.62), 2.6, 5.0],
	"semaforo": [0.25, Vector2(0.3, 0.3), 0.7, Color(1.0, 0.14, 0.08), 2.9, 5.0],
	"insegna_0": [0.35, Vector2(1.6, 0.3), 1.8, Color(0.95, 0.16, 0.22), 2.6, 6.0],
	"insegna_1": [0.40, Vector2(1.6, 0.3), 1.8, Color(0.20, 0.80, 0.90), 2.6, 6.0],
	"insegna_2": [0.35, Vector2(1.1, 0.3), 1.4, Color(0.95, 0.62, 0.15), 2.6, 6.0],
	"distributori": [0.30, Vector2(1.35, 0.55), 1.5, Color(0.8, 0.45, 0.42), 1.8, 5.5],
	"antenna": [0.45, Vector2(1.0, 1.0), 1.4, Color(1.0, 0.12, 0.08), 3.0, 5.0],
	"palazzina": [0.62, Vector2(3.1, 2.6), 4.4, Color(0.95, 0.74, 0.42), 2.2, 7.0],
}
const SOLO_RESTI := {"pompa": Vector2(0.5, 0.4), "satellite": Vector2(1.3, 1.0), "tele_spento": Vector2(0.6, 0.5), "cavallo": Vector2(0.4, 0.8)}

static var semi: Dictionary = {}       # Vector2i settore -> [[tipo, posto, verso], ...]
static var vivi: Dictionary = {}       # chiave -> {nodes, cols, luce, tipo, q}
static var _pelle: W3DSkin = null
static var _t := 0.0
static var _ora := 0.0
static var _appena := 0.0              # appena arrivati nel mondo si puo' costruire anche in vista


static func via() -> void:
	semi.clear()
	for k in vivi.keys():
		_togli(k)


static func lascia(m, tipo: String, q: Vector2) -> void:
	var sk := m.skin as W3DSkin
	var h := _misure(tipo)
	for giro in 40:      # lo squarcio si e' chiuso: alberi e sassi sono tornati, si cerca un varco li' accanto
		var c := q + Vector2.from_angle(giro * 2.4) * (giro * 0.16)
		if sk.world_free(c * 16.0, maxf(h.x, h.y) * 16.0 + 4.0) and c.distance_to(m.player.position / 16.0) > maxf(h.x, h.y) + 1.0:
			var tutti: Array = m.persist.get(RESTANO, [])
			tutti.append([tipo, snappedf(c.x, 0.01), snappedf(c.y, 0.01)])
			while tutti.size() > 40:
				tutti.pop_front()
			m.persist[RESTANO] = tutti
			_costruisci(sk, "r%.1f_%.1f" % [c.x, c.y], tipo, c, Vector2(0, 1))
			return


static func _misure(tipo: String) -> Vector2:
	return TIPI[tipo][1] if TIPI.has(tipo) else SOLO_RESTI[tipo]


static func step(m, dt: float) -> void:
	var sk := m.skin as W3DSkin
	if m.area != "world" or not sk.world_on or m.side_scroll_active:
		if not vivi.is_empty():
			for k in vivi.keys():
				_togli(k)
		_appena = 3.0
		return
	_ora += dt
	_appena -= dt
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var io: Vector2 = m.player.position / 16.0
	for k in vivi.keys():
		if (vivi[k]["q"] as Vector2).distance_to(io) > LONTANO + 6.0:
			_togli(k)
	for r: Array in m.persist.get(RESTANO, []):
		var q := Vector2(r[1], r[2])
		var k := "r%.1f_%.1f" % [q.x, q.y]
		if not vivi.has(k) and q.distance_to(io) < LONTANO:
			_costruisci(sk, k, r[0], q, Vector2(0, 1))
	_luci(io)
	var quanto := Sorprese.avanza(m)
	if quanto <= 0.0:
		return
	var s0 := Vector2i((io / SETTORE).floor())
	var cercati := 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var s := s0 + Vector2i(dx, dy)
			if not semi.has(s):
				if cercati < 1 and _pronto(sk, s):      # un settore per volta: cercare il posto costa
					cercati += 1
					semi[s] = _semina(m, sk, s)
				continue
			for i in (semi[s] as Array).size():
				var p: Array = semi[s][i]
				var k := "s%d_%d_%d" % [s.x, s.y, i]
				if vivi.has(k) or quanto < float(p[3]):
					continue
				var d := (p[1] as Vector2).distance_to(io)
				if d < LONTANO and (d > NASCOSTO or _appena > 0.0):
					_costruisci(sk, k, p[0], p[1], p[2])


static func _pronto(sk: W3DSkin, s: Vector2i) -> bool:
	var c := (Vector2(s) + Vector2(0.5, 0.5)) * SETTORE
	for o: Vector2 in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
		var q := c + o * SETTORE - sk.world_off
		if not sk.chunks.has(Vector2i(floori(q.x / float(sk.CHS)), floori(q.y / float(sk.CHS)))):
			return false
	return true


static func _semina(m, sk: W3DSkin, s: Vector2i) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.x, s.y, 1985])
	var tipi := TIPI.keys()
	var centro := Vector2(m.SEEDS[0])
	for n in 4:
		var tipo: String = tipi[rng.randi() % tipi.size()]
		var soglia := lerpf(float(TIPI[tipo][0]), 1.05, pow(rng.randf(), 1.5))
		var libero: float = TIPI[tipo][2]
		for giro in 9:
			var q := (Vector2(s) + Vector2(rng.randf(), rng.randf())) * SETTORE
			if q.distance_to(centro) < W3DEighties.RADIUS + 6.0 or not sk.world_free(q * 16.0, libero * 16.0) or not Sorprese._asciutto(m, q, libero + 0.5):
				continue
			var rd := sk.era80._road_at(q - sk.world_off)
			var orlo: float = rd["edge"]
			if tipo == "palazzina":
				if orlo < 4.0 or Sorprese._dislivello(sk, q, 3.4) > 0.5:
					continue
			elif orlo < libero * 0.6 + 0.3 or (orlo > 4.5 and giro < 8) or Sorprese._dislivello(sk, q, libero) > 0.7:
				continue
			if not Sorprese._porte_lontane(sk, q, 5.0 + libero):
				continue
			var verso: Vector2 = rd["to"]
			if tipo == "auto_morta":
				verso = (rd["along"] as Vector2).rotated(rng.randf_range(-0.5, 0.5))
			elif tipo == "palazzina" or tipo.begins_with("insegna"):
				verso = Vector2(0, 1)
			out.append([tipo, q, verso, soglia])
			break
	return out


static func _costruisci(sk: W3DSkin, k: String, tipo: String, q: Vector2, verso: Vector2) -> void:
	_pelle = sk
	var rec := {"nodes": [], "cols": [], "tipo": tipo, "q": q, "luce": null}
	var mesh: ArrayMesh
	if tipo == "auto_morta":
		var i := absi(hash(k)) % 4
		mesh = DerbyModelli.relitto(SorpreseModelli.maglia("auto%d" % i), "squarcio_auto%d" % i)
	else:
		mesh = SorpreseModelli.maglia(tipo, sk)
	var a := Sorpresa.gira(verso)
	if tipo == "lampione":      # il suo braccio sporge lungo +X
		a = atan2(-verso.y, verso.x)
	_nodo(sk, rec, mesh, q, a)
	if tipo == "semaforo":
		rec["rosso"] = _nodo(sk, rec, SorpreseModelli.maglia("semaforo_rosso"), q, a)
		rec["verde"] = _nodo(sk, rec, SorpreseModelli.maglia("semaforo_verde"), q, a)
	sk.era80._collide(rec, q, sk.era80._aabb(a, _misure(tipo)))
	vivi[k] = rec


static func _nodo(sk: W3DSkin, rec: Dictionary, mesh: Mesh, q: Vector2, a: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = sk.mat_prop
	mi.extra_cull_margin = 60.0
	mi.position = Vector3(q.x, 0.0, q.y)
	mi.rotation.y = a
	sk.vp.add_child(mi)
	(rec["nodes"] as Array).append(mi)
	return mi


static func _togli(k: String) -> void:
	var rec: Dictionary = vivi[k]
	for n in rec["nodes"]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	if is_instance_valid(_pelle):
		for ce in rec["cols"]:
			(_pelle.gcols.get(ce[0], []) as Array).erase(ce[1])
	vivi.erase(k)


## luci vere solo per i cinque piu' vicini; i semafori continuano a cambiare per nessuno
static func _luci(io: Vector2) -> void:
	var vicini: Array = []
	for k in vivi:
		var r: Dictionary = vivi[k]
		if TIPI.has(r["tipo"]) and TIPI[r["tipo"]][3] != null:
			vicini.append([(r["q"] as Vector2).distance_to(io), r])
		if r.has("rosso") and is_instance_valid(r["rosso"]):
			var rosso := fposmod(_ora + (r["q"] as Vector2).x, 11.0) < 6.0
			(r["rosso"] as Node3D).visible = rosso
			(r["verde"] as Node3D).visible = not rosso
			if is_instance_valid(r["luce"]):
				(r["luce"] as OmniLight3D).light_color = Color(1.0, 0.14, 0.08) if rosso else Color(0.12, 0.85, 0.42)
	vicini.sort_custom(func(a, b): return a[0] < b[0])
	for i in vicini.size():
		var r: Dictionary = vicini[i][1]
		var si := i < 5 and float(vicini[i][0]) < 26.0
		if si and not is_instance_valid(r["luce"]):
			var d: Array = TIPI[r["tipo"]]
			var l := OmniLight3D.new()
			l.light_color = d[3]
			l.light_energy = 1.4
			l.omni_range = d[5]
			var q: Vector2 = r["q"]
			var n := (r["nodes"] as Array)[0] as Node3D
			var avanti := n.global_basis * (Vector3(1.75, 0, 0) if r["tipo"] == "lampione" else Vector3(0, 0, 0.9 + (TIPI[r["tipo"]][1] as Vector2).y))
			_pelle.vp.add_child(l)
			l.position = Vector3(q.x + avanti.x, float(d[4]) + _pelle.era80.world_lift(Vector3(q.x, 0, q.y)), q.y + avanti.z)
			r["luce"] = l
			(r["nodes"] as Array).append(l)
		elif not si and is_instance_valid(r["luce"]):
			(r["luce"] as Node).queue_free()
			(r["nodes"] as Array).erase(r["luce"])
			r["luce"] = null
		elif si:
			var l := r["luce"] as OmniLight3D
			var q: Vector2 = r["q"]
			l.position.y = float(TIPI[r["tipo"]][4]) + _pelle.era80.world_lift(Vector3(q.x, 0, q.y))
