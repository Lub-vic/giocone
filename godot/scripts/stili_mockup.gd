extends SceneTree
## Mockup di stili visivi a tutto schermo su due scatti del gioco: user://stili_<n>.png (9 riquadri: originale + 8 stili).
## Uso: godot --path godot --script res://scripts/stili_mockup.gd -- cane_cane_arriva cane_scena_69
const NOMI := ["ORIGINALE", "CARTOON", "MATITA", "TRATTEGGIO", "XILOGRAFIA", "ACQUERELLO", "FUMETTO RETINO", "DITHER GOTICO", "INCISIONE"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sh := load("res://shaders/stili_mockup.gdshader") as Shader
	for n in args.size():
		var img := Image.load_from_file(OS.get_user_data_dir() + "/" + args[n] + ".png")
		var tex := ImageTexture.create_from_image(img)
		var foglio := Image.create(2880, 1620, false, Image.FORMAT_RGBA8)
		for k in 9:
			var vp := SubViewport.new()
			vp.size = Vector2i(960, 540)
			vp.transparent_bg = false
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.size = Vector2(960, 540)
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("tex", tex)
			m.set_shader_parameter("stile", k)
			m.set_shader_parameter("px", Vector2(1.0 / img.get_width(), 1.0 / img.get_height()))
			tr.material = m
			vp.add_child(tr)
			var lb := Label.new()
			lb.text = NOMI[k]
			lb.position = Vector2(10, 505)
			lb.add_theme_font_size_override("font_size", 24)
			lb.add_theme_color_override("font_outline_color", Color.BLACK)
			lb.add_theme_constant_override("outline_size", 5)
			vp.add_child(lb)
			await process_frame
			await process_frame
			var r := vp.get_texture().get_image()
			r.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(r, Rect2i(0, 0, 960, 540), Vector2i((k % 3) * 960, (k / 3) * 540))
			vp.queue_free()
		foglio.save_png("user://stili_%d.png" % n)
	print("STILI OK")
	quit()
