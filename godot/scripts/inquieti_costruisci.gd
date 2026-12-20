extends SceneTree
## Costruisce le figure inquietanti (scenes/personaggi/inquieti) da data/personaggi.json, per i modelli umano ed eroe.
##   Godot --headless --path godot --script res://scripts/inquieti_costruisci.gd


func _init() -> void:
	var dir := FabbricaPersonaggi.DIR + "inquieti/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var ric := FabbricaPersonaggi.ricette()
	var fab: FabbricaPersonaggi = load("res://scripts/fabbrica_inquieta.gd").new()
	var fatte := 0
	for nm: String in ric:
		var base := str(ric[nm]["base"])
		if not base in ["umano", "eroe"]:
			continue
		var root := fab.costruisci(nm, base, ric[nm]["param"])
		var ps := PackedScene.new()
		ps.pack(root)
		if ResourceSaver.save(ps, dir + nm + ".tscn") == OK:
			fatte += 1
		root.free()
	print("INQUIETI ", fatte)
	quit(0)
