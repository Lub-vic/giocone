extends SceneTree
## Rifa' solo husky e volpe (scenes/personaggi/) dalle ricette di data/personaggi.json.
## Uso: godot --headless --path godot --script res://scripts/canidi_rifai.gd

func _initialize() -> void:
	var fab := FabbricaPersonaggi.new()
	var ric := FabbricaPersonaggi.ricette()
	var soli := OS.get_cmdline_user_args()      # dopo "--": solo questi (es. -- husky)
	for nm: String in (Array(soli) if not soli.is_empty() else ["husky", "volpe"]):
		var r: Dictionary = ric[nm]
		print(nm, " -> ", fab.salva(nm, str(r["base"]), r["param"]))
	quit()
