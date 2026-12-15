class_name StoryClock
extends RefCounted
## L'OROLOGIO DELLA STORIA (MISSIONI.md). Gli appuntamenti delle prime tre missioni hanno un minuto di gioco fissato in
## data/missioni.json. Livelli, luoghi e pagine restano obbligatori (missions.gd): un appuntamento parte quando il suo
## minuto e' arrivato E i requisiti sono soddisfatti, quindi chi cresce in fretta non anticipa il finale.
## Il tempo parte all'uscita dalle celle e conta solo il gioco attivo (persist.play_t, vedi playlog.gd).
## Nelle prove da riga di comando l'orologio e' spento, tranne in --clocktest.

const PATH := "res://data/missioni.json"
const T0 := "story_t0"                 # play_t all'uscita dalle celle
const LIB_END := "liberazione_fine"   # minuto della storia (in secondi) in cui il villaggio e' stato liberato
const BARN_END := "fienile_fine"       # minuto della storia (in secondi) in cui il fienile e' stato salvato
const WAITING := "orologio_attesa"     # appuntamento -> secondo in cui e' scaduto trovando il giocatore occupato
const WARNED := "orologio_preavvisi"

static var data: Dictionary = {}
static var enforced := false           # solo per le prove


static func _load() -> void:
	if not data.is_empty():
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("Copione a tempo illeggibile: " + PATH)


static func cfg(section: String, key: String, fallback := 0.0) -> float:
	_load()
	if section == "":
		return float(data.get(key, fallback))
	var d = data.get(section, {})
	return float(d.get(key, fallback)) if d is Dictionary else fallback


## una battuta fissa del copione (data/missioni.json, "battute"): [chi, testo]; se manca resta quella di riserva
static func battuta(key: String, who: String, text: String) -> Array:
	_load()
	var all = data.get("battute", {})
	var row = all.get(key, {}) if all is Dictionary else {}
	if row is Dictionary:
		return [str(row.get("chi", who)), str(row.get("testo", text))]
	return [who, text]


static func on(m) -> bool:
	return not m.run_mode and (not m.testing or enforced)


## fa partire il conto (all'uscita dalle celle; un salvataggio senza orologio parte da dov'e')
static func start(m) -> void:
	if not m.persist.has(T0):
		m.persist[T0] = float(m.persist.get("play_t", 0.0))


## secondi di storia trascorsi
static func now(m) -> float:
	if not m.persist.has(T0):
		return 0.0
	return maxf(0.0, float(m.persist.get("play_t", 0.0)) - float(m.persist[T0]))


static func label(secs: float) -> String:
	return "%d:%02d" % [int(secs) / 60, int(secs) % 60]


## secondo della storia in cui scade un appuntamento
static func due_at(m, id: String) -> float:
	var at := cfg(id, "minuto") * 60.0
	if id == "fienile" and m.persist.has(LIB_END):      # dopo la liberazione c'e' il respiro: il contadino non arriva prima
		at = maxf(at, float(m.persist[LIB_END]) + (cfg("", "respiro_dopo_liberazione_minuti", 4.0) + cfg(id, "contadino_prima_minuti")) * 60.0)
	if id == "radura":      # un fienile finito in ritardo sposta avanti anche la radura: l'intervallo resta
		if m.persist.has(BARN_END):
			at = maxf(at, float(m.persist[BARN_END]) + cfg(id, "minimo_dopo_fienile_minuti") * 60.0)
	return at


## dopo aver liberato il villaggio si respira: finche' non si e' parlato con l'anziano e non e' passato un po' di
## tempo, la storia non porta niente di nuovo (ci si guarda attorno, si parla con la gente)
static func resting(m) -> bool:
	if m.run_mode or not Story.village_free(m):
		return false
	if m.journey_step() < 1:      # la prima tappa e' parlare con l'anziano
		return true
	if not m.persist.has(LIB_END):
		return false
	_load()
	return now(m) < float(m.persist[LIB_END]) + float(data.get("respiro_dopo_liberazione_minuti", 4.0)) * 60.0


## il giocatore e' nel mezzo di qualcosa?
static func busy(m) -> bool:
	if m.area != "world" or m.state != "play" or m.side_scroll_active or m.ufo != null:
		return true
	_load()
	if m.player.hp < m.player.max_hp * float(data.get("vita_minima_percento", 25.0)) / 100.0:
		return true
	for e in m.enemies:
		if is_instance_valid(e) and e.is_boss and e.awake and not e.dying:
			return true
	return false


## il suo minuto e' arrivato: puo' partire adesso? Se il giocatore e' occupato aspetta al massimo l'attesa concessa,
## poi un segnale lo richiama. Fuori dal mondo aperto non puo' partire comunque: parte appena si esce.
static func ready(m, id: String, at := -1.0) -> bool:
	if not on(m):
		return true
	var when := due_at(m, id) if at < 0.0 else at
	var t := now(m)
	if t < when:
		return false
	if not busy(m):
		_forget(m, id)
		return true
	var waiting: Dictionary = m.persist.get(WAITING, {})
	if not waiting.has(id):
		waiting[id] = t
		m.persist[WAITING] = waiting
	_load()
	if t - float(waiting[id]) < float(data.get("attesa_massima_minuti", 2.0)) * 60.0:
		return false
	if m.area == "world" and m.state == "play" and not m.side_scroll_active and m.ufo == null:
		_forget(m, id)
		return true
	_signal(m, id + ":richiamo")
	return false


static func _forget(m, id: String) -> void:
	var waiting: Dictionary = m.persist.get(WAITING, {})
	waiting.erase(id)


## un segnale nel mondo (suono e scossa, nessuna scritta), una volta sola
static func _signal(m, key: String, sound := "roar") -> bool:
	var done: Array = m.persist.get(WARNED, [])
	if done.has(key):
		return false
	done.append(key)
	m.persist[WARNED] = done
	m.snd2(sound, "roar")      # un file con quel nome in audio/sfx lo sostituisce
	m.shake(3.0)
	return true


## preavviso di un appuntamento: scatta una volta, i minuti previsti prima che scada
static func warn(m, id: String) -> bool:
	if not on(m):
		return false
	var lead := cfg(id, "preavviso_prima_minuti") * 60.0
	var t := now(m)
	var at := due_at(m, id)
	if lead <= 0.0 or t < at - lead or t >= at:
		return false
	return _signal(m, id + ":preavviso", "preavviso_" + id)


## salto di prova: porta l'orologio a un certo secondo della storia (la progressione non cambia)
static func jump(m, secs: float) -> void:
	start(m)
	m.persist[T0] = float(m.persist.get("play_t", 0.0)) - secs
	m.persist.erase(WAITING)
	m.persist.erase(WARNED)
