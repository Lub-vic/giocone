extends SceneTree
## Fotogrammi di una cutscene in un foglio 4 x N (per controllarla senza giocarla):
##   Godot --path godot --resolution 1280x720 --script res://scripts/cosa_cine_foto.gd -- <scena.tscn> <animazione> <t1,t2,...> <user://foglio.png>
## La scena gira da sola, senza il gioco (lo script della radice viene tolto).

func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var scena := a[0] if a.size() > 0 else "res://scenes/cosa/cutscene.tscn"
	var nome := a[1] if a.size() > 1 else "entrata"
	var tempi: Array = []
	for s in (a[2] if a.size() > 2 else "1,3,5,7").split(","):
		tempi.append(float(s))
	var out := a[3] if a.size() > 3 else "user://cine_foto.png"
	var sc: Node = (load(scena) as PackedScene).instantiate()
	sc.set_script(null)
	root.add_child(sc)
	var regia := sc.get_node("Regia") as AnimationPlayer
	var nero := sc.find_child("NeroSchermo", true, false) as CanvasItem
	var cam := sc.find_child("Camera", true, false) as Camera3D
	if cam != null:
		cam.make_current()
	regia.play(nome)
	regia.pause()
	var righe := int(ceil(tempi.size() / 4.0))
	var foglio := Image.create(4 * 480, righe * 270, false, Image.FORMAT_RGB8)
	for i in tempi.size():
		regia.seek(float(tempi[i]), true)
		if nero != null:
			nero.visible = false
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(480, 270)
		foglio.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i((i % 4) * 480, (i / 4) * 270))
	foglio.save_png(out)
	print("FOGLIO FATTO ", out)
	quit()
