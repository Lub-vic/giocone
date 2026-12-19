class_name CaneAlleato
extends Ally
## IL CANE DELLA VETTA (STORIA.md, «L'ospite della vetta»): ucciso l'uomo in pelliccia (cane_cine.gd) l'husky segue
## Kilgore nel mondo e morde i nemici. Non muore e non resta indietro: se lo abbattono, se si e' troppo lontani o si
## torna da un interno, sparisce e dopo un poco RICOMPARE all'improvviso da qualche parte vicino (il mistero).
## Ogni tanto un nemico che finisce lui non lascia niente: lo ASSIMILA (persist["cane_assimilati"], servira' alla Cosa).
## SEGNALI PREMONITORI, sempre piu' spessi: si ferma a fissare il buio ringhiando, una scossa gli attraversa il corpo;
## i nemici non lo attaccano mai (main.pick_target lo salta).
## Chiusa la SECONDA FRATTURA (Atto IV) se ne va per sempre: la trasformazione non si evita. Diventa la Cosa.
##
## Stato in Story.flags["cane_vetta"]: "salvato" (alleato) -> "andato" (partito per la frattura).

const FLAG := "cane_vetta"
const ASSIMILATI := "cane_assimilati"
const FRATTURE := ["boss_hanged", "boss_ooze", "boss_yeti"]
const LONTANO := 42.0 * 16.0       # oltre questa distanza sparisce (e poi ricompare)
const ASSENZA := Vector2(18.0, 55.0)   # secondi di assenza, da..a
const COMPARE := 9.0 * 16.0        # quanto lontano da Kilgore ricompare
const MORSO := 0.85                # secondi fra un morso e l'altro
const PRESA := 0.3                 # probabilita' che il colpo finale sia un'assimilazione

static var cane: CaneAlleato = null
static var via_t := 4.0            # > 0: assente, ricompare allo zero
static var _segno_t := 40.0

var scossa := 0.0                  # secondi di convulsione (la pelle 3D lo fa tremare)
var fissa := 0.0                   # secondi in cui si ferma a guardare il buio
var fissa_dir := Vector2.ZERO
var morde := 0.0                   # secondi di animazione del morso


# ------------------------------------------------------------------ dal gioco
static func reset() -> void:
	if cane != null and is_instance_valid(cane):
		if cane.main != null:
			cane.main.allies.erase(cane)
		cane.queue_free()
	cane = null
	via_t = 4.0


static func stato(m) -> String:
	return str(Story.flags(m).get(FLAG, ""))


## a ogni fotogramma di gioco (main.gd, accanto a Necro.step)
static func step(m, dt: float) -> void:
	if stato(m) != "salvato":
		if cane != null and is_instance_valid(cane):
			_sparisci(m, false)
		return
	if _fratture_chiuse(m) >= 2:
		_parte(m)
		return
	var dove_si_puo: bool = m.area == "world" and m.side_road == null and not m.side_scroll_active and m.ufo == null \
		and m.state == "play" and (m.player.veh as Dictionary).is_empty() and not Stealth.on
	if cane != null and (not is_instance_valid(cane) or cane.is_queued_for_deletion() or cane.get_parent() != m.ents):
		# l'area e' cambiata (clear_area/stash_world): il vecchio cane non deve tornare col mondo messo da parte
		if is_instance_valid(cane):
			m.allies.erase(cane)
			cane.queue_free()
		cane = null
		via_t = randf_range(ASSENZA.x * 0.4, ASSENZA.y * 0.5)
	if cane == null:
		if not dove_si_puo:
			return
		via_t -= dt
		if via_t <= 0.0:
			_ricompare(m)
		return
	if not dove_si_puo:
		_sparisci(m, false)
		return
	if cane.position.distance_to(m.player.position) > LONTANO:
		_sparisci(m, false)
		return
	_segni(m, dt)


## appena ucciso l'uomo della vetta: il cane e' li', accanto a Kilgore
static func dopo_la_scena(m, dove: Vector2) -> void:
	via_t = 0.0
	_metti(m, dove)


static func _fratture_chiuse(m) -> int:
	var n := 0
	for b in FRATTURE:
		if m.persist["bosses"].has(b):
			n += 1
	return n


static func _metti(m, at: Vector2) -> void:
	var c := CaneAlleato.new()
	c.figura = "husky"
	c.setup(m)
	c.spr.visible = false
	c.max_hp = 60.0 + 6.0 * m.player.lv
	c.hp = c.max_hp
	c.dmg = 7.0 + m.player.lv * 0.8 + m.player.bd() * 0.7
	c.rate = MORSO
	c.speed = 92.0
	c.scl = 1.0
	c.position = at
	c.set_meta("cane", true)
	m.ents.add_child(c)
	m.allies.append(c)
	cane = c


## ricompare dove Kilgore non guardava: di lato o alle spalle, mai in mezzo a un muro
static func _ricompare(m) -> void:
	var back: Vector2 = -(m.player.face as Vector2) if (m.player.face as Vector2).length() > 0.1 else Vector2(0, 1)
	for k in 12:
		var dir := back.rotated(randf_range(-1.6, 1.6))
		var at: Vector2 = m.player.position + dir * COMPARE * randf_range(0.8, 1.3)
		if m.solid_at(at):
			continue
		_metti(m, at)
		return
	via_t = 3.0


static func _sparisci(m, ferito: bool) -> void:
	if cane != null and is_instance_valid(cane):
		m.allies.erase(cane)
		if ferito:
			m.burst(cane.position, Color(0.15, 0.1, 0.12), 14, 50.0, 0.6)
			m.snd2("cane_guaito", "hurt")
		cane.queue_free()
	cane = null
	via_t = randf_range(ASSENZA.x, ASSENZA.y)


## la seconda frattura e' chiusa: l'ultima volta lo si vede andare via verso la palude, e non torna
static func _parte(m) -> void:
	Story.flags(m)[FLAG] = "andato"
	if cane != null and is_instance_valid(cane) and m.area == "world":
		cane.scossa = 2.4
		m.snd2("cane_ringhio", "roar")
		m.shake(3.0)
		var c := cane
		m.allies.erase(c)
		cane = null
		var tw := c.create_tween()
		tw.tween_interval(2.4)
		tw.tween_callback(func():
			if is_instance_valid(c):
				m.burst(c.position, Color(0.12, 0.08, 0.1), 30, 70.0, 0.9)
				c.queue_free())
	else:
		reset()
	m.save_game()


## segnali premonitori: piu' frequenti quanti piu' nemici ha assimilato e quante piu' fratture sono chiuse
static func _segni(m, dt: float) -> void:
	_segno_t -= dt
	if _segno_t > 0.0 or cane.morde > 0.0:
		return
	var presi: int = (m.persist.get(ASSIMILATI, []) as Array).size()
	var urgenza := clampf(presi / 12.0 + _fratture_chiuse(m) * 0.35, 0.0, 1.0)
	_segno_t = lerpf(150.0, 45.0, urgenza) * randf_range(0.7, 1.3)
	if presi == 0 and _fratture_chiuse(m) == 0 and randf() < 0.5:
		return
	if randf() < 0.55:
		cane.fissa = randf_range(2.5, 4.5)
		cane.fissa_dir = Vector2.from_angle(randf() * TAU)
		m.snd2("cane_ringhio", "roar")
	else:
		cane.scossa = randf_range(0.5, 0.9) + urgenza * 0.6
		m.snd2("cane_scossa", "hit")


# ------------------------------------------------------------------ il cane
func _process(dt: float) -> void:
	if main == null or main.state != "play":
		return
	t += dt
	cd -= dt
	flash = maxf(0.0, flash - dt)
	scossa = maxf(0.0, scossa - dt)
	morde = maxf(0.0, morde - dt)
	if fissa > 0.0:
		fissa -= dt
		return      # fermo, rigido, guarda il buio: niente lo smuove
	var pl: Player = main.player
	var target: Enemy = null
	var bd2 := 120.0 * 120.0
	for e in main.enemies:
		if not is_instance_valid(e) or not e.awake or e.dying:
			continue
		var d2 := position.distance_squared_to(e.position)
		if d2 < bd2 and e.position.distance_squared_to(pl.position) < 160.0 * 160.0:
			bd2 = d2
			target = e
	if target != null:
		var to := target.position - position
		if to.length() > target.radius + 7.0:
			main.move_body(self, to.normalized() * speed * dt, radius)
		elif cd <= 0.0:
			cd = rate
			morde = 0.45
			var fine := target.hp <= dmg * 1.6 and not target.is_boss and not target.champ
			if fine and randf() < PRESA:
				_assimila(target)
			target.hurt(dmg, to.normalized(), 40.0, false)
			main.snd2("cane_morso", "hit")
	else:
		var side := Vector2(-pl.face.y, pl.face.x) if (pl.face as Vector2).length() > 0.1 else Vector2.RIGHT
		var goal: Vector2 = pl.position + side * 20.0 - (pl.face as Vector2) * 10.0
		var gv := goal - position
		if gv.length() > 14.0:
			var fast := gv.length() > 70.0
			main.move_body(self, gv.normalized() * speed * (1.5 if fast else 0.8) * dt, radius)


## il nemico non cade: si piega verso il cane e sparisce, senza lasciare niente
func _assimila(e: Enemy) -> void:
	e.set_meta("assimilato", true)
	var presi: Array = main.persist.get(ASSIMILATI, [])
	presi.append(str(e.kind))
	if presi.size() > 60:
		presi.pop_front()
	main.persist[ASSIMILATI] = presi
	main.burst(e.position, Color(0.18, 0.05, 0.1), 16, 30.0, 0.8)
	main.burst(position, Color(0.4, 0.05, 0.12), 8, 18.0, 0.6)
	scossa = 0.4
	if presi.size() == 1:
		main.say("IL CANE SI CHINA SU QUELLO CHE RESTA. QUANDO RIALZA IL MUSO, NON RESTA NIENTE")


func hurt(d: float) -> void:
	hp -= d
	flash = 0.1
	main.burst(position, Color(0.7, 0.1, 0.15), 4, 30.0, 0.3)
	if hp <= 0.0:
		CaneAlleato._sparisci(main, true)


func _draw() -> void:
	pass
