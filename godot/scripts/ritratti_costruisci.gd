extends SceneTree
## Fa i ritratti di tutti i personaggi disegnati (scenes/personaggi) in assets/ritratti/<scena>.png, per bestiario,
## inventario e scelta della classe (RitrattoStudio). Le scene del giocatore hanno un ritratto per arma (<scena>__<arma>.png).
## Va avviato CON la grafica (non --headless), poi si importano le immagini:
##   Godot --path godot --script res://scripts/ritratti_costruisci.gd [-- --foglio percorso.png]
##   Godot --headless --path godot --import
## Con --foglio salva anche un foglio con tutti i ritratti (per controllarli). Il laboratorio li rifa' da se' a ogni salvataggio.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var foglio := ""
	var i0 := args.find("--foglio")
	if i0 >= 0 and i0 + 1 < args.size():
		foglio = args[i0 + 1]
	var names: Array = []
	for f in DirAccess.get_files_at(FabbricaPersonaggi.DIR):
		if f.ends_with(".tscn"):
			names.append(f.get_basename())
	names.sort()
	for nm: String in names:
		await RitrattoStudio.salva_tutti(root, nm)
		print("RITRATTO ", nm)
	if foglio != "":
		var S := RitrattoStudio.S
		var cols := 10
		var sheet := Image.create(cols * S, ((names.size() + cols - 1) / cols) * S, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.62, 0.6, 0.56))
		for i in names.size():
			var im := Image.load_from_file(ProjectSettings.globalize_path(RitrattoStudio.OUT + str(names[i]) + ".png"))
			im.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(im, Rect2i(0, 0, S, S), Vector2i((i % cols) * S, (i / cols) * S))
		sheet.save_png(foglio)
	quit(0)
