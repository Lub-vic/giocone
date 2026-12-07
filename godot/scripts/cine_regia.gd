@tool
class_name CineRegia
extends RefCounted
## LE CUTSCENE SONO SCENE DI GODOT (5 dic): una per cutscene, nella cartella del luogo accanto alla sua scenografia
## (scenes/rituale/cutscene.tscn, scenes/ufo/rapimento.tscn...: elenco in PATHS). Si aprono nell'editor di Godot
## e la regia e' la timeline del nodo AnimationPlayer "Regia" (animazione "regia", lunga quanto la cutscene):
##   Camera                 ancora, scarto, rotazione, fov, curva, stacco, modo, taglio, auto, mira, mira_o
##   Attori/<attore>        ancora, scarto, rotazione, scala, visibile, curva, alfa, alto...
##   Effetti/<gruppo>       i canali degli effetti della scenografia (cielo, nastro, rito...)
##   Ambiente, Eventi, Musica, Attese
## Ogni proprieta' di una chiave e' una traccia (metadata/<nome>) con una chiave allo stesso istante: le chiavi della
## camera a 5,0 s stanno tutte a 5,0 s. Due chiavi dello stesso canale nello stesso istante (un taglio secco) sono
## scostate di mezzo millesimo. Il resto (durata, attori e loro modelli, scenografia, chiusura...) sta nelle proprieta'
## della radice della scena (metadata, nell'ispettore). Il gioco le legge e le esegue con W3DCine come prima;
## l'editor F6 salva qui. Il codice decide solo come si interpolano le chiavi e cosa fa ogni evento.
## Il nodo "Anteprima" (cine_anteprima.gd) serve solo nell'editor di Godot: scorrendo la timeline muove la camera
## "Inquadratura" e gli attori come nel gioco, attorno alle ancore (Marker3D spostabili).

## dove sta ogni cutscene: nella cartella del suo luogo. Una cutscene nuova va in scenes/<id>/cutscene.tscn
const PATHS := {
	"rituale": "res://scenes/rituale/cutscene.tscn",
	"sogno": "res://scenes/sogno/cutscene.tscn",
	"gigowatt_intro": "res://scenes/vetta/cutscene_gigowatt.tscn",
	"ufo_entrata": "res://scenes/ufo_show/entrata.tscn",
	"ufo_uscita": "res://scenes/ufo_show/uscita.tscn",
	"ufo": "res://scenes/ufo/rapimento.tscn",
	"liberazione": "res://scenes/ufo/liberazione.tscn",
}
const PLAYER := "Regia"
const ANIM := "regia"
const SAME_T := 0.0005
const PREVIEW := "Anteprima"
## nomi leggibili nella timeline (il gioco usa quelli brevi); dove un nome breve vale cose diverse resta com'e' ("a" negli eventi)
const NAMES := {
	"cam": {"a": "ancora", "o": "scarto", "r": "rotazione", "f": "fov", "e": "curva", "cut": "stacco", "m": "modo"},
	"act": {"a": "ancora", "o": "scarto", "r": "rotazione", "s": "scala", "v": "visibile", "e": "curva", "al": "alfa"},
	"ev": {"k": "tipo", "n": "suono", "x": "testo", "d": "durata", "c": "colore", "v": "valore", "f": "file", "vol": "volume"},
	"mus": {"k": "tipo", "f": "file", "vol": "volume", "fade": "dissolvenza", "from": "da"},
}
## i canali che non stanno dentro un gruppo: chiave della cutscene -> nodo
const SINGLE := {"cam": "Camera", "env": "Ambiente", "ev": "Eventi", "mus": "Musica", "wait": "Attese"}
## i gruppi di canali: chiave della cutscene -> nodo
const GROUPS := {"act": "Attori", "fx": "Effetti"}


static func path_of(id: String) -> String:
	return PATHS.get(id, "res://scenes/%s/cutscene.tscn" % id)


static func ids() -> Array:
	var out: Array = []
	for id: String in PATHS:
		if ResourceLoader.exists(PATHS[id]):
			out.append(id)
	# le cutscene nuove, in scenes/<id>/cutscene.tscn
	var dir := DirAccess.open("res://scenes/")
	if dir != null:
		for d in dir.get_directories():
			if not out.has(d) and not PATHS.values().has(path_of(d)) and ResourceLoader.exists(path_of(d)):
				out.append(d)
	out.sort()
	return out


# ------------------------------------------------------------------ dalla cutscene alla scena
static func build(id: String, cut: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = id
	var player := AnimationPlayer.new()
	player.name = PLAYER
	root.add_child(player)
	var anim := Animation.new()
	anim.length = maxf(0.001, float(cut.get("dur", 1.0)))
	var lib := AnimationLibrary.new()
	lib.add_animation(ANIM, anim)
	player.add_animation_library("", lib)
	var groups := {}
	for key: String in cut:
		var val: Variant = cut[key]
		if SINGLE.has(key) and val is Array:
			_channel(root, anim, SINGLE[key], val, NAMES.get(key, {}))
		elif GROUPS.has(key) and val is Dictionary and _is_group(val):
			for name: String in val:
				_channel(root, anim, "%s/%s" % [GROUPS[key], name], val[name], NAMES.get(key, {}))
			groups[key] = (val as Dictionary).keys()
		else:
			root.set_meta(key, val)
	root.set_meta("gruppi", groups)      # anche i gruppi vuoti (un attore senza chiavi)
	_own(root, root)
	return root


static func _is_group(d: Dictionary) -> bool:
	for v in d.values():
		if not v is Array:
			return false
	return true


static func _channel(root: Node3D, anim: Animation, path: String, keys: Array, names: Dictionary) -> void:
	var node := _node_at(root, path)
	var sorted := keys.duplicate()
	sorted.sort_custom(func(a, b): return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))
	var tracks := {}
	var last := -INF
	for k: Dictionary in sorted:
		var at := float(k.get("t", 0.0))
		if at <= last:
			at = last + SAME_T
		last = at
		for field: String in k:
			if field == "t":
				continue
			var shown: String = names.get(field, field)
			if not tracks.has(shown):
				var tr := anim.add_track(Animation.TYPE_VALUE)
				anim.track_set_path(tr, NodePath("%s:metadata/%s" % [path, shown]))
				anim.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
				anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_NEAREST)
				tracks[shown] = tr
				node.set_meta(shown, _to_godot(k[field]))
			anim.track_insert_key(tracks[shown], at, _to_godot(k[field]))
	node.set_meta("chiavi", sorted.size())     # anche un canale senza chiavi resta


static func _node_at(root: Node3D, path: String) -> Node:
	var at: Node = root
	for part in path.split("/"):
		if not at.has_node(part):
			var n := Node3D.new()
			n.name = part
			at.add_child(n)
		at = at.get_node(part)
	return at


static func _own(root: Node, n: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(root, c)


static func _to_godot(v: Variant) -> Variant:
	if v is Array and v.size() == 3 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int) and (v[2] is float or v[2] is int):
		return Vector3(v[0], v[1], v[2])
	return v


static func _to_data(v: Variant) -> Variant:
	if v is Vector3:
		return [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)]
	return v


## salva la cutscene; il nodo "Anteprima" (ancore e camera per l'editor di Godot) della scena che c'era resta com'era
static func save(id: String, cut: Dictionary) -> Error:
	var root := build(id, cut)
	if ResourceLoader.exists(path_of(id)):
		var old: Node = (ResourceLoader.load(path_of(id), "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
		if old.has_node(PREVIEW):
			var keep := old.get_node(PREVIEW)
			old.remove_child(keep)
			root.add_child(keep)
			keep.owner = root
			_own(root, keep)
		old.free()
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path_of(id))
	root.free()
	return err


# ------------------------------------------------------------------ dalla scena alla cutscene
static func read(id: String) -> Dictionary:
	var path := path_of(id)
	if not ResourceLoader.exists(path):
		return {}
	# CACHE_MODE_REPLACE: dopo un salvataggio dell'editor F6 si rilegge il file, non la copia in memoria
	var root: Node = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	var cut := read_node(root)
	root.free()
	return cut


## la cutscene da una scena gia' aperta (l'anteprima nell'editor di Godot la rilegge a ogni modifica della timeline)
static func read_node(root: Node) -> Dictionary:
	var cut := {}
	for key in root.get_meta_list():
		if key != "gruppi":
			cut[key] = root.get_meta(key)
	var player := root.get_node_or_null(PLAYER) as AnimationPlayer
	# le scene con una regia propria (es. la campana) non sono di questo formato
	if player == null or not player.has_animation(ANIM):
		return {}
	var anim := player.get_animation(ANIM)
	cut["dur"] = cut.get("dur", anim.length)
	var groups: Dictionary = root.get_meta("gruppi", {})
	for key: String in GROUPS:
		if groups.has(key):
			var group := {}
			for name: String in groups[key]:
				group[name] = _keys(root, anim, "%s/%s" % [GROUPS[key], name], NAMES.get(key, {}))
			cut[key] = group
	for key: String in SINGLE:
		if root.has_node(SINGLE[key]):
			cut[key] = _keys(root, anim, SINGLE[key], NAMES.get(key, {}))
	return cut


static func _keys(root: Node, anim: Animation, path: String, names: Dictionary) -> Array:
	var back := {}
	for short: String in names:
		back[names[short]] = short
	var by_time := {}
	for tr in anim.get_track_count():
		var p := str(anim.track_get_path(tr))
		if not p.begins_with(path + ":metadata/"):
			continue
		var shown := p.get_slice(":metadata/", 1)
		var field: String = back.get(shown, shown)
		for k in anim.track_get_key_count(tr):
			var at := snappedf(anim.track_get_key_time(tr, k), 0.0001)
			if not by_time.has(at):
				by_time[at] = {"t": at}
			by_time[at][field] = _to_data(anim.track_get_key_value(tr, k))
	var times := by_time.keys()
	times.sort()
	var out: Array = []
	for at in times:
		out.append(by_time[at])
	return out
