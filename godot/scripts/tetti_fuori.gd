class_name TettiFuori
extends RefCounted
## LE COPERTURE VERE degli edifici fuori dal villaggio (grafica nuova): i pezzi uno per uno al posto della falda a quadretti.
##   mausoleo: lastroni di pietra lungo la pendenza, coprigiunti fra una fila e l'altra, colmo a blocchi, antefisse in gronda
##   cappella: ardesia minuta a file sfalsate, quasi tutta di una tinta; stalla, granaio, capanna: scandole di legno
## Le scene stanno in scenes/oggetti_nuovi/<tipo>/ e hanno SOLO la copertura (modificabile): il resto e' la scena di sempre,
## a cui OggettiScene.prepara toglie il tetto vecchio. Le costruisce tetti_fuori_costruisci.gd.

const TIPI := ["mausoleo", "cappella", "stalla", "granaio", "capanna_del_cacciatore", "palafitta", "torre_di_vedetta", "mulino"]
## i tetti a cono: centro della gronda, raggio, altezza, dove pende la punta (come in FabbricaEdifici)
const CONI := {
	"palafitta": [Vector3(-0.1, 3.1, -0.1), 2.55, 1.9, Vector3(-0.85, -0.2, 0.3)],
	"torre_di_vedetta": [Vector3(0, 7.2, 0), 1.95, 1.7, Vector3(-0.45, -0.1, 0.2)],
	"mulino": [Vector3(0.33, 5.5, -0.098), 1.98, 2.7, Vector3(0.75, -0.1, -0.35)],
}
const Forme := preload("res://scripts/piazzetta_forme.gd")


## i pezzi del tetto vecchio (il cono del campanile, Tetto2, e' lo stesso ma con le tinte calmate: cuspide())
static func via(tipo: String, nome: String) -> bool:
	if tipo == "carro":
		return nome.begins_with("Sacco")      # al loro posto c'e' la bara (DettagliGotici)
	if tipo == "casa":
		return nome == "Insegna"      # il pannello rosso liscio: DettagliGotici ne appende una vera
	if not tipo in TIPI:
		return false
	if tipo == "mulino" and nome in ["Muro", "Porta", "Finestre"]:      # i muri nuovi li fa DettagliGotici
		return true
	if tipo == "palafitta" and nome in ["Zampe", "Piattaforma", "Pareti", "Porta", "Scaletta"]:
		return true
	return nome == "Tetto" or nome == "Tetto1" or nome == "Tetto2" or nome == "Colmo"


## il cono del campanile: stessa forma, lastre quasi tutte della tinta dell'ardesia
static func cuspide(mi: MeshInstance3D) -> MeshInstance3D:
	var a := mi.mesh.surface_get_arrays(0)
	var cc: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var me := 0.0
	for c in cc:
		me += (c.r + c.g + c.b) / 3.0 / cc.size()
	for i in cc.size():
		var l := clampf(lerpf(1.0, (cc[i].r + cc[i].g + cc[i].b) / 3.0 / me, 0.35), 0.25, 1.3)
		cc[i] = Color(0.118 * l, 0.106 * l, 0.112 * l, cc[i].a)
	a[Mesh.ARRAY_COLOR] = cc
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var out := MeshInstance3D.new()
	out.name = "Cuspide"
	out.mesh = m
	out.transform = mi.transform
	out.material_override = mi.material_override
	return out


static func _v(r: RandomNumberGenerator, c: Color, q: float) -> Color:
	var l := 1.0 + r.randf_range(-q, q)
	return Color(c.r * l, c.g * l, c.b * l)


## la copertura di una scena: {"Copertura": [forme, materiale], ...}
static func costruisci(tipo: String, root: Node3D, seme: int) -> Dictionary:
	if CONI.has(tipo):
		return _cono(tipo, seme)
	var te := root.get_node_or_null("Tetto1") as MeshInstance3D
	if te == null:
		te = root.get_node("Tetto") as MeshInstance3D
	var ab := te.transform * te.get_aabb()
	var co := root.get_node("Colmo") as MeshInstance3D
	var cb := co.transform * co.get_aabb()
	var lungo_x := cb.size.x > cb.size.z
	var ce := ab.get_center()
	var alto := ab.end.y
	var basso := ab.position.y
	var asse := Vector3.RIGHT if lungo_x else Vector3.BACK
	var fuori := Vector3.BACK if lungo_x else Vector3.RIGHT
	var lun := ab.size.x if lungo_x else ab.size.z
	var mezza := (ab.size.z if lungo_x else ab.size.x) * 0.5
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var cop: RefCounted = Forme.new()
	(cop.rn as RandomNumberGenerator).seed = seme + 1
	var sotto: RefCounted = Forme.new()
	(sotto.rn as RandomNumberGenerator).seed = seme + 2
	var colmo := Vector3(ce.x, alto - 0.06, ce.z)
	var cede: float = {"mausoleo": 0.03, "cappella": 0.16}.get(tipo, 0.14)
	for e: float in [-1.0, 1.0]:
		var gronda := Vector3(ce.x, basso, ce.z) + fuori * e * mezza
		var giu := (gronda - colmo).normalized()
		var su := asse.cross(giu)
		if su.y < 0.0:
			su = -su
		var pend := colmo.distance_to(gronda)
		var b := Basis(su.cross(giu), su, giu)
		sotto.t = Transform3D(b, (colmo + gronda) * 0.5 - su * (0.07 + cede))      # il tavolato, scuro
		sotto.cassa(Vector3(lun - 0.10, 0.05, pend - 0.06), Color(0.030, 0.026, 0.026))
		if tipo == "mausoleo":
			_lastroni(cop, r, colmo, b, asse, lun, pend, su, giu)
		else:
			_scandole(cop, r, tipo, colmo, b, asse, lun, pend, su, giu, cede)
	_colmo(cop, r, tipo, colmo, asse, lun, cede)
	return {"Copertura": [cop, 15.0 if tipo == "mausoleo" else 8.0 if tipo == "cappella" else 9.0], "Tavolato": [sotto, 9.0]}


static func _lastroni(f: RefCounted, r: RandomNumberGenerator, colmo: Vector3, b: Basis, asse: Vector3, lun: float, pend: float, su: Vector3, giu: Vector3) -> void:
	const PIETRA := Color(0.122, 0.124, 0.134)
	var nc := roundi(lun / 0.98)
	var file := 3
	var lar := lun / nc
	for k in nc:
		var x := -lun * 0.5 + (k + 0.5) * lar
		for q in range(file - 1, -1, -1):      # ognuna sormonta quella sotto
			var lu := pend / file
			var rotta := r.randf() < 0.10
			var s := (0.62 if rotta else 1.0) * (lu + 0.14)
			f.t = Transform3D(b * Basis(Vector3.RIGHT, -0.055) * Basis(Vector3.UP, r.randf_range(-0.012, 0.012)), colmo + asse * x + giu * (q * lu + s * 0.5) + su * (0.045 + r.randf_range(-0.012, 0.012)))
			f.cassa(Vector3(lar * 0.985, 0.10, s), _v(r, PIETRA, 0.10), 0.035, 0.012, Vector3.BACK)
	for k in nc + 1:      # i coprigiunti: cordoni a due falde dal colmo alla gronda, con l'antefissa in fondo
		var x := clampf(-lun * 0.5 + k * lar, -lun * 0.5 + 0.09, lun * 0.5 - 0.09)
		for q in 3:
			if r.randf() < 0.06:
				continue
			var lu := pend / 3.0
			f.t = Transform3D(b * Basis(Vector3.UP, r.randf_range(-0.012, 0.012)), colmo + asse * x + giu * ((q + 0.5) * lu) + su * 0.125)
			f.prisma(PackedVector2Array([Vector2(-0.13, -lu * 0.495), Vector2(0.13, -lu * 0.495), Vector2(0.13, lu * 0.495), Vector2(-0.13, lu * 0.495)]), -0.05, 0.13, 0.08, _v(r, PIETRA * 1.30, 0.07), Vector3.BACK)
		f.t = Transform3D(b, colmo + asse * x + giu * (pend + 0.01) + su * 0.15)
		f.cassa(Vector3(0.32, 0.36, 0.10), _v(r, PIETRA * 1.45, 0.06), 0.04, 0.01)


static func _scandole(f: RefCounted, r: RandomNumberGenerator, tipo: String, colmo: Vector3, b: Basis, asse: Vector3, lun: float, pend: float, su: Vector3, giu: Vector3, cede: float) -> void:
	var ardesia := tipo == "cappella"
	var tinta := Color(0.118, 0.106, 0.112) if ardesia else Color(0.168, 0.130, 0.098)
	var file := roundi(pend / (0.40 if ardesia else 0.58))
	var nc := roundi(lun / (0.40 if ardesia else 0.48))
	var no := FastNoiseLite.new()
	no.seed = r.randi() % 1000
	no.frequency = 0.25
	var lu := pend / file
	for q in range(file - 1, -1, -1):
		for k in nc + (q % 2):
			if r.randf() < 0.0:
				continue
			var x := -lun * 0.5 + (k + 0.5 - 0.5 * (q % 2)) * lun / nc
			var l := lun / nc * r.randf_range(0.93, 0.985)
			if q % 2 == 1 and (k == 0 or k == nc):      # ai bordi le mezze
				l *= 0.5
				x += lun / nc * (0.25 if k == 0 else -0.25)
			var y := (q + 0.5) * lu
			var g := cede * sin((x / lun + 0.5) * PI) * (1.0 - y / pend * 0.7)
			var sto := 0.02 if r.randf() > 0.04 else 0.16
			f.t = Transform3D(b * Basis(Vector3.RIGHT, -0.10) * Basis(Vector3.UP, r.randf_range(-sto, sto)), colmo + asse * x + giu * y + su * (0.05 - g + no.get_noise_2d(x * 4.0, y * 4.0) * 0.05))
			var mu := smoothstep(0.10, 0.45, no.get_noise_2d(x * 2.4 + su.x * 50.0 + 30.0, y * 2.8)) * 0.55
			var c := _v(r, tinta, 0.09 if ardesia else 0.16).lerp(Color(0.088, 0.100, 0.058), mu)
			f.cassa(Vector3(l, 0.045 if ardesia else 0.055, lu * (1.30 if ardesia else 1.35) * r.randf_range(0.96, 1.05)), c, 0.0, 0.010, Vector3.BACK)


static func _colmo(f: RefCounted, r: RandomNumberGenerator, tipo: String, colmo: Vector3, asse: Vector3, lun: float, cede: float) -> void:
	var pietra := tipo == "mausoleo"
	var tinta := Color(0.168, 0.170, 0.180) if pietra else Color(0.105, 0.094, 0.098) if tipo == "cappella" else Color(0.140, 0.108, 0.082)
	var n := roundi(lun / (0.72 if pietra else 0.5))
	for k in n:
		var x := -lun * 0.5 + (k + 0.5) * lun / n
		var y := 0.10 - cede * sin((x / lun + 0.5) * PI)
		f.t = Transform3D(Basis(asse.cross(Vector3.UP).normalized(), Vector3.UP, -asse) * Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), colmo + asse * x + Vector3.UP * y)
		f.cassa(Vector3(0.40 if pietra else 0.34, 0.20 if pietra else 0.11, lun / n * 0.985), _v(r, tinta, 0.08), 0.07 if pietra else 0.04, 0.012, Vector3.BACK)


## un tetto a cono fatto a pezzi: ciuffi di paglia (palafitta) o scandole (torre, mulino), a giri che si sormontano
static func _cono(tipo: String, seme: int) -> Dictionary:
	var q: Array = CONI[tipo]
	var ce: Vector3 = q[0]
	var rr: float = q[1]
	var h: float = q[2]
	var punta: Vector3 = q[3]
	var paglia := tipo == "palafitta"
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var f: RefCounted = Forme.new()
	(f.rn as RandomNumberGenerator).seed = seme + 1
	var sotto: RefCounted = Forme.new()
	(sotto.rn as RandomNumberGenerator).seed = seme + 2
	var su := func(a: float, w: float) -> Vector3:      # w: 0 in punta, 1 in gronda
		var ra := rr * lerpf(w, pow(w, 1.35), 0.55)
		return ce + Vector3(cos(a) * ra, h * (1.0 - w), sin(a) * ra) + punta * pow(maxf(1.0 - w, 0.0), 2.2)
	for i in 5:      # il fondo scuro
		for s in 12:
			var a0 := TAU * s / 12.0
			var a1 := TAU * (s + 1) / 12.0
			var giu := Vector3(0, 0.10, 0)
			sotto.faccia(PackedVector3Array([su.call(a0, i / 5.0) - giu, su.call(a1, i / 5.0) - giu, su.call(a1, (i + 1) / 5.0) - giu, su.call(a0, (i + 1) / 5.0) - giu]), ce - Vector3(0, 0.5, 0), Vector3.RIGHT, Color(0.032, 0.027, 0.024))
	var tinta := Color(0.176, 0.150, 0.096) if paglia else Color(0.158, 0.120, 0.090) if tipo == "torre_di_vedetta" else Color(0.142, 0.102, 0.084)
	var giri := 6 if paglia else 5 if tipo == "torre_di_vedetta" else 8
	for j in range(giri - 1, -1, -1):
		var w1 := float(j + 1) / giri
		var w0 := maxf((j - (0.55 if paglia else 0.32)) / giri, 0.015)
		var n := maxi(6, roundi(rr * TAU * w1 / (0.34 if paglia else 0.40)))
		for i in n:
			if r.randf() < 0.0 and j > 0:
				continue
			var a := TAU * (i + 0.5 * (j % 2) + r.randf_range(-0.06, 0.06)) / n
			var ww := w1 + r.randf_range(-0.10, 0.22 if paglia else 0.08) / giri
			var alto: Vector3 = su.call(a, w0)
			var basso: Vector3 = su.call(a, ww)
			var giu := (basso - alto).normalized()
			var lato := Vector3(-sin(a), 0, cos(a))
			var nor := giu.cross(lato).normalized()
			if nor.y < 0.0:
				nor = -nor
			lato = nor.cross(giu)
			var lu := alto.distance_to(basso)
			var l1 := rr * TAU * lerpf(w1, pow(w1, 1.35), 0.55) / n * (1.20 if paglia else 0.96)
			var l0 := l1 * clampf(w0 / w1, 0.25, 1.0)
			f.t = Transform3D(Basis(lato, nor, giu) * Basis(Vector3.RIGHT, -0.11) * Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), (alto + basso) * 0.5 + nor * (0.05 + r.randf_range(0.0, 0.025)))
			var c := _v(r, tinta, 0.13).lerp(Color(0.092, 0.104, 0.058), smoothstep(0.72, 1.0, r.randf()) * 0.6)
			var p := PackedVector2Array([Vector2(-l0 * 0.5, -lu * 0.5), Vector2(l0 * 0.5, -lu * 0.5), Vector2(l1 * 0.5, lu * 0.5), Vector2(-l1 * 0.5, lu * 0.5)])
			if paglia:      # il ciuffo finisce sfrangiato
				p = PackedVector2Array([p[0], p[1], Vector2(l1 * 0.5, lu * r.randf_range(0.36, 0.46)), Vector2(l1 * 0.20, lu * r.randf_range(0.46, 0.56)), Vector2(-l1 * 0.12, lu * r.randf_range(0.40, 0.48)), Vector2(-l1 * 0.34, lu * r.randf_range(0.47, 0.56)), Vector2(-l1 * 0.5, lu * 0.38)])
			f.prisma(p, -0.035 if paglia else -0.025, 0.035 if paglia else 0.025, 0.02 if paglia else 0.008, c, Vector3.BACK)
	var cima: Vector3 = su.call(0.0, 0.0)
	f.t = Transform3D.IDENTITY
	f.palo(cima - Vector3(punta.x, 0, punta.z) * 0.18 - Vector3(0, 0.22, 0), cima + Vector3(0, 0.22, 0) + punta * 0.10, 0.17 if paglia else 0.12, 0.05, 6, Color(tinta.r * 0.7, tinta.g * 0.7, tinta.b * 0.7))
	return {"Copertura": [f, 9.0], "Tavolato": [sotto, 9.0]}
