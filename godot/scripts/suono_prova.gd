extends RefCounted
## Suoni nelle cutscene avviate da sole (F6 nell'editor di Godot, senza il gioco): suona il file audio/sfx/<nome>.* (o, se manca,
## il sintetizzato di archivio audio/sintetici/, scritto da esporta_sintetici.gd) e scrive nella finestra Output il secondo e il
## nome, cosi' si capisce cosa entra e quando.


static func suona(nodo: Node, nome: String, secondi: float) -> void:
	var p := ""
	for e in ["ogg", "wav", "mp3"]:
		if ResourceLoader.exists("res://audio/sfx/%s.%s" % [nome, e]):
			p = "res://audio/sfx/%s.%s" % [nome, e]
			break
	var sint := ProjectSettings.globalize_path("res://").path_join("../archivio audio/sintetici/%s.wav" % nome).simplify_path()
	var tipo := "FILE " + p.get_file()
	var st: AudioStream = null
	if p != "":
		st = load(p)
	elif FileAccess.file_exists(sint):
		tipo = "SINTETIZZATO"
		st = AudioStreamWAV.load_from_file(sint)
	else:
		tipo = "MUTO (nessun file e nessun sintetico)"
	print("SUONO %5.1f s  %-14s %s" % [secondi, nome, tipo])
	if st == null:
		return
	var a := AudioStreamPlayer.new()
	a.stream = st
	var f := FileAccess.open("res://data/volumi.json", FileAccess.READ)
	if f != null:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and (d as Dictionary).get("sfx") is Dictionary:
			a.volume_db = float(((d as Dictionary)["sfx"] as Dictionary).get(nome, 0.0))
	nodo.add_child(a)
	a.finished.connect(a.queue_free)
	a.play()
