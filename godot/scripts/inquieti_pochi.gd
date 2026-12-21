extends SceneTree
## Rifa solo alcune figure inquietanti (nomi dopo --, separati da spazio):
##   Godot --headless --path godot --script res://scripts/inquieti_pochi.gd -- furia_tuono contadino


func _init() -> void:
	var voluti := OS.get_cmdline_user_args()
	var ric := FabbricaPersonaggi.ricette()
	var fab = load("res://scripts/fabbrica_inquieta.gd").new()
	for nm: String in voluti:
		if not ric.has(nm):
			print("INQUIETI manca ", nm)
			continue
		print("INQUIETI ", nm, " ", fab.salva_inquieta(nm, str(ric[nm]["base"]), ric[nm]["param"]))
	quit(0)
