extends SceneTree
## Elenco delle scritte italiane tra virgolette nei .gd che in inglese restano uguali (senza traduzione).
## godot --headless --path godot -s res://scripts/traduzioni_audit.gd   (restano le voci degli editor e i nomi propri)
func _init() -> void:
	Loc.initialize()
	Loc.set_language(Loc.EN)
	var rx := RegEx.new()
	rx.compile("\"([A-Z][A-Z0-9' ,.:;!?\\-()%/+]{3,}[A-Z.!?)%])\"")
	var marker := RegEx.new()
	marker.compile("\\b(DI|DEL|DELLA|DELLE|DEI|IL|LA|LE|LO|GLI|UN|UNA|NON|SEI|CON|PER|DA|IN|SU|NEL|NELLA|ALLA|AL|SI|CHE|E'|SONO|HAI|TUO|TUA|TI|CI|MI|VAI|TORNA|USA|PRENDI|TROVA|UCCIDI|SCONFIGGI|CERCA|PARLA|RACCOGLI|LIBERA|ESCI|ENTRA|APRI|PREMI|SCEGLI|ARMA|ORA|ANCORA|TROPPO|POCHI|MANCA|MANCANO|NESSUN|NESSUNA|QUESTO|QUESTA|DOVE|COME|PRIMA|DOPO|TUTTI|TUTTO|FINO|SENZA|OGNI|CHI)\\b")
	var out := {}
	var dir := DirAccess.open("res://scripts")
	for fn in dir.get_files():
		if not fn.ends_with(".gd") or fn.contains("test") or fn.begins_with("tmp_"):
			continue
		var txt := FileAccess.get_file_as_string("res://scripts/" + fn)
		for m in rx.search_all(txt):
			var s := m.get_string(1)
			if s.contains("_") or s.length() < 4:
				continue
			var t := Loc.t(s)
			if t == s:
				out[s] = fn
	var keys := out.keys()
	keys.sort()
	print("AUDIT mancanti=", keys.size())
	for k in keys:
		print("AUDIT ", out[k], " | ", k)
	quit()
