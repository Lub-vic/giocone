@tool
class_name CosaTentacolo
extends Node3D
## Un tentacolo della Cosa: un tubo unico a facce piatte (poligonale, irregolare) lungo una curva che va dalla base
## (l'origine del nodo, dentro le radici o il fango) alla punta. Si anima spostando `punta`, `uscita` e `arco` (anche
## nella timeline di una cutscene: si vede muoversi anche nell'editor). Il tratto oltre la lunghezza resta dentro la
## base: allungando la curva il tentacolo esce, accorciandola rientra. Con `giri` > 0 l'ultimo tratto si avvolge a
## spirale attorno a `avvolge` (un punto, con l'asse `asse`), per stringere una radice.
## Ogni tentacolo serpeggia a modo suo: ritmi, ampiezze e fasi vengono da `seme` (0: dal nome e dalla posizione).

@export var punta := Vector3(0, 2.0, 4.0)       ## dove arriva la punta (coordinate del nodo)
@export var uscita := Vector3(0, 2.0, 0.5)      ## il primo tratto: verso dove esce dalla base e con che slancio
@export var arco := Vector3(0, 1.5, 0)          ## spinta vicino alla punta: la curva prima di colpire
@export var ondula := 0.25                      ## quanto serpeggia (m)
@export var lunghezza := 9.0
@export var radicato := false                    ## sempre attaccato alla base, quanto e' lunga la curva (gli attacchi in gioco): mai un pezzo che vola
@export var spessore := 0.32
@export var giri := 0.0                         ## giri della spirale attorno ad `avvolge` (0: niente)
@export var avvolge := Vector3.ZERO
@export var asse := Vector3(1, 0, 0)
@export var raggio_giro := 0.45
@export var colore_base := Color(0.2, 0.03, 0.045)
@export var colore_punta := Color(0.42, 0.13, 0.12)
@export var seme := 0                           ## 0: a caso dal nome; altrimenti fisso
@export var materiale: Material:
	set(v):
		materiale = v
		if is_instance_valid(_mi):
			_mi.material_override = _mat()

const ANELLI := 32
const LATI := 9
const CAMPIONI := 64

var _mi: MeshInstance3D
var _t := 0.0
# il carattere del tentacolo: per ogni asse [ritmo, fase, passo lungo il corpo] e due onde lente che si sommano
var _onde: Array = []
var _lento: Array = []
var _forme: Array = []      # per ogni anello: [raggio relativo, rotazione, scarto del centro]
var _toni: Array = []       # per ogni faccia: quanto e' piu' scura


func _ready() -> void:
	_carattere()
	_mi = MeshInstance3D.new()
	_mi.material_override = _mat()
	add_child(_mi, false, Node.INTERNAL_MODE_BACK)      # interno: non finisce nella scena salvata
	_posa()


func _process(dt: float) -> void:
	_t += dt
	_posa()


func _mat() -> Material:
	if materiale != null:
		return materiale
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


func _carattere() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme if seme != 0 else hash(str(name) + str(position) + str(get_instance_id() if not Engine.is_editor_hint() else 0))
	_t = rng.randf_range(0.0, 20.0)
	_onde.clear()
	for k in 3:
		_onde.append([rng.randf_range(1.1, 3.4) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf() * TAU, rng.randf_range(0.5, 1.3), rng.randf_range(0.6, 1.2)])
	_lento.clear()
	for k in 2:      # deriva lenta della punta: cerca, si ferma, riparte
		_lento.append([rng.randf_range(0.25, 0.7), rng.randf() * TAU, Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.7), rng.randf_range(-1, 1)).normalized()])
	_forme.clear()
	for i in ANELLI + 1:
		_forme.append([rng.randf_range(0.86, 1.14), i * 0.16 + rng.randf_range(-0.12, 0.12), Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))])
	_toni.clear()
	for i in (ANELLI + 1) * LATI:
		_toni.append(rng.randf_range(0.0, 0.16))


func _bez(s: float) -> Vector3:
	var p0 := Vector3.ZERO
	var p1 := uscita
	var p3 := _attacco()
	var p2 := p3 + arco
	var u := 1.0 - s
	return p0 * u * u * u + p1 * 3.0 * u * u * s + p2 * 3.0 * u * s * s + p3 * s * s * s


## dove la curva arriva prima della spirale (o la punta, se non avvolge)
func _attacco() -> Vector3:
	if giri <= 0.0:
		return punta
	return _spirale(0.0)


func _spirale(s: float) -> Vector3:
	var a := asse.normalized() if asse.length() > 0.01 else Vector3.RIGHT
	var u := a.cross(Vector3.UP if absf(a.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD).normalized()
	var w := a.cross(u)
	var ang := s * giri * TAU
	var lungo := (s - 0.5) * raggio_giro * 2.2 * maxf(giri, 0.5)
	return avvolge + (u * cos(ang) + w * sin(ang)) * raggio_giro + a * lungo


## i punti della curva dalla punta alla base
func _curva() -> Array:
	var pts: Array = []
	if giri > 0.0:
		var n := int(CAMPIONI * 0.6)
		for k in range(n, -1, -1):
			pts.append(_spirale(float(k) / n))
		for k in range(CAMPIONI - 1, -1, -1):
			pts.append(_bez(float(k) / CAMPIONI))
	else:
		for k in range(CAMPIONI, -1, -1):
			pts.append(_bez(float(k) / CAMPIONI))
	return pts


## lo scarto che fa serpeggiare il punto a distanza d dalla punta (piu' forte verso la punta), tutto suo
func _serpe(d: float, peso: float) -> Vector3:
	var o := Vector3.ZERO
	for k in 3:
		var w: Array = _onde[k]
		o[k] = sin(_t * float(w[0]) + float(w[1]) + d * float(w[2])) * float(w[3])
	o.y *= 0.6
	for l: Array in _lento:
		o += (l[2] as Vector3) * sin(_t * float(l[0]) + float(l[1])) * 0.9 * clampf(1.0 - d / maxf(lunghezza, 0.1), 0.0, 1.0)
	return o * ondula * peso


func _posa() -> void:
	if not is_instance_valid(_mi) or _onde.is_empty():
		return
	var pts := _curva()
	var dist: Array = [0.0]
	for k in range(1, pts.size()):
		dist.append(float(dist[k - 1]) + (pts[k] as Vector3).distance_to(pts[k - 1]))
	var totale: float = dist[-1]
	var lungo := totale if radicato else lunghezza
	var fuori := minf(lungo, totale)      # il tratto visibile: oltre resta dentro la base
	if fuori < 0.05:
		_mi.visible = false
		return
	_mi.visible = true
	# i centri degli anelli, dalla punta alla base
	var c: Array = []
	var ds: Array = []
	for i in ANELLI + 1:
		var d := fuori * float(i) / ANELLI
		var vivo := 1.0 if giri <= 0.0 else clampf((d - totale * 0.45) / maxf(totale * 0.3, 0.01), 0.0, 1.0)
		var peso := vivo * (1.0 - float(i) / ANELLI)
		c.append(_a(pts, dist, d) + _serpe(d, peso))
		ds.append(d)
	# anelli orientati lungo il corpo (trasporto parallelo: le facce non si attorcigliano a scatti)
	var anelli: Array = []
	var lato := Vector3.UP
	for i in ANELLI + 1:
		var dir: Vector3 = ((c[maxi(i - 1, 0)] as Vector3) - (c[mini(i + 1, ANELLI)] as Vector3))
		dir = dir.normalized() if dir.length() > 0.0001 else Vector3.FORWARD
		var u := lato - dir * lato.dot(dir)
		if u.length() < 0.05:
			u = Vector3.RIGHT - dir * Vector3.RIGHT.dot(dir)
		u = u.normalized()
		lato = u
		var w := dir.cross(u)
		var f: Array = _forme[i]
		var rel := float(ds[i]) / maxf(lungo, 0.1)
		var r := spessore * (lerpf(0.1, 1.0, pow(rel, 0.7)) + (0.45 * smoothstep(0.75, 1.0, rel) if radicato else 0.0)) * float(f[0])
		var centro: Vector3 = (c[i] as Vector3) + (u * (f[2] as Vector2).x + w * (f[2] as Vector2).y) * spessore
		var ring: Array = []
		for s in LATI:
			var a := TAU * (float(s) + float(f[1])) / LATI
			ring.append(centro + (u * cos(a) + w * sin(a)) * r)
		anelli.append([centro, ring])
	# facce piatte ma piccole; tre costole di muscolo che girano attorno, ventose scure sotto. CUSTOM0 porta la trama della
	# carne (disegno.gdshader): posto lungo le fibre, stirato, e materia 1
	var cima: Vector3 = (c[0] as Vector3) + ((c[0] as Vector3) - (c[1] as Vector3)).normalized() * spessore * 0.6
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var cu := PackedFloat32Array()
	for i in ANELLI:
		var r0: Array = anelli[i][1]
		var r1: Array = anelli[i + 1][1]
		var col := colore_punta.lerp(colore_base, float(i) / ANELLI)
		var dentro := (anelli[i][0] as Vector3).lerp(anelli[i + 1][0], 0.5)
		for s in LATI:
			var s2 := (s + 1) % LATI
			var tono := col.darkened(clampf(float(_toni[i * LATI + s]) + 0.20 * (0.5 - 0.5 * cos(TAU * 3.0 * s / LATI)), 0.0, 0.6))
			var f0 := _fibra(ds[i], s)
			var f1 := _fibra(ds[i + 1], s)
			var g0 := _fibra(ds[i], s + 1)
			var g1 := _fibra(ds[i + 1], s + 1)
			_faccia(v, nn, cc, cu, r0[s], r0[s2], r1[s2], f0, g0, g1, dentro, tono)
			_faccia(v, nn, cc, cu, r0[s], r1[s2], r1[s], f0, g1, f1, dentro, tono)
			if i == 0:      # la punta: una piramide storta
				_faccia(v, nn, cc, cu, r0[s], cima, r0[s2], f0, f0, g0, anelli[0][0], tono)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_CUSTOM0] = cu
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_mi.mesh = m


## dove sta un vertice nella trama della carne: stirata lungo il tentacolo
func _fibra(d: float, s: int) -> Vector3:
	var a := TAU * s / LATI
	return Vector3(cos(a) * spessore * 0.55, sin(a) * spessore * 0.55, d * 0.2) + Vector3(3, 3, 3)


## un triangolo con la faccia verso fuori (rispetto al centro del corpo) e la sua normale piatta
func _faccia(v: PackedVector3Array, nn: PackedVector3Array, cc: PackedColorArray, cu: PackedFloat32Array, p: Vector3, q: Vector3, r: Vector3, fp: Vector3, fq: Vector3, fr: Vector3, dentro: Vector3, col: Color) -> void:
	var n := (r - p).cross(q - p)      # in Godot la faccia davanti e' in senso orario
	if n.dot((p + q + r) / 3.0 - dentro) < 0.0:
		var x := q
		q = r
		r = x
		var fx := fq
		fq = fr
		fr = fx
		n = -n
	n = n.normalized()
	for k in 3:
		v.append([p, q, r][k])
		nn.append(n)
		cc.append(col)
		var fi: Vector3 = [fp, fq, fr][k]
		cu.append_array([fi.x, fi.y, fi.z, 1.0])


func _a(pts: Array, dist: Array, d: float) -> Vector3:
	for k in range(1, dist.size()):
		if float(dist[k]) >= d:
			var f := (d - float(dist[k - 1])) / maxf(float(dist[k]) - float(dist[k - 1]), 0.0001)
			return (pts[k - 1] as Vector3).lerp(pts[k], f)
	return pts[-1]
