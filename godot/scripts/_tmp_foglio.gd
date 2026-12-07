extends SceneTree
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	var lab = load("res://scenes/laboratorio/laboratorio.tscn").instantiate()
	root.add_child(lab)
	await create_timer(0.6).timeout
	lab._cambia_elenco()
	var dir: String = OS.get_cmdline_user_args()[0]
	var tipi: Array = OggettiScene.TIPI.keys()
	var W := 280
	var H := 210
	var cols := 8
	var sheet := Image.create(cols * W, ((tipi.size() + cols - 1) / cols) * H, false, Image.FORMAT_RGBA8)
	for i in tipi.size():
		lab.yaw = 0.5
		lab._apri_oggetto(str(tipi[i]))
		await create_timer(0.2).timeout
		var im: Image = lab.vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		var s := minf(float(W) / im.get_width(), float(H) / im.get_height())
		var cw := int(W / s)
		var ch := int(H / s)
		var cr := im.get_region(Rect2i((im.get_width() - cw) / 2, (im.get_height() - ch) / 2, cw, ch))
		cr.resize(W, H)
		sheet.blit_rect(cr, Rect2i(0, 0, W, H), Vector2i((i % cols) * W, (i / cols) * H))
	sheet.save_png(dir + "/foglio_oggetti.png")
	quit()
