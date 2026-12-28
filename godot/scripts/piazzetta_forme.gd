extends RefCounted
# Le forme della piazzetta: un pezzo alla volta (una pietra, una tegola, un'asse), ognuno con il suo colore, la sua sorte e
# le UV in unita' di mondo, cosi' la grana dei materiali ha la stessa misura dappertutto.
# Usato solo da piazzetta_costruisci.gd.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var u2 := PackedVector2Array()
var tg := PackedFloat32Array()
var t := Transform3D.IDENTITY          # dove sta il pezzo
var storto := Vector2.ZERO             # quanto pende la casa per ogni unita' d'altezza
var libero := Callable()               # stoffe: da un punto a quanto e' libero di muoversi
var rn := RandomNumberGenerator.new()

func faccia(p: PackedVector3Array, dentro: Vector3, asse: Vector3, col: Color, sorte := 0.0) -> void:
	if p.size() < 3:
		return
	var q := PackedVector3Array()
	var ce := Vector3.ZERO
	for x in p:
		var y := t * x
		y += Vector3(storto.x, 0.0, storto.y) * maxf(y.y, 0.0)
		q.append(y)
		ce += y
	ce /= q.size()
	var no := Vector3.ZERO
	for i in q.size():
		no += (q[i] - ce).cross(q[(i + 1) % q.size()] - ce)
	if no.length() < 1e-7:
		return
	no = no.normalized()
	var de := t * dentro
	de += Vector3(storto.x, 0.0, storto.y) * maxf(de.y, 0.0)
	if no.dot(ce - de) < 0.0:
		no = -no
		q.reverse()
	var a := t.basis * asse
	a = (a - no * a.dot(no))
	a = a.normalized() if a.length() > 0.01 else no.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var b := no.cross(a)
	var of := Vector2(sorte * 37.0, sorte * 91.0)
	for i in range(1, q.size() - 1):
		for k in [0, i + 1, i]:          # Godot vuole il senso orario
			v.append(q[k])
			n.append(no)
			c.append(col)
			u.append(Vector2(q[k].dot(a), q[k].dot(b)) + of)
			u2.append(Vector2(libero.call(q[k]) if libero.is_valid() else 0.0, sorte))
			tg.append_array([a.x, a.y, a.z, 1.0])

# un prisma con lo spigolo smussato: base nel piano xz, da y0 a y1
func prisma(b: PackedVector2Array, y0: float, y1: float, smusso: float, col: Color, asse := Vector3.RIGHT, inclina := Vector2.ZERO) -> void:
	var s := rn.randf()
	var ce := Vector2.ZERO
	for p in b:
		ce += p
	ce /= b.size()
	var den := Vector3(ce.x, (y0 + y1) * 0.5, ce.y)
	var basso := PackedVector3Array()
	var spalla := PackedVector3Array()
	var cima := PackedVector3Array()
	for p in b:
		var pend := (p - ce).dot(inclina)
		basso.append(Vector3(p.x, y0, p.y))
		spalla.append(Vector3(p.x, y1 - smusso + pend, p.y))
		var l := maxf((p - ce).length(), 0.001)
		var i := ce + (p - ce) * maxf(1.0 - smusso * 1.3 / l, 0.2)
		cima.append(Vector3(i.x, y1 + pend, i.y))
	var m := b.size()
	for i in m:
		var j := (i + 1) % m
		faccia(PackedVector3Array([basso[i], basso[j], spalla[j], spalla[i]]), den, asse, col, s)
		if smusso > 0.0:
			faccia(PackedVector3Array([spalla[i], spalla[j], cima[j], cima[i]]), den, asse, col, s)
	faccia(cima, den, asse, col, s)

func cassa(m: Vector3, col: Color, smusso := 0.0, scarto := 0.0, asse := Vector3.RIGHT) -> void:
	var h := m * 0.5
	var b := PackedVector2Array()
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.append(Vector2(p.x * h.x, p.y * h.z) + Vector2(rn.randf_range(-scarto, scarto), rn.randf_range(-scarto, scarto)))
	prisma(b, -h.y, h.y, smusso, col, asse)

# un pezzo fra due punti (travi, pali, rami): sezione a n lati, dal raggio r0 al raggio r1
func palo(a: Vector3, b: Vector3, r0: float, r1: float, lati: int, col: Color, testa := Color(0, 0, 0, 0)) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := d.cross(x)
	var s := rn.randf()
	var p0 := PackedVector3Array()
	var p1 := PackedVector3Array()
	var gi := rn.randf() * TAU
	for i in lati:
		var an := gi + TAU * i / lati
		var o := (x * cos(an) + z * sin(an)) * rn.randf_range(0.88, 1.08)
		p0.append(a + o * r0)
		p1.append(b + o * r1)
	var den := (a + b) * 0.5
	for i in lati:
		var j := (i + 1) % lati
		faccia(PackedVector3Array([p0[i], p0[j], p1[j], p1[i]]), den, d, col, s)
	var tc := testa if testa.a > 0.0 else col
	faccia(p1, den, x, tc, s)
	faccia(p0, den, x, tc, s)

func trave(a: Vector3, b: Vector3, sp: float, col: Color) -> void:
	palo(a, b, sp, sp, 4, col)

# superfici tornite (botti, secchi, pentole): profilo di [raggio, altezza] a piani, un colore per spicchio
func tornito(prof: Array, lati: int, col: Color, vario := 0.0, asse := Vector3.UP) -> void:
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		var s := rn.randf()
		var cc := col * (1.0 + rn.randf_range(-vario, vario))
		for k in prof.size() - 1:
			var r0: Vector2 = prof[k]
			var r1: Vector2 = prof[k + 1]
			var q := PackedVector3Array([Vector3(cos(a0) * r0.x, r0.y, sin(a0) * r0.x), Vector3(cos(a1) * r0.x, r0.y, sin(a1) * r0.x), Vector3(cos(a1) * r1.x, r1.y, sin(a1) * r1.x), Vector3(cos(a0) * r1.x, r1.y, sin(a0) * r1.x)])
			var me := (r0 + r1) * 0.5
			var am := (a0 + a1) * 0.5
			var fuori := Vector2(r1.y - r0.y, r0.x - r1.x).normalized()      # il profilo sale: l'esterno sta a destra
			var ce := Vector3(cos(am) * me.x, me.y, sin(am) * me.x)
			faccia(q, ce - Vector3(cos(am) * fuori.x, fuori.y, sin(am) * fuori.x) * 0.1, asse, cc, s)

func roccia(ce: Vector3, r: Vector3, col: Color) -> void:
	var p := [Vector3.UP, Vector3.DOWN]
	for i in 5:
		var a := TAU * i / 5.0 + rn.randf() * 0.5
		p.append(Vector3(cos(a), rn.randf_range(-0.2, 0.45), sin(a)))
	for i in p.size():
		p[i] = ce + (p[i] as Vector3) * r * rn.randf_range(0.8, 1.12)
	var s := rn.randf()
	for i in 5:
		faccia(PackedVector3Array([p[0], p[2 + i], p[2 + (i + 1) % 5]]), ce, Vector3.RIGHT, col, s)
		faccia(PackedVector3Array([p[1], p[2 + i], p[2 + (i + 1) % 5]]), ce, Vector3.RIGHT, col, s)

func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_TANGENT] = tg
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
