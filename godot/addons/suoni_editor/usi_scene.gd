@tool
extends RefCounted
## Legge dalle cutscene (le scene .tscn con una timeline "Regia") quali suoni e musiche partono e a che secondo.
## Usato dal pannello Suoni (filtro "Scena") e da scripts/suoni_scene.gd (che scrive SUONI_SCENE.md).
## Ritorna: { "luci/cutscene": {"suoni": [[t, nome]], "musica": [[t, file]], "metodi": [[t, metodo, argomenti]]} }
## "metodi" sono le chiamate al codice (es. rintocco, tuono): il suono vero lo sceglie lo script.


static func leggi() -> Dictionary:
	var files: Array = []
	_scan("res://scenes", files)
	files.sort()
	var out := {}
	for f: String in files:
		var txt := FileAccess.get_file_as_string(f)
		if txt.contains('name="Regia"'):
			out[f.replace("res://scenes/", "").get_basename()] = _scena(txt)
	return out


static func _scan(dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + d, out)
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".tscn"):
			out.append(dir + "/" + fn)


static func _tracce(txt: String) -> Array:
	var out: Array = []
	var ms := RegEx.create_from_string('tracks/(\\d+)/type = "(\\w+)"').search_all(txt)
	var rx_p := RegEx.create_from_string('tracks/\\d+/path = NodePath\\("([^"]*)"\\)')
	var rx_t := RegEx.create_from_string('"times": PackedFloat32Array\\(([^)]*)\\)')
	for i in ms.size():
		var a := ms[i].get_end()
		var b := ms[i + 1].get_start() if i + 1 < ms.size() else txt.length()
		var blocco := txt.substr(a, b - a)
		var rp := rx_p.search(blocco)
		var rt := rx_t.search(blocco)
		var iv := blocco.find('"values": ')
		if rp == null or rt == null or iv < 0:
			continue
		var tempi: Array = []
		for s in rt.get_string(1).split(","):
			tempi.append(float(s))
		out.append({"tipo": ms[i].get_string(2), "path": rp.get_string(1), "t": tempi, "v": blocco.substr(iv + 10)})
	return out


## i valori di una traccia, nell'ordine, TUTTI: testi e numeri (una traccia come "suono" ha nomi per i suoni e numeri per gli altri eventi,
## e le posizioni devono restare allineate ai tempi)
static func _stringhe(v: String) -> Array:
	var o: Array = []
	for m in RegEx.create_from_string('"([^"]*)"|(-?\\d+(?:\\.\\d+)?(?:e-?\\d+)?)').search_all(v):
		o.append(m.get_string(1) if m.get_string(1) != "" or m.get_string(2) == "" else m.get_string(2))
	return o


static func _scena(txt: String) -> Dictionary:
	var res := {"suoni": [], "musica": [], "metodi": []}
	var tipo: Dictionary = {}
	var suono: Dictionary = {}
	var rx_m := RegEx.create_from_string('"args": \\[([^\\]]*)\\],\\s*"method": &"(\\w+)"')
	for t: Dictionary in _tracce(txt):
		var p: String = t["path"]
		var tempi: Array = t["t"]
		if t["tipo"] == "method":
			var ms := rx_m.search_all(t["v"])
			for i in mini(ms.size(), tempi.size()):
				var arg := ms[i].get_string(1).strip_edges()
				var nome_m := ms[i].get_string(2)
				if nome_m == "suono" and arg.begins_with('"'):
					(res["suoni"] as Array).append([float(tempi[i]), arg.trim_prefix('"').trim_suffix('"')])
				else:
					(res["metodi"] as Array).append([float(tempi[i]), nome_m, arg])
		elif p == "Eventi:metadata/tipo":
			tipo = {"t": tempi, "v": _stringhe(t["v"])}
		elif p == "Eventi:metadata/suono":
			suono = {"t": tempi, "v": _stringhe(t["v"])}
		elif p == "Musica:metadata/file":
			var vs := _stringhe(t["v"])
			for i in mini(vs.size(), tempi.size()):
				(res["musica"] as Array).append([float(tempi[i]), vs[i]])
		elif p.ends_with(":metadata/suono"):
			var vs2 := _stringhe(t["v"])
			for i in mini(vs2.size(), tempi.size()):
				(res["suoni"] as Array).append([float(tempi[i]), vs2[i]])
	if not tipo.is_empty() and not suono.is_empty():
		for i in (tipo["t"] as Array).size():
			if tipo["v"][i] != "snd":
				continue
			var tt: float = tipo["t"][i]
			var nome := ""
			# la chiave "suono" dello stesso istante; senza, l'evento ha il nome vuoto e nel gioco non suona niente (come CineRegia.read)
			nome = ""
			for j in (suono["t"] as Array).size():
				if j < (suono["v"] as Array).size() and absf(float(suono["t"][j]) - tt) < 0.0001:
					nome = str(suono["v"][j])
					break
			(res["suoni"] as Array).append([tt, nome])
	for k in res:
		(res[k] as Array).sort_custom(func(a, b): return a[0] < b[0])
	return res
