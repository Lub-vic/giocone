class_name Vita
extends RefCounted
## POCHI GESTI del mondo che si accorge di Kilgore (grafica nuova, mondo aperto). Niente e' annunciato: l'impiccato e lo
## spaventapasseri si voltano verso di lui solo quando non li guarda; di notte le finestre si spengono al suo passaggio, piu'
## spesso se il paese non si fida; da qualche tomba bussano, una volta sola; in fondo al pozzo cade una goccia.
## I ratti scappano da barili e casse rotte.

const VICINO := 9.0            # da quante celle si voltano
const MAX_GIRO := 4            # quante figure alla volta passano allo shader
const MAX_BUIO := 5            # case
const MAX_SPENTI := 12         # case e torce, nello shader

static var girevoli: Array = []      # {n nodo del blocco, p (celle, relative), r, ang, era}
static var pozzi: Array = []        # [nodo del blocco, posizione]
static var buie := {}                # chiave casa -> {p, r, k, vuole}
static var _visti := {}              # tombe e pozzi gia' sentiti, case gia' decise
static var _t := 0.0


static func via(sk: W3DSkin) -> void:
	girevoli.clear()
	pozzi.clear()
	buie.clear()
	_visti.clear()
	if sk.mat != null:
		sk.mat.set_shader_parameter("girano_n", 0)
		sk.mat.set_shader_parameter("buie_n", 0)


## una figura che si puo' voltare (la registra Corvi leggendo gli oggetti del blocco)
static func gira(nodo: Node3D, p: Vector3, verso: float, r: float) -> void:
	if r < 0.0:
		pozzi.append([nodo, Vector2(p.x, p.z)])
		return
	girevoli.append({"n": nodo, "p": p, "verso": verso, "r": r, "ang": 0.0, "muove": false})


static func giro(sk: W3DSkin, dt: float) -> void:
	_figure(sk, dt)
	_t -= dt
	if _t <= 0.0:
		_t = 0.4
		_luoghi(sk)
	_finestre(sk, dt)


# ------------------------------------------------------------------ chi si volta
static func _figure(sk: W3DSkin, dt: float) -> void:
	var gm = sk.gm
	var arr := PackedVector4Array()
	for i in range(girevoli.size() - 1, -1, -1):
		var g: Dictionary = girevoli[i]
		if not is_instance_valid(g["n"]) or (g["n"] as Node).is_queued_for_deletion():
			girevoli.remove_at(i)
			continue
		var p: Vector2 = Vector2(g["p"].x, g["p"].z) + sk.world_off
		var da: Vector2 = p - sk.pos
		var d := da.length()
		if d > 24.0:
			continue
		var ang := float(g["ang"])
		if d < VICINO and d > 0.8:
			var guarda: Vector2 = gm.player.face
			if guarda.dot(da / d) < 0.15:      # gli da' le spalle: adesso
				var vuole := angle_difference(float(g["verso"]), atan2(-da.x, -da.y))
				var era := ang
				ang = rotate_toward(ang, vuole, dt * 0.55)
				if absf(angle_difference(era, ang)) > 0.001 and not bool(g["muove"]):
					g["muove"] = true
					gm.snd("corda_cigola")
				elif absf(angle_difference(ang, vuole)) < 0.02:
					g["muove"] = false
			g["ang"] = ang
		if arr.size() < MAX_GIRO and absf(ang) > 0.001:
			arr.append(Vector4(p.x, p.y, g["r"], ang))
	var n := arr.size()
	arr.resize(MAX_GIRO)
	sk.mat.set_shader_parameter("girano", arr)
	sk.mat.set_shader_parameter("girano_n", n)


# ------------------------------------------------------------------ tombe, pozzi, case
static func _luoghi(sk: W3DSkin) -> void:
	var gm = sk.gm
	if gm.state != "play":
		return
	var notte: bool = gm.day_light() < 0.35
	var ce: Vector2 = sk.pos - sk.world_off
	for ck: Vector2i in sk.chunks:
		for q: Dictionary in sk.chunks[ck].get("pieces", []):
			var kind := str(q["kind"])
			var casa := not (q.get("doors", []) as Array).is_empty()
			if not casa and kind != "grave":
				continue
			var d := (q["p"] as Vector2).distance_to(ce)
			if d > (9.0 if casa else 2.4) + float(q.get("r", 0.0)) * 0.5:
				continue
			var k: Vector2i = Vector2i(((q["p"] as Vector2) * 10.0).round())
			if casa:
				if notte and not buie.has(k) and buie.size() < MAX_BUIO:
					if not _visti.has(k):      # si decide una volta sola per visita
						_visti[k] = randf() < 0.75 - 0.6 * VillageMind.trust(gm)
					if bool(_visti[k]):
						buie[k] = {"p": (q["p"] as Vector2) + sk.world_off, "r": maxf(float(q.get("r", 3.0)) + 2.4, 4.5), "k": 0.0, "vuole": 1.0}
						gm.snd("lume_spento")
				elif notte and not _visti.has("p%s" % k):      # chi non spegne, a volte ha lasciato la porta aperta: cigola
					_visti["p%s" % k] = true
					if randf() < 0.18 and not _combatte(gm):
						gm.snd("porta_apre")
			elif kind == "grave" and notte and not _visti.has(k):
				_visti[k] = true
				if randf() < 0.07 and not _combatte(gm):
					gm.snd("bussano")
	for i in range(pozzi.size() - 1, -1, -1):
		var w: Array = pozzi[i]
		if not is_instance_valid(w[0]):
			pozzi.remove_at(i)
		elif (w[1] as Vector2).distance_to(ce) < 2.8 and not _visti.has(w[1]):
			_visti[w[1]] = true
			gm.snd("pozzo_goccia")


static func _combatte(gm) -> bool:
	for e in gm.enemies:
		if is_instance_valid(e) and e.awake and not e.dying and e.position.distance_to(gm.player.position) < 160.0:
			return true
	return false


static func _finestre(sk: W3DSkin, dt: float) -> void:
	var arr := PackedVector4Array()
	var notte: bool = sk.world_on and sk.gm.day_light() < 0.40
	for k: Vector2i in buie.keys():
		var b: Dictionary = buie[k]
		var d := (b["p"] as Vector2).distance_to(sk.pos)
		b["vuole"] = 1.0 if d < 15.0 and notte else 0.0      # si riaccendono quando se n'e' andato
		b["k"] = move_toward(float(b["k"]), float(b["vuole"]), dt * (5.0 if float(b["vuole"]) > 0.5 else 0.7))
		if float(b["k"]) <= 0.0 and float(b["vuole"]) < 0.5:
			buie.erase(k)
			_visti.erase(k)
			continue
		var trema := float(b["k"])
		if trema > 0.05 and trema < 0.95:      # la fiamma cede, si riprende, muore
			trema = clampf(trema + 0.35 * sin(Time.get_ticks_msec() * 0.05), 0.0, 1.0)
		arr.append(Vector4(b["p"].x, b["p"].y, b["r"], trema))
	for c: String in Gesti.spente:      # le torce che ha spento lui
		var s: Dictionary = Gesti.spente[c]
		if arr.size() < MAX_SPENTI and (s["p"] as Vector2).distance_to(sk.pos) < 40.0:
			arr.append(Vector4(s["p"].x, s["p"].y, s["r"], s["k"]))
	for l: OmniLight3D in sk.pool:      # e con la finestra se ne va la sua luce
		if l.visible:
			for v in arr:
				if Vector2(l.position.x - v.x, l.position.z - v.y).length() < v.z:
					l.light_energy *= 1.0 - v.w
	var n := arr.size()
	arr.resize(MAX_SPENTI)
	sk.mat.set_shader_parameter("buie", arr)
	sk.mat.set_shader_parameter("buie_n", n)


# ------------------------------------------------------------------ ratti
static func ratti(gm, px: Vector2, kind: String) -> void:
	if not kind in ["barrel", "crate", "hay", "woodpile"] or randf() > 0.32:
		return
	for i in randi_range(1, 3):
		var cr := Critter.new()
		cr.setup(gm, "rat", px + Vector2.from_angle(randf() * TAU) * 4.0)
		cr.state = "flee"
		cr.st_t = 2.2
		gm.ents.add_child(cr)
		gm.critters.append(cr)
