class_name Gancio
extends RefCounted
## IL GANCIO DOPO LA RADURA (STORIA.md, fine Atto I): il quadrante bruciato, l'anziano e il relitto. Si fa dentro la
## tappa "bell", prima di raggiungere la campana: la numerazione delle tappe salvate non cambia.
## Il segno bruciato a terra c'e' gia' (il "quadrante" dei segni di StoryBeats).

const FLAG := "gancio"
const FATTO := 3
const PASSI := [
	{"txt": "GUARDA DOVE E' SPARITO L'UFO", "head": "IL QUADRANTE BRUCIATO", "dist": 36.0,
		"detto": "DOVE L'UFO E' SPARITO LA TERRA E' ARSA: UN QUADRANTE, CON LE LANCETTE FERME. FORSE L'ANZIANO SA COSA SIGNIFICA"},
	{"txt": "RACCONTA ALL'ANZIANO DEL QUADRANTE", "head": "L'ANZIANO", "dist": 30.0,
		"detto": "UN QUADRANTE NEL FUOCO... LO DICE LA PROFEZIA: CHI LO ACCENDE TORNA DOVE E' GIA' STATO. GUARDA DI NUOVO LA COSA CADUTA DAL CIELO"},
	{"txt": "TORNA AL RELITTO", "head": "IL RELITTO", "dist": 90.0,
		"detto": "QUESTI COLPI C'ERANO GIA' QUANDO E' CADUTO, E SONO DELLE TUE ARMI: L'UFO DELLA RADURA E QUESTO SONO LO STESSO. DENTRO, PIANO, QUALCOSA BATTE"},
]


static func passo(m) -> int:
	return int(Story.flags(m).get(FLAG, 0))


static func fatto(m) -> bool:
	return passo(m) >= FATTO


static func testo(m) -> String:
	return str(PASSI[passo(m)]["txt"])


## in pixel di gioco; nullo se il luogo non c'e'
static func bersaglio(m) -> Variant:
	match passo(m):
		0:
			var c := Missions.radura_cell(m)
			if c.x >= 0:
				return m.cell_pos(c)
		1:
			for p in m.props:
				if p.kind == "elder":
					return p.position
		2:
			var f := Story.flags(m)
			if f.has("dev_x"):
				return Vector2(float(f["dev_x"]), float(f["dev_y"])) * 16.0
	return null


static func update(m) -> void:
	if fatto(m) or m.area != "world" or m.state != "play" or m.side_scroll_active:
		return
	var tg: Variant = bersaglio(m)
	if tg == null:
		Story.flags(m)[FLAG] = passo(m) + 1      # un luogo che manca non deve bloccare la storia
		return
	var p: Dictionary = PASSI[passo(m)]
	if m.player.position.distance_to(tg) > float(p["dist"]):
		return
	Story.flags(m)[FLAG] = passo(m) + 1
	m.dlg = {"head": p["head"], "text": p["detto"], "opts": ["..."], "sel": 0, "qs": "story", "qid": ""}
	m.state = "dialog"
	m.snd("page")
	m.save_game()
