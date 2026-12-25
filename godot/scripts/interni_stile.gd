@tool
class_name InterniStile
extends RefCounted
## L'ASPETTO DI OGNI INTERNO (25 dic). Ogni area decide nei metadati della radice della sua scena (scenes/aree/, si cambiano
## in Godot):
##   look_pavimento  tombali marmo basalto terra roccia ghiaccio conci nero piastrelle assi cotto pietra
##   look_pavimenti  (facoltativo) un pavimento per stanza, nell'ordine di rooms
##   look_muro       loculi navata basalto radici roccia ghiaccio crollo nero vetro intonaco tronchi tavole mattoni secco
##   look_manto      acqua melma neve foglie cenere muschio polvere (o vuoto)
##   look_muri       (facoltativo) un muro per stanza, come look_pavimenti; look_tinte_muri e look_tinte_pavimenti = un colore
##                   per stanza; look_finestre = le stanze con le finestre sulla notte (muro malora); look_guide = tappeti lunghi
##                   (Rect2i in celle). Li usa Castel Malora (scenes/aree/castello.tscn); pavimenti in piu': scacchi parquet moquette
##   look_torcia     fiaccola cera cristallo fungo gas lanterna candelabro globo
##   look_colore_pavimento, look_colore_muri, look_colore_accento   le tinte
##   look_sostituti  {oggetto del gioco: arredo del kit}: la lampada delle caverne e' un fungo, quella del ghiaccio un cristallo
## Se look_pavimento manca, l'area si disegna come prima (le Celle del Risveglio hanno il loro disegno). Gli arredi stanno in
## InterniPezzi; quali e dove, nel nodo Arredi3D della scena (li ha messi interni_rifai.gd).

const NERO := Color(0.02, 0.018, 0.022)
const FERRO := Color(0.12, 0.115, 0.12)
const LEGNO := Color(0.25, 0.17, 0.11)
const OSSO := Color(0.6, 0.56, 0.46)
const MATERIALI := {"tombali": 6, "marmo": 6, "basalto": 6, "terra": 6, "roccia": 6, "ghiaccio": 7, "conci": 6, "nero": 6,
	"piastrelle": 7, "assi": 3, "cotto": 6, "pietra": 6, "scacchi": 7, "parquet": 3, "moquette": 0}

## manto: [colore a, colore b, bordo, soglia, scala, ai_muri, opaco, grana, moto, vene, luce, lucido]
const MANTI := {
	"acqua": [Color(0.012, 0.045, 0.05), Color(0.035, 0.12, 0.12), Color(0.1, 0.17, 0.14), 0.44, 0.15, -0.22, 0.86, 1.2, 1.0, 1.0, 0.0, 1.0],
	"melma": [Color(0.03, 0.09, 0.02), Color(0.1, 0.2, 0.045), Color(0.03, 0.06, 0.02), 0.58, 0.24, -0.12, 0.92, 1.6, 1.0, 0.4, 0.05, 1.0],
	"neve": [Color(0.42, 0.5, 0.6), Color(0.62, 0.69, 0.76), Color(0.32, 0.41, 0.53), 0.55, 0.3, 0.42, 0.97, 2.0, 0.0, 0.0, 0.0, 0.0],
	"foglie": [Color(0.09, 0.045, 0.018), Color(0.24, 0.11, 0.035), Color(0.07, 0.04, 0.02), 0.52, 0.35, 0.34, 0.92, 11.0, 0.0, 0.0, 0.0, 0.0],
	"cenere": [Color(0.13, 0.12, 0.118), Color(0.2, 0.19, 0.185), Color(0.15, 0.14, 0.135), 0.62, 0.32, 0.38, 0.9, 5.0, 0.0, 0.0, 0.0, 0.0],
	"muschio": [Color(0.035, 0.06, 0.02), Color(0.09, 0.13, 0.04), Color(0.04, 0.06, 0.025), 0.6, 0.4, 0.34, 0.85, 7.0, 0.0, 0.0, 0.0, 0.0],
	"polvere": [Color(0.16, 0.14, 0.12), Color(0.24, 0.215, 0.18), Color(0.13, 0.12, 0.1), 0.6, 0.3, 0.36, 0.55, 4.0, 0.0, 0.0, 0.0, 0.0],
}


static func attivo(look: Dictionary) -> bool:
	return str(look.get("pavimento", "")) != ""


static func h(x: float, y: float, s := 0.0) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453, 1.0)


## rumore morbido 0..1: i toni cambiano a chiazze, non a celle
static func nz(x: float, y: float, s := 0.0) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := smoothstep(0.0, 1.0, x - ix)
	var fy := smoothstep(0.0, 1.0, y - iy)
	return lerpf(lerpf(h(ix, iy, s), h(ix + 1, iy, s), fx), lerpf(h(ix, iy + 1, s), h(ix + 1, iy + 1, s), fx), fy)


static func k(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1), c.a)


# ------------------------------------------------------------------ tutto insieme
## celle: {Vector2i: true} di pavimento; stanza: Callable(cella) -> indice della stanza (-1 = corridoio).
## Ritorna {"manto": mesh e materiale o null, "luci": [[Vector3, energia, colore], ...]}
static func costruisci(look: Dictionary, celle: Dictionary, stanza: Callable, fb: W3DBuilder, wb: W3DBuilder, ob: W3DBuilder) -> Dictionary:
	var luci: Array = []
	for b: W3DBuilder in [fb, wb, ob]:
		b.sat = 1.08
		b.con = 1.05
	var base := str(look["pavimento"])
	var tipi: Array = look.get("pavimenti", [])
	var gruppi := {}
	var grotta := bool(look.get("grotta", false))      # pareti curve di roccia continua: il pavimento passa sotto il bordo
	var stese := celle
	look = look.duplicate()
	look["_calpestabili"] = celle
	if grotta:
		stese = celle.duplicate()
		for c: Vector2i in celle:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					stese[c + Vector2i(dx, dy)] = true
	for c: Vector2i in stese:
		var ri := int(stanza.call(c))
		var tp := str(tipi[ri]) if ri >= 0 and ri < tipi.size() else base
		if ri >= 0 and ri < (look.get("tinte_pavimenti", []) as Array).size():
			tp += "|%d" % ri
		if not gruppi.has(tp):
			gruppi[tp] = {}
		gruppi[tp][c] = true
	for chiave: String in gruppi:
		var tp := chiave.get_slice("|", 0)
		var pc: Color = look.get("colore_pavimento", Color(0.2, 0.19, 0.19))
		if chiave.contains("|"):
			pc = look["tinte_pavimenti"][int(chiave.get_slice("|", 1))]
		elif tp != base:
			pc = {"cotto": Color(0.27, 0.13, 0.085), "assi": Color(0.27, 0.18, 0.11), "pietra": Color(0.2, 0.19, 0.18)}.get(tp, pc)
		fb.mat = int(MATERIALI.get(tp, 6))
		_pavimento(tp, gruppi[chiave], pc, look, fb, ob, luci)
	fb.mat = 0
	if grotta:
		InterniGrotta.pareti(str(look.get("muro", "roccia")), celle, look, wb, ob, luci)
	else:
		_muri(str(look.get("muro", "secco")), celle, look, wb, ob, luci, stanza)
	fb.mat = 0
	for g: Rect2i in look.get("guide", []):      # tappeti lunghi, col bordo
		var ac: Color = look.get("colore_accento", Color(0.6, 0.45, 0.2))
		_q(fb, g.position.x + 0.06, g.position.y + 0.06, g.end.x - 0.06, g.end.y - 0.06, 0.037, k(ac, 0.7))
		_q(fb, g.position.x + 0.16, g.position.y + 0.16, g.end.x - 0.16, g.end.y - 0.16, 0.041, Color(0.2, 0.025, 0.035))
		var lungo := g.size.y > g.size.x
		for i in range(maxi(g.size.x, g.size.y)):
			var cx := g.position.x + (g.size.x * 0.5 if lungo else i + 0.5)
			var cz := g.position.y + (i + 0.5 if lungo else g.size.y * 0.5)
			fb.box(Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(cx, 0.04, cz)), Vector3(0.3, 0.012, 0.3), Color(0.32, 0.06, 0.06), 0.05)
	wb.mat = 0
	ob.mat = 0
	return {"manto": manto(str(look.get("manto", "")), celle, look, stese), "luci": luci}


static func manto(nome: String, celle: Dictionary, look: Dictionary, stese: Dictionary) -> MeshInstance3D:
	if not MANTI.has(nome):
		return null
	var b := W3DBuilder.new()
	for c: Vector2i in stese:
		var v: Array = []
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			v.append(Color(_vicino_muro(celle, c + q), 0, 0, 1))
		var p0 := Vector3(c.x, 0.044, c.y)
		b.tri3(p0, p0 + Vector3(1, 0, 0), p0 + Vector3(1, 0, 1), v[0], v[1], v[2])
		b.tri3(p0, p0 + Vector3(1, 0, 1), p0 + Vector3(0, 0, 1), v[0], v[2], v[3])
	var m: Array = MANTI[nome]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/interni_manto.gdshader")
	for i in 3:
		var c: Color = m[i]
		sm.set_shader_parameter(["colore_a", "colore_b", "bordo"][i], Vector3(c.r, c.g, c.b))
	var nomi := ["soglia", "scala", "ai_muri", "opaco", "grana", "moto", "vene", "luce", "lucido"]
	for i in nomi.size():
		sm.set_shader_parameter(nomi[i], float(m[3 + i]))
	sm.set_shader_parameter("soglia", float(m[3]) - float(look.get("manto_quanto", 0.0)))
	var mi := MeshInstance3D.new()
	mi.name = "Manto"
	mi.mesh = b.mesh()
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 0 lontano dai muri .. 1 contro il muro, per il vertice v
static func _vicino_muro(celle: Dictionary, v: Vector2i) -> float:
	var best := 3.0
	for dy in range(-3, 3):
		for dx in range(-3, 3):
			if not celle.has(v + Vector2i(dx, dy)):
				var ex := maxf(0.0, float(dx) if dx >= 0 else float(-dx - 1))
				var ey := maxf(0.0, float(dy) if dy >= 0 else float(-dy - 1))
				best = minf(best, sqrt(ex * ex + ey * ey))
	return 1.0 - best / 3.0


# ------------------------------------------------------------------ pavimenti
static func _pavimento(tp: String, celle: Dictionary, col: Color, look: Dictionary, fb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var acc: Color = look.get("colore_accento", Color(0.6, 0.45, 0.2))
	match tp:
		"tombali":      # lastre lunghe, qualcuna e' il coperchio di una tomba: croce e righe incise
			_lastre(fb, celle, 2.0, 1.0, 0.5, 0.035, col, 0.26)
			for c: Vector2i in celle:
				if posmod(c.x + (c.y % 2), 2) == 0 and celle.has(c + Vector2i(1, 0)) and h(c.x, c.y, 41) < 0.1:
					var t := Transform3D(Basis.IDENTITY, Vector3(c.x + 1.0, 0.035, c.y + 0.5))
					ob.mat = 6
					ob.box(t, Vector3(1.8, 0.05, 0.84), k(col, 1.15), 0.06)
					ob.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.3, 0.03, 0)), Vector3(0.9, 0.012, 0.07), k(col, 0.35), 0.0)
					ob.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.03, 0)), Vector3(0.07, 0.012, 0.42), k(col, 0.35), 0.0)
					for q in 3:
						ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0.42 + q * 0.14, 0.03, 0)), Vector3(0.035, 0.012, 0.5 - q * 0.1), k(col, 0.4), 0.0)
		"marmo":        # lastroni chiari con un tassello scuro negli incroci
			_lastre(fb, celle, 2.0, 2.0, 0.0, 0.025, col, 0.28)
			for c: Vector2i in celle:
				if posmod(c.x, 2) == 0 and posmod(c.y, 2) == 0 and celle.has(c + Vector2i(-1, -1)):
					ob.mat = 6
					ob.box(Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(c.x, 0.025, c.y)), Vector3(0.44, 0.03, 0.44), k(acc, 0.8), 0.15)
		"basalto":
			_esagoni(fb, celle, col, look, luci)
		"terra":
			_morbido(fb, celle, k(col, 0.9), k(col, 1.25), 0.3, 0.05)
			_sassi(ob, celle, k(col, 1.2), 0.07, 0.2)
		"roccia":
			_morbido(fb, celle, k(col, 0.85), k(col, 1.3), 0.35, 0.07)
			_sassi(ob, celle, k(col, 1.15), 0.07, 0.26)
		"ghiaccio":     # lastra continua azzurra, con le fratture chiare
			_morbido(fb, celle, k(col, 0.85), k(col, 1.2), 0.25, 0.02)
			_fratture(fb, celle, k(col, 1.7), 0.07)
		"conci":
			_irregolari(fb, celle, 1.25, 0.32, 0.05, col, 0.26)
		"pietra":
			_irregolari(fb, celle, 0.85, 0.24, 0.045, col, 0.25)
		"nero":         # marmo nero lucido, filo d'oro nei giunti
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(acc, 0.75))
			_lastre(fb, celle, 3.0, 3.0, 0.0, 0.035, col, 0.35, false)
			_fratture(fb, celle, k(col, 1.7), 0.05)
		"piastrelle":
			_lastre(fb, celle, 0.5, 0.5, 0.0, 0.018, col, 0.22)
			for c: Vector2i in celle:
				if h(c.x, c.y, 9) < 0.07:      # piastrelle saltate: sotto c'e' il cemento
					var x := c.x + (0.0 if h(c.x, c.y, 10) < 0.5 else 0.5)
					_q(fb, x, c.y, x + 0.5, c.y + 0.5, 0.026, k(col, 0.3))
		"cotto":
			_lastre(fb, celle, 0.66, 0.33, 0.5, 0.02, col, 0.3)
		"scacchi":      # marmo a scacchi: due toni vicini, cosi' i corpi si leggono
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.4))
				var chiaro := posmod(c.x + c.y, 2) == 0
				_q(fb, c.x + 0.015, c.y + 0.015, c.x + 0.985, c.y + 0.985, 0.016, k(col, (1.22 if chiaro else 0.66) * (0.9 + 0.2 * nz(c.x * 0.35, c.y * 0.35, 5))))
			_fratture(fb, celle, k(col, 0.35), 0.03)
		"parquet":      # doghe corte a correre, a riquadri alternati
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.45))
				var dritto := posmod(c.x + c.y, 2) == 0
				for i in 4:
					var tn := k(col, 0.85 + 0.3 * h(c.x * 4 + i, c.y, 3))
					if dritto:
						_q(fb, c.x + 0.01, c.y + i * 0.25 + 0.01, c.x + 0.99, c.y + i * 0.25 + 0.24, 0.016, tn)
					else:
						_q(fb, c.x + i * 0.25 + 0.01, c.y + 0.01, c.x + i * 0.25 + 0.24, c.y + 0.99, 0.016, tn)
		"moquette":     # tessuto con un disegno piccolo e rado
			_morbido(fb, celle, k(col, 0.92), k(col, 1.1), 0.3, 0.02)
			for c: Vector2i in celle:
				if posmod(c.x, 2) == posmod(c.y, 2):
					var m := Vector2(c.x + 0.5, c.y + 0.5)
					for q in 4:
						var a := TAU * q / 4.0
						var v := m + Vector2.from_angle(a) * 0.2
						fb.quad(Vector3(v.x - 0.07, 0.034, v.y), Vector3(v.x, 0.034, v.y - 0.07), Vector3(v.x + 0.07, 0.034, v.y), Vector3(v.x, 0.034, v.y + 0.07), k(col, 1.5))
		_:              # assi
			_lastre(fb, celle, 3.4, 0.34, 0.37, 0.016, col, 0.35)


static func _q(b: W3DBuilder, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	b.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col)


## lastre regolari di sx per sz, sfalsate di `sf` a ogni fila, tagliate sul bordo delle stanze. Il tono e' della lastra intera
static func _lastre(b: W3DBuilder, celle: Dictionary, sx: float, sz: float, sf: float, e: float, col: Color, vario: float, fondo := true) -> void:
	for c: Vector2i in celle:
		if fondo:
			_q(b, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.55))
		for r in range(floori(c.y / sz), ceili((c.y + 1) / sz)):
			var z0 := r * sz
			var z1 := z0 + sz
			var off := fposmod(r * sf, 1.0) * sx
			for i in range(floori((c.x - off) / sx), ceili((c.x + 1 - off) / sx)):
				var x0 := i * sx + off
				var x1 := x0 + sx
				var a := maxf(x0 + e, c.x)
				var a1 := minf(x1 - e, c.x + 1.0)
				var d := maxf(z0 + e, c.y)
				var d1 := minf(z1 - e, c.y + 1.0)
				if a1 - a < 0.004 or d1 - d < 0.004:
					continue
				var tono := (1.0 - vario * 0.5 + vario * h(i, r, 3)) * (0.78 + 0.44 * nz(x0 * 0.3, z0 * 0.3, 5))
				_q(b, a, d, a1, d1, 0.014 + h(i, r, 6) * 0.008, k(col, tono))


## lastre storte, ognuna diversa: un reticolo coi nodi spostati
static func _irregolari(b: W3DBuilder, celle: Dictionary, passo: float, storto: float, e: float, col: Color, vario: float) -> void:
	var fatti := {}
	for c: Vector2i in celle:
		_q(b, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.55))
		for j in range(floori((c.y - storto) / passo) - 1, ceili((c.y + 1 + storto) / passo) + 1):
			for i in range(floori((c.x - storto) / passo) - 1, ceili((c.x + 1 + storto) / passo) + 1):
				if fatti.has(Vector2i(i, j)):
					continue
				var p: Array = []
				var cen := Vector2.ZERO
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var n := Vector2(i + q.x, j + q.y)
					var v := n * passo + Vector2(h(n.x, n.y, 21) - 0.5, h(n.x, n.y, 22) - 0.5) * 2.0 * storto
					p.append(v)
					cen += v * 0.25
				if not celle.has(Vector2i(cen.floor())):
					continue
				fatti[Vector2i(i, j)] = true
				var tono := (1.0 - vario * 0.5 + vario * h(i, j, 23)) * (0.8 + 0.4 * nz(cen.x * 0.3, cen.y * 0.3, 5))
				var y := 0.012 + h(i, j, 24) * 0.02
				var w: Array = []
				for v: Vector2 in p:
					var vv := v.move_toward(cen, e * 1.4)
					w.append(Vector3(vv.x, y, vv.y))
				b.quad(w[0], w[1], w[2], w[3], k(col, tono))


## colonne di basalto viste da sopra; dove la roccia e' calda la brace si vede nelle fessure
static func _esagoni(b: W3DBuilder, celle: Dictionary, col: Color, look: Dictionary, luci: Array) -> void:
	var r := 0.56
	var brace: Color = look.get("colore_accento", Color(1.0, 0.32, 0.05))
	var caldo := func(x: float, y: float) -> float:
		return smoothstep(0.5, 0.95, _vicino_muro(look["_calpestabili"], Vector2i(roundi(x), roundi(y)))) * smoothstep(0.62, 0.74, nz(x * 0.2, y * 0.2, 31)) * float(look.get("brace", 1.0))      # solo ai piedi delle pareti
	for c: Vector2i in celle:
		var v: Array = []
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var f: float = caldo.call(c.x + q.x, c.y + q.y)
			var cc := k(col, 0.55).lerp(Color(brace.r * 0.8, brace.g * 0.45, brace.b * 0.5), f)
			cc.a = 1.0 - 0.3 * f
			v.append(cc)
		var p0 := Vector3(c.x, 0.0, c.y)
		b.tri3(p0, p0 + Vector3(1, 0, 0), p0 + Vector3(1, 0, 1), v[0], v[1], v[2])
		b.tri3(p0, p0 + Vector3(1, 0, 1), p0 + Vector3(0, 0, 1), v[0], v[2], v[3])
		if posmod(c.x, 4) == 1 and posmod(c.y, 4) == 2 and float(caldo.call(c.x, c.y)) > 0.55:
			luci.append([Vector3(c.x + 0.5, 0.7, c.y + 0.5), 1.1, brace])
	var fatti := {}
	for c: Vector2i in celle:
		for j in range(floori(c.y / (r * 1.5)) - 1, ceili((c.y + 1) / (r * 1.5)) + 1):
			for i in range(floori(c.x / (r * 1.732)) - 1, ceili((c.x + 1) / (r * 1.732)) + 1):
				var cen := Vector2(r * 1.732 * (i + 0.5 * posmod(j, 2)), r * 1.5 * j)
				if fatti.has(Vector2i(i, j)) or not celle.has(Vector2i(cen.floor())):
					continue
				fatti[Vector2i(i, j)] = true
				var f: float = caldo.call(cen.x, cen.y)
				var cc := k(col, (0.88 + 0.24 * h(i, j, 33)) * (0.88 + 0.24 * nz(cen.x * 0.4, cen.y * 0.4, 5))).lerp(Color(0.2, 0.06, 0.035), f * 0.5)
				var rr := r * (0.98 - 0.02 * h(i, j, 34) - 0.05 * f * h(i, j, 36))
				var y := 0.015 + 0.03 * h(i, j, 35)
				for s in 6:
					var a0 := PI / 6.0 + TAU * s / 6.0
					var a1 := a0 + TAU / 6.0
					b.tri(Vector3(cen.x, y, cen.y), Vector3(cen.x + cos(a0) * rr, y, cen.y + sin(a0) * rr), Vector3(cen.x + cos(a1) * rr, y, cen.y + sin(a1) * rr), cc)


## suolo naturale: toni che sfumano fra i vertici e una lieve gobba
static func _morbido(b: W3DBuilder, celle: Dictionary, ca: Color, cb: Color, scala: float, gobba: float) -> void:
	for c: Vector2i in celle:
		for sy in 2:
			for sx in 2:
				var p: Array = []
				var cc: Array = []
				for q: Vector2 in [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5)]:
					var x := c.x + sx * 0.5 + q.x
					var z := c.y + sy * 0.5 + q.y
					var n := nz(x * scala, z * scala, 2) * 0.65 + nz(x * scala * 2.7, z * scala * 2.7, 4) * 0.35
					p.append(Vector3(x, n * gobba * 0.4, z))
					cc.append(ca.lerp(cb, smoothstep(0.2, 0.85, n)))
				b.tri3(p[0], p[1], p[2], cc[0], cc[1], cc[2])
				b.tri3(p[0], p[2], p[3], cc[0], cc[2], cc[3])


static func _sassi(ob: W3DBuilder, celle: Dictionary, col: Color, quanti: float, grandi: float) -> void:
	ob.mat = 6
	for c: Vector2i in celle:
		if h(c.x, c.y, 51) < quanti:
			var g := grandi * (0.5 + h(c.x, c.y, 52))
			ob.rock(Vector3(c.x + 0.2 + 0.6 * h(c.x, c.y, 53), g * 0.12, c.y + 0.2 + 0.6 * h(c.x, c.y, 54)), Vector3(g, g * 0.4, g * 0.8), k(col, 0.7 + 0.5 * h(c.x, c.y, 55)), 0.08, 0.3, h(c.x, c.y, 56) * TAU)


## crepe sottili e spezzate che attraversano piu' celle
static func _fratture(b: W3DBuilder, celle: Dictionary, col: Color, quante: float) -> void:
	for c: Vector2i in celle:
		if h(c.x, c.y, 61) > quante:
			continue
		var p := Vector2(c.x + h(c.x, c.y, 62), c.y + h(c.x, c.y, 63))
		var a := h(c.x, c.y, 64) * TAU
		var n := 3 + int(h(c.x, c.y, 65) * 4.0)
		for i in n:
			var q := p + Vector2.from_angle(a) * (0.35 + 0.5 * h(p.x, p.y, 66))
			if not celle.has(Vector2i(q.floor())):
				break
			var l := Vector2.from_angle(a + PI * 0.5) * 0.028 * (1.0 - float(i) / n)
			var l2 := l * 0.7
			b.quad(Vector3(p.x - l.x, 0.032, p.y - l.y), Vector3(q.x - l2.x, 0.032, q.y - l2.y), Vector3(q.x + l2.x, 0.032, q.y + l2.y), Vector3(p.x + l.x, 0.032, p.y + l.y), col)
			p = q
			a += (h(p.x, p.y, 67) - 0.5) * 1.6


# ------------------------------------------------------------------ muri
const LATI: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]


static func _muri(tp: String, celle: Dictionary, look: Dictionary, wb: W3DBuilder, ob: W3DBuilder, luci: Array, stanza := Callable()) -> void:
	var col: Color = look.get("colore_muri", Color(0.24, 0.23, 0.23))
	var muri: Array = look.get("muri", [])
	var tinte: Array = look.get("tinte_muri", [])
	var finestre: Array = look.get("finestre", [])
	var acc: Color = look.get("colore_accento", Color(0.6, 0.45, 0.2))
	var muro := {}
	for c: Vector2i in celle:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var v := c + Vector2i(dx, dy)
				if not celle.has(v):
					muro[v] = true
	for c: Vector2i in muro:
		var facce: Array = []
		for d in LATI:
			if celle.has(c + d):      # faccia: x lungo il muro, z verso la stanza
				facce.append([Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(c.x + 0.5 + d.x * 0.5, 0, c.y + 0.5 + d.y * 0.5)), c.x if d.x == 0 else c.y, d])
		if muri.is_empty() or facce.is_empty() or not stanza.is_valid():
			_cella(tp, c, facce, muro, col, acc, wb, ob, luci)
			continue
		var ri := int(stanza.call(c + (facce[0][2] as Vector2i)))      # la faccia verso sud comanda: e' quella che si vede
		var tm := str(muri[ri]) if ri >= 0 and ri < muri.size() else tp
		_cella(tm + ("_finestre" if tm == "malora" and finestre.has(ri) else ""), c, facce, muro, tinte[ri] if ri >= 0 and ri < tinte.size() else col, acc, wb, ob, luci)


static func _bx(b: W3DBuilder, t: Transform3D, p: Vector3, s: Vector3, col: Color, j := 0.06) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, p), s, col, j)


static func _cella(tp: String, c: Vector2i, facce: Array, muro: Dictionary, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var x := c.x + 0.5
	var z := c.y + 0.5
	var hv := h(c.x, c.y)
	var n := nz(c.x * 0.4, c.y * 0.4, 7)
	var tono := k(col, 0.8 + 0.4 * n)
	var o := Transform3D(Basis.IDENTITY, Vector3(x, 0, z))
	wb.mat = 1
	ob.mat = 0
	match tp:
		"loculi":       # tre piani di nicchie: chiuse da una lastra, vuote, o con le ossa in vista
			_bx(wb, o, Vector3(0, 1.45, 0), Vector3(1, 2.9, 1), tono)
			_bx(wb, o, Vector3(0, 2.96, 0), Vector3(1.0, 0.12, 1.0), k(col, 1.35))
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				_bx(wb, t, Vector3(0, 0.12, 0.08), Vector3(1.0, 0.24, 0.2), k(col, 0.75))
				_bx(wb, t, Vector3(0, 2.86, 0.09), Vector3(1.0, 0.18, 0.2), k(col, 1.3))
				if posmod(i, 2) == 0:
					_bx(wb, t, Vector3(-0.5, 1.45, 0.08), Vector3(0.16, 2.7, 0.18), k(col, 1.2))
				for r in 2:
					var hh := h(i, r, c.x + c.y * 3)
					var y := 0.75 + r * 1.1
					_bx(ob, t, Vector3(0.04, y, 0.012), Vector3(0.78, 0.74, 0.03), NERO, 0.0)
					if hh < 0.45:
						ob.mat = 6
						_bx(ob, t, Vector3(0.04, y, 0.05), Vector3(0.72, 0.68, 0.06), k(col, 1.15 + hh * 0.5), 0.1)
						_bx(ob, t, Vector3(0.04, y + 0.08, 0.085), Vector3(0.3, 0.04, 0.02), k(col, 0.45), 0.0)
						_bx(ob, t, Vector3(0.04, y + 0.05, 0.085), Vector3(0.04, 0.26, 0.02), k(col, 0.45), 0.0)
					elif hh < 0.75:
						ob.rock((t * Vector3(-0.1 + hh * 0.2, y - 0.22, 0.09)), Vector3(0.26, 0.26, 0.26), OSSO, 0.06, 0.15, hh * 9.0)
						_bx(ob, t, Vector3(0.18, y - 0.31, 0.1), Vector3(0.34, 0.07, 0.09), k(OSSO, 0.85))
						_bx(ob, t, Vector3(-0.1 + hh * 0.2, y - 0.23, 0.21), Vector3(0.17, 0.06, 0.03), NERO, 0.0)
		"navata":       # semicolonne, archi a sesto acuto e vetrate annerite dall'acqua fino a mezza altezza
			_bx(wb, o, Vector3(0, 1.75, 0), Vector3(1, 3.5, 1), tono)
			_bx(wb, o, Vector3(0, 3.56, 0), Vector3(1.0, 0.14, 1.0), k(col, 1.3))
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				_bx(wb, t, Vector3(0, 0.2, 0.1), Vector3(1.0, 0.4, 0.24), k(col, 0.8))
				_bx(wb, t, Vector3(0, 0.75, 0.012), Vector3(1.0, 0.7, 0.03), Color(0.07, 0.11, 0.09), 0.12)      # il segno dell'acqua
				_bx(wb, t, Vector3(0, 3.36, 0.12), Vector3(1.0, 0.26, 0.28), k(col, 1.2))
				var m := posmod(i, 4)
				if m == 0:
					for q in 3:
						wb.cyl(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.17, 0.3, 0.16 + (0.1 if q == 1 else 0.0))), 0.13, 0.12, 2.75, 7, k(col, 1.2), 0.05)
					_bx(wb, t, Vector3(0, 3.08, 0.22), Vector3(0.72, 0.24, 0.42), k(col, 1.4))
				elif m == 2 and h(i, c.x + c.y, 8) < 0.6:
					var vetri := [Color(0.1, 0.42, 0.45, 0.62), Color(0.08, 0.26, 0.5, 0.62), Color(0.5, 0.12, 0.13, 0.66), Color(0.55, 0.4, 0.12, 0.62)]
					_bx(ob, t, Vector3(0, 1.75, 0.02), Vector3(0.86, 2.0, 0.05), k(col, 0.4), 0.0)
					for r in 5:
						for q in 2:
							if h(i * 2 + q, r, c.x + c.y) > 0.16:
								_bx(ob, t, Vector3((q - 0.5) * 0.36, 1.0 + r * 0.36, 0.055), Vector3(0.31, 0.31, 0.03), vetri[int(h(i + q, r, 12) * 3.99)], 0.0)
					var ar := t * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, 2.68, 0.04))
					ob.box(ar, Vector3(0.5, 0.5, 0.05), vetri[int(hv * 3.99)], 0.0)
					luci.append([t * Vector3(0, 1.9, 0.9), 0.85, Color(0.35, 0.75, 0.8)])
		"basalto":      # fasci di colonne spezzate a quote diverse
			for q in 5:
				var p := Vector2([0.0, 0.52, 0.0, 0.52, 0.27][q] - 0.26, [0.0, 0.0, 0.5, 0.5, 0.25][q] - 0.25)
				var hh := 2.3 + 1.7 * h(c.x * 2 + q, c.y, 71)
				wb.mat = 6
				wb.cyl(Transform3D(Basis(Vector3.UP, 0.52), Vector3(x + p.x, 0, z + p.y)), 0.37, 0.35, hh, 6, k(col, 0.7 + 0.6 * h(c.x, c.y * 2 + q, 72)), 0.05)
			if not facce.is_empty() and hv < 0.16:      # una vena che cola dalla parete
				var t: Transform3D = facce[0][0]
				for r in 6:
					_bx(ob, t, Vector3(0.08 * sin(r * 2.1), 0.2 + r * 0.42, 0.19), Vector3(0.13 - r * 0.012, 0.46, 0.05), Color(acc.r, acc.g, acc.b, 0.5), 0.0)
				luci.append([t * Vector3(0, 1.2, 0.8), 1.3, acc])
		"radici":       # terra viva trattenuta da pali, e le radici dell'albero che entrano dappertutto
			wb.mat = 6
			wb.rock_d(Vector3(x, 1.25, z), Vector3(1.5, 2.9 + hv * 0.5, 1.5), tono, 0.06, 0.12, hv)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				wb.mat = 3
				for q in 3:
					var hh := 1.7 + 1.1 * h(i * 3 + q, c.x + c.y, 73)
					wb.cyl(t * Transform3D(Basis(Vector3.BACK, (h(i * 3 + q, 5) - 0.5) * 0.14), Vector3((q - 1) * 0.33, 0, 0.1)), 0.17, 0.14, hh, 6, k(LEGNO, 0.6 + 0.5 * h(i, q, 74)), 0.08)
				if h(i, c.x + c.y, 75) < 0.42:
					var a := (h(i, 76) - 0.5) * 1.6
					ob.mat = 3
					var n0 := ob.v.size()
					ob.tubo([t * Vector3(0, 2.75, -0.2), t * Vector3(a * 0.3, 2.3, 0.3), t * Vector3(a * 0.5, 0.9, 0.34), t * Vector3(a * 0.8, 0.12, 0.7), t * Vector3(a * 1.3, 0.04, 1.3 + hv * 0.5)], [0.2, 0.17, 0.14, 0.1, 0.02], 6, k(LEGNO, 0.55), 0.16)
					ob.segna_disegno(n0)
		"roccia":
			wb.mat = 6
			for q in 3:
				var hq := h(c.x * 3 + q, c.y, 77)
				wb.rock_d(Vector3(x + (hq - 0.5) * 0.4, 1.1 + q * 0.25, z + (h(c.x, c.y * 3 + q, 78) - 0.5) * 0.4), Vector3(1.55 - q * 0.22, 2.5 + hq * 1.3, 1.5 - q * 0.2), k(tono, 0.75 + 0.3 * q), 0.07, 0.22, hq * 3.0)
			for f: Array in facce:
				var t: Transform3D = f[0]
				if hv < 0.3:      # cio' che cola: melma verde che scende a gocce
					for q in 3:
						var l := 0.5 + 1.2 * h(c.x + q, c.y, 79)
						ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.24, 2.3 - l, 0.3)), 0.03, 0.09, l, 5, Color(acc.r, acc.g, acc.b, 0.86), 0.0)
		"ghiaccio":     # pareti di lame inclinate, con la neve in cima
			wb.mat = 7
			_bx(wb, o, Vector3(0, 1.2, 0), Vector3(1.02, 2.4, 1.02), k(tono, 0.75))
			for q in 3:
				var hq := h(c.x * 3 + q, c.y, 81)
				var gi := Basis(Vector3.UP, hq * TAU) * Basis(Vector3.RIGHT, 0.12 + 0.2 * h(c.x, c.y + q, 82))
				wb.cyl(Transform3D(gi, Vector3(x + (hq - 0.5) * 0.6, 0, z + (h(c.x, c.y * 5 + q, 83) - 0.5) * 0.6)), 0.42, 0.1, 2.5 + 1.6 * hq, 5, k(col, 0.85 + 0.5 * hq), 0.09)
			wb.rock_d(Vector3(x, 2.45, z), Vector3(1.05, 0.5, 1.05), Color(0.62, 0.69, 0.77), 0.04, 0.2, hv * 3.0)
			for f: Array in facce:
				var t: Transform3D = f[0]
				if h(f[1], c.x + c.y, 84) < 0.4:
					for q in 4:
						var l := 0.4 + 0.9 * h(int(f[1]) + q, 85)
						ob.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3((q - 1.5) * 0.24, 2.5, 0.12)), 0.08, 0.0, l, 5, Color(0.55, 0.72, 0.86), 0.06)
		"crollo":       # la torre venuta giu': conci squadrati, spezzati a quote diverse, travi incastrate
			var hh := 1.5 + 2.2 * nz(c.x * 0.55, c.y * 0.55, 86)
			var y := 0.0
			var r := 0
			while y < hh:
				var sf := (h(c.x, c.y + r * 7, 87) - 0.5) * 0.14
				_bx(wb, o, Vector3(sf, y + 0.27, -sf), Vector3(1.0, 0.53, 1.0), k(tono, 0.8 + 0.4 * h(c.x, r, 88)), 0.08)
				y += 0.55
				r += 1
			for q in 2:
				ob.mat = 6
				ob.rock(Vector3(x + (h(c.x + q, c.y, 89) - 0.5), y + 0.1, z + (h(c.x, c.y + q, 90) - 0.5) * 0.8), Vector3(0.45, 0.35, 0.4), k(col, 1.1), 0.1, 0.35, hv * 7.0 + q)
			if not facce.is_empty() and hv < 0.13:
				var t: Transform3D = facce[0][0]
				ob.mat = 3
				ob.box(t * Transform3D(Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.UP, hv * 3.0), Vector3(0, 1.1, 0.7)), Vector3(0.24, 0.26, 3.1), LEGNO, 0.1)
		"nero":         # pannelli di marmo nero, lesene e fili d'oro: una casa di lusso per un morto
			_bx(wb, o, Vector3(0, 1.6, 0), Vector3(1, 3.2, 1), k(tono, 0.8), 0.04)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				_bx(wb, t, Vector3(0, 0.16, 0.08), Vector3(1.0, 0.32, 0.18), k(col, 0.7), 0.03)
				_bx(ob, t, Vector3(0, 0.36, 0.09), Vector3(1.0, 0.05, 0.14), acc, 0.04)
				_bx(ob, t, Vector3(0, 3.18, 0.02), Vector3(1.04, 0.07, 0.12), acc, 0.04)
				var m := posmod(i, 3)
				if m == 0:
					_bx(wb, t, Vector3(0, 1.75, 0.11), Vector3(0.5, 2.7, 0.24), k(col, 1.5), 0.04)
					_bx(ob, t, Vector3(0, 3.0, 0.14), Vector3(0.6, 0.16, 0.32), acc, 0.05)
				else:
					var s := -1.0 if m == 1 else 1.0
					_bx(ob, t, Vector3(s * 0.32, 1.75, 0.03), Vector3(0.035, 2.0, 0.04), k(acc, 0.8), 0.04)
					_bx(ob, t, Vector3(-s * 0.09, 2.75, 0.03), Vector3(0.82, 0.035, 0.04), k(acc, 0.8), 0.04)
					_bx(ob, t, Vector3(-s * 0.09, 0.75, 0.03), Vector3(0.82, 0.035, 0.04), k(acc, 0.8), 0.04)
		"vetro":        # zoccolo di piastrelle, sopra vetrate opaline in telai di ferro; qualche vetro e' rotto
			wb.mat = 7
			_bx(wb, o, Vector3(0, 0.6, 0), Vector3(1, 1.2, 1), tono)
			wb.mat = 0
			_bx(wb, o, Vector3(0, 1.95, 0), Vector3(0.7, 1.5, 0.7), k(col, 0.3))
			_bx(wb, o, Vector3(0, 2.75, 0), Vector3(1.0, 0.14, 1.0), FERRO)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				for r in 4:
					_bx(ob, t, Vector3(0, 0.28 + r * 0.28, 0.008), Vector3(1.0, 0.02, 0.012), k(col, 0.45), 0.0)
				_bx(ob, t, Vector3(0, 1.2, 0.05), Vector3(1.0, 0.09, 0.14), acc, 0.05)
				for r in 2:
					for q in 2:
						if h(i * 2 + q, r, c.x + c.y) > 0.17:
							_bx(ob, t, Vector3((q - 0.5) * 0.5, 1.58 + r * 0.7, -0.03), Vector3(0.44, 0.62, 0.03), Color(0.42, 0.56, 0.58, 0.8 + 0.1 * h(i, r + q)), 0.0)
				for q in 3:
					_bx(ob, t, Vector3((q - 1) * 0.5, 1.95, 0.0), Vector3(0.06, 1.5, 0.08), FERRO)
				_bx(ob, t, Vector3(0, 1.93, 0.0), Vector3(1.0, 0.06, 0.08), FERRO)
				if posmod(i, 5) == 0:
					luci.append([t * Vector3(0, 1.9, 0.8), 0.5, Color(0.62, 0.85, 0.88)])
		"malora", "malora_finestre":      # boiserie scura, sopra la stoffa a righe; lesene, cornice d'oro, finestre sulla notte ferma
			var legno := Color(0.15, 0.075, 0.05)
			wb.mat = 0
			_bx(wb, o, Vector3(0, 1.5, 0), Vector3(1, 3.0, 1), tono, 0.03)
			_bx(wb, o, Vector3(0, 3.05, 0), Vector3(1.02, 0.12, 1.02), k(legno, 0.55), 0.05)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				wb.mat = 3
				_bx(wb, t, Vector3(0, 0.55, 0.03), Vector3(1.0, 1.1, 0.08), legno, 0.06)
				_bx(wb, t, Vector3(0, 0.1, 0.07), Vector3(1.0, 0.2, 0.1), k(legno, 0.7), 0.06)
				_bx(wb, t, Vector3(0, 1.13, 0.07), Vector3(1.0, 0.09, 0.14), k(legno, 1.6), 0.06)
				_bx(wb, t, Vector3(0, 0.62, 0.075), Vector3(0.74, 0.62, 0.03), k(legno, 1.3), 0.06)
				wb.mat = 0
				if tp == "malora_finestre" and (f[2] as Vector2i) == Vector2i(0, 1) and posmod(i, 5) == 2:
					_bx(ob, t, Vector3(0, 1.98, 0.02), Vector3(0.84, 1.5, 0.05), Color(0.2, 0.33, 0.55, 0.62), 0.0)
					for q in 3:
						_bx(ob, t, Vector3((q - 1) * 0.42, 1.98, 0.06), Vector3(0.06, 1.56, 0.06), FERRO)
					for q in 4:
						_bx(ob, t, Vector3(0, 1.24 + q * 0.5, 0.06), Vector3(0.9, 0.05, 0.06), FERRO)
					for s in [-1.0, 1.0]:
						_bx(ob, t, Vector3(s * 0.56, 1.9, 0.14), Vector3(0.24, 1.9, 0.12), Color(0.22, 0.03, 0.045), 0.12)
					luci.append([t * Vector3(0, 1.7, 1.1), 1.0, Color(0.42, 0.6, 1.0)])
				else:
					for q in 4:      # la stoffa: righe appena piu' chiare, e un fiore ogni tanto
						if q % 2 == 0:
							_bx(ob, t, Vector3(-0.375 + q * 0.25, 2.0, 0.008), Vector3(0.24, 1.66, 0.012), k(tono, 1.24), 0.0)
						_bx(ob, t * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-0.375 + q * 0.25, 1.5 + 0.42 * (q % 2), 0.018)), Vector3.ZERO, Vector3(0.09, 0.09, 0.01), k(acc, 0.6), 0.0)
						_bx(ob, t * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-0.375 + q * 0.25, 2.34 + 0.3 * (q % 2), 0.018)), Vector3.ZERO, Vector3(0.09, 0.09, 0.01), k(acc, 0.6), 0.0)
				if posmod(i, 5) == 0:
					wb.mat = 3
					_bx(wb, t, Vector3(0, 1.5, 0.1), Vector3(0.34, 2.9, 0.2), k(legno, 1.35), 0.05)
					wb.mat = 0
				_bx(ob, t, Vector3(0, 2.86, 0.09), Vector3(1.0, 0.13, 0.18), k(legno, 1.5), 0.05)
				_bx(ob, t, Vector3(0, 2.77, 0.1), Vector3(1.0, 0.035, 0.16), k(acc, 0.9), 0.03)
		"intonaco":     # telaio di travi e intonaco scrostato
			wb.mat = 2
			_bx(wb, o, Vector3(0, 1.3, 0), Vector3(1, 2.6, 1), tono, 0.04)
			wb.mat = 3
			_bx(wb, o, Vector3(0, 2.68, 0), Vector3(1.02, 0.2, 1.02), k(acc, 0.8), 0.12)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var i := int(f[1])
				_bx(wb, t, Vector3(0, 0.14, 0.04), Vector3(1.0, 0.28, 0.12), k(acc, 0.7), 0.1)
				_bx(wb, t, Vector3(0, 1.75, 0.03), Vector3(1.0, 0.14, 0.09), acc, 0.1)
				if posmod(i, 3) == 0:
					_bx(wb, t, Vector3(0, 1.3, 0.05), Vector3(0.2, 2.5, 0.13), acc, 0.1)
				elif h(i, c.x + c.y, 91) < 0.3:
					ob.mat = 6
					_bx(ob, t, Vector3(0, 1.0, 0.012), Vector3(0.5, 0.42, 0.02), Color(0.2, 0.12, 0.08), 0.2)
		"tronchi":
			wb.mat = 3
			_bx(wb, o, Vector3(0, 1.25, 0), Vector3(0.86, 2.5, 0.86), k(col, 0.4))
			for f: Array in facce:
				var t: Transform3D = f[0]
				for r in 7:
					var cc := k(col, 0.7 + 0.6 * h(r, floorf(int(f[1]) / 4.0), 92))
					wb.cyl(t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.52, 0.2 + r * 0.37, -0.06)), 0.2, 0.2, 1.04, 6, cc, 0.05, false)
			_bx(wb, o, Vector3(0, 2.62, 0), Vector3(1.02, 0.26, 1.02), tono, 0.15)
		"tavole":       # assi in piedi, storte, col fango in basso
			wb.mat = 3
			_bx(wb, o, Vector3(0, 1.2, 0), Vector3(0.94, 2.4, 0.94), k(col, 0.4))
			_bx(wb, o, Vector3(0, 2.5, 0), Vector3(1.0, 0.14, 1.0), tono, 0.15)
			for f: Array in facce:
				var t: Transform3D = f[0]
				for q in 4:
					var hq := h(int(f[1]) * 4 + q, c.x + c.y, 93)
					wb.box(t * Transform3D(Basis(Vector3.BACK, (hq - 0.5) * 0.05), Vector3((q - 1.5) * 0.25, 1.2 + hq * 0.12, 0.02)), Vector3(0.225, 2.4 + hq * 0.3, 0.07), k(col, 0.7 + 0.6 * hq), 0.05)
				_bx(wb, t, Vector3(0, 0.2, 0.065), Vector3(1.0, 0.4, 0.02), Color(0.07, 0.085, 0.05), 0.2)
				_bx(wb, t, Vector3(0, 1.8, 0.08), Vector3(1.0, 0.13, 0.07), k(col, 0.6), 0.1)
		"mattoni":
			wb.mat = 6
			_bx(wb, o, Vector3(0, 1.35, 0), Vector3(0.98, 2.7, 0.98), k(col, 0.35))
			for r in 4:
				_bx(wb, o, Vector3((0.12 if r % 2 == 0 else -0.12), 2.72, (r - 1.5) * 0.25), Vector3(0.72, 0.1, 0.22), k(col, 0.8 + 0.5 * h(c.x, c.y * 4 + r, 94)), 0.1)
			for f: Array in facce:
				var t: Transform3D = f[0]
				for r in 9:
					for q in 2:
						_bx(wb, t, Vector3((q - 0.5) * 0.5 + (0.12 if r % 2 == 0 else -0.12), 0.16 + r * 0.3, 0.0), Vector3(0.46, 0.25, 0.07), k(col, 0.7 + 0.65 * h(int(f[1]) * 2 + q, r, c.x + c.y)), 0.05)
				if posmod(int(f[1]), 5) == 0:
					_bx(ob, t, Vector3(0, 1.35, 0.09), Vector3(0.16, 2.7, 0.12), FERRO)
		_:              # secco: pietre a mano, senza malta
			wb.mat = 6
			_bx(wb, o, Vector3(0, 1.3, 0), Vector3(0.94, 2.6, 0.94), k(col, 0.35))
			for q in 2:
				wb.rock_d(Vector3(x + (q - 0.5) * 0.45, 2.7, z + (h(c.x, c.y + q, 95) - 0.5) * 0.4), Vector3(0.6, 0.34, 0.85), k(col, 0.8 + 0.5 * h(c.x + q, c.y, 96)), 0.08, 0.2, 0.0)
			for f: Array in facce:
				var t: Transform3D = f[0]
				var ya := atan2((f[2] as Vector2i).x, (f[2] as Vector2i).y)
				for r in 5:
					for q in 2:
						var hq := h(int(f[1]) * 2 + q, r, c.x + c.y)
						wb.rock_d(t * Vector3((q - 0.5) * 0.5 + (0.13 if r % 2 == 0 else -0.13), 0.28 + r * 0.52, 0.0), Vector3(0.5 + hq * 0.1, 0.5, 0.26 + hq * 0.12), k(col, 0.7 + 0.6 * hq), 0.05, 0.14, ya)


# ------------------------------------------------------------------ luci a muro: ogni luogo ha la sua
static func torcia(tp: String, ob: W3DBuilder, p: Vector2, acc: Color) -> void:
	var b := Vector3(p.x, 0, p.y)
	var fiamma := Color(1.0, 0.6, 0.22, 0.15)
	match tp:
		"cera":
			for i in 5:
				var a := TAU * i / 5.0
				var hh := 0.28 + 0.3 * h(p.x + i, p.y)
				var q := b + Vector3(cos(a) * 0.17, 1.2, sin(a) * 0.17)
				ob.cyl(Transform3D(Basis.IDENTITY, q), 0.06, 0.05, hh, 6, Color(0.72, 0.66, 0.5), 0.05)
				ob.shard(q + Vector3(0, hh, 0), q + Vector3(0, hh + 0.2, 0), 0.04, 0.035, fiamma, 0.35, 0.0, 0.0)
			ob.cyl(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.1, 0)), 0.2, 0.32, 0.1, 8, FERRO)
		"cristallo":
			for i in 5:
				var a := TAU * i / 5.0
				ob.shard(b + Vector3(0, 1.0, 0), b + Vector3(cos(a) * 0.35, 1.9 + 0.5 * h(p.x, p.y, i), sin(a) * 0.35), 0.12, 0.1, Color(0.2, 0.5, 0.85, 0.7), 0.55, 0.0, 0.05)
		"fungo":
			for i in 4:
				var a := TAU * i / 4.0 + h(p.x, p.y) * 3.0
				var q := b + Vector3(cos(a) * 0.24, 0.9 + i * 0.28, sin(a) * 0.24)
				ob.blob(q, Vector3(0.24, 0.1, 0.24), Color(acc.r * 0.7, acc.g * 0.75, acc.b * 0.9, 0.72), 8, 4, 0.0, 0.03)
				ob.blob(q - Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.1), Color(0.5, 0.52, 0.38), 6, 3)
		"gas":
			ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.1, 0)), Vector3(0.12, 1.4, 0.12), FERRO)
			ob.cyl(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.7, 0)), 0.1, 0.2, 0.22, 8, Color(0.3, 0.17, 0.1))
			ob.shard(b + Vector3(0, 1.85, 0), b + Vector3(0, 2.75, 0), 0.18, 0.16, Color(0.8, 0.2, 0.04, 0.78), 0.3, 0.0, 0.1)
			ob.shard(b + Vector3(0, 1.85, 0), b + Vector3(0, 2.3, 0), 0.09, 0.08, Color(0.95, 0.36, 0.08, 0.7), 0.3, 0.0, 0.1)
		"lanterna":
			ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, 2.15, 0)), Vector3(0.06, 0.06, 0.6), FERRO)
			ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.72, 0.25)), Vector3(0.2, 0.28, 0.2), Color(1.0, 0.72, 0.34, 0.3), 0.0)
			for y in [1.55, 1.9]:
				ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, y, 0.25)), Vector3(0.28, 0.06, 0.28), FERRO)
		"candelabro":
			ob.cyl(Transform3D(Basis.IDENTITY, b + Vector3(0, 0.9, 0)), 0.05, 0.05, 0.8, 6, acc)
			for i in 5:
				var q := b + Vector3((i - 2) * 0.17, 1.62 + (0.16 if i == 2 else (0.08 if i % 2 == 1 else 0.0)), 0.1)
				ob.box(Transform3D(Basis.IDENTITY, q), Vector3(0.12, 0.05, 0.12), acc)
				ob.cyl(Transform3D(Basis.IDENTITY, q), 0.035, 0.03, 0.26, 5, Color(0.42, 0.03, 0.04))
				ob.shard(q + Vector3(0, 0.26, 0), q + Vector3(0, 0.5, 0), 0.045, 0.04, Color(1.0, 0.42, 0.2, 0.15), 0.35, 0.0, 0.0)
		"globo":
			ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.9, 0.1)), Vector3(0.05, 0.05, 0.4), FERRO)
			ob.blob(b + Vector3(0, 1.9, 0.32), Vector3(0.17, 0.17, 0.17), Color(0.72, 0.95, 0.92, 0.45), 9, 6, 0.0, 0.0)
		_:
			ob.box(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.25, 0)), Vector3(0.1, 0.8, 0.1), Color(0.18, 0.12, 0.08), 0.1)
			ob.cyl(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.6, 0)), 0.11, 0.16, 0.18, 6, FERRO)
			ob.shard(b + Vector3(0, 1.7, 0), b + Vector3(0, 2.2, 0), 0.1, 0.09, fiamma, 0.35, 0.0, 0.1)
