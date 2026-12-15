extends SceneTree
## Scrive come file .wav tutti i suoni sintetizzati da sfx.gd (swing, shot, thunder, rumble...) in "archivio audio/sintetici/",
## fuori dal progetto (niente import ne' peso nell'export). Servono al pannello Suoni di Godot per far SENTIRE il suono
## sintetizzato di ogni voce senza file, e per confrontarlo con il campione che lo sostituira'.
## Uso: Godot --headless --path godot --script res://scripts/esporta_sintetici.gd

func _init() -> void:
	var dir := ProjectSettings.globalize_path("res://").path_join("../archivio audio/sintetici").simplify_path()
	DirAccess.make_dir_recursive_absolute(dir)
	var s: Node = (load("res://scripts/sfx.gd") as GDScript).new()
	s._build()      # i suoni nascono in _build (_ready non parte ancora dentro _init)
	var n := 0
	for k: String in s.cache:
		var st: AudioStream = s.cache[k]
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).save_to_wav(dir.path_join(k + ".wav"))
			n += 1
	print("SINTETICI scritti: ", n, " in ", dir)
	quit()
