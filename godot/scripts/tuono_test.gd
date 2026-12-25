class_name TuonoTest
extends RefCounted
## Prova (--tuonotest): un finto giocatore attraversa le fonderie fino a Tuono; scatti in user://tuono_*.png e un
## riepilogo. Con --tuonoboss parte dall'ultima piazza (da registrare con --write-movie). Non salva la partita.


static var USED := {}


static func run(m) -> void:
	m.auto_doors = false
	for i in 20:
		await m.get_tree().process_frame
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.spawns.clear()
	m.enemies.clear()
	m.persist.erase("tuono")
	m.player.spells = ["fulmine", "nova"]
	var spec := Tuono.road_spec(m)
	print("TUONO strada celle=", (spec.get("lista", []) as Array).size())
	if spec.is_empty():
		m.get_tree().quit(1)
		return
	m.player.position = m.cell_pos((spec["lista"] as Array)[12])
	m.ensure_area(m.player.position, 2)
	if not Tuono.begin(m):
		print("TUONO ERRORE: non parte")
		m.get_tree().quit(1)
		return
	var play: SidePlay = m.side_road.play
	var t: Tuono = play.tuono
	play.use_auto = true
	var boss_only := OS.get_cmdline_user_args().has("--tuonoboss")
	if boss_only:
		t.arena = Tuono.ARENE.size() - 1
		t.hero.x = t.arena_x() - Tuono.HALF - 1.0
		t.heart_x = t.hero.x - 2.0
	if OS.get_cmdline_user_args().has("--tuonogo"):      # solo il GO fra una piazza e l altra
		t.arena = 1
		t.hero.x = t.arena_x() - Tuono.HALF * 2.0
		t.heart_x = t.hero.x - 2.0
		for i in 400:
			await m.get_tree().process_frame
			if i > 90 and fposmod(t.clock, 0.8) < 0.2:
				break
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://tuono_go.png")
		print("TUONO go: gruppo ", t.group)
		m.get_tree().quit()
		return
	var film := OS.has_feature("movie")
	var shot := 0
	var seen := {}
	var n := 0
	while is_instance_valid(m) and m.side_road != null and n < 60 * 60 * 6:
		n += 1
		_bot(m, t, play, n)
		# per il filmato di Tuono: regge abbastanza da mostrare tutte le sue mosse
		if boss_only and t.boss() != null and n < 30 * 35:
			t.boss().f.hp = maxf(t.boss().f.hp, Tuono.BOSS_HP * (0.7 if n < 30 * 22 else 0.45))
		if n % 600 == 0:
			var where := []
			for e: Tuono.Foe in t.foes:
				where.append("%s %.1f %.1f %s hp%d" % [e.kind, e.f.x - t.hero.x, e.z - t.z, e.state, int(e.f.hp)])
			print("TUONO n=", n, " piazza=", t.arena, " gruppo=", t.group, " x=", snappedf(t.hero.x, 0.1), " ", where)
		await m.get_tree().process_frame
		if m.side_road == null:
			break
		var b: Tuono.Foe = t.boss()
		var key := "piazza%d_%d" % [t.arena, t.group] if t.locked() else ""
		if b != null and b.state in ["entra", "lama", "salto", "urlo"]:
			key = "boss_" + b.state
		if t.fine != "":
			key = "fine_" + t.fine
		if t.spell != "" and t.spell_t > 0.34:
			key = "magia_" + t.spell
		if not film and key != "" and not seen.has(key) and shot < 20:
			if not key.begins_with("magia"):
				for i in 24:
					_bot(m, t, play, n + i)
					await m.get_tree().process_frame
			if m.side_road == null:
				break
			seen[key] = true
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("user://tuono_%02d_%s.png" % [shot, key])
			# il carretto deve essere sempre in vista: e' la cosa da difendere
			var on_screen: Vector2 = (m.skin as W3DSkin).cam.unproject_position(t.heart.position + Vector3(0, 0.8, 0))
			print("TUONO scatto ", key, " cuore a schermo ", on_screen.round(), " costo strada ", snappedf(Tuono._view_cost(m.skin, spec["lista"]), 0.01))
			shot += 1
		if film and n > 30 * 150:
			break
	print("TUONO mosse usate: ", USED, " colpi subiti: ", Tuono.hits_taken)
	print("TUONO fotogrammi=%d piazza=%d fine=%s vinto=%s scatti=%s" % [n, t.arena, t.fine, bool(m.persist.get("tuono", false)), seen.keys()])
	m.get_tree().quit()


## insegue il piu' vicino, colpisce a tiro, salta l'anello, si sposta dall'urlo, usa le magie nella mischia
static func _bot(m, t: Tuono, play: SidePlay, n: int) -> void:
	var p: Player = m.player
	p.hp = maxf(p.hp, p.max_hp * 0.35)
	t.heart_hp = maxf(t.heart_hp, 25.0)
	var best: Tuono.Foe = null
	for e: Tuono.Foe in t.foes:
		if e.state != "morto" and (best == null or absf(e.f.x - t.hero.x) < absf(best.f.x - t.hero.x)):
			best = e
	var out := {"x": 1.0, "z": 0.0, "jump": false, "attack": false, "heavy": false, "dodge": false, "spell1": false, "spell2": false}
	if t.hero.move != "":
		USED[t.hero.move] = int(USED.get(t.hero.move, 0)) + 1
	if best != null:
		var dx: float = best.f.x - t.hero.x
		out["x"] = signf(dx) if absf(dx) > 1.2 else (0.001 * signf(dx))
		out["z"] = clampf((best.z - t.z) * 3.0, -1.0, 1.0)
		if absf(dx) < 1.5 and absf(best.z - t.z) < 0.5:
			if signf(dx) != t.hero.face:
				t.hero.face = signf(dx)
			out["attack"] = n % 11 == 0
			if n % 37 == 0:
				out["heavy"] = true          # calcio, e col montante dietro
			if n % 113 == 0:
				out["attack"] = true         # insieme: la presa
				out["heavy"] = true
			if n % 83 == 0:
				out["jump"] = true
		if t.hero.h > 0.3 and n % 5 == 0:
			out["heavy"] = n % 10 == 0       # in aria: volo o schianto
			out["attack"] = n % 10 != 0
		if best.state == "urlo":
			out["z"] = 1.0 if t.z < 0.0 else -1.0
		if t.foes.size() > 2 and p.mana > p.max_mana * 0.6 and n % 90 == 0:
			out["spell2" if n % 180 == 0 else "spell1"] = true
	for th: Dictionary in t.things:
		if th["kind"] == "anello" and absf(absf(t.hero.x - float(th["x"])) - float(th["r"])) < 1.0:
			out["jump"] = true
	play.auto = out
