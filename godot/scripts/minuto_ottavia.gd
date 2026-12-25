class_name MinutoOttavia
extends RefCounted
## IL MINUTO DI OTTAVIA (premio di Castel Malora, castello.gd): il minuto che mancava a mezzanotte. Una volta sola, quando
## Kilgore cadrebbe, l'ora si ferma e si sceglie: trattenerlo (resta in piedi, ma il debito cresce: e' la scelta del barone)
## o lasciarlo andare (cade come sempre, e il minuto resta a lui). Il debito in piu' torna a riscuotere nella Cripta
## (debito.gd). Chi arriva in fondo col minuto intatto: STORIA.md, finali, da fare.

const KEY := "minuto_ottavia"       # persist: ce l'ha
const USATO := "minuto_usato"       # persist: l'ha speso (serve ai finali)
const QS := "minuto"                # il tipo di dialogo (main.dialog_confirm)
const DEBITO := ["skeleton", "ghoul", "skeleton", "zombie"]      # un'ondata intera in piu' (Debito.ONDATA)
const VITA := 0.5
const FERMI := 3.5                  # secondi in cui i nemici restano fermi
const ATTESA := 700                 # ms: chi sta premendo a raffica non deve scegliere per sbaglio

static var _da := 0
static var _lasciato := false


static func dai(m) -> void:
	if bool(m.persist.get(KEY, false)) or bool(m.persist.get(USATO, false)):
		return
	m.persist[KEY] = true
	m.snd("level")
	m.popup(m.player.position + Vector2(0, -34), "IL MINUTO DI OTTAVIA", Color(0.7, 0.84, 1.0))
	Journal.note(m, "IL MINUTO DI OTTAVIA", "IL MINUTO CHE MANCAVA A MEZZANOTTE. UNA VOLTA SOLA PUO' FERMARE L'ORA IN CUI DOVREI CADERE. IL BARONE HA FATTO LO STESSO, E QUALCUNO HA PAGATO PER LUI.")


## da main.game_over: vero se l'ora si e' fermata e si sta scegliendo
static func chiede(m) -> bool:
	if _lasciato or not bool(m.persist.get(KEY, false)) or m.state != "play":
		return false
	m.player.hp = 1.0
	m.dlg = {"head": "IL MINUTO DI OTTAVIA", "text": "L'ORA SI FERMA UN MINUTO PRIMA. PUOI TRATTENERLA, COME HA FATTO IL BARONE: RESTI IN PIEDI, E QUALCUNO PAGHERA'. O PUOI LASCIARLA ANDARE.",
		"opts": ["LASCIALA ANDARE", "FERMA L'ORA"], "sel": 0, "qs": QS, "qid": ""}
	_da = Time.get_ticks_msec()
	m.state = "dialog"
	m.snd("evento_eco")
	return true


static func presto() -> bool:
	return Time.get_ticks_msec() - _da < ATTESA


static func scelto(m, trattiene: bool) -> void:
	m.dlg = {}
	m.state = "play"
	if not trattiene:
		_lasciato = true
		m.player.hp = 0.0
		m.game_over(false)
		_lasciato = false
		return
	m.persist.erase(KEY)
	m.persist[USATO] = true
	m.persist["debito_morti"] = (m.persist.get("debito_morti", []) as Array) + DEBITO
	m.player.hp = m.player.max_hp * VITA
	m.player.inv = FERMI
	for e in m.enemies:
		if is_instance_valid(e) and e.position.distance_to(m.player.position) < 420.0:
			e.stun = maxf(e.stun, FERMI)
	m.burst(m.player.position, Color(0.7, 0.84, 1.0), 34, 80.0, 0.9)
	m.snd("laser_charge")
	m.shake(4.0)
	m.say("UN MINUTO IN PIU'. IL DEBITO CRESCE")
	m.save_game()
