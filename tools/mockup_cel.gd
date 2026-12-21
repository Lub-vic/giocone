extends SceneTree
## Mockup cell shading. Colonne: come adesso | cel a facce (l'opzione che c'e' gia') | cel morbido col contorno |
## cel morbido col contorno e forme tonde. Non salva ne' tocca nessuna scena.
##   Godot --path godot --script <percorso assoluto di questo file> -- <uscita.png>

const S := 380


class Tondo extends "res://scripts/fabbrica_personaggi.gd":
	# piu' anelli e piu' lati, stesse misure: niente proporzioni o facce nuove
	func lo(pts: Array, r: Array, sides: int, sq := Vector2.ONE, drop: Array = [], cap := true, tw := 0.0) -> ArrayMesh:
		var lati := maxi(sides * 2, 8)
		var d2: Array = []
		if not drop.is_empty():
			for k in lati:
				d2.append(drop[(k * sides / lati) % drop.size()])
		if pts.size() < 3 or r.min() <= 0.0:
			return loft(pts, r, lati, sq, d2, cap, tw)
		var p2: Array = []
		var r2: Array = []
		var n := pts.size() - 1
		for i in n:
			for k in 3:
				var t := k / 3.0
				p2.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, n)], t))
				r2.append(maxf(0.0, cubic_interpolate(float(r[i]), float(r[i + 1]), float(r[maxi(i - 1, 0)]), float(r[mini(i + 2, n)]), t)))
		p2.append(pts[n])
		r2.append(r[n])
		return loft(p2, r2, lati, sq, d2, cap, tw)

	func _sfere() -> void:
		for q: Array in parts:
			if q[0] is SphereMesh:
				var sm := (q[0] as SphereMesh).duplicate() as SphereMesh
				sm.radial_segments = maxi(sm.radial_segments * 2, 10)
				sm.rings = sm.rings * 2 + 1
				q[0] = sm

	# orbite nere grandi e diverse, con dentro un puntino di luce
	func _occhiaie(occ: String) -> void:
		var occhi: Array = []
		for q: Array in parts:
			if q[5] == "Testa" and q[1] == occ and q[0] is SphereMesh and (q[0] as SphereMesh).radius < 0.06:
				occhi.append(q)
		cur = "Testa"
		var i := 0
		for q: Array in occhi:
			var r := (q[0] as SphereMesh).radius
			var pos: Vector3 = q[2]
			var g := 2.1 if i == 0 else 1.5
			if occ == "nero":
				q[4] = Vector3(g, g * 1.15, 0.5)
				P_(ball(r * (0.42 if i == 0 else 0.3), 8, 4), "occhi", pos + Vector3(0, -r * 0.15, r * 1.1))
			else:
				P_(ball(r * g, 10, 5), "nero", pos + Vector3(0, 0, -r * 1.0), Vector3.ZERO, Vector3(1.0, 1.15, 0.5))
				q[4] = (q[4] as Vector3) * 0.75
			i += 1

	func _umano(p: Dictionary) -> void:
		super._umano(p)
		_occhiaie(str(p.get("occhi", "nero")))
		_sfere()

	func _eroe(p: Dictionary = {}) -> void:
		super._eroe(p)
		_sfere()


var morbido: Shader
var cupo: Shader


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := str(OS.get_cmdline_user_args()[0])
	var code := (load("res://shaders/disegno.gdshader") as Shader).code
	var vecchio := "vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\n\tif (dot(n, VIEW) < 0.0) n = -n;"
	assert(code.contains(vecchio))
	# normali sfumate al posto di quelle di faccia: le bande di luce seguono la forma, non i poligoni
	morbido = Shader.new()
	morbido.code = code.replace(vecchio, "vec3 faccia = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\n\tif (dot(faccia, VIEW) < 0.0) faccia = -faccia;\n\tvec3 n = normalize(NORMAL);\n\tif (dot(n, faccia) < 0.0) n = -n;")

	# luce di taglio dal basso, ombre fredde quasi nere, filo di luce verdastro sul lato in ombra
	cupo = Shader.new()
	cupo.code = morbido.code.replace("normalize(vec3(-0.5, 0.75, 0.45))", "normalize(vec3(-0.9, -0.2, 0.4))").replace("base = mix(cs, cl, t3);", "float tc = step(0.05, l) * 0.4 + step(0.6, l) * 0.6;\n\t\tbase = mix(cs * vec3(0.38, 0.42, 0.6), cl * vec3(0.92, 0.93, 0.9), tc);\n\t\tif (dot(wn, normalize(vec3(0.95, 0.25, -0.1))) > 0.72) base = mix(base, vec3(0.3, 0.46, 0.44), 0.6);")
	assert(cupo.code != morbido.code)
	var nomi := ["eroe", "contadino", "cavaliere", "ogre"]
	var foglio := Image.create(S * 3, S * nomi.size(), false, Image.FORMAT_RGBA8)
	foglio.fill(Color(0.2, 0.21, 0.23))
	var ric := FabbricaPersonaggi.ricette()
	for i in nomi.size():
		var nm: String = nomi[i]
		for j in 3:
			var fig: Node3D
			if j == 2:
				var fab := Tondo.new()
				fig = fab.costruisci(nm, ric[nm]["base"], ric[nm]["param"])
			else:
				fig = (load(FabbricaPersonaggi.DIR + nm + ".tscn") as PackedScene).instantiate()
			if j >= 1:
				for c in fig.find_children("*", "MeshInstance3D", true, false):
					var m := (c as MeshInstance3D).material_override.duplicate() as ShaderMaterial
					m.shader = cupo if j == 2 else morbido
					if m.next_pass != null:
						var linea := m.next_pass.duplicate() as ShaderMaterial
						linea.set_shader_parameter("spessore", 1.7)
						linea.next_pass = null
						m.next_pass = linea
					(c as MeshInstance3D).material_override = m
			RenderingServer.global_shader_parameter_set("cel_shading", 0.0 if j == 0 else 1.0)
			RenderingServer.global_shader_parameter_set("disegno_contorno", 1.0 if j >= 1 else 0.0)
			if j == 2 and nm != "eroe":
				var testa := fig.find_child("Testa", true, false) as Node3D
				testa.rotation = Vector3(0.14, 0.0, 0.2)
			var im := await _scatta(fig)
			foglio.blend_rect(im, Rect2i(0, 0, S, S), Vector2i(j * S, i * S))
			fig.free()
	foglio.save_png(out)
	print("MOCKUP ", out)
	quit(0)


func _scatta(fig: Node3D) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(S, S)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for c in fig.find_children("Moderno*", "Node3D", true, false):
		(c as Node3D).visible = false
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		ap.autoplay = ""
		ap.set_process(false)
	vp.add_child(fig)
	fig.rotation.y = 0.45
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	var ctr := Vector3(0, 0.78, 0)
	cam.position = ctr + Vector3(0, sin(0.32), cos(0.32)) * (1.08 / tan(deg_to_rad(14.0)))
	cam.look_at(ctr)
	cam.current = true
	for k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	vp.remove_child(fig)
	vp.queue_free()
	return im
