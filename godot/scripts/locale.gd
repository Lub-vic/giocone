class_name Loc
extends RefCounted
## Localizzazione del gioco. L'italiano e' la lingua di partenza: ogni testo italiano
## funziona come chiave e il catalogo inglese ne fornisce la traduzione.
## Il cambio di lingua e' immediato e non modifica logica, ID o salvataggi.

const CATALOG_PATH := "res://locale/en.json"
const IT := "it"
const EN := "en"

static var _loaded := false
static var _translation: Translation
static var _templates: Array = []
static var _segments: Array = []
static var _words: Array = []        # parole singole (direzioni, anime...) tradotte ovunque compaiano in un testo composto
static var _inner: Array = []        # modelli con segnaposto cercati anche DENTRO un testo piu' lungo
static var _short: Array = []        # frasi brevi (4-7 lettere: ACCETTO, GUARDIA...) cercate come parole intere dentro un testo composto
static var _cache := {}              # testo italiano -> inglese gia' calcolato (si svuota cambiando lingua)


static func initialize() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if f == null:
		push_warning("Catalogo locale non leggibile: " + CATALOG_PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f = null
	if not (parsed is Dictionary):
		push_warning("Catalogo locale non valido: " + CATALOG_PATH)
		return
	var data: Dictionary = parsed
	_translation = Translation.new()
	_translation.locale = EN
	var exact: Dictionary = data.get("exact", {})
	for source: String in exact.keys():
		var target := str(exact[source])
		_translation.add_message(source, target)
		# Frammenti lunghi aiutano i testi composti da piu' parti.
		if source.length() >= 4 and source.length() < 8 and not source.contains("%") and source != target and source == source.to_upper():
			var rs := RegEx.new()
			rs.compile("(?<![A-Za-zÀ-ÿ'])" + _regex_escape(source) + "(?![A-Za-zÀ-ÿ])")
			_short.append({"source": source, "target": target, "regex": rs})
		if source.length() >= 8 and not source.contains("%"):
			_segments.append(source)
	TranslationServer.add_translation(_translation)
	var templates: Dictionary = data.get("templates", {})
	for source: String in templates.keys():
		_templates.append({"source": source, "target": str(templates[source]), "regex": _template_regex(source)})
	_segments.sort_custom(func(a: String, b: String): return a.length() > b.length())
	_short.sort_custom(func(a, b): return str(a["source"]).length() > str(b["source"]).length())
	# prima i modelli piu' precisi: "IN BORSA: %s" non deve mangiarsi "IN BORSA: %s   (I PER INDOSSARE)"
	_templates.sort_custom(func(a, b): return str(a["source"]).length() > str(b["source"]).length())
	var words: Dictionary = data.get("words", {})
	for source: String in words.keys():
		var rw := RegEx.new()
		rw.compile("(?<![A-Za-zÀ-ÿ'])" + _regex_escape(source) + "(?![A-Za-zÀ-ÿ])")
		_words.append({"regex": rw, "target": str(words[source])})
	_words.sort_custom(func(a, b): return str(a["regex"].get_pattern()).length() > str(b["regex"].get_pattern()).length())
	for row: Dictionary in _templates:
		var lit := str(row["source"])
		for ph in ["%s", "%d", "%f", "%i", "%x"]:
			lit = lit.replace(ph, "")
		if lit.strip_edges().length() >= 6:
			row["inner"] = _template_regex(str(row["source"]), false)
			_inner.append(row)


static func set_language(lang: String) -> void:
	initialize()
	var code := EN if lang == EN else IT
	_cache.clear()
	TranslationServer.set_locale(code)
	# in italiano Godot, non trovando la traduzione, ripiegherebbe da solo sul catalogo inglese («PIETRA» diventava «STONE»)
	var albero := Engine.get_main_loop() as SceneTree
	if albero != null and albero.root != null:
		albero.root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if language() == EN else Node.AUTO_TRANSLATE_MODE_DISABLED


static func language() -> String:
	return EN if TranslationServer.get_locale() == EN else IT


static func language_name() -> String:
	return "ENGLISH" if language() == EN else "ITALIANO"


static func t(source: String) -> String:
	if language() == EN and _cache.has(source):
		return _cache[source]
	var res := _t(source)
	if language() == EN and _cache.size() < 20000:
		_cache[source] = res
	return res


static func _t(source: String) -> String:
	if source == "":
		return source
	if language() != EN:
		return source
	var direct := TranslationServer.translate(source)
	if direct != source:
		return direct
	# "A  RACCOGLI FUNGHI": il catalogo conosce gli inviti col tasto E, sul pad (o coi tasti cambiati) il tasto e' un altro
	var sp := source.find("  ")
	if sp > 0 and sp <= 5 and source.left(sp) != "E" and not source.left(sp).contains(" ") and (sp == 1 or source.left(sp) in ["LB", "RB", "LT", "RT", "L3", "R3"]):
		var con_e := "E" + source.substr(sp)
		var tr := _t(con_e)
		if tr != con_e and tr.begins_with("E"):
			return source.left(sp) + tr.substr(1)
	for row: Dictionary in _templates:
		var regex: RegEx = row["regex"]
		var found := regex.search(source)
		if found != null:
			# si traducono i valori inseriti nei segnaposto, non il testo inglese gia' pronto: la sostituzione per parole
			# (MODIFICA -> MODIFICATION) su "MODIFICATIONS MADE" lo rendeva "MODIFICATIONTIONS MADE"
			var vals := PackedStringArray()
			for v: String in found.get_strings().slice(1):
				vals.append(_translate_segments(v))
			return _fill_placeholders(str(row["target"]), vals)
	return _translate_segments(source)


static func _translate_segments(source: String) -> String:
	# Ultimo riso: sostituisce le frasi italiane rimaste in un testo composto.
	var out := source
	for segment: String in _segments:
		if out.contains(segment):
			var translated := TranslationServer.translate(segment)
			if translated != segment:
				out = out.replace(segment, translated)
	for row: Dictionary in _short:
		if out.contains(str(row["source"])):
			out = (row["regex"] as RegEx).sub(out, str(row["target"]), true)
	for row: Dictionary in _inner:
		var rr: RegEx = row["inner"]
		var guard := 0
		var f2 := rr.search(out)
		while f2 != null and guard < 4:
			guard += 1
			var rep := _fill_placeholders(str(row["target"]), f2.get_strings().slice(1))
			out = out.substr(0, f2.get_start()) + rep + out.substr(f2.get_end())
			f2 = rr.search(out, f2.get_start() + rep.length())
	for row: Dictionary in _words:
		out = (row["regex"] as RegEx).sub(out, str(row["target"]), true)
	return out


static func _template_regex(source: String, anchored := true) -> RegEx:
	var pattern := "^" if anchored else ""
	var rest := source
	var pos := 0
	while pos < rest.length():
		var pct := rest.find("%", pos)
		if pct < 0:
			pattern += _regex_escape(rest.substr(pos))
			break
		pattern += _regex_escape(rest.substr(pos, pct - pos))
		if pct + 1 < rest.length() and rest[pct + 1] == "%":
			pattern += "%"
			pos = pct + 2
			continue
		var end := pct + 1
		if end < rest.length() and rest[end] in ["+", "-", " ", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]:
			end += 1
		while end < rest.length() and rest[end] in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]:
			end += 1
		if end < rest.length() and rest[end] == ".":
			end += 1
			while end < rest.length() and rest[end] in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]:
				end += 1
		if end < rest.length() and rest[end] in ["s", "d", "f", "i", "x"]:
			pattern += "(.*?)"
			pos = end + 1
		else:
			pattern += "%"
			pos = pct + 1
	if anchored:
		pattern += "$"
	var regex := RegEx.new()
	regex.compile(pattern)
	return regex


static func _regex_escape(text: String) -> String:
	var out := ""
	for c in text:
		if c in ["\\", ".", "+", "*", "?", "[", "]", "^", "$", "(", ")", "{", "}", "|"]:
			out += "\\" + c
		else:
			out += c
	return out


static func _fill_placeholders(target: String, values: PackedStringArray) -> String:
	# Supporta {0}, {1}, ... per riordinare i segnaposto; in alternativa conserva
	# l'ordine dei segnaposto originali.
	if target.contains("{"):
		for i: int in range(values.size() - 1, -1, -1):
			target = target.replace("{" + str(i) + "}", values[i])
		return target
	var out := ""
	var pos := 0
	var value_i := 0
	while pos < target.length():
		var pct := target.find("%", pos)
		if pct < 0:
			out += target.substr(pos)
			break
		out += target.substr(pos, pct - pos)
		if pct + 1 < target.length() and target[pct + 1] == "%":
			out += "%"
			pos = pct + 2
			continue
		var end := pct + 1
		while end < target.length() and target[end] in ["+", "-", " ", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "."]:
			end += 1
		if end < target.length() and target[end] in ["s", "d", "f", "i", "x"]:
			if value_i < values.size():
				out += values[value_i]
				value_i += 1
			pos = end + 1
		else:
			out += "%"
			pos = pct + 1
	return out
