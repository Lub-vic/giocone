extends Node
## Scatti del tratto nel gioco: godot --path godot -- --foesshot --trattofoto=nome [--tratto=7]
var gm: Node
var nome := ""
var n := 0


func _process(_d: float) -> void:
	n += 1
	if n in [150, 260, 400]:
		get_viewport().get_texture().get_image().save_png("user://trattogioco_%s_%d.png" % [nome, n])
		print("FOTO ", nome, " ", n, " fps=", Engine.get_frames_per_second(), " bozza_us=", (gm.skin.get_meta("tratto").bozza.costo if gm.skin.has_meta("tratto") else 0), " parti=", (gm.skin.get_meta("tratto").bozza.parti.size() if gm.skin.has_meta("tratto") else 0), " vista=", gm.skin.vp.size, " stato=", gm.state)
	if n > 400:
		get_tree().quit()
