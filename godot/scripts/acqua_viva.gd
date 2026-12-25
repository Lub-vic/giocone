class_name AcquaViva
extends Node3D
## L'acqua del Barone Aracron. Getti: una fila di pezzetti d'acqua lanciati dalla bocca del tubo che cadono ognuno per
## conto suo, uniti da un nastro: si curva se il tubo si muove, si assottiglia cadendo, si sfilaccia in gocce. Dove tocca
## terra fa schizzi e cerchi. Le masse (bordata, onda) sono poliedri che ondeggiano. Tutto in due mesh rifatte a ogni passo.

const G := 14.0
const PASSO := 0.03           # ogni quanto esce un pezzetto d'acqua
const MAX_GOCCE := 260

var suolo: Callable           # (x, z) -> quota del terreno
var cam: Node3D
var getti: Dictionary = {}    # chi -> {fila: [{p, v, r, t, s, y}], resto, seme}
var gocce: Array = []         # {p, v, r, t, y}
var cerchi: Array = []        # {p, r, t, dur, seme}
var ora := 0.0

var _mesh := ArrayMesh.new()
var _nastri := ShaderMaterial.new()
var _masse := ShaderMaterial.new()
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()
var _mv := PackedVector3Array()
var _mn := PackedVector3Array()
var _mc := PackedColorArray()
var _mu := PackedVector2Array()


static func crea(dove: Node, terreno: Callable, camera: Node3D) -> AcquaViva:
	var a := AcquaViva.new()
	a.suolo = terreno
	a.cam = camera
	a._nastri.shader = load("res://shaders/acqua_viva.gdshader")
	a._masse.shader = load("res://shaders/acqua_solida.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = a._mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	a.add_child(mi)
	dove.add_child(a)
	return a


## da chiamare a ogni passo finche' il getto e' aperto; r e' il raggio alla bocca, zero = chiuso (il resto cade)
func getto(chi: String, p: Vector3, v: Vector3, r: float, dt: float) -> void:
	if not getti.has(chi):
		getti[chi] = {"fila": [], "resto": 0.0, "seme": randf(), "aperto": false}
	var g: Dictionary = getti[chi]
	var fila: Array = g["fila"]
	if r <= 0.0:
		g["aperto"] = false
		return
	if not g["aperto"]:
		g["aperto"] = true
		g["taglio"] = true      # il primo pezzetto non si lega a quelli di prima
		g["ultimo"] = p
	g["resto"] = float(g["resto"]) + dt
	var tot := maxf(float(g["resto"]), 0.001)
	var da: Vector3 = g["ultimo"]
	while float(g["resto"]) >= PASSO:
		g["resto"] = float(g["resto"]) - PASSO
		var eta: float = g["resto"]
		var q := p.lerp(da, clampf(eta / tot, 0.0, 1.0))
		var w := v * randf_range(0.96, 1.04) + Vector3(randf() - 0.5, 0.0, randf() - 0.5) * 0.12
		fila.push_front({"p": q + w * eta, "v": w, "r": r, "t": eta, "s": ora - eta, "y": suolo.call(q.x, q.z), "taglio": g["taglio"]})
		g["taglio"] = false
	g["ultimo"] = p
	g["bocca"] = [p, r]


## gocce lanciate attorno a v; forza = quanto si sparpagliano
func schizzo(p: Vector3, v: Vector3, quante: int, forza: float, r := 0.06) -> void:
	for i in quante:
		if gocce.size() >= MAX_GOCCE:
			return
		var a := randf() * TAU
		var q := Vector3(cos(a), 0.0, sin(a)) * randf_range(0.3, 1.0) * forza
		q.y = randf_range(0.4, 1.3) * forza
		gocce.append({"p": p, "v": v + q, "r": r * randf_range(0.5, 1.3), "t": 0.0, "y": suolo.call(p.x, p.z)})


## la corona di uno schianto: dita d'acqua che si aprono, si tendono e si rompono, piu' le gocce
func corona(p: Vector3, spinta: Vector3, forza: float, dita := 9) -> void:
	for i in dita:
		var a := TAU * (i + randf() * 0.7) / dita
		var d := Vector3(cos(a), randf_range(0.9, 1.7), sin(a)) * forza
		var fila: Array = []
		var r := randf_range(0.09, 0.15) * clampf(forza / 3.0, 0.7, 1.4)
		for k in 6:
			var f := 1.0 - k * 0.15
			fila.append({"p": p + d * 0.012 * (6 - k), "v": d * f + spinta * f, "r": r * (0.45 + 0.16 * k), "t": 0.26 + 0.04 * k, "s": ora - k * 0.05, "y": suolo.call(p.x, p.z), "taglio": k == 5})
		getti["dita%d_%d" % [i, Time.get_ticks_usec()]] = {"fila": fila, "resto": 0.0, "seme": randf(), "aperto": false, "breve": true}
	schizzo(p, spinta * 0.6, dita * 4, forza * 0.95, 0.045)
	cerchio(p, forza * 0.55, 0.7)


func cerchio(p: Vector3, r: float, dur := 0.6) -> void:
	if cerchi.size() < 60:
		cerchi.append({"p": Vector3(p.x, float(suolo.call(p.x, p.z)) + 0.1, p.z), "r": r, "t": 0.0, "dur": dur, "seme": randf()})


## una palla d'acqua che vola: tonda davanti, tirata a goccia dietro, con la pelle che ondeggia
func palla(p: Vector3, v: Vector3, r: float, seme: float) -> void:
	var f := v.normalized() if v.length() > 0.1 else Vector3.UP
	var lungo := clampf(v.length() / 13.0, 0.0, 1.0)
	var u := f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := f.cross(u)
	var griglia: Array = []
	for i in 8:
		var riga: Array = []
		var th := PI * i / 7.0
		for j in 11:
			var ph := TAU * (j % 10) / 10.0
			var d := f * cos(th) + (u * cos(ph) + w * sin(ph)) * sin(th)
			var k := 1.0 + 0.13 * sin(d.dot(u) * 5.0 + ora * 17.0 + seme) + 0.13 * sin(d.dot(w) * 6.0 - ora * 13.0 + seme * 2.0)
			var ass := cos(th)
			var q := d * k
			if ass < 0.0:
				q += f * ass * 1.5 * lungo
				q -= (u * cos(ph) + w * sin(ph)) * sin(th) * 0.35 * lungo * -ass
			riga.append(p + q * r)
		griglia.append(riga)
	_pelle(griglia, p, func(i: int, _j: int) -> float: return 0.7 if i >= 7 else (0.25 if i == 6 else 0.0))


## l'onda sul selciato: il profilo di un frangente, piu' alto in mezzo, con la cresta di schiuma che si piega in avanti
const PROFILO := [[-1.5, 0.0], [-0.95, 0.16], [-0.45, 0.46], [-0.05, 0.82], [0.22, 1.0], [0.46, 0.92], [0.54, 0.74], [0.36, 0.56], [0.36, 0.24], [0.6, 0.0]]


func onda(p: Vector3, verso: Vector3, alta: float, mezza: float, seme: float) -> void:
	var lato := verso.cross(Vector3.UP).normalized()
	var righe: Array = []
	var nz := 14
	for i in nz + 1:
		var z := float(i) / nz * 2.0 - 1.0
		var bordo := sqrt(maxf(0.0, 1.0 - z * z * 0.96))
		var a := alta * bordo * (1.0 + 0.16 * sin(z * 5.0 + ora * 7.0 + seme) + 0.10 * sin(z * 11.0 - ora * 11.0))
		var ind := -0.55 * z * z + 0.08 * sin(z * 7.0 + ora * 5.0)
		var riga: Array = []
		for k: Array in PROFILO:
			var q := p + lato * z * mezza + verso * (float(k[0]) * lerpf(0.5, 1.0, bordo) + ind)
			q.y = float(suolo.call(q.x, q.z)) + 0.04 + float(k[1]) * a
			riga.append(q)
		righe.append(riga)
	var schiuma := [0.25, 0.1, 0.0, 0.35, 1.0, 0.8, 0.25, 0.0, 0.1, 0.7]
	_pelle(righe, p + Vector3(0, alta * 0.3, 0), func(i: int, j: int) -> float: return float(schiuma[j]) * (0.7 + 0.3 * sin(i * 2.4 + ora * 9.0)))


## una pelle liscia su una griglia di punti (righe x colonne), con le normali in fuori rispetto a "dentro"
func _pelle(gr: Array, dentro: Vector3, schiuma: Callable) -> void:
	var ni := gr.size()
	var nj: int = (gr[0] as Array).size()
	var giro := (gr[1][0] as Vector3).distance_squared_to(gr[1][nj - 1]) < 1e-6      # la griglia si chiude su se stessa
	var norm: Array = []
	for i in ni:
		var riga: Array = []
		for j in nj:
			var su: Vector3 = (gr[mini(i + 1, ni - 1)][j] as Vector3) - (gr[maxi(i - 1, 0)][j] as Vector3)
			var ja := (j - 1 if j > 0 else (nj - 2 if giro else 0))
			var jb := (j + 1 if j < nj - 1 else (1 if giro else nj - 1))
			var nn := su.cross((gr[i][jb] as Vector3) - (gr[i][ja] as Vector3))
			var fuori := (gr[i][j] as Vector3) - dentro
			nn = nn.normalized() if nn.length_squared() > 1e-9 else fuori.normalized()
			riga.append(nn if nn.dot(fuori) >= 0.0 else -nn)
		norm.append(riga)
	for i in ni - 1:
		for j in nj - 1:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
			for k in [0, 3]:
				var a: Vector3 = gr[q[k][0]][q[k][1]]
				var b: Vector3 = gr[q[k + 1][0]][q[k + 1][1]]
				var c: Vector3 = gr[q[k + 2][0]][q[k + 2][1]]
				var gira := (b - a).cross(c - a).dot(norm[q[k][0]][q[k][1]]) > 0.0      # la faccia davanti gira in senso orario
				for z: int in ([k, k + 2, k + 1] if gira else [k, k + 1, k + 2]):
					var ii: int = q[z][0]
					var jj: int = q[z][1]
					_mv.append(gr[ii][jj])
					_mn.append(norm[ii][jj])
					_mu.append(Vector2(ii, jj))
					_mc.append(Color(schiuma.call(ii, jj), 0, 0, 0.95))


## alla fine di ogni passo: muove tutto e ridisegna
func passo(dt: float) -> void:
	ora += dt
	for chi: String in getti.keys():
		var g: Dictionary = getti[chi]
		var fila: Array = g["fila"]
		for i in range(1, fila.size() - 1):      # la tensione dell'acqua: il getto resta liscio, niente spigoli
			if fila[i]["taglio"] or fila[i - 1]["taglio"]:
				continue
			var pa: Vector3 = fila[i - 1]["p"]
			var pb: Vector3 = fila[i + 1]["p"]
			var va: Vector3 = fila[i - 1]["v"]
			var vb: Vector3 = fila[i + 1]["v"]
			fila[i]["p"] = (fila[i]["p"] as Vector3).lerp((pa + pb) * 0.5, 0.22)
			fila[i]["v"] = (fila[i]["v"] as Vector3).lerp((va + vb) * 0.5, 0.22)
		for i in range(fila.size() - 1, -1, -1):
			var e: Dictionary = fila[i]
			e["v"] = (e["v"] as Vector3) + Vector3(0, -G * dt, 0)
			e["p"] = (e["p"] as Vector3) + (e["v"] as Vector3) * dt
			e["t"] = float(e["t"]) + dt
			var p: Vector3 = e["p"]
			if float(e["t"]) > 0.2 and float(e["r"]) > 0.1 and gocce.size() < MAX_GOCCE - 60 and randf() < dt * 1.6:
				gocce.append({"p": p + Vector3(randf() - 0.5, 0.0, randf() - 0.5) * float(e["r"]) * 2.4, "v": (e["v"] as Vector3) * randf_range(0.85, 1.0), "r": randf_range(0.018, 0.035), "t": 0.0, "y": e["y"]})
			if float(e["t"]) > 0.45 and randf() < dt * (1.3 if float(e["r"]) > 0.1 else 4.0):      # cadendo si spezza: da filo a gocce
				var rr: float = e["r"]
				for q in (4 if rr > 0.12 else 1):
					if gocce.size() < MAX_GOCCE:
						gocce.append({"p": p + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * rr * 2.6, "v": (e["v"] as Vector3) * randf_range(0.88, 1.06), "r": randf_range(0.02, 0.045), "t": 0.0, "y": e["y"]})
				if i + 1 < fila.size():
					fila[i + 1]["taglio"] = true
				if i > 0:
					fila[i - 1]["taglio"] = true
				fila.remove_at(i)
				continue
			if p.y < float(e["y"]) + 0.05:
				var r: float = e["r"]
				if randf() < 0.5:
					schizzo(Vector3(p.x, float(e["y"]) + 0.08, p.z), Vector3.ZERO, 1, 1.2 + r * 7.0, 0.03 + r * 0.14)
				if randf() < 0.22:
					cerchio(p, 0.3 + r * 2.4)
				if i + 1 < fila.size():
					fila[i + 1]["taglio"] = true
				if i > 0:
					fila[i - 1]["taglio"] = true
				fila.remove_at(i)
		if fila.is_empty() and not g["aperto"]:
			getti.erase(chi)
	for i in range(gocce.size() - 1, -1, -1):
		var d: Dictionary = gocce[i]
		d["v"] = (d["v"] as Vector3) + Vector3(0, -G * dt, 0)
		d["p"] = (d["p"] as Vector3) + (d["v"] as Vector3) * dt
		d["t"] = float(d["t"]) + dt
		if (d["p"] as Vector3).y < float(d["y"]) + 0.03 and (d["v"] as Vector3).y < 0.0 or float(d["t"]) > 3.0:
			if float(d["r"]) > 0.05 and randf() < 0.4:
				cerchio(d["p"], float(d["r"]) * 4.0, 0.4)
			gocce.remove_at(i)
	for i in range(cerchi.size() - 1, -1, -1):
		cerchi[i]["t"] = float(cerchi[i]["t"]) + dt
		if float(cerchi[i]["t"]) >= float(cerchi[i]["dur"]):
			cerchi.remove_at(i)
	_disegna()


func _disegna() -> void:
	var occhio := cam.global_position
	for g: Dictionary in getti.values():
		var fila: Array = g["fila"]
		if fila.is_empty():
			continue
		var seme: float = g["seme"]
		var pp: Array = []      # punto, raggio, eta', istante, taglio
		if g["aperto"] and g.has("bocca"):
			pp.append([g["bocca"][0], g["bocca"][1], 0.0, ora, false])
		for e: Dictionary in fila:
			var et: float = e["t"]
			var sp := (e["v"] as Vector3).length()
			var r := float(e["r"]) * clampf(sqrt(3.0 / maxf(sp, 3.0)), 0.62, 1.0)
			r *= 1.0 + minf(et * 0.7, 0.45) * sin(float(e["s"]) * 31.0 + seme * 50.0)
			pp.append([e["p"], r, et, e["s"], e["taglio"]])
		var prima_l := Vector3.ZERO
		var lati: Array = []
		for i in pp.size():
			var a: Vector3 = pp[maxi(i - 1, 0)][0]
			var b: Vector3 = pp[mini(i + 1, pp.size() - 1)][0]
			var l := (b - a).cross(occhio - (pp[i][0] as Vector3))
			l = l.normalized() if l.length_squared() > 1e-8 else prima_l
			if l.dot(prima_l) < 0.0:
				l = -l
			prima_l = l
			lati.append(l)
		for i in pp.size() - 1:
			if pp[i][4]:
				continue
			var a: Array = pp[i]
			var b: Array = pp[i + 1]
			if (a[0] as Vector3).distance_squared_to(b[0]) > 0.27:      # troppo teso: si e' spezzato
				continue
			var la: Vector3 = lati[i] * float(a[1])
			var lb: Vector3 = lati[i + 1] * float(b[1])
			var ca := Color(clampf(float(a[2]) * 0.95 - 0.06, 0.0, 0.8), 0, 0, 1.0)
			var cb := Color(clampf(float(b[2]) * 0.95 - 0.06, 0.0, 0.8), 0, 0, 1.0)
			_quad(a[0] - la, a[0] + la, b[0] - lb, b[0] + lb, Vector2(-1, a[3]), Vector2(1, a[3]), Vector2(-1, b[3]), Vector2(1, b[3]), ca, cb, Vector2(0, seme))
	for d: Dictionary in gocce:
		var p: Vector3 = d["p"]
		var v: Vector3 = d["v"]
		var r: float = d["r"]
		var l := v.cross(occhio - p)
		if l.length_squared() < 1e-8:
			continue
		l = l.normalized() * r
		var f := v.normalized() * r * (1.0 + minf(v.length() * 0.45, 4.5))
		_quad(p - l - f, p + l - f, p - l + f, p + l + f, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Color.WHITE, Color.WHITE, Vector2(1, 0))
	for c: Dictionary in cerchi:
		var u := float(c["t"]) / float(c["dur"])
		var r := float(c["r"]) * (0.25 + 0.75 * sqrt(u))
		var p: Vector3 = c["p"]
		var col := Color(0, 0, 0, 1.0 - u)
		_quad(p + Vector3(-r, 0, -r), p + Vector3(r, 0, -r), p + Vector3(-r, 0, r), p + Vector3(r, 0, r), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), col, col, Vector2(2, c["seme"]))
	_mesh.clear_surfaces()
	if not _mv.is_empty():
		var m := []
		m.resize(Mesh.ARRAY_MAX)
		m[Mesh.ARRAY_VERTEX] = _mv
		m[Mesh.ARRAY_NORMAL] = _mn
		m[Mesh.ARRAY_COLOR] = _mc
		m[Mesh.ARRAY_TEX_UV] = _mu
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
		_mesh.surface_set_material(_mesh.get_surface_count() - 1, _masse)
	if not _v.is_empty():
		var m := []
		m.resize(Mesh.ARRAY_MAX)
		m[Mesh.ARRAY_VERTEX] = _v
		m[Mesh.ARRAY_TEX_UV] = _uv
		m[Mesh.ARRAY_TEX_UV2] = _uv2
		m[Mesh.ARRAY_COLOR] = _c
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
		_mesh.surface_set_material(_mesh.get_surface_count() - 1, _nastri)
	_v.clear()
	_uv.clear()
	_uv2.clear()
	_c.clear()
	_mv.clear()
	_mn.clear()
	_mc.clear()
	_mu.clear()


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, c1: Color, c2: Color, k: Vector2) -> void:
	_v.append_array(PackedVector3Array([a, b, d, a, d, c]))
	_uv.append_array(PackedVector2Array([ua, ub, ud, ua, ud, uc]))
	_uv2.append_array(PackedVector2Array([k, k, k, k, k, k]))
	_c.append_array(PackedColorArray([c1, c1, c2, c1, c2, c2]))
