extends RefCounted
## Tutorial mentre si gioca: un suggerimento alla volta in basso, senza fermare il gioco. Compare quando serve e
## sparisce appena si fa l'azione (o dopo un po'). Chi l'azione la fa prima non lo vede. In cella solo le basi; i
## comandi che servono all'aperto (zoom, mappa) arrivano solo una volta usciti. Unica eccezione che ferma il tempo:
## alla prima evocazione del Cronotone si insegna a scagliare l'oggetto. I tasti sono quelli del dispositivo in uso, anche se rimappati.

const SHOW_MAX := 12.0     # dopo tanto il suggerimento se ne va da solo
const DONE_HOLD := 0.8     # azione fatta: resta ancora un attimo, in verde
const GAP := 2.5           # respiro fra un suggerimento e l'altro
const NEAR := 150.0        # "c'e' un nemico vicino"

# in ordine di precedenza
const BASE := ["move", "aim", "attack", "dash", "parry", "heavy", "spell", "lock", "flask", "interact", "swap", "item", "bag", "pause"]
const OUT := ["camera", "map"]
## i poteri del tempo, dal recupero dell'apparecchio in poi: prima evocare, poi togliere, mettere, il resto quando capita.
## Una lezione si chiude solo riuscendo a fare la mossa; se passa inosservata torna, al massimo VOLTE_MAX volte
const TEMPO := ["t_spezza", "t_troppo", "t_peso", "t_evoca", "t_togli", "t_metti", "t_lungo", "t_para", "t_cose"]
const TEMPO_AVVISI := ["t_spezza", "t_troppo", "t_peso"]      # niente da fare: si leggono e basta
const TEMPO_MOSSE := {"t_evoca": "evoca", "t_togli": "tempo_togli", "t_metti": "tempo_metti", "t_lungo": "tempo_lungo", "t_para": "tempo_para", "t_cose": "tempo_cose"}
const VOLTE_MAX := 4
static var _mira_t := 0.0          # cercare un bersaglio costa: qualche volta al secondo
static var _mira = null

static var cur := ""
static var cur_t := 0.0
static var done_t := -1.0
static var gap_t := 1.5
static var moved_t := 0.0
static var out_t := 0.0
static var consiglio := false       # quello a schermo e' un consiglio (consigli.gd), non un comando di base
static var _prima := 0             # quante volte la mossa era gia' stata fatta quando il consiglio e' comparso
static var frozen: ChronoBubble = null     # bolla su cui il tempo e' fermo per insegnare il lancio

const STOP := 0.0001       # tempo "fermo" (zero esatto darebbe divisioni per zero)
const THROW_FLAG := "tuto_lancio"
static var consigli_prova := false      # solo la prova dei consigli: attivi anche con "testing"


## l'eroe sta facendo l'azione del suggerimento?
static func _did(m, id: String, dt: float) -> bool:
	if TEMPO_MOSSE.has(id):
		return Consigli.volte(m, TEMPO_MOSSE[id]) > 0
	match id:
		"move":
			if m.state == "play" and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.4:
				moved_t += dt
			return moved_t > 1.2
		"aim":
			if m.use_pad:
				return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() > 0.5
			return cur == "aim" and cur_t > 4.0
		"attack":
			return Input.is_action_just_pressed("attack")
		"heavy":
			return Input.is_action_just_pressed("heavy")
		"dash":
			return Input.is_action_just_pressed("dash")
		"parry":
			return Input.is_action_just_pressed("parry")
		"spell":
			return Input.is_action_just_pressed("spell1") or Input.is_action_just_pressed("spell2")
		"lock":
			return Input.is_action_just_pressed("lock")
		"flask":
			return Input.is_action_just_pressed("flask")
		"interact":
			return Input.is_action_just_pressed("interact")
		"swap":
			return m.state == "play" and Input.is_action_just_released("swap")
		"bag":
			return m.inv_open
		"item":
			return Input.is_action_just_pressed("item_use")
		"pause":
			return m.state == "pause"
		"camera":
			return Input.is_action_just_pressed("camera_zoom")
		"rally":
			return m.player.zmode == 2 and Input.is_action_just_pressed("attack")
		"zoom":
			return m.player.zmode > 0
		"map":
			return m.state == "map"
	return false


static func _enemies_near(m) -> int:
	var n := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.awake and not e.dying and e.position.distance_to(m.player.position) < NEAR:
			n += 1
	return n


## e' il momento di suggerirlo?
static func _wanted(m, id: String, near: int) -> bool:
	var p = m.player
	if id.begins_with("t_"):
		return _serve_tempo(m, id, near)
	match id:
		"move":
			return true
		"aim":
			return m.manual_aim() and near > 0
		"attack", "dash", "parry":
			return near > 0
		"heavy", "spell":
			return near > 0 and m.persist["tuto"].has("attack")
		"lock":
			return m.manual_aim() and near > 0 and m.persist["tuto"].has("attack")
		"flask":
			return p.flasks > 0 and p.hp < p.max_hp * 0.65
		"interact":
			return str(m.prompt) != ""
		"swap":
			return p.wslots[1 - p.wcur] != null
		"bag":
			return near == 0 and p.kills >= 3
		"zoom":
			return near >= 4
		"map":
			return near == 0 and out_t > 8.0
		"item":
			return not m.item_ids().is_empty()
		"pause":
			return near == 0 and m.persist["tuto"].has("move") and m.persist["tuto"].has("attack")
		"camera":
			return near == 0 and m.persist["tuto"].has("map") and _key(m, "camera_zoom") != "-"
		"rally":
			return p.zmode == 2
	return false


static func _serve_tempo(m, id: String, near: int) -> bool:
	var tp: Tempo = Tempo.istanza
	match id:
		"t_evoca":
			return m.player.chrono >= Chrono.COST and not is_instance_valid(m.active_chrono_bubble)
		"t_togli", "t_lungo":
			return tp.mano <= 3 and _bersaglio_tempo(tp) != null and (id == "t_togli" or m.persist["tuto"].has("t_metti"))
		"t_metti":
			return tp.mano > 0
		"t_para":
			return near > 0 and m.persist["tuto"].has("t_metti")
		"t_cose":
			var b = _bersaglio_tempo(tp) if near == 0 and m.persist["tuto"].has("t_metti") else null
			return b is Dictionary and b.has("tipo")
		"t_peso":
			return tp.mano >= 3 and tp.togli_t < 0.0
		"t_spezza":
			return Consigli.volte(m, "tempo_spezzato") > 0
		"t_troppo":
			return tp.squilibrio >= Tempo.TROPPO * 0.6
	return false


static func _bersaglio_tempo(tp: Tempo):
	if tp.t >= _mira_t or tp.t < _mira_t - 1.0:
		_mira_t = tp.t + 0.4
		_mira = tp._bersaglio(-1)
	return _mira if not (_mira is Object) or is_instance_valid(_mira) else null


## le lezioni del tempo ricominciano (riaccendendo i poteri dal menu debug)
static func tempo_da_capo(m) -> void:
	m.persist.erase("tuto_tempo")
	for id: String in TEMPO:
		(m.persist.get("tuto", {}) as Dictionary).erase(id)
		(m.persist.get("tuto_volte", {}) as Dictionary).erase(id)
	for k: String in ["evoca", "tempo_togli", "tempo_metti", "tempo_lungo", "tempo_para", "tempo_cose", "tempo_spezzato"]:
		(Consigli._dati(m)["n"] as Dictionary).erase(k)


## i suggerimenti possibili dove si trova l'eroe
static func _pool(m) -> Array:
	var base := _pool_base(m)
	if not Tempo._attiva(m) or m.run_mode or Story.sing_wait(m):
		return base
	var sk = m.skin
	if sk is W3DSkin and (sk.ufo_show_active() or (sk.cine != null and sk.cine.active)):
		return base
	return TEMPO + base.filter(func(id: String) -> bool: return not id in ["parry", "heavy"])      # quei due tasti ora fanno altro


static func _pool_base(m) -> Array:
	if m.side_scroll_active or m.ufo != null:
		return []
	var sk = m.skin
	if sk is W3DSkin:
		if sk.ufo_show_active() or (sk.cine != null and sk.cine.active):
			return []
		if m.area == "world" and sk.world_on:
			return OUT + BASE      # le basi restano valide per chi non le ha ancora usate
	if m.area == Voce.AREA:
		return Voce.comandi(BASE)
	return BASE if m.area == "d0" else []


static func tick(m, dt: float) -> void:
	if m.testing and not OS.get_cmdline_user_args().has("--tutotest") and not consigli_prova:
		return
	if m.player == null or not m.state in ["play", "map", "pause"]:
		return
	if not m.persist.has("tuto"):
		m.persist["tuto"] = {}
		cur = ""
		gap_t = 1.5
		moved_t = 0.0
		out_t = 0.0
		Consigli.azzera()
	var seen: Dictionary = m.persist["tuto"]
	var pool := _pool(m)
	if pool.has("t_evoca") and not m.persist.has("tuto_tempo"):      # il potere e' appena arrivato: le sue lezioni non fanno la fila
		m.persist["tuto_tempo"] = true
		cur = ""
		done_t = -1.0
		gap_t = 1.5
	if m.area == "world" and m.state == "play" and not pool.is_empty():
		out_t += dt
	# chi usa un comando prima del suggerimento non lo vedra'
	for id in pool:
		if id != cur and not seen.has(id) and not id in ["move", "aim", "interact", "swap"] and _did(m, id, dt):
			seen[id] = true
	var vicini := _enemies_near(m)
	if m.state == "play":
		Consigli.segui(m, dt, vicini)
	if cur != "" and consiglio:
		_segui_consiglio(m, dt, vicini)
		return
	# la bolla resta aperta poco: il consiglio di scagliare l'oggetto passa davanti a tutto
	var urgente := Consigli.scegli(m, vicini, true) if m.state == "play" else ""
	if urgente != "":
		_mostra_consiglio(m, urgente)
		return
	if cur != "":
		cur_t += dt
		if done_t >= 0.0:
			done_t -= dt
			if done_t < 0.0:
				cur = ""
				gap_t = GAP
		elif _did(m, cur, dt):
			seen[cur] = true
			done_t = DONE_HOLD
		elif cur_t > (7.0 if TEMPO_AVVISI.has(cur) else SHOW_MAX):
			var v: Dictionary = m.persist.get_or_add("tuto_volte", {})
			v[cur] = int(v.get(cur, 0)) + 1
			var torna := TEMPO_MOSSE.has(cur) and int(v[cur]) < VOLTE_MAX
			if not torna:
				seen[cur] = true
			cur = ""
			gap_t = GAP * (3.0 if torna else 1.0)
		elif not pool.has(cur):
			cur = ""      # cambiata scena: tornera' quando serve
		return
	gap_t -= dt
	if gap_t > 0.0 or m.state != "play":
		return
	for id in pool:
		if not seen.has(id) and _wanted(m, id, vicini):
			cur = id
			consiglio = false
			cur_t = 0.0
			done_t = -1.0
			return
	var c := Consigli.scegli(m, vicini)
	if c != "":
		_mostra_consiglio(m, c)


static func _mostra_consiglio(m, id: String) -> void:
	cur = id
	consiglio = true
	if id == "lancia":
		m.msg_t = 0.0      # l'avviso in alto direbbe la stessa cosa
	_prima = Consigli.volte(m, Consigli.TUTTI[id][0])
	cur_t = 0.0
	done_t = -1.0


## il consiglio se ne va appena la situazione cambia (la mossa e' fatta, o non serve piu')
static func _segui_consiglio(m, dt: float, vicini: int) -> void:
	cur_t += dt
	if done_t >= 0.0:
		done_t -= dt
		if done_t < 0.0:
			cur = ""
			gap_t = GAP
	elif not Consigli._si_puo(m):
		cur = ""
		gap_t = GAP
	elif cur_t > 0.5 and not Consigli.serve(m, cur, vicini):
		if Consigli.volte(m, Consigli.TUTTI[cur][0]) > _prima:
			done_t = DONE_HOLD      # mossa fatta: un attimo in verde
		else:
			cur = ""
			gap_t = GAP
	elif cur_t > Consigli.durata(cur):
		cur = ""
		gap_t = GAP * 4.0


## la bolla si e' aperta: la prima volta il tempo si ferma finche' non si lancia l'oggetto
static func teach_throw(m, b: ChronoBubble) -> void:
	if frozen != null or m.persist.has(THROW_FLAG) or (m.testing and not OS.get_cmdline_user_args().has("--tutotest")):
		return
	m.persist[THROW_FLAG] = true
	frozen = b
	m.msg_t = 0.0      # l avviso in alto direbbe la stessa cosa
	Engine.time_scale = STOP


static func unfreeze() -> void:
	frozen = null
	Engine.time_scale = 1.0


## a tempo fermo contano solo il tasto del Cronotone (lancia) e la pausa; vero se l'evento va consumato
static func throw_input(m, ev: InputEvent) -> bool:
	if not is_instance_valid(frozen) or m.state != "play":
		unfreeze()
		return false
	if ev.is_action_pressed("summon"):
		var b := frozen
		unfreeze()
		if b.try_throw() and b.throw_enemy == null:
			# nessun bersaglio agganciato: va sul nemico piu' vicino a tiro
			var best: float = ChronoBubble.THROW_MAX_RANGE
			for e in m.enemies:
				if is_instance_valid(e) and not e.dying and e.position.distance_to(m.player.position) < best:
					best = e.position.distance_to(m.player.position)
					b.throw_enemy = e
		return true
	if (ev is InputEventKey and ev.keycode == KEY_ESCAPE) or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_START):
		unfreeze()
		return false
	return ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton


## tasto di un'azione per il dispositivo in uso
static func _key(m, action: String) -> String:
	return Keybinds.pad_text(action) if m.use_pad else Keybinds.key_text(action)


## [tasti, che cosa fa]: ogni tasto va in un suo cerchio
static func tip(m, id: String) -> Array:
	var pad: bool = m.use_pad
	var togli := _key(m, "parry")
	var metti := _key(m, "heavy") if pad else "CLICK DX"
	match id:
		"t_evoca":
			return [[_key(m, "summon")], "EVOCA UN OGGETTO DA UN'ALTRA EPOCA"]
		"t_togli":
			return [[togli], "TIENI: TOGLI ANNI A UN NEMICO O A UN OGGETTO"]
		"t_metti":
			return [[metti], "TIENI E LASCIA: GLI ANNI TOLTI INVECCHIANO TUTTA LA ZONA"]
		"t_lungo":
			return [[togli], "PIU' A LUNGO TIENI, PIU' ANNI TOGLI"]
		"t_para":
			return [[_key(m, "dash")], "DA FERMO PARI, IN MOVIMENTO SCHIVI"]
		"t_cose":
			return [[togli, metti], "CAMBIANO ANCHE LE COSE: ASSI, ALBERO, MARCIO, CENERE"]
		"t_peso":
			return [[metti], "GLI ANNI CHE PORTI TI RALLENTANO: METTILI IN QUALCUNO"]
		"t_spezza":
			return [[], "SE TI COLPISCONO MENTRE TOGLI, GLI ANNI TORNANO INDIETRO"]
		"t_troppo":
			return [[], "TROPPI ANNI SMOSSI INSIEME FANNO IRROMPERE IL FUTURO"]
		"move":
			if pad:
				return [["LS"], "MUOVITI"]
			return [["%s%s%s%s" % [_key(m, "move_up"), _key(m, "move_left"), _key(m, "move_down"), _key(m, "move_right")]], "MUOVITI"]
		"aim":
			return [["RS" if pad else "MOUSE"], "MIRA"]
		"attack":
			return [[_key(m, "attack")] if pad else ["CLICK"], "COLPISCI"]
		"heavy":
			return [[_key(m, "heavy")] if pad else ["CLICK DX"], "COLPO PESANTE"]
		"dash":
			return [[_key(m, "dash")], "ROTOLA PER SCHIVARE"]
		"parry":
			return [[_key(m, "parry")], "PARA AL MOMENTO GIUSTO"]
		"spell":
			return [[_key(m, "spell1"), _key(m, "spell2")], "MAGIE"]
		"lock":
			return [[_key(m, "lock")], "AGGANCIA IL NEMICO"]
		"flask":
			return [[_key(m, "flask")], "BEVI LA FIALA PER CURARTI"]
		"interact":
			return [[_key(m, "interact")], "INTERAGISCI"]
		"swap":
			return [[_key(m, "swap")], "CAMBIA ARMA"]
		"bag":
			return [["SELECT" if pad else "I"], "TIENI PREMUTO: BORSA" if pad else "APRI LA BORSA"]
		"item":
			return [[_key(m, "item_next"), _key(m, "item_use")], "OGGETTI: SCEGLI E USA"]
		"pause":
			return [["START" if pad else "ESC"], "PAUSA"]
		"camera":
			return [[_key(m, "camera_zoom")], "ZOOM DELLA CAMERA"]
		"rally":
			return [[_key(m, "attack"), _key(m, "heavy")], "ORDINI: MANDA / RICHIAMA"]
		"zoom":
			return [[_key(m, "zoom")], "ZOOM ORDA / TATTICA"]
		"map":
			return [["START" if pad else "M"], "POI SCEGLI MAPPA" if pad else "GUARDA LA MAPPA"]
	return [[], ""]


## cerchio col tasto (si allunga solo se il nome non ci sta), sfondo nero
static func _badge(hud, x: float, cy: float, w: float, edge: Color, a: float) -> void:
	var r := 9.0
	var left := Vector2(x + r, cy)
	var right := Vector2(x + w - r, cy)
	for step in [[r + 1.0, Color(edge, a)], [r - 0.5, Color(0, 0, 0, a)]]:
		var rr: float = step[0]
		hud.draw_circle(left, rr, step[1])
		hud.draw_circle(right, rr, step[1])
		hud.draw_rect(Rect2(left.x, cy - rr, right.x - left.x, rr * 2.0), step[1])


static func draw(hud) -> void:
	var m = hud.main
	var stopped := is_instance_valid(frozen)
	if (cur == "" and not stopped) or m.state != "play" or m.inv_open or m.side_scroll_active or m.ufo != null:
		return
	var t := [[_key(m, "summon")], "PREMI ANCORA: SCAGLIALO COME UNA BOMBA TEMPORALE"] if stopped else (Consigli.testo(m, cur) if consiglio else tip(m, cur))
	var keys: Array = (t[0] as Array).map(func(k) -> String: return Loc.t(str(k)))      # si misura cio' che si scrive davvero
	t = [keys, Loc.t(str(t[1]))]
	var font: Font = hud.font
	var widths: Array = []
	var total := 0.0
	for k in keys:
		var kw := font.get_string_size(str(k).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var bw := maxf(18.0, roundf(kw) + 10.0)
		widths.append(bw)
		total += bw + 4.0
	total += 3.0 + font.get_string_size(str(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var size: Vector2 = hud.size
	var a := 1.0 if stopped else clampf(cur_t * 4.0, 0.0, 1.0)
	var beat := Time.get_ticks_msec() / 1000.0 if stopped else cur_t       # a tempo fermo il cerchio pulsa lo stesso
	var x := roundf((size.x - total) / 2.0)
	var cy := roundf(size.y * 0.82 + (1.0 - a) * 6.0)
	if stopped:
		hud.draw_rect(Rect2(0, cy - 17.0, size.x, 34.0), Color(0, 0, 0, 0.7))
	var done := done_t >= 0.0 and not stopped
	var edge := Color(0.45, 1.0, 0.55) if done else Color(1.0, 0.82, 0.35).lerp(Color.WHITE, 0.35 + 0.35 * sin(beat * 6.0))
	for i in keys.size():
		var bw: float = widths[i]
		_badge(hud, x, cy, bw, edge, a)
		hud._txt(str(keys[i]), Vector2(x, cy + 3.0), Color(1, 1, 1, a), 8, HORIZONTAL_ALIGNMENT_CENTER, bw)
		x += bw + 4.0
	hud._txt(str(t[1]), Vector2(x + 3.0, cy + 3.0), Color(1, 1, 1, a))
