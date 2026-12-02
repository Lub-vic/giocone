class_name CineClips
extends RefCounted
## LA TIMELINE A CLIP dell'editor delle cutscene: dalle chiavi ricava le BARRE (da quando a quando ogni cosa e' in
## scena) e le fa spostare, accorciare, dividere, cancellare e copiare. Qui ci sono solo dati, niente disegno.
## Un oggetto e' in scena dalla chiave che lo mostra fino alla prima che lo nasconde (la visibilita' non si sfuma:
## vale quella della chiave precedente). "taglio_clip" su una chiave dice che li' comincia una barra nuova.

const CUT_MARK := "taglio_clip"
const GAP := 0.02
## categorie della riga degli eventi: [nome, tipi]; cio' che non e' elencato va in EFFETTI
const EV_LANES := [["SUONI", ["snd", "audio"]], ["TESTI", ["sottotitolo", "text"]], ["LAMPI E SCOSSE", ["flash", "shake", "onda"]],
		["SCHERMATE", ["vhs", "orologio", "colpo", "cartello", "scarica", "sfida", "conto", "combatti", "dissolvenza"]], ["EFFETTI", []]]


## che genere di riga e': "attore", "effetto" (valori continui), "luce", "cam", "eventi", "musica"
static func family(cut: Dictionary, track: String) -> String:
	if track == "cam":
		return "cam"
	if track == "ev":
		return "eventi"
	if track == "musica":
		return "musica"
	if (cut.get("act", {}) as Dictionary).has(track):
		return "attore"
	if (cut.get("fx", {}) as Dictionary).has(track):
		return "effetto"
	return "luce"


static func is_on(k: Dictionary, fam: String) -> bool:
	match fam:
		"attore":
			return bool(k.get("v", 1))
		"luce":
			return float(k.get("w", 0.0)) > 0.001
		"effetto":
			for n: String in k:
				if n in ["t", "e", CUT_MARK, "v", "a", "m"]:
					continue
				if (k[n] is float or k[n] is int) and absf(float(k[n])) > 0.001:
					return true
			return false
	return true


## la stessa chiave, ma "fuori scena"
static func turned_off(k: Dictionary, fam: String) -> Dictionary:
	var c := k.duplicate(true)
	c.erase(CUT_MARK)
	match fam:
		"attore":
			c["v"] = 0
		"luce":
			c["w"] = 0.0
		"effetto":
			for n: String in c:
				if not n in ["t", "e", "v", "a", "m"] and (c[n] is float or c[n] is int):
					c[n] = 0.0
	return c


static func sort_keys(arr: Array) -> void:
	# ordine stabile: a parita' di tempo resta l'ordine di prima
	for i in range(1, arr.size()):
		var k: Variant = arr[i]
		var j := i - 1
		while j >= 0 and float(arr[j]["t"]) > float(k["t"]):
			arr[j + 1] = arr[j]
			j -= 1
		arr[j + 1] = k


static func index_of(arr: Array, k: Variant) -> int:
	for i in arr.size():
		if is_same(arr[i], k):
			return i
	return -1


## le barre di una riga: {track, type, t0, t1, keys: [chiavi della barra], end: chiave che la chiude o null, label}
static func items(cut: Dictionary, track: String, arr: Array, dur: float, length_of: Callable) -> Array:
	var fam := family(cut, track)
	var out: Array = []
	match fam:
		"eventi":
			for k: Dictionary in arr:
				var len_ := float(length_of.call(k))
				out.append({"track": track, "type": "evento", "t0": float(k["t"]), "t1": float(k["t"]) + len_, "keys": [k], "end": null, "label": event_name(k)})
		"musica":
			for i in arr.size():
				var k2: Dictionary = arr[i]
				var stop := float(arr[i + 1]["t"]) if i + 1 < arr.size() else dur
				var own := float(length_of.call(k2))
				if own > 0.0:
					stop = minf(stop, float(k2["t"]) + own)
				out.append({"track": track, "type": "musica", "t0": float(k2["t"]), "t1": stop, "keys": [k2], "end": null, "label": str(k2.get("f", "")).get_file().get_basename()})
		"cam":
			for i in arr.size():
				var k3: Dictionary = arr[i]
				var what := "camera del gioco" if int(k3.get("auto", 0)) == 1 else ("libera" if int(k3.get("m", 0)) == 1 else "dall'alto")
				out.append({"track": track, "type": "ripresa", "t0": float(k3["t"]), "t1": float(arr[i + 1]["t"]) if i + 1 < arr.size() else dur, "keys": [k3], "end": null,
						"label": "%s %s" % [what, str(k3.get("a", ""))], "cut": int(k3.get("cut", 0)) == 1})
		_:
			var open: Variant = null
			for i in arr.size():
				var k4: Dictionary = arr[i]
				var on := is_on(k4, fam)
				if open != null and (not on or k4.has(CUT_MARK)):
					open["t1"] = float(k4["t"])
					if not on:
						open["end"] = k4
					out.append(open)
					open = null
				if on:
					if open == null:
						# prima della prima chiave vale la prima: se e' in scena, lo e' dall'inizio
						open = {"track": track, "type": "barra", "t0": 0.0 if i == 0 else float(k4["t"]), "t1": dur, "keys": [], "end": null, "label": track}
					(open["keys"] as Array).append(k4)
			if open != null:
				out.append(open)
	return out


static func event_name(k: Dictionary) -> String:
	var kind := str(k.get("k", "?"))
	match kind:
		"snd":
			return str(k.get("n", "suono"))
		"audio":
			return str(k.get("f", "audio")).get_file().get_basename()
		"sottotitolo", "text":
			return str(k.get("x", ""))
		"fulmini":
			return "fulmini x%d" % int(k.get("n", 1))
	return kind


static func event_lane(k: Dictionary) -> int:
	var kind := str(k.get("k", ""))
	for i in EV_LANES.size() - 1:
		if kind in (EV_LANES[i][1] as Array):
			return i
	return EV_LANES.size() - 1


## quanto si possono spostare insieme le chiavi di una barra senza entrare nelle vicine
static func move_limits(arr: Array, item: Dictionary, dur: float) -> Vector2:
	var type: String = item["type"]
	var first: Dictionary = item["keys"][0]
	if type == "evento" or type == "musica":
		return Vector2(-float(first["t"]), dur - float(first["t"]))
	var i := index_of(arr, first)
	if type == "ripresa":
		var low := float(arr[i - 1]["t"]) + GAP if i > 0 else 0.0
		var high := float(arr[i + 1]["t"]) - GAP if i + 1 < arr.size() else dur
		return Vector2(minf(0.0, low - float(first["t"])), maxf(0.0, high - float(first["t"])))
	var keys: Array = item["keys"]
	var last: Dictionary = keys[keys.size() - 1]
	var tail: float = float((item["end"] as Dictionary)["t"]) if item["end"] != null else float(last["t"])
	var j := index_of(arr, item["end"] if item["end"] != null else last)
	var low2 := float(arr[i - 1]["t"]) + GAP if i > 0 else 0.0
	var high2 := float(arr[j + 1]["t"]) - GAP if j + 1 < arr.size() else dur
	return Vector2(minf(0.0, low2 - float(first["t"])), maxf(0.0, high2 - tail))


## una barra in scena dall'inizio puo' avere la prima chiave piu' avanti (prima vale quella): le si da' una chiave
## vera al suo inizio, cosi' spostandola o accorciandola quel tratto non si perde
static func materialize_start(arr: Array, item: Dictionary) -> void:
	var first: Dictionary = item["keys"][0]
	if item["type"] != "barra" or float(first["t"]) <= float(item["t0"]) + 0.0005:
		return
	var head := first.duplicate(true)
	head["t"] = float(item["t0"])
	arr.insert(index_of(arr, first), head)
	(item["keys"] as Array).insert(0, head)


## prima di spostare una barra le si danno confini veri: una chiave "fuori scena" prima (se parte dall'inizio) e una
## dopo (se arriva fino in fondo), senno' spostandola resterebbe in scena anche dove non c'e' piu'
static func ensure_bounds(cut: Dictionary, arr: Array, item: Dictionary, dur: float, delta: float) -> void:
	if item["type"] != "barra":
		return
	var fam := family(cut, item["track"])
	materialize_start(arr, item)
	var first: Dictionary = item["keys"][0]
	var last: Dictionary = item["keys"][(item["keys"] as Array).size() - 1]
	if index_of(arr, first) == 0 and delta > 0.0:
		var head := turned_off(first, fam)
		head["t"] = 0.0 if float(first["t"]) > 0.0 else 0.0
		arr.insert(0, head)
	if item["end"] == null and delta < 0.0 and index_of(arr, last) == arr.size() - 1:
		var tail := turned_off(last, fam)
		tail["t"] = dur
		arr.append(tail)
		item["end"] = tail


static func move(cut: Dictionary, arr: Array, item: Dictionary, delta: float, dur: float) -> float:
	ensure_bounds(cut, arr, item, dur, delta)
	var lim := move_limits(arr, item, dur)
	var d := clampf(delta, lim.x, lim.y)
	var all: Array = (item["keys"] as Array).duplicate()
	if item["end"] != null:
		all.append(item["end"])
	for k: Dictionary in all:
		k["t"] = snappedf(clampf(float(k["t"]) + d, 0.0, dur), 0.001)
	item["t0"] = float(item["t0"]) + d
	item["t1"] = minf(dur, float(item["t1"]) + d)
	sort_keys(arr)
	return d


## il bordo destro: la barra finisce prima o dopo. Per testi e anelli cambia la durata
static func trim_end(cut: Dictionary, arr: Array, item: Dictionary, to: float, dur: float) -> void:
	var first: Dictionary = item["keys"][0]
	if item["type"] == "evento":
		if first.has("d"):
			first["d"] = snappedf(maxf(0.1, to - float(first["t"])), 0.001)
		return
	if item["type"] == "ripresa" or item["type"] == "musica":
		var i := index_of(arr, first)
		if i + 1 < arr.size():
			var next: Dictionary = arr[i + 1]
			var high := float(arr[i + 2]["t"]) - GAP if i + 2 < arr.size() else dur
			next["t"] = snappedf(clampf(to, float(first["t"]) + GAP, high), 0.001)
		return
	var fam := family(cut, item["track"])
	materialize_start(arr, item)
	first = item["keys"][0]
	if item["end"] == null:
		var last: Dictionary = item["keys"][(item["keys"] as Array).size() - 1]
		var j := index_of(arr, last)
		if j + 1 < arr.size():      # la barra dopo comincia subito (era un taglio): si apre uno spazio
			var gap_key := turned_off(arr[j + 1], fam)
			arr.insert(j + 1, gap_key)
			item["end"] = gap_key
		else:
			var tail := turned_off(last, fam)
			tail["t"] = dur
			arr.append(tail)
			item["end"] = tail
	var end: Dictionary = item["end"]
	var e := index_of(arr, end)
	var high2 := float(arr[e + 1]["t"]) - GAP if e + 1 < arr.size() else dur
	var value := clampf(to, float(first["t"]) + GAP, high2)
	end["t"] = snappedf(value, 0.001)
	# le chiavi della barra rimaste oltre la nuova fine si tolgono
	for k: Dictionary in (item["keys"] as Array).duplicate():
		if not is_same(k, first) and float(k["t"]) >= value - 0.001:
			arr.remove_at(index_of(arr, k))
			(item["keys"] as Array).erase(k)
	item["t1"] = value
	sort_keys(arr)


## il bordo sinistro. "sample" da' la chiave con lo stato della riga a un certo istante
static func trim_start(cut: Dictionary, arr: Array, item: Dictionary, to: float, dur: float, sample: Callable) -> void:
	var first: Dictionary = item["keys"][0]
	if item["type"] == "evento" or item["type"] == "musica":
		first["t"] = snappedf(clampf(to, 0.0, dur), 0.001)
		item["t0"] = first["t"]
		sort_keys(arr)
		return
	materialize_start(arr, item)
	first = item["keys"][0]
	var i := index_of(arr, first)
	if item["type"] == "ripresa":
		var lim := move_limits(arr, item, dur)
		first["t"] = snappedf(float(first["t"]) + clampf(to - float(first["t"]), lim.x, lim.y), 0.001)
		item["t0"] = first["t"]
		return
	var fam := family(cut, item["track"])
	var low := float(arr[i - 1]["t"]) + GAP if i > 0 else 0.0
	var value := clampf(to, low, float(item["t1"]) - GAP)
	if i == 0 and value > 0.0:      # davanti serve una chiave fuori scena
		var head := turned_off(first, fam)
		head["t"] = 0.0
		arr.insert(0, head)
		if float(first["t"]) <= 0.0:
			first["t"] = 0.001
	if value <= float(first["t"]):
		first["t"] = snappedf(value, 0.001)
	else:
		var made: Dictionary = sample.call(value)
		made["t"] = snappedf(value, 0.001)
		_force_on(made, first, fam)
		if first.has(CUT_MARK):
			made[CUT_MARK] = 1
		for k: Dictionary in (item["keys"] as Array).duplicate():
			if float(k["t"]) < value:
				arr.remove_at(index_of(arr, k))
				(item["keys"] as Array).erase(k)
		arr.append(made)
		(item["keys"] as Array).insert(0, made)
	item["t0"] = value
	sort_keys(arr)


static func _force_on(k: Dictionary, like: Dictionary, fam: String) -> void:
	if fam == "attore":
		k["v"] = 1
	elif not is_on(k, fam):
		for n: String in like:
			if n != "t" and (like[n] is float or like[n] is int):
				k[n] = like[n]


## TAGLIA: la barra (o l'evento) si divide in due all'istante "at". Ritorna "" se fatto, altrimenti il perche' no
static func split(cut: Dictionary, arr: Array, item: Dictionary, at: float, dur: float, sample: Callable) -> String:
	if at <= float(item["t0"]) + 0.05 or at >= float(item["t1"]) - 0.05:
		return "METTI LA LINEA ROSSA DENTRO LA BARRA"
	var first: Dictionary = item["keys"][0]
	if item["type"] == "evento":
		if not first.has("d"):
			return "QUESTO EVENTO NON HA UNA DURATA DA DIVIDERE"
		var second := first.duplicate(true)
		second["t"] = snappedf(at, 0.001)
		second["d"] = snappedf(float(item["t1"]) - at, 0.001)
		first["d"] = snappedf(at - float(first["t"]), 0.001)
		arr.append(second)
		sort_keys(arr)
		return ""
	materialize_start(arr, item)
	first = item["keys"][0]
	var made: Dictionary
	if item["type"] == "musica":
		made = first.duplicate(true)
		made["from"] = snappedf(float(first.get("from", 0.0)) + at - float(first["t"]), 0.001)
		made["fade"] = 0.0
	else:
		made = sample.call(at)
		if item["type"] == "barra":
			var fam := family(cut, item["track"])
			var before: Dictionary = first
			for k: Dictionary in item["keys"]:
				if float(k["t"]) <= at:
					before = k
			_force_on(made, before, fam)
			made[CUT_MARK] = 1
		else:
			made.erase("cut")
	made["t"] = snappedf(at, 0.001)
	arr.append(made)
	sort_keys(arr)
	return ""


## cancella una barra: li' non c'e' piu' niente
static func remove(cut: Dictionary, arr: Array, item: Dictionary, dur: float) -> String:
	if item["type"] != "barra":
		if item["type"] == "ripresa" and arr.size() <= 1:
			return "LA CAMERA HA BISOGNO DI ALMENO UNA RIPRESA"
		var i := index_of(arr, item["keys"][0])
		if i >= 0:
			arr.remove_at(i)
		return ""
	var fam := family(cut, item["track"])
	var first: Dictionary = item["keys"][0]
	var hole := turned_off(first, fam)
	hole["t"] = float(item["t0"])
	var at := index_of(arr, first)
	for k: Dictionary in item["keys"]:
		arr.remove_at(index_of(arr, k))
	# la chiave "fuori scena" serve solo se altrimenti li' resterebbe visibile qualcosa
	if at == 0 or is_on(arr[at - 1], fam):
		arr.insert(at, hole)
	sort_keys(arr)
	return ""


## una copia da incollare: tempi relativi all'inizio
static func copy(item: Dictionary) -> Dictionary:
	var keys: Array = []
	for k: Dictionary in item["keys"]:
		var c := k.duplicate(true)
		c["t"] = float(c["t"]) - float(item["t0"])
		keys.append(c)
	if item["type"] == "barra" and not keys.is_empty() and float(keys[0]["t"]) > 0.0005:
		var head: Dictionary = (keys[0] as Dictionary).duplicate(true)
		head["t"] = 0.0
		keys.insert(0, head)
	return {"track": item["track"], "type": item["type"], "length": float(item["t1"]) - float(item["t0"]), "keys": keys}


## incolla all'istante "at" (nella riga da cui viene). Ritorna la prima chiave messa, o null
static func paste(cut: Dictionary, arr: Array, clip: Dictionary, at: float, dur: float, sample: Callable) -> Variant:
	var type: String = clip["type"]
	var stop := minf(dur, at + float(clip["length"]))
	var after: Variant = null
	var fam := family(cut, clip["track"])
	if type == "barra":
		var was_on := false
		var last_before: Variant = null
		for k: Dictionary in arr:
			if float(k["t"]) <= stop:
				last_before = k
		was_on = last_before != null and is_on(last_before, fam)
		if stop < dur - GAP:
			after = sample.call(stop)
			after["t"] = snappedf(stop, 0.001)
			if was_on:
				_force_on(after, last_before, fam)
				after[CUT_MARK] = 1
			else:
				after = turned_off(after, fam)
				after["t"] = snappedf(stop, 0.001)
		for k2: Dictionary in arr.duplicate():
			if float(k2["t"]) >= at - 0.001 and float(k2["t"]) <= stop + 0.001:
				arr.remove_at(index_of(arr, k2))
		if arr.is_empty() or float(arr[0]["t"]) > at:
			if at > 0.0:
				var head := turned_off(clip["keys"][0], fam)
				head["t"] = 0.0
				arr.append(head)
	var made: Variant = null
	for k3: Dictionary in clip["keys"]:
		var c := k3.duplicate(true)
		c["t"] = snappedf(clampf(at + float(c["t"]), 0.0, dur), 0.001)
		if type == "barra" and made == null:
			c[CUT_MARK] = 1
		arr.append(c)
		if made == null:
			made = c
	if after != null:
		arr.append(after)
	sort_keys(arr)
	return made


# ------------------------------------------------------------------ annulla e ripeti
class History:
	const LIMIT := 150
	var states: Array = []
	var at := -1

	func start(cut: Dictionary) -> void:
		states = [JSON.stringify(cut)]
		at = 0

	## dopo una modifica. "merge": un'altra rotellata sullo stesso valore non fa un passo in piu'
	func push(cut: Dictionary, merge := false) -> void:
		var now := JSON.stringify(cut)
		if at >= 0 and states[at] == now:
			return
		states.resize(at + 1)
		if merge and at > 0:
			states[at] = now
			return
		states.append(now)
		if states.size() > LIMIT:
			states.pop_front()
		at = states.size() - 1

	func can_undo() -> bool:
		return at > 0

	func can_redo() -> bool:
		return at < states.size() - 1

	## rimette dentro "cut" lo stato di prima (o di dopo), senza cambiare gli oggetti che il gioco sta usando
	func step(cut: Dictionary, way: int) -> bool:
		if (way < 0 and not can_undo()) or (way > 0 and not can_redo()):
			return false
		at += way
		History.restore_dict(cut, JSON.parse_string(states[at]))
		return true

	static func restore_dict(dst: Dictionary, src: Dictionary) -> void:
		for key: Variant in dst.keys():
			if not src.has(key):
				dst.erase(key)
		for key2: Variant in src:
			var v: Variant = src[key2]
			if dst.has(key2) and dst[key2] is Dictionary and v is Dictionary:
				History.restore_dict(dst[key2], v)
			elif dst.has(key2) and dst[key2] is Array and v is Array:
				(dst[key2] as Array).clear()
				(dst[key2] as Array).append_array(v)
			else:
				dst[key2] = v
