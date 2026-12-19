class_name Debito
extends RefCounted
## IL PRIMO DEBITO (STORIA.md, Atto V): ogni caduto rialzato con l'incantesimo del libro (necro.gd) e' stato annotato in
## persist["debito_morti"]. Nella Cripta, mentre il Signore combatte, quei morti tornano a riscuotere: a ondate, con il velo
## viola di quando stavano dalla parte di Kilgore, dalla parte del Signore. Ognuno torna una volta sola
## (persist["debito_pagato"] conta quanti sono gia' tornati). Chi non ha rialzato nessuno non li incontra.

const BOSS := "vampire"
const PRIMA := 4.0          # secondi dall'inizio dello scontro alla prima ondata
const OGNI := 22.0          # secondi fra un'ondata e l'altra
const ONDATA := 4           # quanti per ondata
const INSIEME := 7          # quanti al massimo in piedi insieme
const MAX := 24             # oltre questi il debito si paga in forza, non in numero
const PAGATO := "debito_pagato"

static var _t := -1.0
static var _detto := false


static func dovuti(m) -> Array:
	var morti: Array = m.persist.get("debito_morti", [])
	var gia := int(m.persist.get(PAGATO, 0))
	return morti.slice(gia, mini(morti.size(), MAX))


## a ogni fotogramma di gioco (main.gd)
static func step(m, dt: float) -> void:
	var bb = m.boss      # il boss puo' essere appena stato liberato: niente tipo prima del controllo
	if bb == null or not is_instance_valid(bb):
		_t = -1.0
		return
	var b: Enemy = bb
	if b == null or not is_instance_valid(b) or str(b.kind) != BOSS or b.dying or m.run_mode:
		_t = -1.0
		return
	if _t < 0.0:
		_t = PRIMA
		_detto = false
	_t -= dt
	if _t > 0.0:
		return
	_t = OGNI
	var restano := dovuti(m)
	if restano.is_empty():
		return
	var in_piedi := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.has_meta("debito") and not e.dying:
			in_piedi += 1
	var n := mini(mini(ONDATA, INSIEME - in_piedi), restano.size())
	if n <= 0:
		return
	var forza := 1.0 + maxf(0.0, (m.persist.get("debito_morti", []) as Array).size() - MAX) * 0.03
	var fatti := 0
	for i in n:
		var kind := str(restano[i])
		var at := _posto(m, i, n)
		if at == Vector2.INF:
			continue
		var e: Enemy = m.spawn_enemy(kind, at, 1.0, false, Color.WHITE)
		if e == null:
			continue
		e.set_meta("debito", true)
		e.max_hp *= forza
		e.hp = e.max_hp
		e.awake = true
		e.set_process(true)
		m.burst(at, Necro.VIOLET, 20, 55.0, 0.7)
		fatti += 1
	if fatti == 0:
		return
	m.persist[PAGATO] = int(m.persist.get(PAGATO, 0)) + fatti
	m.snd2("debito_ritorno", "roar")
	m.shake(5.0)
	if not _detto:
		_detto = true
		m.say("QUELLI CHE HAI RIALZATO SONO TORNATI. ORA STANNO DALLA SUA PARTE")


## attorno a Kilgore, a distanza di passo, dove si sta in piedi
static func _posto(m, i: int, n: int) -> Vector2:
	for k in 8:
		var a := TAU * (float(i) + randf() * 0.6) / float(n) + float(k) * 0.4
		var at: Vector2 = m.player.position + Vector2.from_angle(a) * randf_range(56.0, 88.0)
		if m.free_at(at, 5.0):
			return at
	return Vector2.INF
