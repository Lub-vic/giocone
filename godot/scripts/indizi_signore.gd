class_name IndiziSignore
extends RefCounted
## GLI INDIZI CHE IL SIGNORE E' KILGORE (STORIA.md, deciso il 19/12), dentro il gioco e senza spiegarli: gli adepti che lo
## scambiano per lui (Atti III e IV), gli specchi e il libro dei debiti nella Cripta, quello che il Signore dice mentre
## combatte. Ognuno succede una volta sola (persist["indizi"]). Gli altri stanno nei testi: le pagine di diario (main.gd),
## la cartella del Falciatore (sigillo_falciatore.gd), il saluto dell'Anziano (data/atti.json), il Casellante, il Barone.

const FATTI := "indizi"
const CRIPTA := "dF"
const VICINO := 30.0            # pixel (16 = una cella)
const ESITA := 1.3              # secondi in cui l'adepto resta fermo

const SPECCHI := [
	"NELLO SPECCHIO ANNERITO C'E' UN CAPPUCCIO COME IL TUO. TU TI SEI FERMATO. LUI FA ANCORA UN PASSO.",
	"IN QUESTO SPECCHIO SEI PIU' VECCHIO DI COME TI RICORDAVI.",
]
const LIBRO := "LIBRO DEI DEBITI. PRIMA RIGA: KURT, SPEZIALE DI VESPRA. L'ULTIMA E' ANCORA BIANCA. LA SCRITTURA SOMIGLIA ALLA TUA."
const ADEPTI := {"ATTO III": "SIGNORE? SIETE GIA' TORNATO?", "ATTO IV": "PERDONATE, SIGNORE. NON VI AVEVO RICONOSCIUTO."}
const LOTTA := [[0.75, "SCHIVAVO ANCH'IO COSI'."], [0.45, "ADESSO VAI A SINISTRA. LO FAI SEMPRE."], [0.18, "MI RICORDO ANCHE QUESTO COLPO. FACEVA MALE."]]

static var _t := 0.0


## a ogni fotogramma di gioco (main.gd)
static func step(m, dt: float) -> void:
	_t -= dt
	if _t > 0.0 or m.run_mode:
		return
	_t = 0.2
	if str(m.area) == CRIPTA:
		if m.boss != null and is_instance_valid(m.boss):
			_lotta(m, m.boss)
		else:
			_arredi(m)
	elif Campaign.on(m):
		_adepti(m)


static func _nuovo(m, id: String) -> bool:
	var f: Dictionary = m.persist.get(FATTI, {})
	if f.has(id):
		return false
	f[id] = true
	m.persist[FATTI] = f
	return true


static func _fatto(m, id: String) -> bool:
	return (m.persist.get(FATTI, {}) as Dictionary).has(id)


static func _arredi(m) -> void:
	for a: Dictionary in m.area_arredi:
		var k := str(a["k"])
		if k != "dec:specchio_signore" and k != "dec:libro_debiti":
			continue
		if (Vector2(float(a["x"]), float(a["z"])) * 16.0).distance_to(m.player.position) > VICINO:
			continue
		if k == "dec:libro_debiti":
			if _nuovo(m, "libro"):
				_leggi(m, "LIBRO DEI DEBITI", LIBRO)
			return
		var qui := "s%d_%d" % [int(a["x"]), int(a["z"])]      # lo stesso specchio non parla due volte
		if _fatto(m, qui):
			continue
		var primo: Array = m.persist.get("indizio_specchio", [])      # il secondo specchio parla solo in un'altra stanza
		if primo.size() == 2 and Vector2(primo[0], primo[1]).distance_to(Vector2(float(a["x"]), float(a["z"]))) < 14.0:
			continue
		for i in SPECCHI.size():
			if not _fatto(m, "specchio%d" % i):
				_nuovo(m, qui)
				_nuovo(m, "specchio%d" % i)
				m.persist["indizio_specchio"] = [float(a["x"]), float(a["z"])]
				_leggi(m, "SPECCHIO ANNERITO", SPECCHI[i])
				return


static func _leggi(m, chi: String, testo: String) -> void:
	Journal.note(m, chi, testo)
	m.say(testo)
	m.msg_t = 7.0
	m.snd("page")


## il primo adepto che lo vede da vicino, in quell'atto, si ferma: lo ha scambiato per il suo padrone
static func _adepti(m) -> void:
	var atto := ""
	for i in Campaign.index(m) + 1:
		atto = str((Campaign.list()[i] as Dictionary).get("atto", atto))
	for a: String in ADEPTI:
		if not atto.begins_with(a + " ") or _fatto(m, a):
			continue
		for e in m.enemies:
			if not is_instance_valid(e) or e.dying or not e.awake or str(e.kind) not in ["cultist", "cult_zealot"]:
				continue
			if e.position.distance_to(m.player.position) < 95.0 and _nuovo(m, a):
				e.stun = maxf(e.stun, ESITA)
				m.popup(e.position + Vector2(0, -26), ADEPTI[a], Color(0.86, 0.80, 0.94))
				return


static func _lotta(m, b) -> void:
	if str(b.kind) != Debito.BOSS or b.dying or b.max_hp <= 0.0:
		return
	for i in LOTTA.size():
		var riga: Array = LOTTA[i]
		if b.hp / b.max_hp <= float(riga[0]) and not b.has_meta("detto%d" % i):
			b.set_meta("detto%d" % i, true)
			m.popup(b.position + Vector2(0, -40), str(riga[1]), Color(0.86, 0.80, 0.94))
			return
