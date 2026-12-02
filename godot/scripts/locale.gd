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
		if source.length() >= 8 and not source.contains("%"):
			_segments.append(source)
	TranslationServer.add_translation(_translation)
	var templates: Dictionary = data.get("templates", {})
	for source: String in templates.keys():
		_templates.append({"source": source, "target": str(templates[source]), "regex": _template_regex(source)})
	_segments.sort_custom(func(a: String, b: String): return a.length() > b.length())


static func set_language(lang: String) -> void:
	initialize()
	var code := EN if lang == EN else IT
	TranslationServer.set_locale(code)


static func language() -> String:
	return EN if TranslationServer.get_locale() == EN else IT


static func language_name() -> String:
	return "ENGLISH" if language() == EN else "ITALIANO"


static func t(source: String) -> String:
	if source == "":
		return source
	if language() != EN:
		return source
	var direct := TranslationServer.translate(source)
	if direct != source:
		return direct
	for row: Dictionary in _templates:
		var regex: RegEx = row["regex"]
		var found := regex.search(source)
		if found != null:
			var formatted := _fill_placeholders(str(row["target"]), found.get_strings().slice(1))
			return _translate_segments(formatted)
	return _translate_segments(source)


static func _translate_segments(source: String) -> String:
	# Ultimo riso: sostituisce le frasi italiane rimaste in un testo composto.
	var out := source
	for segment: String in _segments:
		if out.contains(segment):
			var translated := TranslationServer.translate(segment)
			if translated != segment:
				out = out.replace(segment, translated)
	return out


static func _template_regex(source: String) -> RegEx:
	var pattern := "^"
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
