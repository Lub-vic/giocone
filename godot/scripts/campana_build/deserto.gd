extends "citta.gd"

# il domani morto: pieno giorno, sole enorme, la citta' sepolta nella sabbia
var quota := 0.0
var morto := true


## niente luci; ogni palazzo e' inclinato e sprofondato a modo suo
func _cubo(tr: Transform3D, s: Vector3, col: Color, luce := false) -> void:
	if not morto:
		super._cubo(tr, s, col, luce)
		return
	if luce or s.x < 0.2 or (is_equal_approx(s.x, 0.5) and is_equal_approx(s.z, 1.1)):
		return
	var cella := Vector2(floorf(tr.origin.x / 9.0), floorf(tr.origin.z / 9.0))
	var r := RandomNumberGenerator.new()
	r.seed = hash(cella)
	var perno := Vector3(cella.x * 9.0 + 4.5, quota, cella.y * 9.0 + 4.5)
	var gira := Basis.from_euler(Vector3(r.randf_range(-0.2, 0.2), 0.0, r.randf_range(-0.2, 0.2)))
	tr = Transform3D(gira * tr.basis, perno + gira * (tr.origin - perno) - Vector3(0, r.randf_range(0.0, 5.0), 0))
	super._cubo(tr, s, col, false)


func _lontano(c: Vector2, verso: Vector2, _c := false) -> void:
	if not morto:
		super._lontano(c, verso, _c)
		return
	quota = sk.elev_at(c.x, c.y) - 9.0
	var prima: int = sk.vp.get_child_count()
	super._lontano(c, verso, true)
	var nuovi: Array = sk.vp.get_children().slice(prima)
	var citta: MeshInstance3D = nuovi[-4]
	for n: Node in nuovi:
		if n != citta:
			n.queue_free()
	# i palazzi: sagome brune, che sbiadiscono nella polvere con la distanza
	var arr: Array = citta.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in v.size():
		var d := Vector2(v[i].x - c.x, v[i].z - c.y).length()
		var l := clampf(col[i].get_luminance() * 3.0, 0.0, 1.0)
		col[i] = Color(0.045, 0.012, 0.01).lerp(Color(0.2, 0.06, 0.025), l).lerp(Color(0.75, 0.27, 0.07), clampf((d - 34.0) / 65.0, 0.0, 0.85))
	arr[Mesh.ARRAY_COLOR] = col
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	citta.mesh = am
	# cielo
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.3, 0.45, 0.52, 1.0])
	gr.colors = PackedColorArray([Color(0.25, 0.07, 0.09), Color(0.72, 0.22, 0.08), Color(1.0, 0.62, 0.22), Color(1.0, 0.7, 0.3), Color(0.5, 0.2, 0.08)])
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill_to = Vector2(0, 1)
	tx.width = 8
	tx.height = 256
	var cielo := _piatto(Color.WHITE)
	cielo.vertex_color_use_as_albedo = false
	cielo.albedo_texture = tx
	var sfera := SphereMesh.new()
	sfera.radius = 230.0
	sfera.height = 460.0
	_metti(sfera, cielo, Vector3(c.x, quota + 8.0, c.y))
	# il sole, enorme, proprio dietro la torre (visto dalle inquadrature)
	var lato := Vector2(-verso.y, verso.x)
	var dirz := (verso * 34.0 - lato * 9.0).normalized()
	var sole := SphereMesh.new()
	sole.radius = 34.0
	sole.height = 68.0
	sole.radial_segments = 48
	sole.rings = 24
	_metti(sole, _piatto(Color(1.0, 0.9, 0.6)), Vector3(c.x + dirz.x * 180.0, quota + 36.0, c.y + dirz.y * 180.0))
	# le dune: coprono la valle e il piede dei palazzi
	var rumore := FastNoiseLite.new()
	rumore.frequency = 0.035
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, k: int) -> void:
		var a := i * TAU / 96.0
		var d := pow(k / 40.0, 1.5) * 215.0
		var p := c + Vector2(cos(a), sin(a)) * d
		var n := rumore.get_noise_2d(p.x, p.y * 2.4)
		var y: float = lerpf(sk.elev_at(p.x, p.y) - 0.15, quota + 4.0 + n * 7.0, smoothstep(14.0, 34.0, d))
		var chiaro := clampf(0.5 + n * 1.6, 0.0, 1.0)
		st2.set_color(Color(0.1, 0.028, 0.012).lerp(Color(0.62, 0.22, 0.05), chiaro).lerp(Color(0.95, 0.45, 0.12), clampf((d - 45.0) / 130.0, 0.0, 1.0)))
		st2.add_vertex(Vector3(p.x, y, p.y))
	for i in 96:
		for k in 40:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				punto.call(i + q.x, k + q.y)
	_metti(st2.commit(), _piatto(Color.WHITE), Vector3.ZERO)
