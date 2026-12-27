class_name Musica
extends RefCounted
## Il DIRETTORE DELLA MUSICA: dice a Sfx (sfx.gd) quali brani cercare in questo momento, dal piu' specifico al piu' generale.
## Per ogni nome si cerca godot/audio/musica/<nome>.ogg|wav|mp3: vince il primo che esiste; se non ne esiste nessuno,
## silenzio (restano i droni ambientali). Quindi basta aggiungere un file col nome giusto, senza toccare il codice.
## Tutti i nomi sono elencati in audio/LEGGIMI.txt. Un evento puo' anche chiedere un brano: main.sfx_node.evento("nome", secondi).
## Ritorna null quando il brano in corso deve continuare (caricamento, dissolvenze, cartelli di storia).

## stati in cui si gioca (o si sta in un menu sopra il gioco): la musica segue il luogo e gli eventi
const ATTIVI := ["play", "dialog", "menu", "craft", "map", "pause", "bestiary", "journal", "options", "controls", "remap", "debug", "travel"]
## modalita' che prendono il comando (main.ufo): classe -> nome del brano
const MODI := {"UfoFlight": "volo_ufo", "CarDrive": "guida_auto", "CarChase": "inseguimento", "Cargo": "carico", "ClimbTower": "scalata_campanile"}


static func chain(m) -> Variant:
	match str(m.state):
		"title", "pick":
			return ["titolo"]
		"dying":
			return ["morte"]
		"win":
			return ["vittoria"]
		"results", "demo_end":
			return ["fine"]
	# lo scontro con l ufo nella radura: la musica del rapimento (audio/musica/radura), dalla cutscene d entrata in poi
	if m.side_scroll_active and str(m.side_scroll_mode) == "temporal_clearing":
		return ["radura"]
	if not ATTIVI.has(str(m.state)):
		return null
	var out: Array = []
	# 1. una modalita' che ha preso il comando (volo in UFO, auto, inseguimento, scalata...)
	if m.ufo != null and is_instance_valid(m.ufo):
		var sc: Script = (m.ufo as Object).get_script()
		var cn := str(sc.get_global_name()) if sc != null else ""
		if MODI.has(cn):
			out.append(MODI[cn])
		if cn != "":
			out.append("modalita_" + cn.to_snake_case())
		out.append("modalita")
	if m.side_road != null:
		var via = m.side_road.play
		if via != null and via.casellante != null and via.casellante.active():
			out.append("casellante")
			out.append("boss")
		elif via != null and via.custode != null and is_instance_valid(via.custode) and not via.custode.fine and via.x >= via.length - GargoyleAnteprima.ARENA_DA:
			out.append("boss_gargoyle")
			out.append("boss")
		out.append("scorrimento")
	# 2. eventi di gameplay: boss, orda, arena della campana
	if m.boss != null and is_instance_valid(m.boss) and m.boss.awake and m.boss.hp > 0.0:
		if str(m.boss_kind) != "":
			out.append(str(m.boss_kind))          # per esempio boss_wraith
		out.append("boss")
	if Story.barn_assault_active(m) or (m.run_mode and m.horde_age > 0.0):
		out.append("orda")
	for a in m.arenas:
		if bool(a.get("active", false)) and not bool(a.get("done", false)):
			out.append("arena")
			break
	# 3. dal power up alla sconfitta del Cavaliere Caduto: "freevillage" (nel mondo aperto)
	# parte quando il suono del power up e' finito (la durata del file evento_powerup) e dura ovunque (anche negli interni) fino al Cavaliere
	var fv: Variant = Story.flags(m).get(Story.FREEVILLAGE, null)
	if fv != null and Time.get_unix_time_from_system() >= float(fv) + float(m.sfx_node.durata("sfx", "evento_powerup")):
		out.append("freevillage")
	# 3b. il power up (la singolarita' del Cronotone)
	match Story.sing(m):
		1:
			out.append("powerup_attesa")
		2:
			out.append("powerup")
	# 4. scontro in corso
	var e = m.nearest_enemy(m.player.position, 120.0)
	if e != null and e.awake:
		out.append("combattimento")
	# 5. il luogo
	var area := str(m.area)
	# 5a. i brani decisi da te in data/musica.json (regole con nomi liberi): hanno la precedenza sul resto del luogo
	var scelti := _regole(m, area)
	if not scelti.is_empty():
		out = scelti + out
	if area in ["d0", Voce.AREA]:
		out.append("prigione_intro")      # una volta sola, poi il loop "prigione"
		out.append("prigione")
	elif area == "world":
		if m.day_light() < 0.3:
			if int(m.cur_bio) >= 0:
				out.append("mondo_bioma_%d_notte" % int(m.cur_bio))
			out.append("mondo_notte")
		if int(m.cur_bio) >= 0:
			out.append("mondo_bioma_%d" % int(m.cur_bio))
		out.append("mondo")
	elif area == "temporal_clearing":
		out.append("radura")
	elif area.begins_with("int|"):
		var parts := area.split("|")
		out.append("interno_" + str(parts[1]))
		out.append("interno")
	elif area != "":
		out.append("dungeon_" + area)
		out.append("dungeon")
	return out


static var _regole_cache: Array = []
static var _regole_lette := false


## data/musica.json: [{"brano": "nome_libero", "area": "d0", "bioma": 3, "boss": "boss_jailer", "combattimento": true, "notte": true}, ...]
## "brano" e' obbligatorio (file audio/musica/<brano>.mp3|ogg|wav, e <brano>_intro per l'intro); gli altri campi sono condizioni, tutte
## da rispettare. "area": nome esatto (d0, world, temporal_clearing, d3...) o inizio con * ("int|*"). Vince la prima regola che combacia.
static func _regole(m, area: String) -> Array:
	if not _regole_lette:
		_regole_lette = true
		var f := FileAccess.open("res://data/musica.json", FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Array:
				_regole_cache = j
	var out: Array = []
	for r in _regole_cache:
		if not (r is Dictionary) or not r.has("brano"):
			continue
		if r.has("area"):
			var a := str(r["area"])
			if a.ends_with("*"):
				if not area.begins_with(a.trim_suffix("*")):
					continue
			elif a != area:
				continue
		if r.has("bioma") and int(r["bioma"]) != int(m.cur_bio):
			continue
		if r.has("boss"):
			var b = m.boss
			if b == null or not is_instance_valid(b) or not b.awake or b.hp <= 0.0 or str(m.boss_kind) != str(r["boss"]):
				continue
		if r.has("combattimento"):
			var e = m.nearest_enemy(m.player.position, 120.0)
			if (e != null and e.awake) != bool(r["combattimento"]):
				continue
		if r.has("notte") and (m.day_light() < 0.3) != bool(r["notte"]):
			continue
		out.append(str(r["brano"]))
	return out
