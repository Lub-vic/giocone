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


static func anima(tongues: Array, t: float) -> void:
	for tg: Dictionary in tongues:
		var mi: MeshInstance3D = tg["mi"]
		var w := 0.75 + 0.35 * sin(t * float(tg["sp"]) + float(tg["ph"])) + 0.15 * sin(t * 17.0 + float(tg["ph"]) * 2.0)
		mi.scale = Vector3(1.0 - 0.25 * (w - 0.75), w, 1.0 - 0.25 * (w - 0.75))
		mi.position = Vector3(tg["base"]) + Vector3(0.05 * sin(t * 3.1 + float(tg["ph"])), 0.0, 0.05 * cos(t * 2.7 + float(tg["ph"])))
