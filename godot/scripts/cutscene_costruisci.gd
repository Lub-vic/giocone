extends SceneTree
## Porta UNA VOLTA le cutscene di data/cutscenes.json nelle scene di Godot (CineRegia.PATHS) (5 dic) e controlla
## che rilette diano le stesse chiavi (a meno di mezzo millesimo di secondo sugli istanti coincidenti). Non sovrascrive.
## Uso: Godot --headless --path godot --script res://scripts/cutscene_costruisci.gd [-- --verifica]   (--verifica: solo controllo)

const SRC := "res://data/cutscenes.json"


func _init() -> void:
	if not FileAccess.file_exists(SRC):
		print("CUTSCENE: data/cutscenes.json non c'e' piu', le cutscene sono gia' scene di Godot")
		quit(0)
		return
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC))
	var only_check := OS.get_cmdline_user_args().has("--verifica")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CineRegia.DIR))
	var bad := 0
	for id: String in all:
		if not only_check and not ResourceLoader.exists(CineRegia.path_of(id)):
			print("CUTSCENE ", id, " salvata: ", error_string(CineRegia.save(id, all[id])))
		var back := CineRegia.read(id)
		var diff := _diff(_norm(all[id]), _norm(back), id)
		if diff != "":
			bad += 1
			print("CUTSCENE ", id, " DIVERSA: ", diff)
		else:
			print("CUTSCENE ", id, " uguale")
	print("CUTSCENE ESITO=", "OK" if bad == 0 else "DIVERSE %d" % bad)
	quit(bad)


## numeri arrotondati, chiavi ordinate per istante, istanti coincidenti scostati come nella scena
func _norm(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _norm(v[k])
		return o
	if v is Array:
		var arr: Array = []
		for x in v:
			arr.append(_norm(x))
		if not arr.is_empty() and arr.all(func(x): return x is Dictionary and x.has("t")):
			arr.sort_custom(func(a, b): return float(a["t"]) < float(b["t"]))
			var last := -INF
			for x: Dictionary in arr:
				var at := float(x["t"])
				if at <= last + 0.00001:
					at = last + CineRegia.SAME_T
				last = at
				x["t"] = snappedf(at, 0.0001)
		return arr
	if v is float or v is int:
		return snappedf(float(v), 0.0001)
	return v


func _diff(a: Variant, b: Variant, where: String) -> String:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				return "%s.%s manca" % [where, k]
			var d := _diff(a[k], b[k], "%s.%s" % [where, k])
			if d != "":
				return d
		for k in b:
			if not a.has(k):
				return "%s.%s in piu'" % [where, k]
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: %d elementi invece di %d" % [where, b.size(), a.size()]
		for i in a.size():
			var d := _diff(a[i], b[i], "%s[%d]" % [where, i])
			if d != "":
				return d
		return ""
	if (a is float or a is int) and (b is float or b is int):
		return "" if absf(float(a) - float(b)) <= 0.0002 else "%s: %s invece di %s" % [where, b, a]
	return "" if typeof(a) == typeof(b) and a == b else "%s: %s invece di %s" % [where, b, a]
