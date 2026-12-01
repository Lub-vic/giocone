class_name ClockTest
extends RefCounted
## Prova (--clocktest): fa scorrere l'orologio della storia e controlla che ogni appuntamento scatti al suo minuto, che
## aspetti i requisiti (livelli, luoghi, pagine) e che rispetti chi e' occupato. Non salva la partita.

static var errors: Array[String] = []


static func check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
	print("OROLOGIO ", "ok      " if ok else "ERRORE  ", what)


static func at(m, minutes: float) -> void:
	StoryClock.jump(m, minutes * 60.0)


static func run(m) -> void:
	errors.clear()
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	m.state = "play"
	m.ensure_area(m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 2)
	m.player.position = m.cell_pos(m.SEEDS[0] + Vector2i(0, 6))
	for i in 40:
		await m.get_tree().process_frame
	# da qui in poi niente fotogrammi in mezzo: gli stati si controllano a mano
	StoryClock.enforced = true
	m.state = "play"
	m.enemies.clear()
	m.player.hp = m.player.max_hp

	# l'orologio parte all'uscita dalle celle
	m.persist["play_t"] = 500.0
	m.persist.erase(StoryClock.T0)
	Story.on_prison_exit(m)
	check(StoryClock.now(m) < 0.01, "l'orologio parte da zero all'uscita dalle celle")
	m.persist["play_t"] = 590.0
	check(absf(StoryClock.now(m) - 90.0) < 0.01, "conta il tempo di gioco da quel momento")

	# rapimento al minuto 1
	at(m, 0.9)
	check(not StoryClock.ready(m, "rapimento"), "rapimento: non prima del minuto 1")
	check(StoryClock.ready(m, "rapimento", 0.0), "rapimento: subito, arrivando al villaggio")
	at(m, 1.01)
	check(StoryClock.ready(m, "rapimento"), "rapimento: al minuto 1")

	# chi e' occupato ha fino a 2 minuti
	at(m, 4.01)
	m.player.hp = m.player.max_hp * 0.1
	check(not StoryClock.ready(m, "rapimento"), "con poca vita aspetta")
	m.persist["play_t"] = float(m.persist["play_t"]) + 121.0
	check(StoryClock.ready(m, "rapimento"), "dopo 2 minuti nel mondo parte comunque")
	m.player.hp = m.player.max_hp
	at(m, 4.01)
	m.area = "int|prova"
	check(not StoryClock.ready(m, "rapimento"), "in un interno aspetta")
	m.persist["play_t"] = float(m.persist["play_t"]) + 600.0
	check(not StoryClock.ready(m, "rapimento"), "in un interno non parte nemmeno dopo l'attesa")
	m.area = "world"
	check(StoryClock.ready(m, "rapimento"), "appena fuori, parte")

	# la singolarita' si chiude al minuto 9, ma dura almeno 3 minuti
	var f := Story.flags(m)
	f.erase(Story.INV)
	at(m, 6.0)
	Story.start_sing(m)
	Story.power_up(m)
	m.state = "play"
	at(m, 8.9)
	Story._sing_clock(m)
	check(Story.sing(m) == 2, "singolarita' ancora aperta prima del minuto 9")
	at(m, 9.01)
	Story._sing_clock(m)
	check(Story.sing(m) == 0, "singolarita' chiusa al minuto 9")
	at(m, 20.0)
	Story.start_sing(m)
	Story.power_up(m)
	m.state = "play"
	Story._sing_clock(m)
	check(Story.sing(m) == 2, "presa tardi, dura comunque qualche minuto")
	at(m, 23.1)
	Story._sing_clock(m)
	check(Story.sing(m) == 0, "presa tardi, poi si chiude")
	m.player.boost = false
	m.player.apply_stats()
	m.player.hp = m.player.max_hp
	f[Story.INV] = true

	# fienile: contadino al minuto 29, e solo se le tappe precedenti sono fatte
	_barn_reset(m, Missions.BARN_STAGE - 1)
	at(m, 40.0)
	Story._barn_update(m, 1.0)
	check(Story.barn_status(m) == "", "fienile: senza i requisiti non parte, anche in ritardo")
	_barn_reset(m, Missions.BARN_STAGE)
	at(m, 15.0)
	Story._barn_update(m, Story.BARN_DELAY + 1.0)
	check(Story.barn_status(m) == "", "fienile: chi corre aspetta il suo minuto")
	check(Story.objective(m).begins_with("PREPARATI"), "mentre si aspetta si e' liberi di prepararsi: " + Story.objective(m))
	check(not StoryClock.warn(m, "fienile"), "nessun preavviso al minuto 15")
	at(m, 27.2)
	check(StoryClock.warn(m, "fienile"), "preavviso al minuto 27")
	check(not StoryClock.warn(m, "fienile"), "il preavviso suona una volta sola")
	at(m, 29.01)
	Story._barn_update(m, 1.0)
	check(Story.barn_status(m) == "approach", "fienile: il contadino arriva al minuto 29")
	_barn_reset(m, Missions.BARN_STAGE)
	at(m, 41.0)
	Story._barn_update(m, Story.BARN_DELAY + 1.0)
	check(Story.barn_status(m) == "approach", "fienile: chi e' in ritardo lo ha appena e' pronto")
	if is_instance_valid(Story.barn_runner):
		Story.barn_runner.queue_free()
	Story.barn_runner = null

	# la fine del fienile viene ricordata e tiene a distanza la radura
	at(m, 31.0)
	Story._finish_barn_assault(m)
	m.state = "play"      # il contadino parla: il dialogo si chiude
	check(absf(float(m.persist.get(StoryClock.BARN_END, 0.0)) - 31.0 * 60.0) < 1.0, "si ricorda quando il fienile e' finito")
	check(absf(StoryClock.due_at(m, "radura") - 60.0 * 60.0) < 1.0, "radura al minuto 60")
	m.persist[StoryClock.BARN_END] = 45.0 * 60.0
	check(absf(StoryClock.due_at(m, "radura") - 67.0 * 60.0) < 1.0, "fienile finito al 45: la radura passa al 67")
	m.persist[StoryClock.BARN_END] = 31.0 * 60.0

	# radura: chi e' salito in fretta non la anticipa
	m.persist["journey"] = Missions.RADURA_STAGE
	m.persist["journey_v"] = Missions.VERSION
	f.erase("radura_done")
	var spot := Missions.radura_cell(m)
	check(spot.x >= 0, "c'e' un posto per la radura")
	at(m, 40.0)
	check(Missions.target(m) == null, "prima dell'ora nessuna freccia verso la radura")
	check(Missions.text(m).begins_with("PREPARATI"), "obiettivo di attesa: " + Missions.text(m))
	m.player.position = m.cell_pos(spot)
	Missions.update(m)
	check(not m.side_scroll_active, "al minuto 40 la radura non si apre")
	at(m, 60.01)
	check(Missions.target(m) != null, "al minuto 60 la freccia indica la radura")
	# in ritardo con i requisiti: appena soddisfatti si parte
	m.persist["journey"] = Missions.RADURA_STAGE - 1
	at(m, 75.0)
	Missions.update(m)
	check(not m.side_scroll_active, "senza il livello richiesto la radura non si apre, anche tardi")
	m.persist["journey"] = Missions.RADURA_STAGE
	Missions.update(m)
	check(m.side_scroll_active, "con i requisiti, passato il minuto, si apre arrivando")

	print("OROLOGIO ESITO=", "OK" if errors.is_empty() else "FALLITO (%d errori)" % errors.size())
	m.get_tree().quit(0 if errors.is_empty() else 1)


static func _barn_reset(m, step: int) -> void:
	m.persist["journey"] = step
	m.persist["journey_v"] = Missions.VERSION
	m.persist.erase(StoryClock.BARN_END)
	Story.flags(m).erase(Story.BARN_ASSAULT)
	if is_instance_valid(Story.barn_runner):
		Story.barn_runner.queue_free()
	Story.barn_runner = null
	Story.barn_runtime = false
	Story.barn_wait = 0.0
	m.state = "play"

