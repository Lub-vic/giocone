extends SceneTree
## Crea le prime varianti degli oggetti del mondo come scene (scenes/oggetti/<tipo>/<tipo>_N.tscn), dal codice.
## Non sovrascrive: per un tipo che ha gia' scene non fa nulla. Varianti in piu': NUOVA VARIANTE nel laboratorio.
##   Godot --headless --path godot --script res://scripts/oggetti_costruisci.gd


func _init() -> void:
	for tipo: String in OggettiScene.TIPI.keys():
		if not OggettiScene.varianti(tipo).is_empty():
			print("OGGETTI ", tipo, ": ci sono gia', non tocco")
			continue
		for k in int(OggettiScene.TIPI[tipo][1]):
			print("OGGETTI ", OggettiScene.nuova_variante(tipo, 1000 + k * 37))
	quit()
