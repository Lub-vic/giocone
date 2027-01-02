extends SceneTree
## Costruisce le figure inquietanti (scenes/personaggi/inquieti) da data/personaggi.json, per i modelli umano ed eroe.
##   Godot --headless --path godot --script res://scripts/inquieti_costruisci.gd


func _init() -> void:
	var ric := FabbricaPersonaggi.ricette()
	var fab = load("res://scripts/fabbrica_inquieta.gd").new()
	var fatte := 0
	var solo := OS.get_cmdline_user_args()      # dopo "--" i nomi da rifare; niente = tutte
	for nm: String in ric:
		if not solo.is_empty() and not nm in solo:
			continue
		var base := str(ric[nm]["base"])
		if base in ["umano", "eroe", "scheletro"] and fab.salva_inquieta(nm, base, ric[nm]["param"]) == OK:
			fatte += 1
	print("INQUIETI ", fatte)
	quit(0)
