class_name Anomalie
extends RefCounted
## ANOMALIA DEL GIORNO: a ogni alba nel mondo aperto una regola cambia per tutta la giornata (10 minuti di gioco).
## Si annuncia con un messaggio, vale fino all'alba dopo e si salva con la partita (persist["anom"]).
## Agganci: main.gd (tick dove avanza il giorno, chrono_gain), player.gd (bv: bonus del giocatore), chrono.gd (tune_enemy).
## Il primo giorno non ne ha: si comincia dal secondo.

const DAWN := 0.25          # ora dell'alba (frazione del giorno, 0.25 = le 6)
## id -> nome, annuncio, peso, bonus del giocatore (chiavi di Player.bv), moltiplicatori
const LIST := {
	"turbo": {"n": "TURBO", "w": 3, "say": "ANOMALIA: TUTTO VA PIU' VELOCE. TU, MA ANCHE I NEMICI.",
		"bv": {"b_mv": 0.35}, "foe_speed": 1.35},
	"piuma": {"n": "PESO PIUMA", "w": 3, "say": "ANOMALIA: COLPISCI FORTISSIMO MA TI MUOVI COME UN SACCO. OGGI SI RESISTE.",
		"bv": {"b_dm": 0.5, "b_mv": -0.2}},
	"diluvio": {"n": "CRONO-DILUVIO", "w": 3, "say": "ANOMALIA: IL CRONOTONE SI RICARICA TRE VOLTE PIU' IN FRETTA. EVOCA, EVOCA, EVOCA.",
		"chrono": 3.0},
	"fate": {"n": "BENEDIZIONE DELLE FATE", "w": 2, "say": "ANOMALIA: UNA FATA INVISIBILE TI SOFFIA SULLE FERITE. NON FARE DOMANDE.",
		"bv": {"b_rg": 1.5}},
	"niente": {"n": "GIORNATA NORMALE", "w": 1, "say": "OGGI NIENTE DI STRANO. E QUESTO E' SOSPETTO."},
}

static var cur := ""
static var last_t := -1.0


## chiamata a ogni fotogramma dove il giorno avanza (solo mondo aperto, in gioco)
static func tick(m) -> void:
	var p: Dictionary = m.persist
	cur = str(p.get("anom", ""))
	var t: float = m.day_t
	if last_t >= 0.0 and t < last_t - 0.5:       # mezzanotte: e' un altro giorno
		p["day_n"] = int(p.get("day_n", 0)) + 1
	last_t = t
	if not p.has("anom_day"):
		p["anom_day"] = int(p.get("day_n", 0))    # il primo giorno e' normale
		return
	if t >= DAWN and int(p["anom_day"]) != int(p.get("day_n", 0)):
		p["anom_day"] = int(p.get("day_n", 0))
		_pick(m)


static func _pick(m) -> void:
	var pool: Array = []
	var tot := 0.0
	for id in LIST:
		if str(id) == str(m.persist.get("anom", "")):
			continue          # mai la stessa due giorni di fila
		pool.append(str(id))
		tot += float(LIST[id]["w"])
	var r := randf() * tot
	var pick := str(pool[0])
	for id in pool:
		r -= float(LIST[id]["w"])
		if r <= 0.0:
			pick = str(id)
			break
	m.persist["anom"] = pick
	cur = pick
	var d: Dictionary = LIST[pick]
	m.popup(m.player.position + Vector2(0, -30), str(d["n"]), Color(1.0, 0.6, 0.9))
	m.say(str(d["say"]))
	m.snd2("evento_anomalia", "level")
	m.save_game()


## bonus del giocatore (si somma a Player.bv)
static func bonus(k: String) -> float:
	if cur == "" or not LIST.has(cur):
		return 0.0
	return float((LIST[cur].get("bv", {}) as Dictionary).get(k, 0.0))


static func chrono_mult() -> float:
	return float(LIST[cur].get("chrono", 1.0)) if LIST.has(cur) else 1.0


static func enemy_speed() -> float:
	return float(LIST[cur].get("foe_speed", 1.0)) if LIST.has(cur) else 1.0


static func name_now() -> String:
	return str(LIST[cur]["n"]) if LIST.has(cur) else ""
