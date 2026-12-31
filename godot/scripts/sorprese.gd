class_name Sorprese
extends RefCounted
## IL REGISTA DELLE SORPRESE (30 dicembre): mentre si gira nel mondo sceglie il momento e fa succedere una cosa che non ti
## aspetti, mai annunciata. Gli UNICI capitano una volta sola in tutta la partita (persist["sorprese"]); gli SQUARCI di futuro
## tornano, sempre piu' spesso atto dopo atto, e lasciano pezzi moderni che restano (FuturoMondo). L'evento vero e' Sorpresa.
## Mai durante combattimenti, missioni a scorrimento, notti furtive, dialoghi o assalti. Prova: --sorpresatest.

const FATTE := "sorprese"
## MAI RIPETERSI (31 dicembre): ogni evento capita una volta sola e solo nel suo capitolo. Capitolo 0 = non capita a caso (il treno e il
## tempo fermo sono diventati eventi dello scontro; restano per il menu debug e le prove).
## id, capitolo in cui capita, biomi ([] = ovunque), una volta sola, distanza da Kilgore (celle), spazio che serve, notte (1 solo di notte, -1 solo di giorno, 0 sempre)
const ELENCO := [
	["autostrada", 2, [], true, 9.0, 0.0, 0],
	["incrocio", 2, [], true, 8.0, 0.0, 0],
	["palazzo", 3, [], true, 9.5, 0.0, 0],
	["benzinaio", 2, [], true, 9.0, 0.0, 0],
	["treno", 0, [], true, 5.2, 0.0, 0],
	["giostra", 2, [], true, 8.0, 0.0, 1],
	["piscina", 3, [], true, 7.5, 0.0, 1],
	["aereo", 4, [], true, 1.0, 0.0, 0],
	["elicottero", 4, [], true, 3.0, 0.0, 1],
	["tomba", 1, [1], true, 7.0, 2.2, 0],
	["fermo", 0, [], true, 4.0, 0.0, 0],
	["impiccati", 1, [2], true, 6.5, 2.6, 0],
	["processione", 1, [0, 1, 2, 4], true, 4.0, 0.0, 1],
	["esercito", 3, [0, 1, 4, 5, 6], true, 3.0, 0.0, 1],
	["cervi", 1, [0, 2, 3, 5], true, 1.5, 0.0, 0],
	["viandante", 2, [], true, 2.6, 0.0, 0],
	["eco", 2, [], true, 5.0, 0.0, 0],
	["giorno", 5, [], true, 5.0, 0.0, 0],
	["televisori", 3, [], true, 8.5, 4.4, 1],
	["telefono", 1, [], true, 8.0, 1.2, 0],
	["corvi", 1, [0, 1, 2, 4], true, 0.0, 0.0, 0],
	["pioggia_su", 3, [], true, 3.0, 0.0, 0],
	["satellite", 4, [], true, 7.0, 1.6, 1],
	["porta", 4, [], true, 7.5, 1.2, 0],
	["gemello", 5, [], true, 9.0, 1.8, 1],
]
## questi stanno gia' li' quando Kilgore ci arriva: nascono fuori dallo schermo, dalla parte verso cui sta andando
const VAGANTI := ["tomba", "impiccati", "televisori", "telefono", "porta", "gemello"]
const PRIMA := 100.0             # secondi di gioco tranquillo prima della prima
const PAUSA := [150.0, 260.0]    # fra una e l'altra (secondi di mondo aperto, i combattimenti non contano)

const MORTO := 45.0              # dopo tanti secondi senza nemici il tempo verso il prossimo evento corre il doppio

## NELLO SCONTRO (31 dicembre): capitano addosso mentre si combatte, uno diverso per capitolo, e cambiano quello che si stava
## gia' facendo. I secondi contano solo durante gli scontri veri; mai coi boss e mai negli assalti della storia.
const SCONTRO_CAP := {1: "fermo_lotta", 2: "treno", 3: "blackout", 4: "gravita", 5: "eco_lotta"}
const SCONTRO := ["fermo_lotta", "treno", "blackout", "gravita", "eco_lotta"]
const SCONTRO_VOLTE := 2         # a caso, in tutto il capitolo (le mete presidiate della storia sono a parte)
const SCONTRI_FATTI := "scontri_capitolo"
const SCONTRO_PRIMA := 35.0
const SCONTRO_PAUSA := [160.0, 260.0]
const SCONTRO_NEMICI := 4        # con meno non vale la pena
static var quando_scontro := SCONTRO_PRIMA
static var _scontro := 0.0       # da quanto dura questo scontro

static var attuale: Sorpresa = null
static var orme: Array = []      # le ultime posizioni di Kilgore (celle), dalla piu' vecchia
static var armi: Array = []      # armi del futuro rimaste a terra: {n, p (pixel), t}
static var quando := PRIMA
static var ultima := ""
static var _orma := 0.0
static var _calma := 0.0
static var _poi: Array = []      # [id, secondi]: chi arriva subito dopo un altro
static var _boom := 0.0


static func reset() -> void:
	if is_instance_valid(attuale):
		attuale.chiudi()
	attuale = null
	orme.clear()
	quando = PRIMA
	quando_scontro = SCONTRO_PRIMA
	_scontro = 0.0
	_poi.clear()
	_via_armi()
	FuturoMondo.via()


## l'atto in corso (1..5) e quanto il futuro e' gia' entrato nel mondo (0..1)
static func atto(m) -> int:
	if not Campaign.on(m):
		return 5 if m.journey_step() >= m.JOURNEY_N else 1
	var a := "ATTO II "
	for i in mini(Campaign.index(m) + 1, Campaign.list().size()):
		a = str((Campaign.list()[i] as Dictionary).get("atto", a))
	for r: Array in [["ATTO V ", 5], ["ATTO IV ", 4], ["ATTO III ", 3]]:
		if a.begins_with(r[0]):
			return r[1]
	return 2


static func avanza(m) -> float:
	if m.journey_step() < m.JOURNEY_N:
		return 0.0
	if not Campaign.on(m):
		return 1.0
	return clampf(0.10 + 0.90 * float(Campaign.index(m)) / maxf(1.0, Campaign.list().size() - 1.0), 0.0, 1.0)


static func si_puo(m) -> bool:
	return m.area == "world" and m.skin is W3DSkin and (m.skin as W3DSkin).world_on and not m.run_mode and m.ufo == null and not m.side_scroll_active \
		and m.side_road == null and not Story.urgent(m) and Story.village_free(m) and not Stealth.on and StoryBeats.messenger_beat.is_empty() \
		and (m.player.veh as Dictionary).is_empty()


static func step(m, dt: float) -> void:
	if not m.skin is W3DSkin:
		return
	Chrono.storia = maxf(0.0, avanza(m) - 0.05) * 0.95
	FuturoMondo.step(m, dt)
	if m.area != "world":
		orme.clear()
		if not armi.is_empty():
			_via_armi()
		return
	_orma -= dt
	if _orma <= 0.0:      # sei secondi di orme
		_orma = 0.1
		orme.append(m.player.position / 16.0)
		while orme.size() > 60:
			orme.pop_front()
	_boom -= dt
	_armi(m, dt)
	if is_instance_valid(attuale):
		return
	if not si_puo(m):
		return
	for r: Array in _poi.duplicate():
		r[1] = float(r[1]) - dt
		if float(r[1]) <= 0.0:
			_poi.erase(r)
			if not _fatta(m, r[0]):
				avvia(m, r[0])
			return
	_nel_vivo(m, dt)
	if is_instance_valid(attuale):
		return
	# si aspetta un momento quieto: qualche secondo senza nemici addosso
	_calma = 0.0 if _lotta(m) else _calma + dt
	if _calma <= 0.0:
		return
	quando -= dt * (2.0 if _calma > MORTO else 1.0)
	if quando > 0.0 or _calma < 4.0:
		return
	quando = 6.0      # se qui non c'e' posto si riprova fra poco
	var scelte := idonee(m)
	scelte.shuffle()
	for id: String in scelte.slice(0, 4):
		if avvia(m, id):
			quando = randf_range(PAUSA[0], PAUSA[1])
			return


static func _nel_vivo(m, dt: float) -> void:
	if m.boss != null and is_instance_valid(m.boss) or addosso(m).size() < SCONTRO_NEMICI:
		_scontro = maxf(0.0, _scontro - dt)
		return
	_scontro += dt
	quando_scontro -= dt
	if quando_scontro > 0.0 or _scontro < 4.0:      # lo scontro e' gia' cominciato davvero
		return
	quando_scontro = 5.0
	var cap := atto(m)
	var fatti: Dictionary = m.persist.get(SCONTRI_FATTI, {})
	var volte := int(fatti.get(str(cap), 0))
	if volte < SCONTRO_VOLTE and nello_scontro(m, SCONTRO_CAP[cap]):
		fatti[str(cap)] = volte + 1
		m.persist[SCONTRI_FATTI] = fatti
		quando_scontro = randf_range(SCONTRO_PAUSA[0], SCONTRO_PAUSA[1])
		quando = maxf(quando, 45.0)


## i nemici svegli attorno a Kilgore
static func addosso(m) -> Array:
	return m.enemies.filter(func(e): return is_instance_valid(e) and e.awake and not e.dying and e.position.distance_squared_to(m.player.position) < 190.0 * 190.0)


## fa capitare `id` in mezzo allo scontro in corso; falso se qui il terreno non lo permette
## `centro` (celle): da dove parte l'onda del cronosisma; senza, da un punto qualunque li' attorno
static func nello_scontro(m, id: String, centro := Vector2.INF) -> bool:
	var io: Vector2 = m.player.position / 16.0
	var q := centro if centro != Vector2.INF else io + Vector2.from_angle(randf() * TAU) * 9.0
	var dir := Vector2.RIGHT
	if id == "treno":      # passa fra Kilgore e il grosso dei nemici
		var loro := addosso(m)
		if loro.is_empty():
			return false
		var c := Vector2.ZERO
		for e in loro:
			c += e.position / 16.0 / loro.size()
		var parte := 1.0 if c.y >= io.y else -1.0
		var trovato := false
		for giro in 48:
			var storto := 0.35 if giro < 20 else 0.95
			dir = Vector2.RIGHT.rotated(randf_range(-storto, storto))
			q = io + Vector2(-dir.y, dir.x) * randf_range(2.6, 6.0) * (parte if giro % 3 < 2 else -parte) + dir * randf_range(-9.0, 9.0)
			if _va_bene(m, m.skin as W3DSkin, "treno", q, dir, 12.0):
				trovato = true
				break
		if not trovato:
			return false
		dir *= 1.0 if randf() < 0.5 else -1.0
	if is_instance_valid(attuale):
		attuale.chiudi()
	attuale = Sorpresa.new()
	attuale.avvia(m, id, q, dir)
	return true


static func _lotta(m) -> bool:
	if m.boss != null and is_instance_valid(m.boss):
		return true
	var n := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.awake and not e.dying and e.position.distance_squared_to(m.player.position) < 170.0 * 170.0:
			n += 1
	return n > 1


static func _fatta(m, id: String) -> bool:
	return (m.persist.get(FATTE, {}) as Dictionary).has(id)


## gli id che possono capitare adesso: quelli del capitolo in corso non ancora visti
static func idonee(m) -> Array:
	var a := atto(m)
	var bio := bioma(m)
	var notte: bool = m.day_light() < 0.35
	var out: Array = []
	for r: Array in ELENCO:
		if a != int(r[1]) or r[0] == ultima or (not (r[2] as Array).is_empty() and not bio in r[2]):
			continue
		if (int(r[6]) == 1 and not notte) or (int(r[6]) == -1 and notte):
			continue
		if bool(r[3]) and _fatta(m, r[0]):
			continue
		if r[0] == "telefono" and m.is_demo():      # la telefonata accenna al volto del Signore
			continue
		out.append(r[0])
		if bool(r[3]):      # gli unici prima: due biglietti
			out.append(r[0])
	return out


static func bioma(m) -> int:
	var c := Vector2i((m.player.position / 16.0).floor())
	return int(m.biome[m.idx(c)]) if m.inb(c) else 0


static func dopo(id: String, secondi: float) -> void:
	_poi.append([id, secondi])


## fa partire l'evento, se attorno c'e' posto (`sempre`: dal menu debug, si accontenta)
static func avvia(m, id: String, sempre := false) -> bool:
	var riga: Array = []
	for r: Array in ELENCO:
		if r[0] == id:
			riga = r
	if riga.is_empty():
		return false
	var dove := _posto(m, riga, sempre)
	if dove.is_empty():
		return false
	if is_instance_valid(attuale):
		attuale.chiudi()
	attuale = Sorpresa.new()
	attuale.avvia(m, id, dove[0], dove[1])
	ultima = id
	if not id in VAGANTI:
		segna(m, id)
	return true


## un evento unico e' speso (quelli che aspettano fuori campo solo quando Kilgore li ha visti)
static func segna(m, id: String) -> void:
	for r: Array in ELENCO:
		if r[0] == id and bool(r[3]):
			var f: Dictionary = m.persist.get(FATTE, {})
			f[id] = true
			m.persist[FATTE] = f


static func finita(_m, s: Sorpresa) -> void:
	if attuale == s:
		attuale = null


# ------------------------------------------------------------------ dove
static func _posto(m, riga: Array, sempre: bool) -> Array:
	var id: String = riga[0]
	var sk := m.skin as W3DSkin
	var io: Vector2 = m.player.position / 16.0
	var lontano: float = riga[4]
	for giro in 26:
		var dir := Vector2.RIGHT.rotated(randf_range(-0.22, 0.22)) * (1.0 if randf() < 0.5 else -1.0)
		# lo schermo e' largo: di sopra e di sotto ci stanno meno celle che ai lati
		var a := Vector2.from_angle(randf() * TAU)
		var q := io + Vector2(a.x * 1.25, a.y * 0.80) * lontano
		var misura: float = riga[5]
		match id:
			"autostrada", "treno":
				q = io + Vector2(-dir.y, dir.x) * lontano * (-1.0 if giro % 3 else 1.0)
				misura = 12.0
			"palazzo", "benzinaio":
				q = io + Vector2(lontano * (1.0 if giro % 2 else -1.0), randf_range(-3.6, -1.2))
				misura = 8.0
			"incrocio", "giostra", "piscina":
				misura = 6.0
			"processione", "esercito", "viandante", "cervi", "fermo":
				q = io + Vector2(-dir.y, dir.x) * lontano * (1.0 if giro % 2 else -1.0)
			"aereo":
				q = io
				dir = Vector2.RIGHT.rotated(randf_range(-0.6, 0.6) + (PI if randf() < 0.5 else 0.0))
			"giorno", "corvi", "eco", "pioggia_su":
				q = io
		if id in VAGANTI and not sempre:
			var va := io - (orme[0] as Vector2) if not orme.is_empty() else Vector2.ZERO
			var verso := va.angle() if va.length() > 1.5 else randf() * TAU
			var d := Vector2.from_angle(verso + randf_range(-0.8, 0.8) * (1.0 + giro * 0.08))
			q = io + Vector2(d.x * 20.0, d.y * 14.0)
		if _va_bene(m, sk, id, q, dir, misura) or (sempre and giro == 25):
			return [q, dir]
	return []


static func _va_bene(m, sk: W3DSkin, id: String, q: Vector2, dir: Vector2, misura: float) -> bool:
	if id == "eco":      # rifa' i passi degli ultimi sei secondi: servono dei passi
		return orme.size() > 55 and (orme[0] as Vector2).distance_to(q) > 4.0
	if id in ["giorno", "pioggia_su"]:
		return true
	if id == "corvi":
		return Ingombri.libero(sk, q, 0.4)
	if id == "fermo":
		return _via_libera(sk, q, dir, -10.0, 2.0, 0.4, 0.55)
	if id in ["aereo", "elicottero"]:      # non in mezzo alle torri
		for i in range(-3, 4):
			if Ingombri.alto(sk, q + dir * i * 8.0, 5.0) > 9.5:
				return false
		return true
	if id == "viandante":
		for i in range(-6, 7):
			if Ingombri.alto(sk, q + dir * i * 4.0, 2.6) > 7.5:
				return false
		return _via_libera(sk, q, dir, -20.0, 20.0, 1.0, 0.35)
	if id == "cervi":
		return _via_libera(sk, q, dir, -18.0, 16.0, 0.6, 0.5)
	if id in ["processione", "esercito"]:
		return _asciutto(m, q, 1.0) and _asciutto(m, q + dir * 6.0, 1.0) and _asciutto(m, q - dir * 6.0, 1.0) and _via_libera(sk, q, dir, -17.0, 14.0, 0.5, 0.5)
	if id in ["tomba", "impiccati", "televisori", "telefono", "satellite", "porta", "gemello"]:      # posano sul terreno vero: serve una radura
		if not sk.world_free(q * 16.0, misura * 16.0) or _dislivello(sk, q, misura) > 0.7:
			return false
		if id == "satellite":      # arriva di sbieco: niente tetti ne' chiome sulla discesa
			for i in range(1, 7):
				if Ingombri.alto(sk, q - dir * i * 1.4, 1.6) > i * 1.4 * 1.5 - 0.4:
					return false
		return Ingombri.libero(sk, q, misura) and _porte_lontane(sk, q, misura + 3.0)
	# gli squarci: niente acqua, niente case, terreno quasi piano
	if id in ["autostrada", "treno"]:
		var su := 0.0
		for i in range(-4, 5):
			var c := q + dir * i * 5.0
			if not _asciutto(m, c, 4.5 if id == "autostrada" else 2.0) or not _porte_lontane(sk, c, 9.0):
				return false
			for b: float in ([-4.8, 0.0, 4.8] if id == "autostrada" else [-1.6, 1.6]):      # una casa tagliata a meta' non si puo' vedere
				if Ingombri.casa(sk, c + Vector2(-dir.y, dir.x) * b, 2.6):
					return false
			su = maxf(su, _dislivello(sk, c, 4.0))
		return su < 1.6
	var r: float = {"palazzo": 10.5, "benzinaio": 11.0, "incrocio": 16.0, "giostra": 6.6, "piscina": 8.0}.get(id, misura)
	return not Ingombri.casa(sk, q, r + 0.6) and _asciutto(m, q, misura) and _porte_lontane(sk, q, misura + 6.0) and _dislivello(sk, q, misura) < 0.9


## la parte della striscia da `da` ad `a` (lungo dir) in cui si passa: almeno `quanta`
static func _via_libera(sk: W3DSkin, q: Vector2, dir: Vector2, da: float, a: float, r: float, quanta: float) -> bool:
	var si := 0
	var n := 0
	var x := da
	while x <= a:
		n += 1
		si += 1 if Ingombri.libero(sk, q + dir * x, r) else 0
		x += 2.0
	return si >= n * quanta


static func _asciutto(m, q: Vector2, r: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r) * 0.7, Vector2(-r, r) * 0.7, Vector2(r, -r) * 0.7, Vector2(-r, -r) * 0.7]:
		var c := Vector2i((q + o).floor())
		if not m.inb(c) or m.outside[m.idx(c)] == 1 and m.grid[m.idx(c)] == 0 or m.water[m.idx(c)] == 1 or m.bridge[m.idx(c)] == 1:
			return false
	return true


static func _dislivello(sk: W3DSkin, q: Vector2, r: float) -> float:
	var a := 99.0
	var b := -99.0
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var h := sk.elev_at(q.x + o.x, q.y + o.y)
		a = minf(a, h)
		b = maxf(b, h)
	return b - a


static func _porte_lontane(sk: W3DSkin, q: Vector2, r: float) -> bool:
	for d in sk.house_doors.values():
		if (Vector2(d.x, d.y) + sk.world_off).distance_to(q) < r:
			return false
	for d in sk.gm.doors:
		if ((d["pos"] as Vector2) / 16.0).distance_to(q) < r:
			return false
	return true


## per W3DSkin.world_free (celle): 0 = decide il mondo, 1 = libero (dentro lo squarcio), 2 = c'e' un pezzo dell'evento
static func passo(q: Vector2, r: float) -> int:
	var s := attuale
	if s == null or not is_instance_valid(s) or s.finita:
		return 0
	if s.raggio <= 0.0 or s.aperto > 0.35:
		for e: Array in s.solidi:
			var c: Vector2 = e[0]
			var h: Vector2 = e[1]
			if absf(q.x - c.x) < h.x + r and absf(q.y - c.y) < h.y + r:
				return 2
	if s.raggio > 0.0:
		var d := q - s.p
		if s.mezza > 0.0:
			if absf(d.dot(s.dir)) < s.raggio * s.aperto and absf(d.dot(s.lato())) < s.mezza - 0.3 and s.aperto > 0.35:
				return 1
		elif d.length() < s.raggio * s.aperto - 0.5:
			return 1
	return 0


# ------------------------------------------------------------------ scoppi e armi a terra
static func esplode(m, px: Vector2, r: float) -> void:
	m.burst(px, Color(1.0, 0.55, 0.18), 22, 120.0, 0.6)
	m.burst(px, Color(0.13, 0.12, 0.12), 14, 60.0, 1.1)
	Reazioni.nasce(m, "fuoco", px, 1, 0.7)
	if _boom <= 0.0:      # piu' scoppi insieme fanno un rumore solo
		_boom = 0.12
		m.snd("boom_big")
	m.shake(clampf(4.5 - px.distance_to(m.player.position) / 70.0, 0.5, 4.0))
	for e in m.enemies.duplicate():
		if is_instance_valid(e) and not e.dying and e.position.distance_to(px) < r:
			var via: Vector2 = (e.position - px).normalized()
			e.hurt(maxf(18.0, e.max_hp * (0.10 if e.is_boss else 0.9)), via, 320.0, true)
			if e.hp <= 0.0 and not e.dying:
				e.dying = true
				m.enemy_died(e)
	if m.player.position.distance_to(px) < r * 0.8:
		m.player.hurt(m.player.max_hp * 0.22, (m.player.position - px).normalized())


static func lascia_arma(m, px: Vector2) -> void:
	var sk := m.skin as W3DSkin
	var n := MeshInstance3D.new()
	n.mesh = SorpreseModelli.maglia("arma")
	n.material_override = attuale.mat if is_instance_valid(attuale) else sk.mat_prop
	n.scale = Vector3.ONE * 1.3
	n.position = Vector3(px.x / 16.0, 0.05, px.y / 16.0)
	n.rotation.y = randf() * TAU
	sk.vp.add_child(n)
	armi.append({"n": n, "p": px, "t": 90.0})


static func _via_armi() -> void:
	for a: Dictionary in armi:
		if is_instance_valid(a["n"]):
			(a["n"] as Node).queue_free()
	armi.clear()


## un'arma del futuro per terra: il primo che la vede ci va, la prende, e non sa cosa ha in mano (Enemy._incidente)
static func _armi(m, dt: float) -> void:
	for a: Dictionary in armi.duplicate():
		a["t"] = float(a["t"]) - dt
		var px: Vector2 = a["p"]
		var presa := float(a["t"]) <= 0.0
		if m.player.position.distance_to(px) < 13.0:
			presa = true
			m.player.add_souls(12 + 4 * m.player.lv)
			m.snd("cock")
		else:
			var chi = null
			var meglio := 120.0
			for e in m.enemies:
				if is_instance_valid(e) and e.awake and not e.dying and not e.armed and not e.is_boss and not e.champ and e.stun <= 0.0 and e.position.distance_to(px) < meglio:
					meglio = e.position.distance_to(px)
					chi = e
			if chi != null and meglio < 13.0:
				presa = true
				chi.arm_future()
				chi.inesperto = true
				chi.stun = 0.7
				m.snd("cock")
			elif chi != null:
				m.move_body(chi, (px - chi.position).normalized() * chi.speed * 1.2 * dt, chi.radius)
		if presa:
			if is_instance_valid(a["n"]):
				(a["n"] as Node).queue_free()
			armi.erase(a)
