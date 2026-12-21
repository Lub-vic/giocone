extends SceneTree
## Mockup "piu' cartone": a sinistra il personaggio del gioco, a destra la prova. Non salva ne' tocca nessuna scena.
##   Godot --path godot --script <percorso assoluto di questo file> -- <uscita.png>

const S := 420


class Cartone extends "res://scripts/fabbrica_personaggi.gd":
	var chi := ""
	# per personaggio: larghezza del busto (orlo, pancia, spalle), testa, occhi
	const FORME := {
		"contadino": {"busto": [1.05, 1.3, 0.9], "testa": 1.34, "occhi": 1.7, "cinta": "marrone", "ciglio": 0.05},
		"cavaliere": {"busto": [0.62, 1.2, 2.05], "testa": 1.2, "occhi": 1.15, "cinta": "rosso", "ciglio": 0.0},
		"ogre": {"busto": [0.95, 1.12, 1.55], "testa": 1.14, "occhi": 1.8, "cinta": "cuoio", "ciglio": 0.38},
	}

	# corpo e arti: curve al posto dei segmenti dritti, piu' lati
	func lo(pts: Array, r: Array, sides: int, sq := Vector2.ONE, drop: Array = [], cap := true, tw := 0.0) -> ArrayMesh:
		var tronco := pts.size() == 3 and drop.size() == 5
		var rr: Array = r.duplicate()
		if tronco:
			for i in 3:
				rr[i] = float(rr[i]) * float(FORME[chi]["busto"][i])
		if pts.size() < 3 or r.min() <= 0.0:
			return loft(pts, rr, maxi(sides + 2, 6), sq, drop, cap, tw)
		var p2: Array = []
		var r2: Array = []
		var n := pts.size() - 1
		for i in n:
			for k in 3:
				var t := k / 3.0
				p2.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, n)], t))
				r2.append(maxf(0.0, cubic_interpolate(float(rr[i]), float(rr[i + 1]), float(rr[maxi(i - 1, 0)]), float(rr[mini(i + 2, n)]), t)))
		p2.append(pts[n])
		r2.append(rr[n])
		var d2: Array = drop
		if tronco:      # l'orlo resta stracciato anche con piu' lati
			d2 = [drop[0], drop[1], drop[1], drop[2], drop[3], drop[3], drop[4], drop[0]]
		return loft(p2, r2, maxi(sides + 3, 8), sq, d2, cap, tw)

	func _umano(p: Dictionary) -> void:
		super._umano(p)
		var f: Dictionary = FORME[chi]
		var h := float(p.get("h", 1.0))
		var w := float(p.get("w", 1.0)) * h
		var occ := str(p.get("occhi", "nero"))
		var occhi: Array = []
		for q: Array in parts:
			var g: String = q[5]
			if q[0] is SphereMesh:
				var sm := (q[0] as SphereMesh).duplicate() as SphereMesh
				sm.radial_segments = maxi(sm.radial_segments + 3, 8)
				sm.rings = sm.rings + 2
				q[0] = sm
				if g.begins_with("Braccio") and q[1] == str(p.get("pelle", "carne")):
					q[4] = (q[4] as Vector3) * 1.7      # manone
				if g.begins_with("Piede"):
					q[4] = (q[4] as Vector3) * 1.4
				if g == "Testa" and q[1] == occ and sm.radius < 0.06:
					occhi.append(q)
			if g == "Corpo" and q[1] == str(p.get("spallacci", "-")) and q[0] is SphereMesh:
				var pp: Vector3 = q[2]
				q[2] = pp + Vector3(signf(pp.x) * 0.09 * w * s_fuori(), 0, 0)
				q[4] = (q[4] as Vector3) * 1.5
			# spalle larghe: le braccia si spostano in fuori con il busto
			if g.begins_with("Braccio") or g.begins_with("Arma") or g == "Mano_sx":
				var lato := -1.0 if (g == "Braccio_sx" or g == "Mano_sx") else 1.0
				q[2] = (q[2] as Vector3) + Vector3(0.09 * w * s_fuori() * lato, 0, 0)
		for g: String in groups:
			if g.begins_with("Braccio") or g.begins_with("Arma") or g == "Mano_sx":
				var lato := -1.0 if (g == "Braccio_sx" or g == "Mano_sx") else 1.0
				groups[g][1] = (groups[g][1] as Vector3) + Vector3(0.09 * w * s_fuori() * lato, 0, 0)
		cur = "Testa"
		var k: float = f["occhi"]
		var medio := Vector3.ZERO
		var i := 0
		for q: Array in occhi:
			var r := (q[0] as SphereMesh).radius
			var pos: Vector3 = q[2]
			var lato := -1.0 if i == 0 else 1.0
			medio += pos * 0.5
			if occ == "nero":      # occhio da cartone: bianco grande e pupilla
				P_(ball(r * 1.9, 9, 5), "bianco", pos, Vector3.ZERO, Vector3(1.0, 1.05 if i == 0 else 0.85, 0.5))
				q[2] = pos + Vector3(-r * 0.25 * lato, -r * 0.1, r * 1.0)
				q[4] = (q[4] as Vector3) * 1.0
				P_(box(Vector3(r * 4.2, r * 1.0, r * 0.8)), "marrone", pos + Vector3(0, r * (2.2 if i == 0 else 1.9), r * 0.8), Vector3(0, 0, float(f["ciglio"]) * lato))
			else:
				q[4] = (q[4] as Vector3) * k
			i += 1
		if occ == "nero":
			var hr := 0.15 * h
			P_(ball(hr * 0.3, 8, 5), str(p.get("pelle", "carne")), medio + Vector3(0, -hr * 0.3, hr * 0.14), Vector3.ZERO, Vector3(1.0, 1.15, 1.1))
		# una cintura spezza la tinta unita
		cur = "Corpo"
		var y := 0.62 * h
		var rb := lerpf(0.25 * float(f["busto"][0]), 0.21 * float(p.get("pancia", 1.0)) * float(f["busto"][1]), 0.62) * w * 1.13
		var z := 0.012 * h + float(p.get("curvo", 0.0)) * 0.04 * h
		P_(loft([Vector3(0, y, z), Vector3(0, y + 0.07 * h, z)], [rb, rb * 0.97], 10, Vector2(1, 0.87), [], false), str(f["cinta"]))

	func s_fuori() -> float:
		return maxf(0.0, float(FORME[chi]["busto"][2]) - 1.0)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := str(args[0])
	var nomi := ["contadino", "cavaliere", "ogre"]
	var foglio := Image.create(S * 2, S * nomi.size(), false, Image.FORMAT_RGBA8)
	foglio.fill(Color(0.62, 0.6, 0.56))
	var ric := FabbricaPersonaggi.ricette()
	for i in nomi.size():
		var nm: String = nomi[i]
		var prima: Node3D = (load(FabbricaPersonaggi.DIR + nm + ".tscn") as PackedScene).instantiate()
		var fab := Cartone.new()
		fab.chi = nm
		var dopo := fab.costruisci(nm, "umano", ric[nm]["param"])
		var testa := dopo.find_child("Testa", true, false) as Node3D
		testa.scale = Vector3.ONE * float(Cartone.FORME[nm]["testa"])
		var j := 0
		for fig: Node3D in [prima, dopo]:
			var im := await _scatta(fig)
			foglio.blend_rect(im, Rect2i(0, 0, S, S), Vector2i(j * S, i * S))
			fig.free()
			j += 1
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
	vp.add_child(fig)
	fig.rotation.y = 0.45
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		ap.set_process(false)
		ap.autoplay = ""
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	var ctr := Vector3(0, 0.78, 0)      # stessa inquadratura per prima e dopo
	cam.position = ctr + Vector3(0, sin(0.32), cos(0.32)) * (1.14 / tan(deg_to_rad(14.0)))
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
