extends SceneTree
## Costruisce gli alberi della grafica nuova (AlberiNuovi) in scenes/oggetti_nuovi/. ATTENZIONE: sovrascrive.
##   Godot --headless --path godot --script res://scripts/alberi_costruisci.gd [-- tipo ...]


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	for tipo: String in (Array(arg) if arg.size() > 0 else AlberiNuovi.TIPI):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/oggetti_nuovi/" + tipo))
		var i := 0
		for path: String in OggettiScene.varianti(tipo):
			i += 1
			var root0 := (load(path) as PackedScene).instantiate()
			var vec := OggettiScene.appiattisci(root0)
			vec["n"] = i
			var o := AlberiNuovi.Fronde.new()
			o.parti_on = true
			o.rn.seed = hash(tipo) + i * 101
			var r := RandomNumberGenerator.new()
			r.seed = hash(tipo) + i * 37
			AlberiNuovi.costruisci(tipo, o, r, vec)
			var root := OggettiScene.scena_da(o, tipo, vec["cols"], vec["lamps"])
			root.name = root0.name
			var ps := PackedScene.new()
			ps.pack(root)
			var err := ResourceSaver.save(ps, path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/"))
			print("ALBERI %s_%d vertici %d (prima %d) err=%d" % [tipo, i, o.v.size(), (vec["v"] as PackedVector3Array).size(), err])
			root0.free()
			root.free()
	quit()
