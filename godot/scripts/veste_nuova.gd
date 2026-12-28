class_name VesteNuova
extends RefCounted
## LA VESTE NUOVA di edifici e oggetti di legno (solo con la grafica nuova): i modelli restano quelli delle scene di sempre,
## cambiano tinte e materiali quando OggettiScene li legge. Ogni asse, palo o doga prende la vena che corre nel suo verso
## (materiale 10) e un legno invecchiato al posto dell'arancio; i pezzi vicini si distinguono poco, niente scacchiere.
## Pareti del granaio: vernice rossa consumata, che in basso lascia il legno. Fornace: mattoni cotti, neri verso la cima.

const TIPI := ["carro", "barile", "cassa", "legnaia", "palo_recinto", "assi_recinto", "forca", "cartello", "panca", "spaventapasseri",
	"pira", "pozzo", "lampione", "tumulo", "mulino", "torre_di_vedetta", "granaio", "fornace", "stalla", "capanna_del_cacciatore", "palafitta"]
const NON_LEGNO := ["Corda", "Sacco", "Fagotto", "Impiccato", "Teschio", "Ossa", "Amuleto", "Fili", "Veste", "Faccia", "Testa", "Manica",
	"Cappello", "Paglia", "Pelle", "Finimenti", "Balla", "Cerchi", "Chiodi", "Buio", "Terra", "Croste", "Cenere", "Brace", "Riva", "Acqua",
	"Copertura", "Tavolato", "Cuspide", "Zolla", "Muschio", "Dita", "Tela"]


## una variante rifatta: i pezzi della scena di sempre con la veste nuova e, se c'e', la copertura al posto del tetto. Lavora
## solo su liste di vertici (gira su piu' thread): la variante di partenza non cambia
static func rifai(tipo: String, di: Dictionary, tetto: Dictionary) -> Dictionary:
	var d := di.duplicate()
	var vv := PackedVector3Array()
	var cc := PackedColorArray()
	var mm := PackedFloat32Array()
	var veste := tipo.to_pascal_case() if tipo in TIPI else ""
	for q: Array in di["pezzi"]:
		if not tetto.is_empty() and TettiFuori.via(tipo, q[0]):
			continue
		if tipo == "lampione" and q[0] == "Fiamma" and not tetto.is_empty():      # la fiamma nuova e' fra i dettagli
			continue
		var p := {"v": (di["v"] as PackedVector3Array).slice(q[1], q[2]), "c": (di["c"] as PackedColorArray).slice(q[1], q[2]),
			"mt": (di["mt"] as PackedFloat32Array).slice(q[1] * 4, q[2] * 4), "veste": veste}
		if veste != "":
			pezzo(q[0], p, 0)
		vv.append_array(p["v"])
		cc.append_array(p["c"])
		mm.append_array(p["mt"])
	if not tetto.is_empty():
		vv.append_array(tetto["v"])
		cc.append_array(tetto["c"])
		mm.append_array(tetto["mt"])
	d["v"] = vv
	d["c"] = cc
	d["mt"] = mm
	return d


static func pezzo(nome: String, d: Dictionary, v0: int) -> void:
	var vv: PackedVector3Array = d["v"]
	var cc: PackedColorArray = d["c"]
	var mm: PackedFloat32Array = d["mt"]
	var n := vv.size()
	if n == v0:
		return
	var tipo := str(d["veste"])
	for i in range(v0, n):      # vetri e fuochi: luce di candela, non giallo acceso
		var f := cc[i]
		if f.a < 0.95 and f.r > f.b * 1.5 and f.g > f.r * 0.45:
			cc[i] = Color(0.86, 0.38, 0.11, maxf(f.a, 0.68)) if not nome.begins_with("Brace") else Color(0.46, 0.13, 0.035, 0.78)
	if tipo == "Granaio" and nome.begins_with("Pareti"):
		_vernice(vv, cc, mm, v0)
	elif tipo == "Fornace" and (nome.begins_with("Camino") or nome.begins_with("Base")):
		_mattoni(vv, cc, mm, v0)
	elif tipo == "Mulino" and (nome.begins_with("Muro") or nome.begins_with("Porta") or nome.begins_with("Macina")):
		_pietra(cc, mm, v0)
		_legno(vv, cc, mm, v0)
	elif nome.begins_with("Balla"):
		_paglia(cc, v0)
	elif nome.begins_with("Canne") and tipo == "Palafitta":
		for i in range(v0, n):      # le canne: verde di palude, non giallo acceso
			var l := _lum(cc[i])
			cc[i] = Color(l * 0.62, l * 0.80, l * 0.42, cc[i].a)
	else:
		for q: String in NON_LEGNO:
			if nome.begins_with(q):
				return
		_legno(vv, cc, mm, v0)
	d["c"] = cc
	d["mt"] = mm


static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


static func _media(cc: PackedColorArray, v0: int) -> float:
	var s := 0.0
	for i in range(v0, cc.size()):
		s += _lum(cc[i])
	return s / maxi(cc.size() - v0, 1)


## il verso del pezzo da un triangolo: il lato lungo dell'asse (l'ipotenusa e' la diagonale, non conta)
static func _verso(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var e := [b - a, c - b, a - c]
	var l := [e[0].length_squared(), e[1].length_squared(), e[2].length_squared()]
	var i := 0 if l[0] >= l[1] and l[0] >= l[2] else (1 if l[1] >= l[2] else 2)
	var j := (i + 1) % 3
	var k := (i + 2) % 3
	return (e[j] if l[j] >= l[k] else e[k]).normalized()


static func _legno(vv: PackedVector3Array, cc: PackedColorArray, mm: PackedFloat32Array, v0: int) -> void:
	var me := _media(cc, v0)
	for t in range(v0, vv.size(), 3):
		var c := cc[t]
		var w := mm[t * 4 + 3]
		var base := 0.0 if w < 15.5 else 16.0
		if c.a < 0.99 or not (w - base == 0.0 or w - base == 3.0) or c.r <= c.g or c.g < c.b or c.r - c.b < c.r * 0.22:
			continue
		var g := Vector3(mm[t * 4], mm[t * 4 + 1], mm[t * 4 + 2])
		if g.length_squared() < 0.01:
			g = _verso(vv[t], vv[t + 1], vv[t + 2])
		for i in range(t, t + 3):
			var l := lerpf(_lum(cc[i]), me, 0.30)
			cc[i] = Color(lerpf(cc[i].r, l * 1.26, 0.78), lerpf(cc[i].g, l * 0.99, 0.78), lerpf(cc[i].b, l * 0.74, 0.78), cc[i].a)
			mm[i * 4] = g.x
			mm[i * 4 + 1] = g.y
			mm[i * 4 + 2] = g.z
			mm[i * 4 + 3] = base + 10.0


static func _vernice(vv: PackedVector3Array, cc: PackedColorArray, mm: PackedFloat32Array, v0: int) -> void:
	var me := _media(cc, v0)
	for t in range(v0, vv.size(), 3):
		var g := _verso(vv[t], vv[t + 1], vv[t + 2])
		for i in range(t, t + 3):
			var l := lerpf(_lum(cc[i]) / me, 1.0, 0.55)
			var resta := smoothstep(0.2, 2.4, vv[i].y) * 0.75      # in basso pioggia e urti hanno portato via la vernice
			var c := Color(0.230, 0.182, 0.142).lerp(Color(0.285, 0.118, 0.090), resta)
			cc[i] = Color(c.r * l, c.g * l, c.b * l, cc[i].a)
			mm[i * 4] = g.x
			mm[i * 4 + 1] = g.y
			mm[i * 4 + 2] = g.z
			mm[i * 4 + 3] = 10.0


static func _mattoni(vv: PackedVector3Array, cc: PackedColorArray, mm: PackedFloat32Array, v0: int) -> void:
	var me := _media(cc, v0)
	for i in range(v0, vv.size()):
		var c := cc[i]
		if c.a < 0.99 or c.r < c.b * 1.6:
			continue
		var l := lerpf(_lum(c) / me, 1.0, 0.5) * lerpf(1.0, 0.50, smoothstep(3.0, 8.0, vv[i].y))      # la fuliggine
		cc[i] = Color(0.182 * l, 0.106 * l, 0.084 * l, c.a)
		mm[i * 4 + 3] = 8.0


static func _pietra(cc: PackedColorArray, mm: PackedFloat32Array, v0: int) -> void:
	var me := _media(cc, v0)
	for i in range(v0, cc.size()):
		if mm[i * 4 + 3] != 6.0 or cc[i].a < 0.99:
			continue
		var l := lerpf(_lum(cc[i]), me, 0.45) * 0.72
		cc[i] = Color(l * 1.04, l, l * 0.97, cc[i].a)
		mm[i * 4 + 3] = 15.0


static func _paglia(cc: PackedColorArray, v0: int) -> void:
	for i in range(v0, cc.size()):
		var l := _lum(cc[i]) * 0.64
		cc[i] = Color(l * 1.20, l, l * 0.56, cc[i].a)
