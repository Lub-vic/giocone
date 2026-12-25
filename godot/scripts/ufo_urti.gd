class_name UfoUrti
extends RefCounted
## L'UFO CONTRO LE GRANDI STRUTTURE. Alla sua quota si sbatte solo contro cio' che arriva cosi' in alto: si guarda la
## geometria vera dei blocchi (torri, mastio, tetti), non gli ingombri a terra. Cio' che il laser ha gia' sbriciolato
## (W3DVivo) lascia passare. L'elenco dei triangoli alti si prepara in un altro thread, un blocco alla volta.

const LATO := 2.0             # lato delle celle dell'indice (e altezza dei suoi piani)
const ALTO := 5.0             # sotto questa altezza dal suolo l'ufo passa sempre sopra
const RAGGIO := 2.3
const SOTTO := 0.9            # quanto scende lo scafo sotto la sua quota, e quanto sale
const SOPRA := 1.0
const LONTANO := 42.0
const VUOTO: PackedInt32Array = []
const MARGINE := 1.2          # l'elenco delle sagome vicine vale finche' non ci si sposta di tanto

var sk: W3DSkin
var indici := {}              # blocco (Vector2i) o torre (id) -> {o, celle}
var lavoro := -1
var esito: Array = []
var in_corso: Array = []      # [chiave, geometria]
var sagome: Array = []        # l'ultimo elenco, e per dove valeva
var fatto_p := Vector2.INF
var fatto_quota := 0.0
var fatto_tagli := -1


func _init(s: W3DSkin) -> void:
	sk = s


static func _indicizza(v: PackedVector3Array, fuori: Array) -> void:
	var celle := {}
	for i in range(0, v.size() - 2, 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		var cima := maxf(a.y, maxf(b.y, c.y))
		if cima < ALTO:
			continue
		if absf(a.x - b.x) + absf(a.y - b.y) + absf(a.z - b.z) + absf(a.x - c.x) + absf(a.y - c.y) + absf(a.z - c.z) < 1.0:
			continue      # foglie d'edera e schegge: dietro c'e' sempre un muro
		var t := floori(i / 3.0)
		var piano0 := floori(maxf(ALTO, minf(a.y, minf(b.y, c.y))) / LATO)
		var piano1 := floori(cima / LATO)
		for z in range(floori(minf(a.z, minf(b.z, c.z)) / LATO), floori(maxf(a.z, maxf(b.z, c.z)) / LATO) + 1):
			for x in range(floori(minf(a.x, minf(b.x, c.x)) / LATO), floori(maxf(a.x, maxf(b.x, c.x)) / LATO) + 1):
				for y in range(piano0, piano1 + 1):
					var k := Vector3i(x, y, z)
					if not celle.has(k):
						celle[k] = PackedInt32Array()
					celle[k].append(t)
	fuori.append(celle)


## un passo per fotogramma: raccoglie il lavoro finito e affida il blocco piu' vicino ancora senza indice
func prepara(at: Vector2) -> void:
	if lavoro >= 0:
		if not WorkerThreadPool.is_task_completed(lavoro):
			return
		WorkerThreadPool.wait_for_task_completion(lavoro)
		lavoro = -1
		indici[in_corso[0]] = {"o": in_corso[1], "v": in_corso[2], "celle": esito[0], "org": in_corso[3]}
	var p: Vector2 = at - sk.world_off
	for k in indici.keys():      # blocchi usciti di scena o ricostruiti, torri tolte
		if k is Vector2i:
			if not sk.chunks.has(k) or not is_same(sk.chunks[k].get("o"), indici[k]["o"]):
				indici.erase(k)
		elif not is_instance_valid(indici[k]["o"]):
			indici.erase(k)
	var meglio := LONTANO
	var scelto: Variant = null
	for k: Vector2i in sk.chunks:
		if indici.has(k) or sk.chunks[k].get("o") == null:
			continue
		var d := ((Vector2(k) + Vector2(0.5, 0.5)) * sk.CHS).distance_to(p)
		if d < meglio:
			meglio = d
			scelto = k
	if scelto != null:
		var o: W3DBuilder = sk.chunks[scelto]["o"]
		_affida(scelto, o, o.v, sk.world_off)
		return
	for torre: Node3D in sk.get_tree().get_nodes_in_group("torre_campana"):      # la torre della campana e' una scena a parte
		if not indici.has(torre.get_instance_id()) and Vector2(torre.global_position.x, torre.global_position.z).distance_to(at) < LONTANO + 30.0:
			var v := PackedVector3Array()
			for mi: MeshInstance3D in torre.find_children("*", "MeshInstance3D"):
				if mi.mesh != null:
					v.append_array(torre.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_faces())
			_affida(torre.get_instance_id(), torre, v, Vector2.ZERO)
			return


func _affida(k: Variant, o: Variant, v: PackedVector3Array, org: Vector2) -> void:
	esito = []
	in_corso = [k, o, v, org]
	lavoro = WorkerThreadPool.add_task(_indicizza.bind(v, esito), false, "urti ufo")


func chiudi() -> void:
	if lavoro >= 0:
		WorkerThreadPool.wait_for_task_completion(lavoro)
		lavoro = -1
	indici.clear()


## le sagome che stanno alla quota dello scafo entro `raggio`: ogni voce e' la fetta di un triangolo (punti in pianta)
func ostacoli(p: Vector2, quota: float, raggio: float) -> Array:
	var out: Array = []
	for k in indici:
		var ind: Dictionary = indici[k]
		var cnt := PackedByteArray()
		var org: Vector2 = ind["org"]
		var base := sk.elev_at(p.x, p.y)      # i blocchi seguono il terreno: le loro altezze partono dal suolo
		if k is Vector2i:
			if ((Vector2(k) + Vector2(0.5, 0.5)) * sk.CHS + org).distance_to(p) > raggio + LONTANO:
				continue
			if (sk.chunks.get(k, {}) as Dictionary).has("vivo"):
				cnt = sk.chunks[k]["vivo"]["cnt"]
		else:
			if not is_instance_valid(ind["o"]):
				continue
			var tp: Vector3 = (ind["o"] as Node3D).global_position
			org = Vector2(tp.x, tp.z)
			base += tp.y
		var q := p - org
		var lo := quota - base - SOTTO
		var hi := quota - base + SOPRA
		var v: PackedVector3Array = ind["v"]
		var celle: Dictionary = ind["celle"]
		var fatti := {}
		for z in range(floori((q.y - raggio) / LATO), floori((q.y + raggio) / LATO) + 1):
			for x in range(floori((q.x - raggio) / LATO), floori((q.x + raggio) / LATO) + 1):
				for y in range(floori(lo / LATO), floori(hi / LATO) + 1):
					for t: int in celle.get(Vector3i(x, y, z), VUOTO):
						if fatti.has(t) or (not cnt.is_empty() and cnt[t] != 0):
							continue
						fatti[t] = true
						var a := v[t * 3]
						var b := v[t * 3 + 1]
						var c := v[t * 3 + 2]
						if minf(a.x, minf(b.x, c.x)) > q.x + raggio or maxf(a.x, maxf(b.x, c.x)) < q.x - raggio \
								or minf(a.z, minf(b.z, c.z)) > q.y + raggio or maxf(a.z, maxf(b.z, c.z)) < q.y - raggio:
							continue
						var fetta := _fetta(a, b, c, lo, hi)
						if not fetta.is_empty():
							for i in fetta.size():
								fetta[i] += org
							out.append(fetta)
	return out


## la parte del triangolo fra le due quote, vista dall'alto
static func _fetta(a: Vector3, b: Vector3, c: Vector3, lo: float, hi: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if maxf(a.y, maxf(b.y, c.y)) < lo or minf(a.y, minf(b.y, c.y)) > hi:
		return out
	var giro: Array[Vector3] = [a, b, c]
	for limite: Array in [[lo, 1.0], [hi, -1.0]]:
		var dopo: Array[Vector3] = []
		for i in giro.size():
			var u := giro[i]
			var w := giro[(i + 1) % giro.size()]
			var du: float = (u.y - float(limite[0])) * float(limite[1])
			var dw: float = (w.y - float(limite[0])) * float(limite[1])
			if du >= 0.0:
				dopo.append(u)
			if (du >= 0.0) != (dw >= 0.0):
				dopo.append(u.lerp(w, du / (du - dw)))
		giro = dopo
	for g in giro:
		out.append(Vector2(g.x, g.z))
	return out


## il punto piu' vicino a p fra le sagome: [distanza, punto]
static func vicino(p: Vector2, sagome: Array) -> Array:
	var meglio := INF
	var dove := p
	for s: PackedVector2Array in sagome:
		for i in s.size():
			var c := Geometry2D.get_closest_point_to_segment(p, s[i], s[(i + 1) % s.size()])
			var d := c.distance_squared_to(p)
			if d < meglio:
				meglio = d
				dove = c
	return [sqrt(meglio), dove]


## da `da` a `a`: ci si ferma contro le strutture e si scivola lungo il muro. Ritorna [posizione, normale dell'urto o ZERO, punto]
func muovi(da: Vector2, a: Vector2, quota: float) -> Array:
	var passo := da.distance_to(a)
	var tagli := sk.ufo_holes.size() + sk.ufo_cut.size() + sk.ufo_gone_cells.size() + indici.size() * 1000
	if tagli != fatto_tagli or da.distance_to(fatto_p) + passo > MARGINE or absf(quota - fatto_quota) > 0.25:
		sagome = ostacoli(da, quota, RAGGIO + MARGINE + passo + 0.4)
		fatto_tagli = tagli
		fatto_p = da
		fatto_quota = quota
	if sagome.is_empty():
		return [a, Vector2.ZERO, a]
	var p := da
	var normale := Vector2.ZERO
	var punto := a
	var tratti := maxi(1, ceili(passo / 0.7))      # a passi piu' corti del raggio: a tutta velocita' non si salta un muro
	for i in tratti:
		p += (a - da) / tratti
		for giro in 3:
			var c := vicino(p, sagome)
			var d: float = c[0]
			if d >= RAGGIO:
				break
			var n: Vector2 = (p - (c[1] as Vector2)) / d if d > 0.01 else (da - a).normalized()
			p += n * minf(RAGGIO - d, 0.35 + passo)
			normale = n
			punto = c[1]
	return [p, normale, punto]
