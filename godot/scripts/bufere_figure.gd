extends SceneTree
## Rifa' le tre Bufere (scenes/personaggi/inquieti/furia_*.tscn) dalle ricette di data/personaggi.json con fabbrica_bufere.gd:
##   Godot --headless --path godot --script res://scripts/bufere_figure.gd


func _init() -> void:
	var ric := FabbricaPersonaggi.ricette()
	for nm: String in ["furia_pioggia", "furia_tuono", "furia_lampo"]:
		var fab = load("res://scripts/fabbrica_bufere.gd").new()
		print("BUFERA ", nm, " ", fab.salva_inquieta(nm, str(ric[nm]["base"]), ric[nm]["param"]))
	quit(0)
