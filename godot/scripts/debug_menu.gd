extends RefCounted
## IL MENU DEBUG A GRUPPI. main.debug_list resta l'elenco completo (id, nome); qui si decide in che gruppo sta ogni
## voce e che cosa si vede. Prima pagina: i gruppi; dentro un gruppo, le sue voci. Cio' che non ha un gruppo finisce
## in "ALTRO", cosi' una voce nuova non si perde.

const GROUPS := ["CAMPANILE E GIGOWATT", "STORIA E OROLOGIO", "ATTI E MISSIONI", "INCARICHI DEI PAESANI",
		"MEZZI E MINIGIOCHI", "LUOGHI (TELETRASPORTO)", "CUTSCENE ED EDITOR", "METEO E GRAFICA", "VISTA E SISTEMA", "MODELLI (BLENDER)", "ALTRO"]


## in che gruppo sta una voce; -1 = non si mostra (doppioni e la voce che chiude)
static func group_of(m, id: String) -> int:
	if id.begins_with("debug_mode:"):
		return 4
	if id.begins_with("mission_test:"):
		var entry: Dictionary = m.mission_test_entries[int(id.get_slice(":", 1))]
		match str(entry.get("kind", "")):
			"story":
				return 1
			"quest":
				return 3
		return -1                      # le modalita' ci sono gia' come "debug_mode:"
	if not id.begins_with("debug_action:"):
		return 5                       # mondo aperto e dungeon
	var a := id.trim_prefix("debug_action:")
	if a == "close_debug":
		return -1
	if a.begins_with("modelli:"):
		return 9
	if a.begins_with("scalata:") or a == "atto:a2_fulmine":
		return 0
	if a.begins_with("clock:") or a == "skip_prison":
		return 1
	if a.begins_with("atto:") or a in ["rituale:prova", "boss_cosa", "colpo_forge"]:
		return 2
	if a.begins_with("cine") or a.begins_with("sogno:") or a == "world_editor":
		return 6
	if a.begins_with("meteo:") or a in ["contorno", "anni80", "char_mode", "disegno_stile", "disegno_contorno", "cupo", "disegno_oggetti", "cel_shading", "inquieto"]:
		return 7
	if a in ["fps", "fpv", "fullscreen", "mission_list"]:
		return 8
	return 10


## il nome dentro il suo gruppo, senza ripetere cio' che dice gia' il titolo
static func label_of(row: Array) -> String:
	var t := str(row[1])
	for prefix: String in ["AVVIA TEST - ", "STORIA - ", "PAESANO - "]:
		t = t.trim_prefix(prefix)
	return t


## le voci di un gruppo, nell'ordine dell'elenco completo
static func entries(m, group: int) -> Array:
	return m.debug_list.filter(func(row): return group_of(m, str(row[0])) == group)


## cio' che si vede adesso: [id, nome]. Nella prima pagina l'id e' il numero del gruppo
static func page(m) -> Array:
	if m.debug_group >= 0:
		return entries(m, m.debug_group)
	var out: Array = []
	for i in GROUPS.size():
		var n := entries(m, i).size()
		if n > 0:
			out.append([str(i), "%s  (%d)" % [GROUPS[i], n]])
	return out


## porta la selezione su una voce, dovunque sia (serve alle prove)
static func focus(m, id: String) -> bool:
	var group := group_of(m, id)
	if group < 0:
		return false
	m.debug_group = group
	var rows := entries(m, group)
	for i in rows.size():
		if str(rows[i][0]) == id:
			m.debug_row = i
			return true
	return false
