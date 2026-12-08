extends SceneTree
## crea scenes/ufo/segni_relitto.tscn: i colpi delle armi di Kilgore sullo scafo (rilanciarlo cancella i ritocchi)

const SCAFO := Color(0.50, 0.55, 0.62)            # il colore del disco: le bruciature ci sfumano dentro
const LAMIERA := Color(0.66, 0.70, 0.76)          # metallo vivo sugli strappi
const FULIGGINE := Color(0.045, 0.04, 0.04)
const VUOTO := Color(0.006, 0.005, 0.006)
const BRACE := Color(0.9, 0.22, 0.03, 0.2)        # alfa bassa = brilla di suo

var caso := RandomNumberGenerator.new()


## il fianco superiore del disco: angolo e raggio -> punto, poco sopra lo scafo
func _su(a: float, r: float, alto: float) -> Vector3:
	return Vector3(cos(a) * r, 0.75 * (5.0 - clampf(r, 3.2, 5.0)) / 1.8 + alto, sin(a) * r)


func _tri(b: W3DBuilder, p: Vector3, q: Vector3, s: Vector3, col: Color) -> void:
	b.tri(p, q, s, col)
	b.tri(p, s, q, col)


## contorno irregolare attorno a un punto dello scafo
func _orlo(a: float, r: float, largo: float, alto: float, lati: int, frasta: float) -> Array:
	var out: Array = []
	for i in lati:
		var g := i * TAU / lati
		var k := largo * caso.randf_range(1.0 - frasta, 1.0 + frasta)
		out.append(_su(a + cos(g) * k / r, clampf(r + sin(g) * k * 0.75, 3.22, 4.55), alto))
	return out


## annerimento sfumato: nero al centro, del colore dello scafo ai bordi
func _bruciatura(b: W3DBuilder, a: float, r: float, largo: float) -> void:
	var dentro := _orlo(a, r, largo * 0.5, 0.055, 16, 0.25)
	var fuori := _orlo(a, r, largo, 0.045, 16, 0.4)
	var centro := _su(a, r, 0.06)
	var mezzo := FULIGGINE.lerp(SCAFO, 0.18)
	for i in 16:
		var j := (i + 1) % 16
		for v: Array in [[centro, dentro[i], dentro[j], FULIGGINE, mezzo, mezzo], [dentro[i], fuori[i], fuori[j], mezzo, SCAFO, SCAFO], [dentro[i], fuori[j], dentro[j], mezzo, SCAFO, mezzo]]:
			b.tri3(v[0], v[1], v[2], v[3], v[4], v[5])
			b.tri3(v[0], v[2], v[1], v[3], v[5], v[4])


## uno sfondamento: il vuoto, le centine a vista, qualche brace e le lamiere strappate e piegate in fuori
func _buco(b: W3DBuilder, a: float, r: float, largo: float) -> void:
	var lati := 9
	var bordo := _orlo(a, r, largo, 0.075, lati, 0.35)
	var centro := _su(a, r, 0.075)
	for i in lati:
		_tri(b, centro, bordo[i], bordo[(i + 1) % lati], VUOTO)
	for k: float in [-0.35, 0.3]:
		var p := _su(a + k * largo / r, r - largo * 0.65, 0.1)
		var q := _su(a + k * largo * 0.6 / r, r + largo * 0.6, 0.1)
		var lato := (q - p).cross(Vector3.UP).normalized() * 0.055
		_tri(b, p - lato, p + lato, q + lato, SCAFO.darkened(0.45))
		_tri(b, p - lato, q + lato, q - lato, SCAFO.darkened(0.45))
	for i in 4:
		var g := caso.randf() * TAU
		var p := _su(a + cos(g) * largo * 0.4 / r, r + sin(g) * largo * 0.3, 0.095)
		_tri(b, p + Vector3(0.09, 0, 0), p + Vector3(-0.06, 0, 0.08), p + Vector3(-0.05, 0, -0.08), BRACE)
	for i in lati:
		if i % 3 == 2:
			continue
		var p: Vector3 = bordo[i]
		var q: Vector3 = bordo[(i + 1) % lati]
		var m := (p + q) * 0.5
		var punta := m + (m - centro) * caso.randf_range(0.25, 0.75) + Vector3(0, caso.randf_range(0.35, 0.85) * largo, 0)
		_tri(b, p, q, punta, LAMIERA if i % 2 == 0 else SCAFO.darkened(0.2))


## tre solchi paralleli: il metallo inciso, con il labbro chiaro
func _solchi(b: W3DBuilder, a: float, r: float, lungo: float, pende: float) -> void:
	for n in 3:
		var sposta := (n - 1) * 0.24
		var p := _su(a - lungo * 0.5 / r, r - pende * 0.5 + sposta, 0.07)
		var q := _su(a + lungo * 0.5 / r, r + pende * 0.5 + sposta, 0.07)
		var m := p.lerp(q, 0.55) + Vector3(0, 0.02, 0)
		var lato := (q - p).cross(Vector3.UP).normalized() * 0.075
		_tri(b, p, m - lato, q, VUOTO)
		_tri(b, p, q, m + lato * 0.2, VUOTO)
		_tri(b, p + Vector3(0, 0.01, 0), m + lato * 0.75, q, LAMIERA)


## una luce del bordo sfondata
func _luce_rotta(b: W3DBuilder, i: int) -> void:
	var a := TAU * i / 14.0
	b.box(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, 0.2), Vector3(cos(a) * 4.76, 0.13, sin(a) * 4.76)), Vector3(0.64, 0.47, 0.64), VUOTO, 0.0)


func _nodo(radice: Node3D, anteprima: Material, nome: String, b: W3DBuilder) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = b.mesh()
	mi.material_override = anteprima
	radice.add_child(mi)
	mi.owner = radice


func _initialize() -> void:
	caso.seed = 11
	var radice := Node3D.new()
	radice.name = "SegniArmi"
	var anteprima := StandardMaterial3D.new()
	anteprima.vertex_color_use_as_albedo = true
	# [angolo, raggio, grandezza]: tre sfondamenti grandi, da cui esce il fumo
	var n := 1
	for v: Array in [[1.35, 3.9, 1.15], [3.45, 3.85, 0.95], [5.5, 3.9, 1.1]]:
		var b := W3DBuilder.new()
		_bruciatura(b, v[0], v[1], v[2] * 1.9)
		_buco(b, v[0], v[1], v[2])
		_nodo(radice, anteprima, "Buco%d" % n, b)
		var fumo := Marker3D.new()
		fumo.name = "Fumo%d" % n
		fumo.position = _su(v[0], v[1], 0.2)
		radice.add_child(fumo)
		fumo.owner = radice
		n += 1
	n = 1
	for v: Array in [[0.35, 3.9, 1.5, 0.5], [2.4, 3.85, 1.7, -0.6], [4.5, 3.9, 1.4, 0.45]]:
		var b := W3DBuilder.new()
		_bruciatura(b, v[0], v[1], 0.75)
		_solchi(b, v[0], v[1], v[2], v[3])
		_nodo(radice, anteprima, "Solchi%d" % n, b)
		n += 1
	var luci := W3DBuilder.new()
	for i: int in [1, 3, 4, 8, 12]:
		_luce_rotta(luci, i)
	_nodo(radice, anteprima, "LuciRotte", luci)
	var ps := PackedScene.new()
	ps.pack(radice)
	print("SEGNI ", ResourceSaver.save(ps, "res://scenes/ufo/segni_relitto.tscn"))
	radice.free()
	quit()
