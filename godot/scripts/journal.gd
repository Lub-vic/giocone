class_name Journal
extends RefCounted
## MISSIONI E DIARIO (stato "journal": il gioco e' fermo). Si apre dalla pausa o dalla scheda DIARIO dell'inventario.
## MISSIONI: tutte le cose aperte; quella scelta diventa la freccia principale. DIARIO: parole e pagine gia' sentite,
## da rileggere con calma (persist["cronaca"]).

const NOTE := "cronaca"
const SEGUITA := "seguita"
const PAGINE := ["MISSIONI", "DIARIO"]
const RIGHE := 7                # voci visibili nell'elenco

static var pagina := 0
static var scelta := 0
static var da := "play"         # dove si torna chiudendo


## ogni parola della storia e ogni pagina finiscono qui (una volta sola)
static func note(m, chi: String, testo: String) -> void:
	if testo.strip_edges().length() < 12:
		return
	var voci: Array = m.persist.get(NOTE, [])
	for v in voci:
		if str(v["t"]) == testo:
			return
	voci.append({"w": chi, "t": testo})
	m.persist[NOTE] = voci


## partite cominciate prima del diario: si recuperano le parole dei momenti gia' avvenuti
static func _recupera(m) -> void:
	if bool(m.persist.get("cronaca_ok", false)):
		return
	m.persist["cronaca_ok"] = true
	var nuove: Array = m.persist.get(NOTE, [])
	m.persist[NOTE] = []
	for b: Dictionary in StoryBeats.list():
		if not StoryBeats.done(m, str(b["id"])):
			continue
		note(m, str(b.get("chi", "")), str(b.get("testo", "")))
		if str(b["tipo"]) == "traccia" and not StoryBeats.open_sites(m).has(b["id"]):
			note(m, "LA TRACCIA", str(b.get("trovato", "")))
	for v in nuove:
		note(m, str(v["w"]), str(v["t"]))


## [{id, nome, testo}] — "storia" e' sempre la prima
static func missioni(m) -> Array:
	var out: Array = [{"id": "storia", "nome": "LA STORIA", "testo": str(m.objective())}]
	for sito in StoryBeats.open_sites(m):
		var b := StoryBeats.beat(sito)
		var nome := "IL FRATELLO SCOMPARSO" if sito == "paesano" else "UNA TRACCIA"
		out.append({"id": sito, "nome": nome, "testo": str(b.get("testo", "")) + _distanza(m, StoryBeats.site_pos(m, sito))})
	if CastelloIngresso.noto(m) and not CastelMalora.fatto(m, "fine"):
		out.append({"id": CastelMalora.KEY, "nome": "CASTEL MALORA: L'ORA FERMA", "testo": (CastelMalora.obiettivo(m) if CastelMalora.fatto(m, "entrato") else "UNA FINESTRA ACCESA NEL MASTIO DEL CASTELLO IN ROVINA. VAI A VEDERE CHI C'E'.") + _distanza(m, CastelloIngresso.posto(m))})
	var q: Dictionary = m.qp()
	for qid in q:
		if q[qid]["st"] != "active" or not m.quest_defs.has(qid):
			continue
		var d: Dictionary = m.quest_defs[qid]
		var t := str(d["txt"]) + ("  (FATTO: TORNA DA %s)" % str(d["giver"]) if m.quest_complete(qid) else "")
		if d.has("tcell") and not m.quest_complete(qid):
			var tc: Vector2i = d["tcell"]
			t += "  LIV. CONSIGLIATO %d" % Taglie.liv_zona(m, m.biome_at(tc.x, tc.y))
		out.append({"id": qid, "nome": "INCARICO: " + str(d["giver"]), "testo": t})
	out.append_array(Taglie.voci(m))
	for v in StoryBeats.offered_quests(m):
		out.append({"id": "offerta:" + str(v.nm), "nome": "DA ASCOLTARE: " + str(v.nm), "testo": "HA QUALCOSA DA CHIEDERTI." + _distanza(m, v.position)})
	return out


static func _distanza(m, p: Vector2) -> String:
	if m.area != "world":
		return ""
	return "  (%s, %d M)" % [m.dir_hint(p), int(p.distance_to(m.player.position) / 16.0)]


static func seguita(m) -> String:
	return str(m.persist.get(SEGUITA, "storia"))


## la missione scelta passa davanti (in oro); la freccia della storia resta, ma spenta
static func metti_davanti(m, bersagli: Array) -> Array:
	var id := seguita(m)
	if id == "storia":
		return bersagli
	var i := -1
	for k in bersagli.size():
		if str(bersagli[k].get("id", "")) == id:
			i = k
	if i < 0:
		return bersagli
	var scelto: Dictionary = bersagli[i]
	bersagli.remove_at(i)
	for t in bersagli:
		if not t.has("id") and not t.get("inv", false):
			t["c"] = Color(0.55, 0.47, 0.22)
	scelto["c"] = Color(1.0, 0.85, 0.25)
	bersagli.push_front(scelto)
	return bersagli


static func apri(m, quale: int) -> void:
	_recupera(m)
	da = "pause" if m.state == "pause" else "play"
	m.inv_open = false
	m.state = "journal"
	pagina = quale
	scelta = 0
	m.snd("page")


static func voci(m) -> Array:
	if pagina == 0:
		return missioni(m)
	var out: Array = (m.persist.get(NOTE, []) as Array).duplicate()
	out.reverse()      # le ultime sentite in cima
	return out


static func input(m, ev: InputEvent) -> void:
	var tasto: bool = ev is InputEventKey and ev.pressed and not ev.echo
	var pad: bool = ev is InputEventJoypadButton and ev.pressed
	var n := voci(m).size()
	if (tasto and ev.keycode in [KEY_ESCAPE, KEY_J, KEY_I]) or (pad and ev.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]):
		m.state = da
		m.snd("page")
	elif (tasto and ev.keycode in [KEY_Q, KEY_E, KEY_TAB]) or (pad and ev.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]) \
			or ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right"):
		pagina = 1 - pagina
		scelta = 0
		m.snd("page")
	elif ev.is_action_pressed("ui_down", true) or (tasto and ev.keycode == KEY_S):
		scelta = mini(scelta + 1, maxi(0, n - 1))
	elif ev.is_action_pressed("ui_up", true) or (tasto and ev.keycode == KEY_W):
		scelta = maxi(scelta - 1, 0)
	elif pagina == 0 and ((tasto and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or (pad and ev.button_index == JOY_BUTTON_A)):
		_segui(m)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = m.hud.get_local_mouse_position()
		if p.y < 34.0:
			pagina = 1 if p.x > 240.0 else 0
			scelta = 0
		else:
			var r := floori((p.y - 40.0) / 13.0)
			var i := _primo(n) + r
			if r >= 0 and r < RIGHE and i < n:
				if pagina == 0 and i == scelta:
					_segui(m)
				scelta = i


static func _segui(m) -> void:
	var lista := voci(m)
	if scelta < lista.size():
		m.persist[SEGUITA] = str(lista[scelta]["id"])
		m.snd("page")


static func _primo(n: int) -> int:
	return clampi(scelta - RIGHE / 2, 0, maxi(0, n - RIGHE))


static func disegna(h) -> void:
	var m = h.main
	h._velo(0.9)
	h._panel(Rect2(8, 8, h.size.x - 16, h.size.y - 16))
	for i in 2:
		if pagina == i:
			h._scelta(Rect2(60 + i * 240, 13, 120, 19))
		h._txt(PAGINE[i], Vector2(60 + i * 240, 28), h.GOLD_L if pagina == i else Color(0.55, 0.53, 0.66), 12, HORIZONTAL_ALIGNMENT_CENTER, 120)
	var lista := voci(m)
	scelta = clampi(scelta, 0, maxi(0, lista.size() - 1))
	var primo := _primo(lista.size())
	for r in mini(RIGHE, lista.size() - primo):
		var v: Dictionary = lista[primo + r]
		var i := primo + r
		var riga := ""
		if pagina == 0:
			riga = ("* " if str(v["id"]) == seguita(m) else "  ") + str(v["nome"])
		else:
			riga = "%s: %s" % [str(v["w"]), str(v["t"])]
			riga = riga.left(68) + ("..." if riga.length() > 68 else "")
		var col: Color = Color(1, 0.92, 0.5) if i == scelta else (h.GOLD_L if pagina == 0 and str(v["id"]) == seguita(m) else Color(0.74, 0.72, 0.85))
		if i == scelta:
			h._scelta(Rect2(16, 39 + r * 13, h.size.x - 32, 13))
		h._txt("  " + riga, Vector2(18, 49 + r * 13), col)
	h.draw_rect(Rect2(18, 134, h.size.x - 36, 1), h.GOLD_D)
	if lista.is_empty():
		h._txt("NON HAI ANCORA SENTITO NIENTE.", Vector2(18, 152), Color(0.66, 0.64, 0.78))
	else:
		var v: Dictionary = lista[scelta]
		h._txt(str(v["nome"] if pagina == 0 else v["w"]), Vector2(18, 149), h.GOLD_L)
		var y := 163.0
		for ln in h._wrap(str(v["t"] if pagina == 1 else v["testo"]), 74).slice(0, 7):
			h._txt(ln, Vector2(18, y), Color(0.92, 0.92, 1.0))
			y += 11.0
	var tasti := [["SU/GIU", "SU/GIU", "SCEGLI"], ["Q/E", "LB/RB", "PAGINA"]]
	if pagina == 0:
		tasti.append(["INVIO", "A", "SEGUI"])
	tasti.append(["ESC", "B", "CHIUDI"])
	h._tasti(tasti, h.size.y - 14)
