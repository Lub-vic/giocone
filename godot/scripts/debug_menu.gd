extends RefCounted
## IL MENU DEBUG (Ctrl+Maiusc+Alt+F2). Prima pagina: i capitoli della storia in ordine, poi i boss, le cutscene, gli
## oggetti e gli strumenti. Dentro un gruppo le voci sono nell'ordine in cui succedono, divise da titoletti.
## main.debug_list = [id, nome, gruppo]: le fasi della storia stanno in debug_fasi.gd ("fase:..."), qui il resto.
## Un id "#" e' un titoletto: si vede ma non si sceglie.

enum { ATTO1, ATTO2, ATTO3, ATTO4, ATTO5, SECONDARIE, BOSS, CUTSCENE, SORPRESE, OGGETTI, MEZZI, LUOGHI, INCARICHI, PARTITA, GRAFICA, STRUMENTI }
const GROUPS := ["ATTO I - LE LUCI", "ATTO II - IL CARRO D'ARGENTO", "ATTO III - PER UN PUGNO DI CENERE", "ATTO IV - LE TERRE SBAGLIATE",
		"ATTO V - IL PRIMO DEBITO", "MISSIONI SECONDARIE", "TUTTI I BOSS", "CUTSCENE DA RIVEDERE", "EVENTI A SORPRESA E SQUARCI", "OGGETTI CHIAVE E CORREDO", "PROVE LIBERE: MEZZI E COMBATTIMENTO",
		"LUOGHI", "INCARICHI DEI PAESANI", "PARTITA, OROLOGIO E AIUTI", "METEO E GRAFICA", "STRUMENTI"]
const VISIBILI := 13          # righe per pagina

const VOCI_MEZZI := [
	["debug_mode:side_scroll", "LA VIA DELLA CENERE, DA SOLA"],
	["debug_mode:temporal_clearing", "LO SCONTRO CON L'UFO, QUI DOVE SEI"],
	["debug_mode:necro", "INCANTESIMO DEI CADUTI: SEI MORTI DA RIALZARE"],
	["debug_mode:ufo_flight", "VOLO IN UFO"],
	["debug_mode:ufo_flight_time", "VOLO IN UFO, COL RIAVVOLGIMENTO"],
	["debug_mode:car_drive", "GUIDA DEL CARRO"],
	["debug_mode:car_drive_time", "GUIDA DEL CARRO, COL RIAVVOLGIMENTO"],
	["debug_action:scalata:campane", "SCALATA: LE CAMPANE TRAVOLGONO I NEMICI"],
]
const VOCI_PARTITA := [
	["#", "LA PARTITA"],
	["debug_action:partita:titolo", "TORNA AL TITOLO, ALLA PARTITA SALVATA"],
	["debug_action:partita:tieni", "TIENI QUESTA PARTITA E SALVALA"],
	["debug_action:partita:avanti", "CHIUDI LA TAPPA IN CORSO"],
	["#", "AIUTI"],
	["debug_action:clock:god", "INVINCIBILE"],
	["debug_action:clock:veloce", "TEMPO DI GIOCO x4"],
	["#", "PROVA DI GIOCO: IL TEMPO SI SPOSTA (IN TUTTO IL GIOCO)"],
	["debug_action:tempo", "LT TOGLIE ANNI, RT LI METTE, B DA FERMO PARA"],
	["#", "OROLOGIO DELLA STORIA"],
	["debug_action:clock:show", "CHE ORA E'"],
	["debug_action:clock:plus", "AVANTI DI 5 MINUTI"],
	["debug_action:clock:0.8", "PRIMA DEL RAPIMENTO (0:48)"],
	["debug_action:clock:8.5", "FINE DELLA SINGOLARITA' (8:30)"],
	["debug_action:clock:26.5", "ORA DEL FIENILE (26:30)"],
	["debug_action:clock:56.5", "ORA DELLA RADURA (56:30)"],
]
const VOCI_GRAFICA := [
	["#", "METEO"],
	["debug_action:meteo:", "SERENO"],
	["debug_action:meteo:rain", "PIOGGIA"],
	["debug_action:meteo:storm", "TEMPORALE"],
	["debug_action:meteo:snow", "NEVE"],
	["debug_action:meteo:fog", "NEBBIA"],
	["#", "ASPETTO DEL MONDO"],
	["debug_action:anni80", "VILLAGGIO ANNI OTTANTA"],
	["debug_action:cupo", "MONDO CUPO: PRIMA / MEDIO / FORTE (ALT+F8)"],
	["debug_action:disegno_oggetti", "OGGETTI DEL MONDO DISEGNATI"],
	["#", "MORBIDEZZA DELLA GRAFICA (MAIUSC+F7 LE SCORRE)"],
	["debug_action:morbida:0", "1  COM'E' ORA"],
	["debug_action:morbida:1", "2  VIA DI MEZZO"],
	["debug_action:morbida:2", "3  PIU' CARAMELLOSA"],
	["#", "PIXEL DEL MONDO (ALT+F7 LI SCORRE)"],
	["debug_action:pixel:0", "960x540, GRANA FINE"],
	["debug_action:pixel:1", "960x540, GRANA MEDIA"],
	["debug_action:pixel:2", "960x540, GRANA GROSSA (SCELTA)"],
	["debug_action:pixel:3", "800x450 (NON ESATTA)"],
	["debug_action:pixel:4", "640x360"],
	["debug_action:pixel:5", "640x360, GRANA GROSSA"],
	["#", "ASPETTO DELLE FIGURE"],
	["debug_action:inquieto", "FIGURE INQUIETANTI"],
	["debug_action:char_mode", "CAMBIA STILE DEI PERSONAGGI (F8)"],
	["debug_action:disegno_stile", "DISEGNO: A / C / A+C (MAIUSC+F8)"],
	["debug_action:disegno_contorno", "CONTORNO DEI PERSONAGGI (CTRL+F8)"],
	["debug_action:scalata:lowpoly", "GIGOWATT LOWPOLY NITIDO"],
	["#", "EFFETTI SULL'IMMAGINE"],
	["debug_action:contorno", "CONTORNO SCURO"],
	["debug_action:cel_shading", "CELL SHADING"],
	["debug_action:tratto", "TRATTO A BOZZA"],
	["debug_action:pennellata", "PENNELLATA"],
	["debug_action:tiltshift", "TILT-SHIFT"],
]
const VOCI_STRUMENTI := [
	["debug_action:fps", "CONTATORE FPS (F3)"],
	["debug_action:fpv", "PRIMA PERSONA (F7)"],
	["debug_action:fullscreen", "SCHERMO INTERO (F11)"],
	["debug_action:world_editor", "EDITOR DEL MONDO (F12)"],
	["#", "MODELLI PER BLENDER"],
	["debug_action:modelli:esporta", "ESPORTA I MODELLI"],
	["debug_action:modelli:cartella", "APRI LA CARTELLA"],
	["debug_action:modelli:ricarica", "RICARICA I MODELLI MODIFICATI"],
]


## la riga disegnata sotto quel punto (stesse misure di Hud._debug), -1 se nessuna
static func riga_a(m, pos: Vector2, quante: int) -> int:
	var i := floori((pos.y - 38.0) / 14.0)
	if pos.x < 78.0 or pos.x > 402.0 or i < 0 or i >= VISIBILI:
		return -1
	i += prima_riga(m, quante)
	return i if i < quante else -1


## l'elenco completo (m.mission_test_entries e' gia' pronto)
static func build(m) -> Array:
	var out: Array = []
	for coppia: Array in [[ATTO1, DebugFasi.ATTO1], [ATTO2, DebugFasi.ATTO2], [ATTO3, DebugFasi.ATTO3], [ATTO4, DebugFasi.ATTO4],
			[ATTO5, DebugFasi.ATTO5], [SECONDARIE, DebugFasi.SECONDARIE], [BOSS, DebugFasi.BOSS], [CUTSCENE, DebugFasi.CUTSCENE], [SORPRESE, DebugFasi.SORPRESE]]:
		for v: Array in coppia[1]:
			out.append([v[0] if v[0] == "#" else "fase:" + str(v[0]), v[1], coppia[0]])
	for v: Array in DebugFasi.OGGETTI:
		var nome := str(v[1])
		if v[0] != "#":
			var s := DebugFasi.stato(m, str(v[0]).trim_prefix("ogg:"))
			nome += "" if s == "" else ": " + s
		out.append([v[0] if v[0] == "#" else "debug_action:" + str(v[0]), nome, OGGETTI])
	for coppia: Array in [[MEZZI, VOCI_MEZZI], [PARTITA, VOCI_PARTITA], [GRAFICA, VOCI_GRAFICA], [STRUMENTI, VOCI_STRUMENTI]]:
		for v: Array in coppia[1]:
			var s := _stato(m, str(v[0]))
			out.append([v[0], str(v[1]) + ("" if s == "" else ": " + s), coppia[0]])
	out.append(["world", "MONDO APERTO, DOV'ERI", LUOGHI])
	out.append(["#", "DAVANTI AL PORTALE NEL MONDO", LUOGHI])
	for id: String in m.DUNS:
		out.append(["debug_action:porta:" + id, str(m.DUNS[id]["n"]), LUOGHI])
	out.append(["#", "GIA' DENTRO", LUOGHI])
	for id: String in m.DUNS:
		out.append([id, str(m.DUNS[id]["n"]), LUOGHI])
	out.append(["#", "REGIONI", LUOGHI])
	for i in m.SEEDS.size():
		out.append(["debug_action:regione:%d" % i, str(Game.BIO[i]["n"]) if i < Game.BIO.size() else "REGIONE %d" % i, LUOGHI])
	out.append(["#", "ARENE", LUOGHI])
	out.append(["debug_action:arena:pedaggio", "IL VECCHIO PIAZZALE DEL PEDAGGIO", LUOGHI])
	for a: Dictionary in m.ARENAS:
		out.append(["debug_action:arena:" + str(a["id"]), str(a["n"]), LUOGHI])
	for i in m.mission_test_entries.size():
		if str(m.mission_test_entries[i].get("kind", "")) == "quest":
			out.append(["mission_test:%d" % i, str(m.mission_test_entries[i]["label"]).trim_prefix("PAESANO - "), INCARICHI])
	return out


static func _stato(m, id: String) -> String:
	var s: Dictionary = m.settings
	var si := func(v: bool) -> String: return "SI" if v else "NO"
	if id.begins_with("debug_action:morbida:"):
		return "IN USO" if int(s.get("morbida", 0)) == int(id.get_slice(":", 2)) else ""
	if id.begins_with("debug_action:pixel:"):
		return "IN USO" if int(s.get("grana", 2)) == int(id.get_slice(":", 2)) else ""
	match id.trim_prefix("debug_action:"):
		"clock:god":
			return si.call(m.debug_god)
		"tempo":
			return si.call(Tempo.ovunque)
		"clock:veloce":
			return si.call(m.debug_speed > 1.0)
		"fps":
			return si.call(m.show_fps)
		"scalata:campane":
			return si.call(ClimbRules.bells_hit)
		"scalata:lowpoly":
			return si.call(bool(s.get("gigowatt_lowpoly", false)))
		"contorno":
			return si.call(bool(s.get("contorno", false)))
		"cel_shading":
			return si.call(int(s.get("stile", 0)) == 1)
		"inquieto":
			return si.call(bool(s.get("inquieto", true)))
		"tratto":
			return ["NO", "TEMPERA", "INCISA", "NUDA"][maxi(0, [0, 6, 7, 8].find(int(s.get("tratto", 0))))]
		"pennellata":
			return ["NO", "MORBIDO", "GOUACHE", "DENSO", "NOTTE GOTICA"][int(s.get("pennellata", 0)) % 5]
		"tiltshift":
			return ["NO", "LEGGERO", "MEDIO", "FORTE"][int(s.get("tiltshift", 0)) % 4]
		"clock:show":
			return StoryClock.label(StoryClock.now(m))
	return ""


## le voci di un gruppo, titoletti compresi
static func entries(m, group: int) -> Array:
	return m.debug_list.filter(func(row): return int(row[2]) == group)


## cio' che si vede adesso: [id, nome, gruppo]. Nella prima pagina l'id e' il numero del gruppo
static func page(m) -> Array:
	if m.debug_group >= 0:
		return entries(m, m.debug_group)
	var out: Array = []
	for i in GROUPS.size():
		if i == BOSS or i == PARTITA:      # la storia, che cosa si prova, gli strumenti
			out.append(["#", "PER ARGOMENTO" if i == BOSS else "GIOCO", -1])
		elif i == 0:
			out.append(["#", "LA STORIA, FASE PER FASE", -1])
		out.append([str(i), GROUPS[i], -1])
	return out


## la riga su cui ci si puo' fermare, a partire da `row` (i titoletti si saltano)
static func valida(m, row: int, verso := 1) -> int:
	var rows := page(m)
	if rows.is_empty():
		return 0
	row = posmod(row, rows.size())
	for i in rows.size():
		if str(rows[row][0]) != "#":
			return row
		row = posmod(row + verso, rows.size())
	return 0


## la prima riga da disegnare: la scelta resta al centro e il titoletto in cima si vede
static func prima_riga(m, n: int) -> int:
	return clampi(m.debug_row - VISIBILI / 2, 0, maxi(0, n - VISIBILI))


## porta la selezione su una voce, dovunque sia (serve alle prove)
static func focus(m, id: String) -> bool:
	for row: Array in m.debug_list:
		if str(row[0]) != id:
			continue
		m.debug_group = int(row[2])
		var rows := entries(m, m.debug_group)
		for i in rows.size():
			if str(rows[i][0]) == id:
				m.debug_row = i
				return true
	return false
