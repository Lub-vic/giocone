extends SceneTree
## Elenca i suoni e le musiche di tutte le cutscene e scrive SUONI_SCENE.md nella cartella del progetto.
## (Lo stesso elenco si vede nell'editor di Godot, pannello "Suoni", filtro "Scena".)
## Uso: Godot --headless --path godot --script res://scripts/suoni_scene.gd
## Legge solo i file .tscn come testo: non apre il progetto e non cambia niente.

const OUT := "../SUONI_SCENE.md"


func _init() -> void:
	var dati: Dictionary = load("res://addons/suoni_editor/usi_scene.gd").leggi()
	var out := "# Suoni e musiche delle cutscene\n\n"
	out += "Generato da `godot/scripts/suoni_scene.gd` (rilanciarlo dopo ogni modifica). Stesso elenco nell'editor Godot: pannello Suoni, filtro Scena.\n"
	out += "Un nome come `rumble` e' il file `godot/audio/sfx/rumble.(ogg|wav|mp3)`; se manca il file, il suono e' muto o sintetizzato (si assegna dal pannello Suoni).\n\n"
	for sc: String in dati:
		var d: Dictionary = dati[sc]
		var righe: Array = []
		for e in d["suoni"]:
			righe.append([e[0], ("suono `%s`" % e[1]) if str(e[1]) != "" else "suono SENZA NOME (evento snd con il campo suono vuoto: nel gioco non suona)"])
		for e in d["musica"]:
			righe.append([e[0], "MUSICA `%s`" % e[1]])
		for e in d["metodi"]:
			righe.append([e[0], "chiama `%s`%s (il suono lo sceglie il codice)" % [e[1], (" " + str(e[2])) if str(e[2]) != "" else ""]])
		righe.sort_custom(func(a, b): return a[0] < b[0])
		out += "## %s\n\n" % sc
		if righe.is_empty():
			out += "_nessun suono o musica sulla timeline (eventuali suoni sono nel codice)_\n\n"
			continue
		var ultimo := ""
		for r in righe:
			var riga := "- %s s: %s" % [str(snappedf(r[0], 0.01)), r[1]]
			if riga != ultimo:
				out += riga + "\n"
			ultimo = riga
		out += "\n"
	var fa := FileAccess.open(ProjectSettings.globalize_path("res://") + OUT, FileAccess.WRITE)
	fa.store_string(out)
	fa.close()
	print("SUONI_SCENE scritto: ", ProjectSettings.globalize_path("res://") + OUT)
	quit()
