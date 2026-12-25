extends SceneTree
## Riscrive le varianti degli oggetti con le forme di FabbricaOggetti (23 dic), tenendo nome del file, collisioni e luci.
## ATTENZIONE: sovrascrive le scene. `prima` = cartella con le varianti di partenza (fuori da res://), da cui legge misure,
## colori, collisioni: cosi' si puo' rilanciare senza che le forme si allontanino a ogni giro.
##   Godot --headless --path godot --script res://scripts/oggetti_rifai.gd -- <cartella_prima> [tipo ...]


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var prima := arg[0].path_join("scenes/oggetti")
	var tipi: Array = arg.slice(1) if arg.size() > 1 else FabbricaOggetti.TIPI
	var fatti := 0
	for tipo: String in tipi:
		var i := 0
		for path: String in OggettiScene.varianti(tipo):
			i += 1
			var vecchia := prima.path_join(tipo).path_join(path.get_file())
			if not FileAccess.file_exists(vecchia):
				print("RIFAI manca la variante di partenza ", vecchia)
				continue
			var root0 := (ResourceLoader.load(vecchia, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
			var vec := OggettiScene.appiattisci(root0)
			vec["n"] = i
			var o := W3DBuilder.new()
			o.parti_on = true
			var edificio := FabbricaEdifici.TIPI.has(tipo)
			if edificio:
				OggettiScene.costruttore_mondo(o)
			o.rn.seed = hash(tipo) + i * 101
			var r := RandomNumberGenerator.new()
			r.seed = hash(tipo) + i * 37
			var cols: Array = []
			var lamps: Array = []
			if not (FabbricaEdifici.costruisci(tipo, o, r, cols, lamps) if edificio else FabbricaOggetti.costruisci(tipo, o, r, cols, lamps, vec)):
				print("RIFAI sconosciuto ", tipo)
				continue
			for k in o.v.size():
				if not o.v[k].is_finite():
					print("RIFAI vertice rotto in ", path)
					break
			var root := OggettiScene.scena_da(o, tipo, cols, lamps)
			root.name = root0.name
			for n: Node in root0.find_children("*", "Marker3D", true, false):      # il segnaposto del tesoro
				var mk := Marker3D.new()
				mk.name = n.name
				mk.position = (n as Marker3D).position
				root.add_child(mk)
				mk.owner = root
			for m in root0.get_meta_list():
				if not root.has_meta(m):
					root.set_meta(m, root0.get_meta(m))
			root0.free()
			var ps := PackedScene.new()
			if ps.pack(root) == OK and ResourceSaver.save(ps, path) == OK:
				fatti += 1
			root.free()
	print("RIFATTI ", fatti)
	quit()
