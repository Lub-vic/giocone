class_name FunghiNuovi
extends RefCounted
## I FUNGHI della grafica nuova (28 dic): non piu' ombrelli a spicchi coi pallini. Cappelli molli e strappati, larghi o a campana, che
## pendono da gambi storti; colori malati e spenti, le lamelle sotto fanno una luce debole. Ne nascono a grappoli, l'uno sull'altro.

const TINTE := [Color(0.20, 0.155, 0.185), Color(0.225, 0.19, 0.135), Color(0.145, 0.17, 0.16), Color(0.235, 0.20, 0.19)]


static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


## `p` il piede, `h` altezza, `ra` raggio del cappello, `campana` 0 = piatto che si rovescia, 1 = campana chiusa
static func fungo(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, h: float, ra: float, col: Color, campana: float) -> void:
	var via := Vector3(cos(r.randf() * TAU), 0, sin(r.randf() * TAU)) * h * r.randf_range(0.08, 0.24)
	var cima := p + via + Vector3(0, h, 0)
	var osso := Color(0.27, 0.245, 0.215)
	o.parte("gambo")
	o.tubo([p - Vector3(0, 0.1, 0), p + via * 0.05 + Vector3(0, h * 0.12, 0), p + via * 1.25 + Vector3(0, h * 0.55, 0), cima], [ra * 0.20, ra * 0.13, ra * 0.085, ra * 0.11], 6, osso, 0.14)
	if h > 1.0:      # l'anello strappato attorno al gambo
		var ca := p + via * 1.2 + Vector3(0, h * 0.70, 0)
		for i in 7:
			var a0 := TAU * i / 7.0
			var a1 := TAU * (i + 1) / 7.0
			var g := ra * r.randf_range(0.20, 0.32)
			o.tri(ca + Vector3(cos(a0), 0.3, sin(a0)) * ra * 0.09, ca + Vector3(cos(a1), 0.3, sin(a1)) * ra * 0.09, ca + Vector3(cos((a0 + a1) * 0.5) * g, -g * 0.7, sin((a0 + a1) * 0.5) * g), _k(osso, 0.8))
	o.parte("cappello")
	var n := 18 if ra > 0.6 else 8
	var pende := Basis(Vector3(via.z, 0, -via.x).normalized() if via.length() > 0.01 else Vector3.RIGHT, r.randf_range(0.08, 0.28))
	var alto := ra * lerpf(0.30, 0.95, campana)
	var orlo := PackedFloat32Array()      # l'orlo ondeggia e in qualche punto e' strappato
	var fase := r.randf() * TAU
	for i in n:
		orlo.append(1.0 + 0.09 * sin(fase + i * TAU * 3.0 / n) + r.randf_range(-0.07, 0.07) - (r.randf_range(0.22, 0.42) if r.randf() < 0.20 else 0.0))
	# in mezzo una gobba scura, poi il velo che si assottiglia: verso l'orlo si vedono in trasparenza le lamelle, l'ultimo filo e' marcio
	var anelli := [[0.0, 1.12, 0.42], [0.20, 0.96, 0.60], [0.52, 0.66, 1.0], [0.86, 0.22, 1.22], [1.0, -0.12 - 0.28 * campana, 0.60]]
	var raggio := PackedFloat32Array()
	for i in n:
		raggio.append((0.74 if i % 2 == 0 else 1.10) * r.randf_range(0.90, 1.10))
	var punto := func(z: int, i: int) -> Vector3:
		var q: Array = anelli[z]
		var j := i % n
		var a := TAU * j / n
		var rr: float = q[0] * ra * lerpf(1.0, orlo[j], q[0])
		var y: float = q[1] * alto + (0.05 * ra * sin(fase + a * 3.0) if z >= 3 else 0.0)
		return cima + pende * Vector3(cos(a) * rr, y - alto * 0.25, sin(a) * rr)
	for z in 4:
		for i in n:
			var i2 := (i + 1) % n
			var f0: float = anelli[z][0]
			var f1: float = anelli[z + 1][0]
			var a0 := _k(col, float(anelli[z][2]) * lerpf(1.0, raggio[i], f0))
			var b0 := _k(col, float(anelli[z][2]) * lerpf(1.0, raggio[i2], f0))
			var a1 := _k(col, float(anelli[z + 1][2]) * lerpf(1.0, raggio[i], f1))
			var b1 := _k(col, float(anelli[z + 1][2]) * lerpf(1.0, raggio[i2], f1))
			if z > 0:
				o.tri3(punto.call(z, i), punto.call(z, i + 1), punto.call(z + 1, i), a0, b0, a1)
			o.tri3(punto.call(z, i + 1), punto.call(z + 1, i + 1), punto.call(z + 1, i), b0, b1, a1)
	o.parte("lamelle")
	var luce := Color(0.20, 0.33, 0.27, 0.86)
	for i in n:
		var c := luce if i % 2 == 0 else Color(0.09, 0.13, 0.115, 0.94)
		o.tri(cima + pende * Vector3(0, -alto * 0.16, 0), (punto.call(4, i) as Vector3), (punto.call(4, i + 1) as Vector3), c)


static func giganti(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var tinta: Color = TINTE[r.randi() % 4]
	for q: Array in vec["cols"]:
		var c := Vector3(q[1].x, 0, q[1].y)
		var ra := r.randf_range(0.7, 1.35)
		var camp := r.randf_range(0.15, 0.95)
		fungo(o, r, c, r.randf_range(1.9, 3.4), ra, _k(tinta, r.randf_range(0.85, 1.15)), camp)
		var a := r.randf() * TAU
		for z in r.randi_range(3, 5):      # il grappolo al piede
			fungo(o, r, c + Vector3(cos(a), 0, sin(a)) * r.randf_range(0.35, 0.95), r.randf_range(0.3, 1.15), r.randf_range(0.18, 0.48), _k(tinta, r.randf_range(0.8, 1.3)), r.randf_range(0.2, 1.0))
			a += r.randf_range(0.9, 1.9)
	o.segna_disegno(0)


static func cerchio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var tinta: Color = TINTE[r.randi() % 4]
	for q in 13:
		var a := TAU * q / 13.0 + r.randf() * 0.25
		var d := 2.35 + r.randf() * 0.35
		fungo(o, r, Vector3(cos(a), 0, sin(a)) * d, r.randf_range(0.28, 0.72), r.randf_range(0.20, 0.42), _k(tinta, r.randf_range(0.85, 1.25)), r.randf_range(0.1, 0.9))
		if q % 2 == 0:
			fungo(o, r, Vector3(cos(a + 0.12), 0, sin(a + 0.12)) * (d + 0.28), r.randf_range(0.14, 0.24), 0.13, tinta, 0.8)
	o.segna_disegno(0)
