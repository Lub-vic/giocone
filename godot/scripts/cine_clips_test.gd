extends SceneTree
## Prova della timeline a barre (w3d_cine_clips.gd) sulle cutscene vere del gioco:
## Godot --headless --path godot --script res://scripts/cine_clips_test.gd

var errors := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("CLIP ERRORE  ", what)


static func tracks(cut: Dictionary) -> Dictionary:
	var o := {"cam": cut["cam"]}
	for n in cut["act"]:
		o[n] = cut["act"][n]
	for n in cut.get("fx", {}):
		o[n] = cut["fx"][n]
	o["env"] = cut["env"]
	o["ev"] = cut["ev"]
	if not cut.has("mus"):
		cut["mus"] = []
	o["musica"] = cut["mus"]
	return o


## in scena all'istante T? (la regola del gioco: vale la chiave precedente; prima della prima vale la prima)
static func on_at(arr: Array, fam: String, T: float) -> bool:
	if arr.is_empty():
		return false
	var k: Dictionary = arr[0]
	for key: Dictionary in arr:
		if float(key["t"]) <= T:
			k = key
	return CineClips.is_on(k, fam)


static func sample(arr: Array, at: float) -> Dictionary:
	var k: Dictionary = arr[0]
	for key: Dictionary in arr:
		if float(key["t"]) <= at:
			k = key
	var c := k.duplicate(true)
	c["t"] = at
	c.erase(CineClips.CUT_MARK)
	return c


static func covered(items: Array, T: float) -> bool:
	return items.any(func(it): return T >= float(it["t0"]) - 0.0001 and T < float(it["t1"]) - 0.0001)


func _initialize() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cutscenes.json"))
	var len_ := func(_k): return 0.5
	var totals := {"barre": 0, "mosse": 0, "tagli": 0, "tolte": 0, "incollate": 0}
	for cid: String in all:
		var cut: Dictionary = all[cid]
		var dur := float(cut["dur"])
		var before := JSON.stringify(cut)
		for name: String in tracks(cut):
			var arr: Array = tracks(cut)[name]
			CineClips.sort_keys(arr)
			var fam := CineClips.family(cut, name)
			if not fam in ["attore", "effetto", "luce"] or arr.is_empty():
				continue
			var items := CineClips.items(cut, name, arr, dur, len_)
			totals["barre"] += items.size()
			var bad := 0
			for i in 200:
				var T := dur * (i + 0.37) / 200.0
				if covered(items, T) != on_at(arr, fam, T):
					bad += 1
			check(bad == 0, "%s/%s: le barre coincidono con cio' che e' in scena (%d istanti diversi)" % [cid, name, bad])
			if items.is_empty():
				continue
			var snapshot := JSON.stringify(cut)
			# ---- TAGLIA: la barra piu' lunga si divide in due, e in scena non cambia niente
			var longest := 0
			for i2 in items.size():
				if float(items[i2]["t1"]) - float(items[i2]["t0"]) > float(items[longest]["t1"]) - float(items[longest]["t0"]):
					longest = i2
			var it: Dictionary = items[longest]
			var mid := (float(it["t0"]) + float(it["t1"])) * 0.5
			if float(it["t1"]) - float(it["t0"]) > 0.3:
				var shown := []
				for i3 in 200:
					shown.append(on_at(arr, fam, dur * (i3 + 0.37) / 200.0))
				var res := CineClips.split(cut, arr, it, mid, dur, func(at): return sample(arr, at))
				var after := CineClips.items(cut, name, arr, dur, len_)
				check(res == "" and after.size() == items.size() + 1, "%s/%s: tagliando la barra diventano due (%d -> %d, %s)" % [cid, name, items.size(), after.size(), res])
				var diff := 0
				for i4 in 200:
					if on_at(arr, fam, dur * (i4 + 0.37) / 200.0) != shown[i4]:
						diff += 1
				check(diff == 0, "%s/%s: il taglio non cambia cio' che si vede (%d istanti)" % [cid, name, diff])
				totals["tagli"] += 1
				# ---- ELIMINA la seconda meta': li' non c'e' piu' niente, la prima resta
				var halves := CineClips.items(cut, name, arr, dur, len_)
				var second: Variant = null
				for h: Dictionary in halves:
					if absf(float(h["t0"]) - mid) < 0.002:
						second = h
				if second != null:
					var s1: float = second["t1"]
					CineClips.remove(cut, arr, second, dur)
					check(not on_at(arr, fam, (mid + s1) * 0.5), "%s/%s: eliminata la seconda meta', li' non c'e' niente" % [cid, name])
					check(on_at(arr, fam, (float(it["t0"]) + mid) * 0.5), "%s/%s: la prima meta' resta" % [cid, name])
					var keep := 0
					for i5 in 200:
						var T5 := dur * (i5 + 0.37) / 200.0
						if (T5 < mid or T5 >= s1) and on_at(arr, fam, T5) != shown[i5]:
							keep += 1
					check(keep == 0, "%s/%s: fuori dal pezzo eliminato non cambia niente (%d)" % [cid, name, keep])
					totals["tolte"] += 1
			CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
			arr = tracks(cut)[name]
			# ---- SPOSTA ogni barra avanti e indietro: la durata resta, e l'inizio segue
			var count := CineClips.items(cut, name, arr, dur, len_).size()
			for index in count:
				for delta: float in [0.6, -0.6, 100.0, -100.0]:
					CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
					arr = tracks(cut)[name]
					var item: Dictionary = CineClips.items(cut, name, arr, dur, len_)[index]
					var length := float(item["t1"]) - float(item["t0"])
					var first: Dictionary = item["keys"][0]
					var start: float = item["t0"]
					var done := CineClips.move(cut, arr, item, delta, dur)
					first = item["keys"][0]      # spostandola puo' averle dato una chiave nuova all'inizio
					totals["mosse"] += 1
					var now: Variant = null
					for n2: Dictionary in CineClips.items(cut, name, arr, dur, len_):
						if is_same(n2["keys"][0], first):
							now = n2
					var ordered := true
					for q in range(1, arr.size()):
						if float(arr[q]["t"]) < float(arr[q - 1]["t"]) - 0.0001:
							ordered = false
					check(ordered and float(arr[0]["t"]) >= -0.001 and float(arr[arr.size() - 1]["t"]) <= dur + 0.001, "%s/%s #%d: chiavi in ordine e dentro la durata" % [cid, name, index])
					if absf(done) > 0.01:
						var ok := now != null and absf(float(now["t0"]) - (start + done)) < 0.01
						var same_len := ok and absf((float(now["t1"]) - float(now["t0"])) - length) < 0.02
						check(ok and (same_len or float(now["t1"]) >= dur - 0.01 or start <= 0.001), "%s/%s #%d: spostata di %.2f resta lunga uguale (era %.2f, ora %s)" % [cid, name, index, done, length,
								"%.2f-%.2f" % [now["t0"], now["t1"]] if now != null else "persa"])
			# ---- ACCORCIA dai due lati
			for index2 in count:
				CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
				arr = tracks(cut)[name]
				var item2: Dictionary = CineClips.items(cut, name, arr, dur, len_)[index2]
				var a: float = item2["t0"]
				var z: float = item2["t1"]
				if z - a < 0.5:
					continue
				var new_end := a + (z - a) * 0.6
				CineClips.trim_end(cut, arr, item2, new_end, dur)
				check(on_at(arr, fam, new_end - 0.03) and not on_at(arr, fam, new_end + 0.01) or on_at(arr, fam, new_end + 0.01) and CineClips.items(cut, name, arr, dur, len_).size() > count,
						"%s/%s #%d: accorciata da destra finisce a %.2f" % [cid, name, index2, new_end])
				CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
				arr = tracks(cut)[name]
				var item3: Dictionary = CineClips.items(cut, name, arr, dur, len_)[index2]
				var new_start := a + (z - a) * 0.4
				CineClips.trim_start(cut, arr, item3, new_start, dur, func(at): return sample(arr, at))
				check(on_at(arr, fam, new_start + 0.03) and (a <= 0.001 or not on_at(arr, fam, new_start - 0.01)) or (a <= 0.001 and not on_at(arr, fam, new_start - 0.01)),
						"%s/%s #%d: accorciata da sinistra comincia a %.2f" % [cid, name, index2, new_start])
			# ---- COPIA e INCOLLA la prima barra piu' avanti
			CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
			arr = tracks(cut)[name]
			var src: Dictionary = CineClips.items(cut, name, arr, dur, len_)[0]
			var clip := CineClips.copy(src)
			var at := dur * 0.55
			var length4 := minf(float(clip["length"]), dur - at - 0.1)
			if length4 > 0.2:
				clip["length"] = length4
				clip["keys"] = (clip["keys"] as Array).filter(func(k_): return float(k_["t"]) <= length4)
				var shown_after := on_at(arr, fam, minf(dur - 0.01, at + length4 + 0.03))
				CineClips.paste(cut, arr, clip, at, dur, func(t_): return sample(arr, t_))
				check(on_at(arr, fam, at + 0.01), "%s/%s: la barra incollata e' in scena" % [cid, name])
				check(on_at(arr, fam, minf(dur - 0.01, at + length4 + 0.03)) == shown_after, "%s/%s: dopo il pezzo incollato tutto torna come prima" % [cid, name])
				totals["incollate"] += 1
			CineClips.History.restore_dict(cut, JSON.parse_string(snapshot))
		# ---- ANNULLA e RIPETI
		var history := CineClips.History.new()
		CineClips.History.restore_dict(cut, JSON.parse_string(before))
		history.start(cut)
		var cam: Array = cut["cam"]
		var states := [JSON.stringify(cut)]
		for step in 5:
			(cut["cam"][0] as Dictionary)["f"] = 30.0 + step
			history.push(cut)
			states.append(JSON.stringify(cut))
		var back := true
		for step2 in 5:
			history.step(cut, -1)
			back = back and JSON.stringify(cut) == states[4 - step2]
		check(back and not history.can_undo(), "%s: annulla torna indietro passo per passo" % cid)
		for step3 in 5:
			history.step(cut, 1)
		check(JSON.stringify(cut) == states[5] and not history.can_redo(), "%s: ripeti rifa' tutto" % cid)
		check(is_same(cam, cut["cam"]), "%s: annullando, le righe restano le stesse che il gioco sta usando" % cid)
	print("CLIP prove=", checks, " ", totals)
	print("CLIP ESITO=", "OK" if errors == 0 else "FALLITO (%d errori)" % errors)
	quit(1 if errors > 0 else 0)
