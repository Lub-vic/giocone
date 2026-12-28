class_name Fiamma
extends RefCounted
## La fiamma viva di un falo' o di una pira: lingue sottili a tre strati (giallo alla base, rosso in punta) che ondeggiano.
## Il materiale deve essere quello degli oggetti del gioco (alpha < 1 = luce propria: 0,5 la base, 0,72 la punta).

static func make(parent: Node3D, mat: Material, rng: RandomNumberGenerator, scala := 1.0) -> Array:
	var tongues: Array = []
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.5
		var r := (0.0 if k == 0 else rng.randf_range(0.1, 0.3)) * scala
		var top := (1.5 if k == 0 else rng.randf_range(0.7, 1.25)) * scala
		var o := W3DBuilder.new()
		var cols := [Color(1.0, 0.6, 0.16, 0.5), Color(1.0, 0.4, 0.08, 0.6), Color(0.9, 0.22, 0.05, 0.72)]
		var wides := [0.2, 0.14, 0.08]
		for sg in 3:
			var seg := top / 3.0
			o.box(Transform3D(Basis(Vector3.UP, a + sg * 0.4), Vector3(0, seg * (sg + 0.5), 0)), Vector3(wides[sg] * scala, seg, wides[sg] * scala), cols[sg], 0.05, 8)
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh()
		mi.material_override = mat
		mi.position = Vector3(cos(a) * r, 0.18 * scala, sin(a) * r)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		tongues.append({"mi": mi, "ph": rng.randf() * TAU, "sp": rng.randf_range(5.0, 9.0), "base": mi.position})
	return tongues


## la fiamma della grafica nuova: lingue affusolate che si piegano, arancio cupo alla base e rosso spento in punta
static func lingue(parent: Node3D, mat: Material, rng: RandomNumberGenerator, scala := 1.0) -> Array:
	var out: Array = []
	var tinte := [Color(0.60, 0.27, 0.085, 0.74), Color(0.56, 0.215, 0.06, 0.76), Color(0.42, 0.125, 0.035, 0.79), Color(0.25, 0.062, 0.025, 0.84), Color(0.11, 0.032, 0.02, 0.90)]
	for k in 11:
		var a := TAU * k / 10.0 + rng.randf() * 0.5
		var dist := (0.0 if k == 0 else rng.randf_range(0.10, 0.30)) * scala
		var alta := (1.45 if k == 0 else rng.randf_range(0.45, 1.10)) * scala
		var largo := alta * 0.085 + 0.035 * scala
		var o := W3DBuilder.new()
		var piega := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * alta * 0.16
		var an: Array = []
		const N := 8
		for g in N + 1:
			var u := float(g) / N
			var ce := Vector3(0, alta * u, 0) + piega * sin(u * PI * 1.5) - Vector3(cos(a), 0, sin(a)) * dist * 0.7 * u * u
			var ra := largo * pow(sin(PI * clampf(0.16 + 0.84 * pow(u, 0.72), 0.0, 1.0)), 1.15) + 0.002
			var giro := PackedVector3Array()
			for i in 6:
				var w := TAU * i / 6.0 + u * 1.6
				giro.append(ce + Vector3(cos(w), 0, sin(w)) * ra)
			an.append(giro)
		o._prim(tinte[0], Vector3.UP)
		for g in N:
			var c0: Color = _sfuma(tinte, float(g) / N)
			var c1: Color = _sfuma(tinte, float(g + 1) / N)
			for i in 6:
				var j := (i + 1) % 6
				o.tri3(an[g][i], an[g + 1][i], an[g][j], c0, c1, c0)
				o.tri3(an[g][j], an[g + 1][i], an[g + 1][j], c0, c1, c1)
		o._end()
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh()
		mi.material_override = mat
		mi.position = Vector3(cos(a) * dist, 0.12 * scala, sin(a) * dist)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		out.append({"mi": mi, "ph": rng.randf() * TAU, "sp": rng.randf_range(4.0, 7.0), "base": mi.position})
	return out


static func _sfuma(t: Array, u: float) -> Color:
	var x := u * (t.size() - 1)
	var i := mini(int(x), t.size() - 2)
	return (t[i] as Color).lerp(t[i + 1], x - i)


static func anima(tongues: Array, t: float) -> void:
	for tg: Dictionary in tongues:
		var mi: MeshInstance3D = tg["mi"]
		var w := 0.75 + 0.35 * sin(t * float(tg["sp"]) + float(tg["ph"])) + 0.15 * sin(t * 17.0 + float(tg["ph"]) * 2.0)
		mi.scale = Vector3(1.0 - 0.25 * (w - 0.75), w, 1.0 - 0.25 * (w - 0.75))
		mi.position = Vector3(tg["base"]) + Vector3(0.05 * sin(t * 3.1 + float(tg["ph"])), 0.0, 0.05 * cos(t * 2.7 + float(tg["ph"])))
