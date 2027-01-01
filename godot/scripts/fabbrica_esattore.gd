extends "res://scripts/fabbrica_inquieta.gd"
## L'ESATTORE, la proposta per il Debito: un ometto curvo che tiene il conto. Cinque corpi (esattore_1 .. esattore_5), uno
## per ogni taglia. A ogni taglia si attacca addosso un pezzo pignorato, e con quello un attacco (gruppi "Pezzo_*", che
## esattore.gd fa volare dentro e fuori): 2 la porta sul braccio, 3 la campana sulla schiena, 4 due braccia di legno con le
## lapidi, 5 le ruote del carro, la stufa nella pancia e il tetto di una casa. Ha due monete sugli
## occhi, come i morti, e al posto della bocca la fessura di una cassetta. Lo costruisce esattore_costruisci.gd.

const TINTE_SUE := {
	"panno": "33352f", "panno_s": "10110f", "panno2": "24231f", "panno2_s": "0b0a09", "cera": "b3a690", "cera_s": "4a4036",
	"foglio": "b9a98a", "foglio_s": "5b4f3c", "moneta": "9c7c34", "moneta_s": "3c2c10", "tegola": "5c2a26", "tegola_s": "210d0c",
	"legno2": "54402e", "legno2_s": "1e150e", "bronzo": "6b5a34", "bronzo_s": "251d0f", "lapide": "6a6a68", "lapide_s": "27272a",
}


func col_of(k: String) -> String:
	return str(TINTE_SUE[k]) if TINTE_SUE.has(k) else super.col_of(k)


func has_col(k: String) -> bool:
	return TINTE_SUE.has(k) or super.has_col(k)


func _mosse_esattore(lib: AnimationLibrary, p: Dictionary = {}) -> void:
	_mosse_umano(lib, p)
	var n := int(p.get("taglia", 1))
	var co := at("Corpo")
	var bd := gpath("Braccio_dx") + ":rotation"
	var bs := gpath("Braccio_sx") + ":rotation"
	var te := gpath("Testa") + ":rotation"
	# il timbro: lo alza, resta su un attimo (piu' lungo piu' e' grosso), e giu'
	var su := 0.32 + 0.09 * n
	var giu := su + 0.11
	var fine := giu + 0.5 + 0.06 * n
	lib.remove_animation("attacco")
	var att: Array = [
		[bd, [[0.0, Vector3.ZERO], [su * 0.7, Vector3(-2.5, 0.2, 0.25)], [su, Vector3(-2.65, 0.2, 0.25)], [giu, Vector3(-0.35, -0.1, -0.1)], [giu + 0.25, Vector3(-0.35, -0.1, -0.1)], [fine, Vector3.ZERO]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [su, Vector3(-0.22, 0.25, 0)], [giu, Vector3(0.42, -0.2, 0)], [giu + 0.25, Vector3(0.4, -0.2, 0)], [fine, Vector3.ZERO]]],
		[te, [[0.0, Vector3.ZERO], [su, Vector3(0.1, -0.2, 0.15)], [giu, Vector3(-0.25, 0.1, -0.1)], [fine, Vector3.ZERO]]]]
	att.append_array(_ferme_gambe(fine, 0.0, co, false))
	anim(lib, "attacco", fine, false, att)
	# cade in ginocchio sul registro, scrive in fretta, aspetta
	var gi := co + Vector3(0, -0.27, -0.05)
	var scr: Array = [[0.0, Vector3.ZERO], [0.35, Vector3(-0.3, 0.5, 0.0)]]
	for i in 14:
		scr.append([0.55 + i * 0.14, Vector3(-0.3 + 0.12 * (i % 2), 0.45 + 0.16 * (i % 3), 0.06 * (i % 2))])
	scr.append([3.2, Vector3(-0.3, 0.5, 0.0)])
	var cad: Array = [["Corpo:position", [[0.0, co], [0.18, co + Vector3(0, 0.03, -0.06)], [0.4, gi], [0.5, gi + Vector3(0, 0.03, 0)], [0.6, gi], [3.2, gi]]],
		["Corpo:rotation", [[0.0, Vector3.ZERO], [0.16, Vector3(-0.3, 0, 0.1)], [0.42, Vector3(-0.06, 0, 0)], [1.8, Vector3(-0.1, 0, 0.03)], [3.2, Vector3(-0.06, 0, 0)]]],
		[te, [[0.0, Vector3.ZERO], [0.4, Vector3(0.3, 0, 0.1)], [1.2, Vector3(0.22, -0.2, 0.0)], [1.9, Vector3(0.3, 0.15, 0.1)], [2.5, Vector3(-0.45, 0, 0.2)], [3.2, Vector3(-0.45, 0, 0.2)]]],
		[bd, scr], [bs, [[0.0, Vector3.ZERO], [0.4, Vector3(-0.1, -0.4, 0)], [3.2, Vector3(-0.1, -0.4, 0)]]]]
	for l: String in ["sx", "dx"]:
		cad.append(["Gamba_%s:rotation" % l, [[0.0, Vector3.ZERO], [0.4, Vector3(-0.75, 0, 0)], [3.2, Vector3(-0.75, 0, 0)]]])
		cad.append(["Gamba_%s:position" % l, [[0.0, at("Gamba_" + l)], [0.4, at("Gamba_" + l) + Vector3(0, -0.24, -0.05)], [3.2, at("Gamba_" + l) + Vector3(0, -0.24, -0.05)]]])
		cad.append([gpath("Stinco_" + l) + ":rotation", [[0.0, Vector3.ZERO], [0.4, Vector3(2.0, 0, 0)], [3.2, Vector3(2.0, 0, 0)]]])
	anim(lib, "attacco_crolla", 3.2, false, cad)
	# --- le mosse dei pezzi
	if n >= 3:      # dondola e suona: la campana batte a 0,75 (e a 1,25 con le ruote)
		var ba := gpath("Batte") + ":rotation"
		anim(lib, "attacco_campana", 2.0, false, [[ba, [[0.0, Vector3.ZERO], [0.4, Vector3(0.75, 0, 0)], [0.75, Vector3(-0.9, 0, 0)], [1.25, Vector3(0.85, 0, 0)], [1.6, Vector3(-0.4, 0, 0)], [2.0, Vector3.ZERO]]],
			["Corpo:rotation", [[0.0, Vector3.ZERO], [0.4, Vector3(-0.3, 0, 0.08)], [0.75, Vector3(0.38, 0, -0.06)], [1.25, Vector3(0.1, 0, 0.05)], [2.0, Vector3.ZERO]]],
			[te, [[0.0, Vector3.ZERO], [0.75, Vector3(-0.4, 0.2, 0.2)], [2.0, Vector3.ZERO]]]])
	if n >= 4:      # le due braccia di legno: su, indietro e via (le lapidi partono a 0,7)
		var la: Array = [["Corpo:rotation", [[0.0, Vector3.ZERO], [0.55, Vector3(-0.3, 0, 0)], [0.72, Vector3(0.3, 0, 0)], [1.6, Vector3.ZERO]]]]
		for l: String in ["sx", "dx"]:
			var s := -1.0 if l == "sx" else 1.0
			la.append([gpath("Pezzo_braccio_" + l) + ":rotation", [[0.0, Vector3.ZERO], [0.55, Vector3(-1.5, 0.2 * s, 0.5 * s)], [0.72, Vector3(0.7, 0, -0.1 * s)], [1.0, Vector3(0.5, 0, 0)], [1.6, Vector3.ZERO]]])
			var gp := gpath("Pezzo_braccio_" + l) + ":rotation"
			for q: Array in [["fermo", 0.07], ["cammina", 0.16]]:      # e non stanno mai ferme
				var a := lib.get_animation(q[0])
				var ti := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(ti, NodePath("Verso/" + gp))
				a.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
				for k in 5:
					a.track_insert_key(ti, a.length * k / 4.0, Vector3(float(q[1]) * sin(k * PI * 0.5 + s), 0, float(q[1]) * cos(k * PI * 0.5) * s))
		anim(lib, "attacco_lancia", 1.6, false, la)
	if n >= 5:      # la carica: si rannicchia dietro la porta, poi le ruote girano
		var cr: Array = [["Corpo:rotation", [[0.0, Vector3.ZERO], [0.5, Vector3(-0.25, 0, 0)], [0.75, Vector3(0.5, 0, 0)], [1.9, Vector3(0.5, 0, 0)], [2.2, Vector3.ZERO]]]]
		for l: String in ["sx", "dx"]:
			cr.append(["Pezzo_ruota_%s:rotation" % l, [[0.0, Vector3.ZERO], [0.5, Vector3(-0.6, 0, 0)], [1.9, Vector3(14.0, 0, 0)], [2.2, Vector3(14.4, 0, 0)]]])
		anim(lib, "attacco_carica", 2.2, false, cr)


func _esattore(p: Dictionary) -> void:
	rng.seed = 77
	_umano(p)
	var n := int(p.get("taglia", 1))
	var w := float(forma["w"])
	# --- la testa: due monete sugli occhi e la fessura
	var collo: Vector3 = groups["Testa"][1]
	var hr := 0.15
	var hc := collo + Vector3(0, 0.15, 0.03)
	cur = "Testa"
	for s: float in [-1.0, 1.0]:
		var oc := hc + Vector3(0.058 * s, 0.026 - 0.008 * s, hr * 0.94)
		var gi := Vector3(PI * 0.5 - 0.08, 0.0, -0.30 * s)
		P_(ball(0.056, 9, 5), "nero", oc - Vector3(0, 0, 0.022), Vector3.ZERO, Vector3(1, 1.05, 0.5))
		P_(_moneta(0.043 if s < 0 else 0.038, 0.011), "moneta", oc + Vector3(0, 0, 0.012), gi)
		P_(ball(0.0085, 6, 4), "occhi", oc + Vector3(0.004 * s, 0.002, 0.024), Vector3.ZERO, Vector3(1.9, 0.55, 0.5))
	var bo := hc + Vector3(0.004, -hr * 0.62, hr * 0.84)
	P_(ball(0.07, 10, 6), "metallo", bo, Vector3(0.18, 0, 0.05), Vector3(1.06, 0.62, 0.34))
	P_(ball(0.045, 8, 4), "nero", bo + Vector3(0, -0.002, 0.019), Vector3(0.18, 0, 0.05), Vector3(1.05, 0.2, 0.3))
	for s: float in [-1.0, 1.0]:
		P_(ball(0.009, 6, 4), "metallo", bo + Vector3(0.06 * s, 0.003 * s, 0.017))
		for i in 3:      # i capelli che gli restano, unti
			var z := -0.02 - i * 0.045
			P_(_tubo([hc + Vector3(hr * 0.8 * s, hr * 0.5, z), hc + Vector3(hr * 1.03 * s, 0.0, z - 0.01), hc + Vector3(hr * (1.0 + 0.1 * (i % 2)) * s, -hr * (1.1 + 0.25 * (i % 2)), z + 0.01)], [0.01, 0.022, 0.002], Vector3.BACK, 6, Vector2(1, 0.5)), "panno2")
	_candela(Transform3D(Basis.from_euler(Vector3(0.12, 0, -0.14)), hc + Vector3(0.01, hr * 1.0, -0.02)), 0.03, 0.12)      # una candela piantata sul cranio: nel buio e' la prima cosa che si vede
	# la testa resta quella dell'ometto: si rimpicciolisce rispetto al corpo che cresce
	var k := float(p.get("capoccia", 1.0))
	for q: Array in parts:
		if _dentro(str(q[5]), "Testa"):
			_cuoci(q, func(m: Vector3) -> Vector3: return collo + Vector3(0, 0.02, 0) * (1.0 - k) + (m - collo) * k)
	# --- la giubba: falde lunghe aperte davanti, troppo grandi per lui
	cur = "Corpo"
	_falde(w, n)
	# colletto alto e liso
	P_(_drappo_([[collo.y - 0.075, 0.125 * w, collo.z - 0.02], [collo.y - 0.02, 0.115 * w, collo.z - 0.015], [collo.y + 0.05, 0.13 * w, collo.z - 0.035]], 18, 0.04), "panno2")
	# --- il timbro: un maglio di bronzo con la ceralacca secca sulla faccia che batte
	for q: Array in parts.duplicate():
		if str(q[5]) == "Arma" and q[0] is BoxMesh:
			var b := Basis.from_euler(q[3])
			parts.erase(q)
			cur = "Arma"
			P_(_tubo([Vector3(-0.17, 0, 0), Vector3(-0.15, 0, 0), Vector3(-0.07, 0, 0), Vector3(0.06, 0, 0), Vector3(0.1, 0, 0), Vector3(0.17, 0, 0), Vector3(0.18, 0, 0)], [0.05, 0.065, 0.07, 0.075, 0.13, 0.14, 0.13], Vector3.UP, 12, Vector2.ONE), "bronzo", q[2], q[3])
			P_(_tubo([Vector3(0.178, 0, 0), Vector3(0.19, 0, 0), Vector3(0.2, 0, 0)], [0.125, 0.12, 0.09], Vector3.UP, 9, Vector2.ONE), "rosso", q[2], q[3])
			P_(_tubo([Vector3(0.15, -0.09, 0.03), Vector3(0.17, -0.17, 0.04), Vector3(0.165, -0.24, 0.04)], [0.03, 0.022, 0.004], Vector3.BACK, 6, Vector2.ONE), "rosso", q[2], q[3])
			P_(box(Vector3(0.012, 0.13, 0.025)), "rosso_s", (q[2] as Vector3) + b * Vector3(0.2, 0, 0), q[3])
	cur = "Corpo"
	# --- la schiena: il sacco e i registri, poi i pezzi
	grp("Carico", "Corpo", collo + Vector3(0, -0.3, -0.16))
	_carico(collo, w, n)
	for i in [0, 0, 1, 2, 3, 4][n]:
		var a := lerpf(-1.9, 1.9, (i + 0.5) / float([1, 1, 1, 2, 3, 4][n]))
		cur = "Corpo"
		_candela(Transform3D(Basis.IDENTITY, Vector3(sin(a) * 0.15 * w, collo.y - 0.05, collo.z - 0.08 - cos(a) * 0.05)), 0.02 + 0.004 * (i % 3), 0.07 + 0.03 * ((i * 2) % 3))
	_pezzi(collo, w, n)
	# --- il conto: una striscia che esce dal registro e gli si trascina dietro, sempre piu' lunga
	grp("Conto", "", Vector3(-0.2 * w, 0.0, 0.1))
	var lunga := [0.0, 0.35, 0.8, 1.3, 1.9, 2.6][n] as float
	var la := 0.075 + 0.012 * n
	var x := -0.27 * w
	var via: Array = [Vector3(x + 0.02, 0.66, 0.24), Vector3(x - 0.03, 0.5, 0.3), Vector3(x - 0.05, 0.25, 0.27), Vector3(x - 0.05, 0.06, 0.18), Vector3(x - 0.05, 0.02, 0.0)]
	var passi := 4 + 4 * n
	for i in range(1, passi + 1):
		var u := float(i) / passi
		via.append(Vector3(x - 0.05 + sin(u * lunga * 4.2) * 0.13 * minf(u * 3.0, 1.0), 0.02 + 0.035 * maxf(0.0, sin(u * lunga * 11.0)), -lunga * u))
	_nastro(via, la, "foglio")
	for i in range(1, via.size() - 1):      # le righe del conto
		var a: Vector3 = via[i]
		var b: Vector3 = via[i + 1]
		for z in 3:
			var c := a.lerp(b, (z + 0.5) / 3.0)
			var d := (b - a).normalized()
			var nn := d.cross(Vector3.RIGHT).normalized()
			if nn.y < 0.0 or (absf(nn.y) < 0.4 and nn.z < 0.0):
				nn = -nn
			var largo := la * (0.5 + 0.35 * ((i * 5 + z * 3) % 3) / 2.0)
			_nastro([c + nn * 0.006 - d * 0.005, c + nn * 0.006 + d * 0.005], largo, "nero")
	if n >= 3:      # il conto non ci sta piu' nel registro: gli esce dalla giubba
		for i in 2 * n - 3:
			var a := lerpf(-1.0, 1.0, float(i) / maxf(2 * n - 4, 1.0))
			var su := Vector3(sin(a * 1.3) * 0.17 * w, 0.84 - 0.05 * (i % 3), cos(a * 1.3) * 0.16 * w + 0.07)
			_nastro([su, su + Vector3(0.02 * a, -0.05, 0.05), su + Vector3(0.05 * a, -0.2, 0.06), su + Vector3(0.06 * a, -0.34 - 0.06 * (i % 3), 0.03)], 0.03 + 0.008 * (i % 2), "foglio")


func _candela(x: Transform3D, r: float, alta: float) -> void:
	_su(x, _tubo([Vector3(0, -0.03, 0), Vector3(0, -0.01, 0), Vector3(0.003, 0.02, 0), Vector3(0, alta, 0), Vector3(0, alta + 0.004, 0)], [r * 1.9, r * 1.6, r * 1.05, r, r * 0.6], Vector3.RIGHT, 9, Vector2.ONE), "foglio")
	for i in 3:      # la cera colata
		var d := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * r
		_su(x, _tubo([d + Vector3(0, alta * 0.9, 0), d * 1.15 + Vector3(0, alta * 0.5, 0), d * 1.25 + Vector3(0, alta * (0.1 + 0.15 * i), 0)], [r * 0.2, r * 0.3, r * 0.12], Vector3.UP.cross(d).normalized(), 5, Vector2.ONE), "foglio")
	_su(x, _tubo([Vector3(0, alta, 0), Vector3(0.002, alta + r * 1.1, 0), Vector3(0, alta + r * 2.2, 0), Vector3(0.006, alta + r * 4.2, 0)], [r * 0.25, r * 0.75, r * 0.6, 0.001], Vector3.RIGHT, 8, Vector2.ONE), "fuoco")


func _moneta(r: float, spes: float) -> ArrayMesh:
	return _tubo([Vector3(0, -spes * 0.5, 0), Vector3(0, -spes * 0.4, 0), Vector3(0, spes * 0.4, 0), Vector3(0, spes * 0.5, 0)], [r * 0.9, r, r, r * 0.86], Vector3.RIGHT, 14, Vector2.ONE)


func _drappo_(giri: Array, lati: int, fondo: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rr: Array = []
	for g: Array in giri:
		var r: Array = []
		for k in lati:
			var a := TAU * k / lati
			var q := float(g[1]) * (1.0 + fondo * (1.0 if k % 3 == 0 else -0.5))
			r.append(Vector3(cos(a) * q, float(g[0]), sin(a) * q * 0.95 + float(g[2])))
		rr.append(r)
	_cuci(st, rr, true)
	return st.commit()


func _cuci(st: SurfaceTool, rr: Array, giro: bool) -> void:
	for i in rr.size() - 1:
		var m: int = (rr[i] as Array).size()
		for k in (m if giro else m - 1):
			var k2 := (k + 1) % m
			for v: Vector3 in [rr[i][k], rr[i][k2], rr[i + 1][k2], rr[i][k], rr[i + 1][k2], rr[i + 1][k]]:
				st.add_vertex(v)


## falde della giubba: dal fianco fino quasi a terra, aperte davanti, orlo mangiato
func _falde(w: float, n: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rr: Array = []
	var m := 23
	for i in 6:
		var u := i / 5.0
		var r: Array = []
		for k in m:
			var t := float(k) / (m - 1)
			var a := lerpf(0.42, TAU - 0.42, t)      # 0 = davanti
			var q := lerpf(0.205, 0.31 + 0.02 * n, pow(u, 0.8)) * w * (1.0 + (0.1 * u if k % 3 == 0 else -0.045 * u))
			var y := lerpf(0.66, 0.15, u)
			if i == 5:
				y -= [0.02, -0.05, 0.05, 0.0, -0.09, 0.03, 0.07][k % 7]
			r.append(Vector3(sin(a) * q, y, cos(a) * q * 0.85 - 0.05 * u))
		rr.append(r)
	_cuci(st, rr, false)
	P_(st.commit(), "panno")


func _nastro(pts: Array, largo: float, k: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rr: Array = []
	for p: Vector3 in pts:
		rr.append([p + Vector3(-largo * 0.5, 0, 0), p + Vector3(largo * 0.5, 0, 0)])
	_cuci(st, rr, false)
	P_(st.commit(), k)


## un oggetto sulla schiena: base e punto
func _su(x: Transform3D, m: Mesh, k: String, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
	var t := x * Transform3D(Basis.from_euler(rot).scaled_local(sc), pos)
	P_(m, k, t.origin, t.basis.orthonormalized().get_euler(), t.basis.get_scale())


func _asse(a: Vector3, b: Vector3, r: float) -> ArrayMesh:
	return _tubo([a, a.lerp(b, 0.03), a.lerp(b, 0.97), b], [r * 0.8, r, r, r * 0.8], Vector3.RIGHT if absf((b - a).normalized().x) < 0.8 else Vector3.BACK, 6, Vector2.ONE)


func _carico(c: Vector3, w: float, n: int) -> void:
	# ogni cosa poggia sulla schiena vera: la sua profondita' si misura alla quota dell'oggetto
	var X := func(p: Vector3, r: Vector3, k := 1.0) -> Transform3D:
		var y := c.y - 0.2 + p.y
		return Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * k), Vector3(p.x, y, _dietro(clampf(y, 0.72, c.y - 0.12)) + p.z))
	if n >= 1:      # il sacco
		var g := 0.13 + 0.03 * minf(n, 3)
		var sx: Transform3D = X.call(Vector3(0.04, -0.1, -g * 0.6), Vector3(0.1, 0.3, 0.1))
		_su(sx, ball(g, 11, 8), "tela", Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 1.15, 0.9))
		_su(sx, _tubo([Vector3(0, g * 1.0, 0), Vector3(0, g * 1.22, 0.01), Vector3(0.01, g * 1.5, 0.02)], [g * 0.4, g * 0.2, g * 0.42], Vector3.RIGHT, 9, Vector2.ONE), "tela")
	if n >= 2:
		_libri(X.call(Vector3(0.2 * w, -0.1, -0.1), Vector3(0.25, 0.6, -0.15), 0.9), 3)


## I PEZZI PIGNORATI. Ognuno cambia la sagoma vista dall'alto e porta un attacco
func _pezzi(c: Vector3, w: float, n: int) -> void:
	if n >= 2:      # la porta di qualcuno, sul braccio del registro: ci si ripara dietro
		var go: Vector3 = groups["Avambraccio_sx"][1]
		grp("Pezzo_porta", "Avambraccio_sx", go)
		_porta(Transform3D(Basis.from_euler(Vector3(0.06, -0.3, 0.08)).scaled(Vector3(1.15, 1.05, 1.15)), go + Vector3(-0.1, -0.3, 0.42)))
	if n >= 3:      # la campana del paese, appesa a una forca piantata nella schiena
		var pie := c + Vector3(0, -0.34, -0.2)
		var cima := c + Vector3(0.02, 0.56, -0.3)
		grp("Pezzo_campana", "Corpo", pie)
		for s: float in [-1.0, 1.0]:
			P_(_asse(pie + Vector3(0.1 * s, -0.1, 0), cima + Vector3(0.3 * s, 0.02, 0), 0.032), "legno2")
			P_(_asse(c + Vector3(0.17 * s, 0.12, -0.24), cima + Vector3(0.06 * s, 0.0, 0), 0.02), "legno2")
			P_(_asse(pie + Vector3(0.16 * s, 0.1, 0.02), c + Vector3(0.1 * s, -0.16, 0.14), 0.018), "corda")
		P_(_asse(cima + Vector3(-0.42, 0, 0), cima + Vector3(0.42, 0.03, 0), 0.038), "legno2")
		P_(_asse(cima + Vector3(0, 0.02, 0), cima + Vector3(0, -0.08, 0), 0.03), "metallo")
		grp("Batte", "Pezzo_campana", cima)
		_campana(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.12), cima + Vector3(0, -0.27, 0)))
	if n >= 4:      # due braccia che non sono sue, fatte di gambe di letto: in ogni mano una lapide
		for s: float in [-1.0, 1.0]:
			var l := "sx" if s < 0 else "dx"
			var sp := c + Vector3(0.15 * s * w, -0.14, -0.14)
			var go := c + Vector3(0.66 * s, 0.24 + 0.05 * s, -0.16)
			var po := c + Vector3(0.95 * s, -0.16, 0.2)
			grp("Pezzo_braccio_" + l, "Corpo", sp)
			P_(_tubo([sp, sp.lerp(go, 0.12), sp.lerp(go, 0.3), sp.lerp(go, 0.5), sp.lerp(go, 0.72), go], [0.035, 0.055, 0.03, 0.058, 0.032, 0.045], Vector3.BACK, 9, Vector2.ONE), "legno2")
			P_(ball(0.062, 9, 6), "metallo", go)
			P_(_tubo([go, go.lerp(po, 0.2), go.lerp(po, 0.45), go.lerp(po, 0.7), po], [0.045, 0.028, 0.05, 0.028, 0.036], Vector3.RIGHT, 9, Vector2.ONE), "legno2")
			for i in 4:      # dita di ferro
				var d := Vector3(0.05 * (i - 1.5), 0, 0)
				P_(_tubo([po + d * 0.5, po + d * 1.3 + Vector3(0, -0.06, 0.05), po + d * 1.1 + Vector3(0, -0.15, 0.035)], [0.016, 0.015, 0.004], Vector3.RIGHT, 5, Vector2.ONE), "metallo")
			grp("Lapide_" + l, "Pezzo_braccio_" + l, po)
			_lapide(Transform3D(Basis.from_euler(Vector3(-0.15, 0.25 * s, 0.14 * s)).scaled(Vector3.ONE * 1.05), po + Vector3(0, -0.3, 0.02)))
	if n >= 5:      # il resto della casa: le ruote del carro, la stufa accesa nella pancia, il tetto sopra la campana
		for s: float in [-1.0, 1.0]:
			var q := Vector3(0.46 * s, 0.36, -0.06)
			grp("Pezzo_ruota_" + ("sx" if s < 0 else "dx"), "", q)
			_ruota_carro(Transform3D(Basis(Vector3.UP, PI * 0.5), q), 0.35)
			P_(_asse(q, q + Vector3(-0.3 * s, 0.12, 0), 0.03), "metallo")
		var st := Vector3(0, 0.72, 0.2)
		grp("Pezzo_stufa", "Corpo", st)
		P_(_tubo([st + Vector3(0, -0.2, 0), st + Vector3(0, -0.17, 0), st, st + Vector3(0, 0.15, 0), st + Vector3(0, 0.18, 0)], [0.15, 0.21, 0.225, 0.2, 0.14], Vector3.RIGHT, 10, Vector2(1, 0.8)), "metallo")
		P_(ball(0.11, 10, 5), "nero", st + Vector3(0, -0.01, 0.155), Vector3.ZERO, Vector3(1.05, 0.85, 0.3))
		for i in 5:
			P_(_tubo([st + Vector3(-0.07 + 0.035 * i, -0.08, 0.175), st + Vector3(-0.07 + 0.035 * i, 0.0, 0.19), st + Vector3(-0.065 + 0.033 * i, 0.03 + 0.025 * (i % 2), 0.18)], [0.022, 0.018, 0.001], Vector3.RIGHT, 6, Vector2.ONE), "fuoco")
		for i in 4:
			P_(_asse(st + Vector3(-0.09 + 0.06 * i, -0.1, 0.205), st + Vector3(-0.09 + 0.06 * i, 0.08, 0.205), 0.008), "metallo")
		var te := c + Vector3(0.02, 0.55, -0.3)
		grp("Pezzo_tetto", "Corpo", te)
		for s: float in [-1.0, 1.0]:      # due falde, con le tegole
			for i in 4:
				var u := i / 4.0
				var m := te + Vector3((0.07 + 0.135 * i) * s, 0.36 - 0.115 * i, 0)
				P_(_lastra(0.17, 0.035, 0.56 + 0.03 * (i % 2), 0.006), "tegola", m, Vector3(0, 0.03 * (i - 1), -0.72 * s))
			P_(_asse(te + Vector3(0.46 * s, -0.04, 0.26), te + Vector3(0, 0.4, 0.26), 0.025), "legno2")
		P_(_asse(te + Vector3(0, 0.42, -0.3), te + Vector3(0, 0.42, 0.3), 0.03), "legno2")
		P_(_lastra(0.14, 0.34, 0.14, 0.01), "lapide", te + Vector3(0.25, 0.34, -0.18))      # il comignolo


## la schiena (z piu' indietro) a una certa quota, sui pezzi gia' piegati
func _dietro(y: float) -> float:
	var z := 0.4
	for q: Array in parts:
		if q[5] != "Corpo" or q[1] != "panno":
			continue
		for v: Vector3 in (q[0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(v.y - y) < 0.09 and absf(v.x) < 0.14:
				z = minf(z, v.z)
	return z


## le funi che tengono il carico passano sulle spalle e si incrociano sul petto: stanno sul busto prima che si pieghi
func _vesti(p: Dictionary) -> void:
	super._vesti(p)
	var rot := Vector3.ZERO
	for q: Array in parts:
		if q[0] == busto["mesh"]:
			rot = q[3]
	cur = "Corpo"
	var n := int(p.get("taglia", 1))
	for i in mini(n, 4):
		var via: Array = []
		for a: Array in [[0.3, 0.5], [0.5, 2.5], [0.7, 4.8], [0.9, 7.2], [1.07, 9.5], [1.1, 12.0], [1.0, 14.5], [0.75, 17.0], [0.5, 20.0], [0.32, 23.0]]:
			var t := float(a[0]) - 0.08 * (i / 2)
			via.append([t, float(a[1]) if i % 2 == 0 else 12.0 - float(a[1])])
		_striscia(via, 0.38, 0.016 + 0.005 * i, "corda" if i < 2 else "ruggine", rot)


func _sedia(x: Transform3D) -> void:
	for a: Array in [[Vector3(-0.13, 0, 0.13), Vector3(-0.14, 0.24, 0.14)], [Vector3(0.13, 0, 0.13), Vector3(0.14, 0.24, 0.14)], [Vector3(-0.13, 0, -0.13), Vector3(-0.15, 0.6, -0.18)], [Vector3(0.13, 0, -0.13), Vector3(0.15, 0.6, -0.18)], [Vector3(-0.15, 0.56, -0.175), Vector3(0.15, 0.56, -0.175)], [Vector3(-0.145, 0.42, -0.16), Vector3(0.145, 0.42, -0.16)]]:
		_su(x, _asse(a[0], a[1], 0.019), "legno2")
	_su(x, _tubo([Vector3(0, 0.235, 0), Vector3(0, 0.24, 0), Vector3(0, 0.265, 0), Vector3(0, 0.27, 0)], [0.18, 0.2, 0.2, 0.18], Vector3(1, 0, 1).normalized(), 4, Vector2.ONE), "legno2")


func _libri(x: Transform3D, quanti: int) -> void:
	for i in quanti:
		var y := 0.062 * i
		var g := Vector3(0, 0.25 * (i % 2) - 0.1 * i, 0)
		_su(x, _lastra(0.24, 0.05, 0.17, 0.006), ["tegola", "panno2", "marrone"][i % 3], Vector3(0, y, 0), g)
		_su(x, _lastra(0.225, 0.034, 0.175, 0.003), "foglio", Vector3(0.012, y, 0.004), g)


## una tavola con gli spigoli smussati
func _lastra(a: float, h: float, p: float, sm: float) -> ArrayMesh:
	var d := 1.0 / cos(PI / 4.0) * 0.5
	var m := _tubo([Vector3(0, -h * 0.5, 0), Vector3(0, -h * 0.5 + sm, 0), Vector3(0, h * 0.5 - sm, 0), Vector3(0, h * 0.5, 0)], [d - sm / a, d, d, d - sm / a], Vector3(1, 0, 1).normalized(), 4, Vector2.ONE)
	var q: Array = [m, "", Vector3.ZERO, Vector3.ZERO, Vector3(a, 1, p), ""]
	_cuoci(q, func(v: Vector3) -> Vector3: return v)
	return q[0]


func _orologio(x: Transform3D) -> void:
	_su(x, _lastra(0.24, 0.62, 0.15, 0.01), "legno2", Vector3(0, 0.1, 0))
	_su(x, _lastra(0.3, 0.06, 0.2, 0.012), "legno2", Vector3(0, -0.22, 0))
	_su(x, _lastra(0.3, 0.26, 0.19, 0.02), "legno2", Vector3(0, 0.52, 0))
	_su(x, _tubo([Vector3(0, 0.64, 0), Vector3(0, 0.7, 0), Vector3(0, 0.78, 0)], [0.17, 0.12, 0.02], Vector3(1, 0, 1).normalized(), 4, Vector2(1, 0.7)), "legno2")
	_su(x, _moneta(0.1, 0.02), "foglio", Vector3(0, 0.52, 0.1), Vector3(PI * 0.5, 0, 0))
	_su(x, _asse(Vector3(0, 0.52, 0.115), Vector3(0.05, 0.57, 0.115), 0.007), "nero")
	_su(x, _asse(Vector3(0, 0.52, 0.115), Vector3(-0.03, 0.45, 0.115), 0.006), "nero")
	_su(x, _lastra(0.14, 0.4, 0.02, 0.004), "nero", Vector3(0, 0.12, 0.07))
	_su(x, _asse(Vector3(0, 0.3, 0.085), Vector3(0.03, 0.02, 0.085), 0.006), "moneta")
	_su(x, _moneta(0.04, 0.012), "moneta", Vector3(0.03, 0.02, 0.09), Vector3(PI * 0.5, 0, 0))


func _cornice(x: Transform3D) -> void:
	for a: Array in [[Vector3(-0.17, -0.2, 0), Vector3(0.17, -0.2, 0)], [Vector3(-0.17, 0.22, 0), Vector3(0.17, 0.22, 0)], [Vector3(-0.17, -0.2, 0), Vector3(-0.17, 0.22, 0)], [Vector3(0.17, -0.2, 0), Vector3(0.17, 0.22, 0)]]:
		_su(x, _asse(a[0], a[1], 0.028), "moneta")
	_su(x, _lastra(0.33, 0.42, 0.015, 0.002), "panno2", Vector3(0, 0.01, 0))
	_su(x, ball(0.06, 9, 6), "cera", Vector3(0, 0.07, 0.012), Vector3.ZERO, Vector3(0.9, 1.15, 0.25))      # un ritratto di qualcuno


func _porta(x: Transform3D) -> void:
	for i in 4:
		_su(x, _lastra(0.115, 0.96 - 0.03 * (i % 2), 0.045, 0.006), "legno2", Vector3(-0.18 + 0.12 * i, 0.14, 0))
	for y: float in [-0.18, 0.44]:
		_su(x, _lastra(0.5, 0.06, 0.075, 0.006), "metallo", Vector3(0, y, 0))
	_su(x, ball(0.03, 8, 5), "metallo", Vector3(0.17, 0.1, 0.045))


func _culla(x: Transform3D) -> void:
	_su(x, _tubo([Vector3(0, -0.07, 0), Vector3(0, -0.06, 0), Vector3(0, 0.1, 0)], [0.1, 0.14, 0.19], Vector3(1, 0, 1).normalized(), 4, Vector2(1.35, 0.9)), "legno2")
	_su(x, ball(0.13, 9, 5), "foglio", Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.25, 0.35, 0.85))
	for s: float in [-1.0, 1.0]:
		_su(x, _tubo([Vector3(0.16 * s, -0.06, -0.17), Vector3(0.16 * s, -0.12, -0.08), Vector3(0.16 * s, -0.135, 0), Vector3(0.16 * s, -0.12, 0.08), Vector3(0.16 * s, -0.06, 0.17)], [0.014, 0.016, 0.016, 0.016, 0.014], Vector3.RIGHT, 6, Vector2.ONE), "legno2")


func _ruota_carro(x: Transform3D, r: float) -> void:
	var pts: Array = []
	var rr: Array = []
	for i in 21:
		var a := TAU * i / 20.0
		pts.append(Vector3(cos(a) * r, sin(a) * r, 0))
		rr.append(0.022)
	_su(x, _tubo(pts, rr, Vector3.BACK, 6, Vector2(1.5, 1)), "legno2")
	for i in 8:
		var a := TAU * i / 8.0
		_su(x, _asse(Vector3.ZERO, Vector3(cos(a) * r, sin(a) * r, 0), 0.012), "legno2")
	_su(x, ball(0.045, 8, 5), "metallo")


func _lapide(x: Transform3D) -> void:
	var st: Array = []
	for z: float in [-0.04, 0.04]:
		var r: Array = []
		for i in 14:
			var u := i / 13.0
			var a := PI * (1.0 - clampf((u - 0.2) / 0.6, 0.0, 1.0))
			if u < 0.2:
				r.append(Vector3(-0.17, lerpf(-0.25, 0.2, u / 0.2), z))
			elif u > 0.8:
				r.append(Vector3(0.17, lerpf(0.2, -0.25, (u - 0.8) / 0.2), z))
			else:
				r.append(Vector3(cos(a) * 0.17, 0.2 + sin(a) * 0.15, z))
		st.append(r)
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cuci(t, st, true)
	for r: Array in st:
		for i in range(1, 13):
			for v: Vector3 in [r[0], r[i], r[i + 1]]:
				t.add_vertex(v)
	_su(x, t.commit(), "lapide")
	for i in 3:
		_su(x, _asse(Vector3(-0.09, 0.16 - 0.08 * i, 0.042), Vector3(0.09 - 0.05 * (i % 2), 0.16 - 0.08 * i, 0.042), 0.007), "nero")


func _campana(x: Transform3D) -> void:
	_su(x, _tubo([Vector3(0, -0.19, 0), Vector3(0, -0.17, 0), Vector3(0, -0.05, 0), Vector3(0, 0.08, 0), Vector3(0, 0.16, 0), Vector3(0, 0.19, 0)], [0.21, 0.225, 0.165, 0.14, 0.1, 0.02], Vector3.RIGHT, 16, Vector2.ONE), "bronzo")
	_su(x, ball(0.17, 10, 5), "nero", Vector3(0, -0.185, 0), Vector3.ZERO, Vector3(1, 0.1, 1))
	_su(x, ball(0.05, 8, 5), "metallo", Vector3(0.03, -0.22, 0))
