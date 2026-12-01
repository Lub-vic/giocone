class_name ClimbBoss
extends RefCounted
## IL CAMPANARO, il custode della cella campanaria. Regole indipendenti dalla vista: la stessa magia orizzontale
## della scalata colpisce la mano rimasta a terra e poi il volto scoperto. Le posizioni sono in cubi delle figure.

const MAX_HP := 36.0
const SOULS := 2600
const WAKE_DELAY := 1.1
const OPEN_TIME := 1.85
const HAND_TIME := 1.05
const TOLL_SPEED := 52.0

var r                         # ClimbRules, senza tipo per non chiudere il riferimento circolare
var u := 0.0
var hp := MAX_HP
var max_hp := MAX_HP
var state := "sleep"          # sleep, idle, raise, down, toll_tel, toll, dead
var state_t := 0.0
var cool := 0.0
var open := 0.0
var lift := 0.0
var phase := 1
var pattern := 0
var attack_u := 0.0
var attack_side := 1.0
var hurt_flash := 0.0
var dead_t := 0.0
var waves: Array = []         # {u, v, delay, hit}: le onde del rintocco percorrono la passerella


func _init(rules) -> void:
	r = rules
	u = float(r.goal_u) + 12.0
	reset()


func reset() -> void:
	hp = MAX_HP
	state = "sleep"
	state_t = 0.0
	cool = 0.0
	open = 0.0
	lift = 0.0
	phase = 1
	pattern = 0
	attack_u = u - 18.0
	attack_side = 1.0
	hurt_flash = 0.0
	dead_t = 0.0
	waves.clear()


## usato dalle prove e dagli strumenti debug, mai dal normale combattimento
func force_defeat() -> void:
	hp = 0.0
	state = "dead"
	dead_t = 2.0
	open = 0.0
	lift = 0.0
	waves.clear()


func engaged() -> bool:
	return not r.no_foes and state != "sleep" and state != "dead" and int(r.h["f"]) == r.top


func defeated() -> bool:
	return state == "dead" and dead_t >= 1.6


func head_u() -> float:
	return u - (5.0 if open > 0.0 else 0.0)


func _go(next: String) -> void:
	state = next
	state_t = 0.0


func _speed() -> float:
	return 1.0 if phase == 1 else 1.22


func _wake() -> void:
	_go("idle")
	cool = WAKE_DELAY
	r.emit("boss_sveglia", u, r.floor_y(r.top, u))


func _choose() -> void:
	pattern += 1
	if pattern % 3 == 0:
		_start_toll()
	else:
		_start_slam()


func _start_slam() -> void:
	# Il bersaglio si ferma all'inizio della carica: il cerchio a terra dice dove non stare.
	attack_u = clampf(float(r.h["u"]), u - 28.0, u - 12.0)
	attack_side = 1.0 if pattern % 2 else -1.0
	_go("raise")
	r.emit("boss_carica", attack_u, r.floor_y(r.top, attack_u), int(attack_side))


func _start_toll() -> void:
	attack_side = 1.0
	_go("toll_tel")
	r.emit("boss_carica_rintocco", u, r.floor_y(r.top, u) + 20.0)


func _slam() -> void:
	_go("down")
	var y: float = r.floor_y(r.top, attack_u)
	r.emit("boss_slam", attack_u, y, int(attack_side))
	if absf(float(r.h["u"]) - attack_u) < 11.0 and float(r.h["y"]) - y < 14.0:
		_hurt_hero(32)


func _open_face() -> void:
	open = OPEN_TIME / _speed()
	_go("idle")
	cool = 1.0
	r.emit("boss_aperto", head_u(), r.floor_y(r.top, head_u()) + 16.0)


func _toll() -> void:
	_go("toll")
	var y: float = r.floor_y(r.top, u)
	waves.append({"u": u - 8.0, "v": -TOLL_SPEED * _speed(), "delay": 0.0, "hit": false})
	if phase == 2:
		waves.append({"u": u - 8.0, "v": -TOLL_SPEED * _speed(), "delay": 0.58, "hit": false})
	r.emit("boss_rintocco", u, y + 12.0)
	open = 1.25


func _hurt_hero(percent: int) -> void:
	if int(r.h["f"]) != r.top or r.h["state"] == "dead" or float(r.h["inv"]) > 0.0:
		return
	r.h["inv"] = 1.4
	r.emit("male", r.h["u"], float(r.h["y"]) + 12.0, percent)


func _hurt(amount: float, at_u: float, at_y: float) -> void:
	if state == "dead":
		return
	hp = maxf(0.0, hp - amount)
	hurt_flash = 0.18
	r.emit("boss_colpito", at_u, at_y, int(amount))
	if hp <= MAX_HP * 0.5 and phase == 1:
		phase = 2
		cool = minf(cool, 0.7)
		r.emit("boss_furia", u, r.floor_y(r.top, u) + 24.0)
	if hp <= 0.0:
		_die()


func _die() -> void:
	hp = 0.0
	_go("dead")
	dead_t = 0.0
	open = 0.0
	lift = 0.0
	waves.clear()
	r.emit("boss_morto", u, r.floor_y(r.top, u) + 18.0, SOULS)


## Chiamato dopo il movimento dei dardi e prima che quelli consumati vengano eliminati.
func bolt_hits() -> void:
	if r.no_foes or state in ["sleep", "dead"] or int(r.h["f"]) != r.top:
		return
	var floor: float = r.floor_y(r.top, u)
	for m: Dictionary in r.bolts:
		if float(m["far"]) <= 0.0:
			continue
		var mu := float(m["u"])
		var my := float(m["y"])
		# La mano abbattuta offre una finestra sicura ma breve.
		if state == "down" and absf(mu - attack_u) < 7.5 and my >= floor + 1.0 and my <= floor + 17.0:
			m["far"] = 0.0
			_hurt(1.0, attack_u, floor + 7.0)
			continue
		# Il volto si abbassa dopo il colpo: qui la magia fa il doppio.
		if open > 0.0 and absf(mu - head_u()) < 7.0 and my >= floor + 6.0 and my <= floor + 23.0:
			m["far"] = 0.0
			_hurt(2.0, head_u(), floor + 15.0)
			continue
		# Cappuccio, ferro e saio rimandano indietro le scintille: niente danno a distanza gratuita.
		if absf(mu - u) < 8.0 and my >= floor and my <= floor + 38.0:
			m["far"] = 0.0
			r.emit("boss_parato", mu, my)


func _update_waves(dt: float) -> void:
	var floor: float = r.floor_y(r.top, u)
	for w: Dictionary in waves:
		w["delay"] = maxf(0.0, float(w["delay"]) - dt)
		if float(w["delay"]) > 0.0:
			continue
		w["u"] = float(w["u"]) + float(w["v"]) * dt
		if not bool(w["hit"]) and absf(float(r.h["u"]) - float(w["u"])) < 4.5 and float(r.h["y"]) - floor < 11.0:
			w["hit"] = true
			_hurt_hero(24)
	var left := float(r.floors[r.top]["a"]) - 16.0
	waves = waves.filter(func(w): return float(w["u"]) > left)


func step(dt: float) -> void:
	hurt_flash = maxf(0.0, hurt_flash - dt)
	if state == "dead":
		dead_t += dt
		return
	if r.no_foes or int(r.h["f"]) != r.top:
		return
	# L'ultimo enigma resta un respiro prima del boss: il gigante si desta quando il sigillo cede.
	if not bool(r.puzzles.of("fulmine")["solved"]):
		return
	if state == "sleep":
		_wake()
		return
	# Il busto chiude il fondo della passerella; non si puo' attraversarlo per saltare il combattimento.
	if r.h["state"] in ["walk", "air"] and float(r.h["u"]) > u - 7.0:
		r.h["u"] = u - 7.0
		r.h["vu"] = minf(0.0, float(r.h["vu"]))
	if r.h["state"] == "dead":
		return
	state_t += dt
	open = maxf(0.0, open - dt)
	cool -= dt
	lift = 0.0
	match state:
		"idle":
			if cool <= 0.0 and open <= 0.0:
				_choose()
		"raise":
			lift = clampf(state_t / (0.95 / _speed()), 0.0, 1.0)
			if state_t >= 0.95 / _speed():
				_slam()
		"down":
			if state_t >= HAND_TIME / _speed():
				_open_face()
		"toll_tel":
			lift = clampf(state_t / (1.05 / _speed()), 0.0, 1.0)
			if state_t >= 1.05 / _speed():
				_toll()
		"toll":
			if state_t >= 0.65:
				_go("idle")
				cool = 1.25
	_update_waves(dt)

