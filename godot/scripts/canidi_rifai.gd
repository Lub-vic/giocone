extends SceneTree
## Rifa' solo husky e volpe (scenes/personaggi/) dalle ricette di data/personaggi.json.
## Uso: godot --headless --path godot --script res://scripts/canidi_rifai.gd

func _initialize() -> void:
	var fab := FabbricaPersonaggi.new()
	var ric := FabbricaPersonaggi.ricette()
	for nm: String in ["husky", "volpe"]:
		var r: Dictionary = ric[nm]
		print(nm, " -> ", fab.salva(nm, str(r["base"]), r["param"]))
	quit()
