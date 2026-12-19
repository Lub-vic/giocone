extends SceneTree
## scrive scenes/oggetti/campanile_alto/campanile_alto.tscn dal codice di W3DLandmarks._torre_codice (come la cattedrale);
## poi si modifica in Godot. Rilanciarlo cancella i ritocchi:
##   Godot --headless --path godot --script res://scripts/torre_cuoci.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var b := W3DBuilder.new()
	b.parti_on = true
	OggettiScene.costruttore_mondo(b)
	var cols: Array = []
	var lamps: Array = []
	W3DLandmarks._torre_codice(b, Vector2.ZERO, cols, lamps)
	var root := OggettiScene.scena_da(b, "campanile_alto", cols, lamps)
	root.set_meta("ingombro", Vector2(9, 9))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(W3DLandmarks.TORRE_FILE.get_base_dir()))
	var ps := PackedScene.new()
	print("TORRE pack ", ps.pack(root), " save ", ResourceSaver.save(ps, W3DLandmarks.TORRE_FILE))
	root.free()
	quit()
