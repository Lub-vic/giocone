extends SceneTree
## Confronta, per ogni cutscene del gioco, i suoni letti dal motore (eventi di CineRegia.read + chiamate "suono" sulle tracce
## dell'AnimationPlayer "Regia") con l'elenco del pannello Suoni (addons/suoni_editor/usi_scene.gd, che legge i .tscn come testo).
## Uso: Godot --headless --path godot --script res://scripts/suoni_verifica.gd   (stampa VERIFICA ESITO=OK se coincidono tutte)

func _init() -> void:
	var usi: Dictionary = load("res://addons/suoni_editor/usi_scene.gd").leggi()
	var tot_ok := true
	var per_id := {}      # chiave -> cid (scene lette da CineRegia)
	for cid: String in CineRegia.ids():
		per_id[CineRegia.path_of(cid).replace("res://scenes/", "").get_basename()] = cid
	for chiave: String in usi:
		var path := "res://scenes/%s.tscn" % chiave
		var vero: Array = []
		if per_id.has(chiave):
			for ev in CineRegia.read(per_id[chiave]).get("ev", []):
				if str(ev.get("k", "")) == "snd":
					vero.append("%.2f %s" % [float(ev["t"]), str(ev.get("n", ""))])
		var inst: Node = (load(path) as PackedScene).instantiate()
		var pl := inst.get_node_or_null("Regia") as AnimationPlayer
		if pl != null:
			for an in pl.get_animation_list():
				var a := pl.get_animation(an)
				for i in a.get_track_count():
					if a.track_get_type(i) != Animation.TYPE_METHOD:
						continue
					for k in a.track_get_key_count(i):
						var v: Dictionary = a.track_get_key_value(i, k)
						if str(v["method"]) == "suono" and (v["args"] as Array).size() > 0:
							vero.append("%.2f %s" % [a.track_get_key_time(i, k), str(v["args"][0])])
		inst.free()
		var mio: Array = []
		for e in usi[chiave]["suoni"]:
			mio.append("%.2f %s" % [float(e[0]), str(e[1])])
		vero.sort()
		mio.sort()
		var ok := vero == mio
		tot_ok = tot_ok and ok
		print("VERIFICA %-24s motore=%2d pannello=%2d  %s" % [chiave, vero.size(), mio.size(), "ok" if ok else "DIVERSO"])
		if not ok:
			for g in vero:
				if not mio.has(g):
					print("   solo nel motore:  ", g)
			for m in mio:
				if not vero.has(m):
					print("   solo nel pannello: ", m)
	print("VERIFICA ESITO=", "OK" if tot_ok else "DIVERSO")
	quit()
