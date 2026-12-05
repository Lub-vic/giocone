extends SceneTree
## Costruisce i personaggi disegnati in scenes/personaggi/<nome>.tscn dalle ricette di data/personaggi.json
## (la fabbrica e' scripts/fabbrica_personaggi.gd; il modo comodo e' il laboratorio, scenes/laboratorio).
## Le scene che esistono gia' non si riscrivono, se non con
##   Godot --headless --path godot --script res://scripts/personaggi_costruisci.gd -- --sovrascrivi [nome ...]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var force := args.has("--sovrascrivi")
	var only: Array = []
	for a in args:
		if not a.begins_with("--"):
			only.append(a)
	var f := FabbricaPersonaggi.new()
	var r := FabbricaPersonaggi.ricette()
	for nm: String in r.keys():
		if not only.is_empty() and not only.has(nm):
			continue
		var path := FabbricaPersonaggi.DIR + nm + ".tscn"
		if FileAccess.file_exists(path) and not force:
			print("ESISTE ", path, " (usa --sovrascrivi)")
			continue
		print("SALVATO ", path, " ", f.salva(nm, str(r[nm]["base"]), r[nm]["param"]))
	quit(0)
