class_name Rewind
extends RefCounted
## IL RIAVVOLGIMENTO (premio del Falciatore, Atto III). Come ogni oggetto del Cronotone agisce da solo, senza tasto: quando
## Kilgore cadrebbe, o quando le ronde del Sanatorio danno l'allarme, l'apparecchio lo riporta dov'era qualche secondo
## prima, con la vita di allora. Poi deve ricaricarsi. (Scelta mia dell'11 dic, da confermare: sul pad non c'era un tasto
## libero e gli oggetti del Cronotone non si scelgono.)

const KEY := "riavvolgimento"      # persist: l'apparecchio sa riavvolgere
const BACK := 5.0                  # secondi all'indietro
const RECHARGE := 90.0             # secondi di gioco per ricaricarlo
const MIN_HP := 0.35               # torna almeno con questa parte della vita
const EVERY := 0.1

static var history: Array = []     # [tempo, posizione, vita, area]
static var clock := 0.0
static var charge := 1.0           # 1 = pronto
static var _next := 0.0
static var _said_ready := true


static func owned(m) -> bool:
	return bool(m.persist.get(KEY, false))


static func ready(m) -> bool:
	return owned(m) and charge >= 1.0


static func reset() -> void:
	history.clear()


static func step(m, dt: float) -> void:
	if m.player == null or not owned(m) or m.state != "play":
		return
	clock += dt
	if charge < 1.0:
		charge = minf(1.0, charge + dt / RECHARGE)
		if charge >= 1.0 and not _said_ready:
			_said_ready = true
			m.popup(m.player.position + Vector2(0, -30), "L'APPARECCHIO E' CARICO", Color(0.55, 0.85, 1.0))
	if clock >= _next:
		_next = clock + EVERY
		history.append([clock, m.player.position, float(m.player.hp), str(m.area)])
		while history.size() > 2 and clock - float(history[0][0]) > BACK + 1.0:
			history.pop_front()


## prova a salvare Kilgore: true se il tempo e' tornato indietro
static func use(m, why := "") -> bool:
	if not ready(m) or history.is_empty():
		return false
	var pick: Array = []
	for h: Array in history:
		if str(h[3]) == str(m.area) and clock - float(h[0]) >= BACK * 0.5:
			pick = h
	if pick.is_empty():
		return false
	var from: Vector2 = m.player.position
	m.player.position = pick[1]
	m.player.hp = maxf(float(pick[2]), m.player.max_hp * MIN_HP)
	m.player.inv = 1.5
	m.player.cam.reset_smoothing()
	charge = 0.0
	_said_ready = false
	history.clear()
	var blue := Color(0.55, 0.85, 1.0)
	m.burst(from, blue, 20, 60.0, 0.6)
	m.burst(m.player.position, blue, 30, 70.0, 0.7)
	m.snd("laser_charge")
	m.shake(4.0)
	m.say(why if why != "" else "L'APPARECCHIO RIAVVOLGE IL TEMPO")
	return true
