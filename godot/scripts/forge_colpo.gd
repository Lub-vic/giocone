class_name ForgeColpo
extends Node2D
## IL COLPO ALLE FORGE (Atto III, al posto del Colosso di Brace): si scende per tre piani fino al deposito del carburante
## del tempo, lo si ruba e si risale scappando dalla colata. In cima aspetta l'Esattore (esattore.gd).
## L'area e' la scena scenes/aree/forge.tscn (forge_colpo_costruisci.gd la scrive una volta, poi si cambia nell'editor):
## Pianta = pavimenti; Lava, Presse, NastroEst, NastroOvest, Crollo, Saracinesca = celle speciali; Colpo = punti (meta k).
## Ci si arriva dal portale delle Forge profonde ("d3") durante la tappa a3_colosso, come la Cosa dal portale delle Caverne.
## I tre piani stanno affiancati nella stessa area: le scale portano da uno all'altro con uno stacco nero.
## La lava non e' un muro: chi ci finisce dentro (a piedi o spinto dai nastri), chi sta sotto un maglio che batte e chi
## viene raggiunto dalla colata torna indietro nel tempo da solo (riavvolgimento automatico, come nel mockup).

const AREA := "forge"
const SCENA := "res://scenes/aree/forge.tscn"
const DUN := {"n": "LE FORGE PROFONDE", "rows": [0], "boss": "", "rooms": 3, "mult": 2.7, "bio": 6,
	"amb": Color(0.26, 0.13, 0.12), "mw": 80, "mh": 64}
const KEY := "forge_colpo"         # persist: {"saracinesca": bool}
const GANCIO := 7.0                # celle: da quanto lontano si lancia il rampino
const VOLO := 0.6                  # secondi appeso alla fune
const BATTUTA := 2.4               # secondi fra due colpi dello stesso maglio (nella fuga BATTUTA_FUGA)
const BATTUTA_FUGA := 1.45
const SPINTA := 2.6                # celle al secondo: quanto spingono i nastri
const VEL_COLATA := [2.3, 1.6, 2.0]      # celle al secondo, piano per piano, della colata che insegue
const SCIA := 45                   # passi da 0,1 s che il riavvolgimento puo' rifare
const LAVA := Color(0.9, 0.3, 0.05, 0.74)       # alfa < 1: luce propria nello shader del gioco
const LAVA_SCURA := Color(0.6, 0.14, 0.03, 0.8)

static var dati := {}
static var istanza: ForgeColpo
static var _visti := 0             # prove: quante volte e' stato costruito il disegno della lava

var main
const Esattore := preload("res://scripts/esattore.gd")
var esattore = null                # lo scontro con l'Esattore, in fondo alla fuga (esattore.gd)
var fase := "andata"               # andata, fuga, esattore, fine
var _fine_t := 0.0
var clock := 0.0
var saracinesca := false
var volo := 0.0
var volo_da := Vector2.ZERO
var volo_a := Vector2.ZERO
var volo_g := Vector2.ZERO
var scia: Array = []               # [posizione px, colata, piano]
var _scia_t := 0.0
var indietro := false
var colata := -99.0                # riga del piano (celle) fin dove e' salita la colata nella fuga
var piano := 0
var scala_via := ""
var perche := ""
var sicuro := Vector2.INF          # l ultimo punto fuori dalla lava: il riavvolgimento non finisce mai nella lava
var vista: Node3D                  # i pezzi che si muovono, nella vista 3D
var magli: Array = []              # [nodo testa, Rect2i]
var nastri: Array = []             # [nodo righe, Rect2i, verso]
var porta3: Node3D
var crollo3: Node3D
var fune: MeshInstance3D
var onda: Node3D


# ------------------------------------------------------------------ i dati della scena
static func carica() -> Dictionary:
	if not dati.is_empty():
		return dati
	dati = {"lava": {}, "pavimento": {}, "arredi": [], "presse": [], "est": {}, "ovest": {}, "crollo": {}, "saracinesca": {}, "punti": [], "tubo": [], "finti": []}
	if not ResourceLoader.exists(SCENA):
		return dati
	var root := (load(SCENA) as PackedScene).instantiate()
	for pr in [["Lava", "lava"], ["NastroEst", "est"], ["NastroOvest", "ovest"], ["Crollo", "crollo"], ["Saracinesca", "saracinesca"], ["Presse", "presse_c"], ["Pianta", "pavimento"]]:
		var g := root.get_node_or_null(str(pr[0])) as GridMap
		var d := {}
		if g != null:
			for c3: Vector3i in g.get_used_cells():
				d[Vector2i(c3.x, c3.z)] = true
		dati[pr[1]] = d
	dati["presse"] = _gruppi(dati["presse_c"])
	dati["nastri"] = _gruppi(dati["est"]).map(func(r): return [r, 1.0]) + _gruppi(dati["ovest"]).map(func(r): return [r, -1.0])
	var colpo := root.get_node_or_null("Colpo")
	if colpo != null:
		for n in colpo.get_children():
			if n is Node3D and (n as Node3D).visible:
				var q := Vector2((n as Node3D).position.x, (n as Node3D).position.z)
				var p := {"k": str(n.get_meta("k", "")), "pos": q * 16.0, "cella": Vector2i(q.floor()), "nome": str(n.get_meta("nome", n.name)),
					"verso": str(n.get_meta("verso", "")), "solo": str(n.get_meta("solo", "")), "muro": n.get_meta("muro", Vector2i.ZERO)}
				dati["punti"].append(p)
	for nome in ["Tubo", "TuboFinto0", "TuboFinto1"]:
		var t := root.get_node_or_null(nome)
		var via: Array = []
		if t != null:
			for n in t.get_children():
				via.append(Vector2((n as Node3D).position.x, (n as Node3D).position.z))
		if nome == "Tubo":
			dati["tubo"] = via
		else:
			dati["finti"].append(via)
	dati["arredi"] = []
	var arr := root.get_node_or_null("ArrediForgia")
	if arr != null:
		for n in arr.get_children():
			if n is Node3D and (n as Node3D).visible:
				dati["arredi"].append([Vector2((n as Node3D).position.x, (n as Node3D).position.z), (n as Node3D).rotation.y, str(n.get_meta("k", "carbone"))])
	root.free()
	return dati


## celle vicine raccolte in rettangoli (un maglio, un nastro)
static func _gruppi(celle: Dictionary) -> Array:
	var visti := {}
	var out: Array = []
	for c: Vector2i in celle:
		if visti.has(c):
			continue
		var coda: Array = [c]
		visti[c] = true
		var r := Rect2i(c, Vector2i.ONE)
		while not coda.is_empty():
			var q: Vector2i = coda.pop_back()
			r = r.expand(q).expand(q + Vector2i.ONE)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if celle.has(q + d) and not visti.has(q + d):
					visti[q + d] = true
					coda.append(q + d)
		out.append(r)
	out.sort_custom(func(a: Rect2i, b: Rect2i): return a.position.y > b.position.y)      # dal basso: il primo maglio e' il primo che si incontra
	return out


static func piano_di(c: Vector2i) -> int:
	return 0 if c.x < 26 else (1 if c.x < 52 else 2)


static func punto(nome: String) -> Dictionary:
	for p: Dictionary in carica()["punti"]:
		if p["nome"] == nome:
			return p
	return {}


# ------------------------------------------------------------------ dal gioco
## il portale delle Forge profonde porta qui durante la tappa del Colosso, finche' l'Esattore non e' battuto
static func deve_esserci(m) -> bool:
	return str(Campaign.step(m).get("id", "")) == "a3_colosso" and not (m.persist["bosses"] as Dictionary).has("boss_forge") and ResourceLoader.exists(SCENA)


## main.build_area
static func genera(m) -> void:
	dati = {}
	carica()
	m.dun = DUN
	if not m.area_da_scena(AREA):
		push_error("ForgeColpo: manca " + SCENA)
	m.carved.clear()
	_blocchi(m, false, false)
	for a: Array in carica()["arredi"]:      # gli arredi della forgia sono d ingombro
		m.block[Vector2i((a[0] as Vector2).floor())] = true
	var man := punto("Manometri")
	if not man.is_empty():
		m.block[man["cella"]] = true      # il quadro dei manometri occupa la sua cella


## la saracinesca chiusa e il corridoio crollato sono muri
static func _blocchi(m, aperta: bool, crollato: bool) -> void:
	var d := carica()
	for c: Vector2i in d["saracinesca"]:
		if aperta:
			m.block.erase(c)
		else:
			m.block[c] = true
	for c: Vector2i in d["crollo"]:
		if crollato:
			m.block[c] = true
		else:
			m.block.erase(c)


## a ogni fotogramma di gioco (main.gd, accanto a CosaBoss.step)
static func step(m, _dt: float) -> void:
	if istanza != null and not is_instance_valid(istanza):
		istanza = null
	if m.area != AREA:
		if istanza != null:
			istanza.queue_free()
			istanza = null
		return
	if istanza != null or m.state != "play":
		return
	var f := ForgeColpo.new()
	f.main = m
	f.process_priority = 100      # dopo Kilgore: in volo e nel riavvolgimento la posizione la decide questo nodo
	m.ents.add_child(f)
	istanza = f


## davanti ai manometri non si mira: hud.gd non disegna arma e mirino della prima persona
static func senza_mirino(m) -> bool:
	return istanza != null and is_instance_valid(istanza) and m.area == AREA and istanza.modo in ["manometri", "tubo"]


## cio' che il tasto azione fa da qui ("" = niente): main.gd lo mostra come suggerimento
static func azione(m) -> String:
	if istanza == null or not is_instance_valid(istanza) or m.area != AREA:
		return ""
	return istanza._azione_testo()


# ------------------------------------------------------------------ il disegno fisso (W3DSkin._rebuild_static)
## Le Forge hanno un disegno tutto loro (non quello dei sotterranei): lastre di ghisa ribattute che si arrossano vicino
## alla lava, muri di mattone cotto con travi di ferro e contrafforti, bocche di forno accese, lava a venature che sfuma
## da un punto all'altro (niente colori a celle). Le luci passano da skin.decor_lights: le prende il gioco, con le ombre.
const GHISA := Color(0.125, 0.125, 0.14)
const FULIGGINE := Color(0.045, 0.045, 0.05)
const RUGGINE := Color(0.17, 0.08, 0.045)
const LUCIDO := Color(0.24, 0.24, 0.26)      # il ferro consumato dai passi: bordi e rombi
const ROVENTE := Color(0.27, 0.055, 0.02, 0.9)
const MATTONE := Color(0.19, 0.08, 0.055)
const MATTONE_SCURO := Color(0.11, 0.05, 0.04)
const FERRO := Color(0.1, 0.095, 0.1)
const CROSTA := Color(0.2, 0.05, 0.02, 0.94)
const VENA := Color(1.0, 0.42, 0.08, 0.74)
const LUCE_FORNO := Color(1.0, 0.36, 0.1)
const LUCE_LAVA := Color(1.0, 0.25, 0.06)

static var _rumore: FastNoiseLite


static func salta(gm, c: Vector2i) -> bool:
	return str(gm.area) == AREA and (carica()["lava"] as Dictionary).has(c)


static func _nz(x: float, y: float, k := 1.0) -> float:
	if _rumore == null:
		_rumore = FastNoiseLite.new()
		_rumore.seed = 913
		_rumore.frequency = 0.09
		_rumore.fractal_octaves = 3
	return 0.5 + 0.5 * _rumore.get_noise_2d(x * k, y * k)


## quanto scotta il pavimento vicino alla lava (0..1), per cella
static func _calore() -> Dictionary:
	var d := carica()
	var out := {}
	var fronte: Array = (d["lava"] as Dictionary).keys()
	for c: Vector2i in fronte:
		out[c] = 1.0
	for passo in 3:
		var dopo: Array = []
		for c: Vector2i in fronte:
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var v: Vector2i = c + dd
				if not out.has(v) and (d["pavimento"] as Dictionary).has(v):
					out[v] = 1.0 - (passo + 1) / 3.5
					dopo.append(v)
		fronte = dopo
	return out


## il colore del pavimento in un vertice: media delle quattro celle attorno, cosi' sfuma
static func _col_pav(x: int, y: int, caldo: Dictionary) -> Color:
	var k := 0.0
	for q in [Vector2i(x, y), Vector2i(x - 1, y), Vector2i(x, y - 1), Vector2i(x - 1, y - 1)]:
		k = maxf(k, float(caldo.get(q, 0.0)) * (0.85 if (carica()["lava"] as Dictionary).has(q) else 1.0))
	var n1 := _nz(x, y)
	var n2 := _nz(x + 300.0, y, 2.3)
	var c := GHISA.lerp(FULIGGINE, smoothstep(0.35, 0.75, n1))
	c = c.lerp(RUGGINE, smoothstep(0.68, 0.88, n2) * 0.55)
	c = c * (0.92 + 0.16 * _nz(x * 3.0, y * 3.0))
	c.a = 1.0
	if k > 0.0:
		c = c.lerp(ROVENTE, k * 0.75)
	return c


## la lava disegnata per pixel (shaders/lava_forgia.gdshader): placche di crosta e vene che scorrono, niente quadretti.
## accesa 0..1: quanto e' fusa (la colata della fuga ha poca crosta)
static func materiale_lava(accesa := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lava_forgia.gdshader") as Shader
	m.set_shader_parameter("accesa", accesa)
	return m


static func disegna(skin, fb: W3DBuilder, wb: W3DBuilder, ob: W3DBuilder) -> void:
	_visti += 1
	var d := carica()
	var gm = skin.gm
	var lava: Dictionary = d["lava"]
	var pav: Dictionary = d["pavimento"]
	var caldo := _calore()
	skin.decor_lights.clear()
	fb.mat = W3DBuilder.M_ROCK      # ghisa sporca: l usura dipinta del gioco (patt acceso nelle Forge, W3DSkin)
	ob.mat = W3DBuilder.M_ROCK
	# il pavimento: per vertici, poi le giunture delle lastre (3 x 2 celle, sfalsate) e i ribattini
	for c: Vector2i in pav:
		if lava.has(c):
			continue
		var x := c.x
		var y := c.y
		var c00 := _col_pav(x, y, caldo)
		var c10 := _col_pav(x + 1, y, caldo)
		var c11 := _col_pav(x + 1, y + 1, caldo)
		var c01 := _col_pav(x, y + 1, caldo)
		if (d["est"] as Dictionary).has(c) or (d["ovest"] as Dictionary).has(c):      # il letto del nastro: gomma nera e rulli, niente lastre
			var gomma := Color(0.2, 0.12, 0.075).lerp(Color(0.13, 0.08, 0.05), _nz(x * 2.0, y * 2.0))
			fb.quad(Vector3(x, 0.02, y), Vector3(x + 1, 0.02, y), Vector3(x + 1, 0.02, y + 1), Vector3(x, 0.02, y + 1), gomma)
			for dd: Vector2i in [Vector2i(0, -1), Vector2i(0, 1)]:      # il bordo a strisce gialle e nere, sbiadite
				var fuori: Vector2i = c + dd
				if (d["est"] as Dictionary).has(fuori) or (d["ovest"] as Dictionary).has(fuori):
					continue
				var zb := y + (0.0 if dd.y < 0 else 0.86)
				for k in 4:
					var giallo := Color(0.55, 0.42, 0.1) if (x * 4 + k) % 2 == 0 else Color(0.06, 0.055, 0.05)
					fb.quad(Vector3(x + k * 0.25, 0.025, zb), Vector3(x + k * 0.25 + 0.25, 0.025, zb), Vector3(x + k * 0.25 + 0.25, 0.025, zb + 0.14), Vector3(x + k * 0.25, 0.025, zb + 0.14), giallo)
			ob.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 0.03, y + 0.5)), Vector3(0.1, 0.03, 0.98), Color(0.13, 0.12, 0.12), 0.03, 8)
			continue
		fb.tri3(Vector3(x, 0, y), Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1), c00, c10, c11)
		fb.tri3(Vector3(x, 0, y), Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1), c00, c11, c01)
		# il disegno antiscivolo della ghisa: rombi rialzati a spina, piu chiari in cima (prendono la luce)
		var cc := (c00 + c10 + c11 + c01) * 0.25
		var rombo := Color(cc.r, cc.g, cc.b).lerp(LUCIDO, 0.14 + 0.08 * _nz(x * 2.0, y * 2.0))
		if cc.a < 0.99:
			rombo = rombo.lerp(Color(0.6, 0.2, 0.07), 1.0 - cc.a)
		for j in 2:
			for i in 2:
				var giro := PI * 0.25 if (i + j) % 2 == 0 else -PI * 0.25
				ob.box(Transform3D(Basis(Vector3.UP, giro), Vector3(x + 0.25 + i * 0.5, 0.012, y + 0.25 + j * 0.5)), Vector3(0.28, 0.012, 0.06), rombo, 0.02, 8)
		var giunto := Color(0.05, 0.04, 0.035)
		var sf := (y >> 1) % 2
		if (x + sf) % 3 == 0 and pav.has(c + Vector2i(-1, 0)) and not lava.has(c + Vector2i(-1, 0)):
			fb.quad(Vector3(x - 0.03, 0.006, y), Vector3(x + 0.03, 0.006, y), Vector3(x + 0.03, 0.006, y + 1), Vector3(x - 0.03, 0.006, y + 1), giunto)
			for s in [-1.0, 1.0]:      # i bordi consumati, lucidi
				fb.quad(Vector3(x + s * 0.03, 0.007, y), Vector3(x + s * 0.075, 0.007, y), Vector3(x + s * 0.075, 0.007, y + 1), Vector3(x + s * 0.03, 0.007, y + 1), GHISA.lerp(LUCIDO, 0.45))
			for s in [-1.0, 1.0]:
				ob.box(Transform3D(Basis.IDENTITY, Vector3(x + s * 0.13, 0.015, y + 0.5)), Vector3(0.08, 0.04, 0.08), Color(0.25, 0.245, 0.25), 0.05, 8)
		if y % 2 == 0 and pav.has(c + Vector2i(0, -1)) and not lava.has(c + Vector2i(0, -1)):
			fb.quad(Vector3(x, 0.006, y - 0.03), Vector3(x + 1, 0.006, y - 0.03), Vector3(x + 1, 0.006, y + 0.03), Vector3(x, 0.006, y + 0.03), giunto)
			for s in [-1.0, 1.0]:
				fb.quad(Vector3(x, 0.007, y + s * 0.03), Vector3(x + 1, 0.007, y + s * 0.03), Vector3(x + 1, 0.007, y + s * 0.075), Vector3(x, 0.007, y + s * 0.075), GHISA.lerp(LUCIDO, 0.45))
			for s in [-1.0, 1.0]:
				ob.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 0.015, y + s * 0.13)), Vector3(0.08, 0.04, 0.08), Color(0.25, 0.245, 0.25), 0.05, 8)
		# qua e la' una grata sul fuoco di sotto
		if _h(x * 7, y * 3) < 0.025 and not caldo.has(c) and _vicino_speciale(d, c) > 2:
			fb.quad(Vector3(x + 0.1, 0.004, y + 0.1), Vector3(x + 0.9, 0.004, y + 0.1), Vector3(x + 0.9, 0.004, y + 0.9), Vector3(x + 0.1, 0.004, y + 0.9), Color(0.75, 0.24, 0.04, 0.72))
			for i in 5:
				ob.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.14 + i * 0.18, 0.03, y + 0.5)), Vector3(0.06, 0.05, 0.84), FERRO, 0.04, 8)
			skin.decor_lights.append(Vector3(x + 0.5, 0.5, y + 0.5))
			skin.decor_light_par[Vector2i(roundi((x + 0.5) * 100.0), roundi((y + 0.5) * 100.0))] = [1.1, LUCE_LAVA]
	# la lava: una mesh a parte disegnata per pixel dal suo shader (placche di crosta e vene che scorrono, niente quadretti);
	# 2 x 2 pezzi per cella solo perche' si pieghi con la curvatura come il pavimento
	var lb := W3DBuilder.new()
	for c: Vector2i in lava:
		for sy in 2:
			for sx in 2:
				var x0 := c.x + sx * 0.5
				var y0 := c.y + sy * 0.5
				lb.quad(Vector3(x0, -0.32, y0), Vector3(x0 + 0.5, -0.32, y0), Vector3(x0 + 0.5, -0.32, y0 + 0.5), Vector3(x0, -0.32, y0 + 0.5), LAVA)
		# le sponde: ghisa annerita che scende alla lava, con il bordo acceso
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v: Vector2i = c + dd
			if lava.has(v) or not pav.has(v):
				continue
			var m0 := Vector3(c.x + 0.5, 0, c.y + 0.5) + Vector3(dd.x, 0, dd.y) * 0.5
			var lato := Vector3(dd.y, 0, dd.x) * 0.5
			var p0 := m0 - lato
			var p1 := m0 + lato
			fb.quad(p0, p1, p1 + Vector3(0, -0.34, 0), p0 + Vector3(0, -0.34, 0), Color(0.07, 0.045, 0.04))
			fb.quad(p0 + Vector3(0, -0.22, 0), p1 + Vector3(0, -0.22, 0), p1 + Vector3(0, -0.31, 0), p0 + Vector3(0, -0.31, 0), Color(0.85, 0.3, 0.05, 0.6))
			ob.box(Transform3D(Basis.IDENTITY, m0 + Vector3(dd.x, 0, dd.y) * 0.06 + Vector3(0, 0.05, 0)), Vector3(absf(lato.x) * 2.0 + 0.12 * absf(dd.x), 0.1, absf(lato.z) * 2.0 + 0.12 * absf(dd.y)), FERRO, 0.04, 8)      # il cordolo di ferro
		if c.x % 4 == 1 and c.y % 3 == 1:
			skin.decor_lights.append(Vector3(c.x + 0.5, 1.2, c.y + 0.5))
			skin.decor_light_par[Vector2i(roundi((c.x + 0.5) * 100.0), roundi((c.y + 0.5) * 100.0))] = [1.7, LUCE_LAVA]
	if lb.v.size() > 0:
		var mlava := MeshInstance3D.new()
		mlava.name = "Lava"
		mlava.mesh = lb.mesh()
		mlava.material_override = materiale_lava()
		mlava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.static_root.add_child(mlava)
	# i muri: mattone cotto, la cima a mattoni sfalsati, la trave di ferro lungo il bordo e i contrafforti
	wb.mat = W3DBuilder.M_ROCK      # mattoni anneriti e ferro sporco
	for y in range(-1, Game.MH + 1):
		for x in range(-1, Game.MW + 1):
			var c := Vector2i(x, y)
			if pav.has(c):
				continue
			var verso: Array = []
			var vicino := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if pav.has(c + Vector2i(dx, dy)):
						vicino = true
						if dx == 0 or dy == 0:
							verso.append(Vector2i(dx, dy))
			if not vicino:
				continue
			var wq := wb
			var hv := _h(x, y)
			var forte := not verso.is_empty() and (x * 3 + y * 5) % 7 == 0
			var h := 3.3 + hv * 0.3 + (0.9 if forte else 0.0)
			var base := MATTONE.lerp(MATTONE_SCURO, 0.35 + 0.5 * _nz(x, y, 1.5))
			wq.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, h * 0.5, y + 0.5)), Vector3(1.0, h, 1.0), _scuro(base, 0.55), 0.06, 8)
			for r in 4:      # la cima: mattoni a corsi sfalsati con la malta scura in mezzo
				var z0 := y + 0.125 + r * 0.25
				var sf := 0.25 if r % 2 == 1 else 0.0
				for k in 3:
					var x0 := x + sf + k * 0.5 - 0.25
					var x1 := minf(x0 + 0.47, x + 1.0)
					x0 = maxf(x0, x)
					if x1 - x0 < 0.12:
						continue
					var bc := base.lerp(MATTONE_SCURO, _h(x * 5 + k, y * 7 + r)) * (0.85 + 0.3 * _h(x + k, y + r * 3))
					bc.a = 1.0
					wq.box(Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, h + 0.03, z0)), Vector3(x1 - x0, 0.06, 0.22), bc, 0.05, 8)
			for vv: Vector2i in verso:
				# la trave di ferro sul bordo che guarda il pavimento, con i ribattini
				var bordo := Vector3(x + 0.5 + vv.x * 0.42, h + 0.08, y + 0.5 + vv.y * 0.42)
				var lungo := Vector3(1.0 if vv.x == 0 else 0.16, 0.14, 1.0 if vv.y == 0 else 0.16)
				wq.box(Transform3D(Basis.IDENTITY, bordo), lungo, FERRO, 0.04, 8)
				for s in [-0.3, 0.0, 0.3]:
					var rp := bordo + Vector3(s if vv.x == 0 else 0.0, 0.08, s if vv.y == 0 else 0.0)
					wq.box(Transform3D(Basis.IDENTITY, rp), Vector3(0.06, 0.04, 0.06), Color(0.32, 0.29, 0.26), 0.03, 8)
				_faccia(wq, x, y, vv, h)      # la faccia sul pavimento: mattoni, lamiere o pietra (da vicino, in prima persona)
				# a tratti, sulla faccia: tubi, cavi e scatole (ogni muro e' diverso)
				var pr := _h(x * 7 + vv.x * 3 + 1, y * 11 + vv.y * 5 + 2)
				var nv := Vector3(vv.x, 0, vv.y)
				var lat := Vector3(absf(float(vv.y)), 0, absf(float(vv.x)))
				var fc := Vector3(x + 0.5, 0, y + 0.5) + nv * 0.5
				var off := (_h(x + 5, y + 9) - 0.5) * 0.5
				var sz := func(l: float, hh: float, dp: float) -> Vector3:
					return Vector3(dp if vv.x != 0 else l, hh, l if vv.x != 0 else dp)
				if pr < 0.16:      # tubo verticale con le fascette
					var pc := fc + lat * off + nv * 0.07
					wq.box(Transform3D(Basis.IDENTITY, pc + Vector3(0, h * 0.5, 0)), sz.call(0.13, h, 0.13), Color(0.3, 0.14, 0.08) if pr < 0.08 else FERRO, 0.02, 8)
					for fy in [0.5, 1.3, 2.1, 2.9]:
						wq.box(Transform3D(Basis.IDENTITY, pc + Vector3(0, fy, 0)), sz.call(0.19, 0.07, 0.19), Color(0.36, 0.33, 0.3), 0.02, 8)
				elif pr < 0.3:      # tubo orizzontale su due staffe
					var py := 1.2 + _h(x + 2, y + 4) * 1.4
					var pc2 := fc + nv * 0.08 + Vector3(0, py, 0)
					wq.box(Transform3D(Basis.IDENTITY, pc2), sz.call(1.0, 0.12, 0.12), Color(0.3, 0.14, 0.08) if pr < 0.23 else FERRO, 0.02, 8)
					for sx in [-0.38, 0.38]:
						wq.box(Transform3D(Basis.IDENTITY, pc2 + lat * sx - nv * 0.04), sz.call(0.05, 0.2, 0.1), Color(0.32, 0.29, 0.26), 0.02, 8)
				elif pr < 0.44:      # un fascio di cavi che cala a festone
					var cy0 := 1.6 + _h(x + 8, y + 3) * 1.2
					for ci in 3:
						var cc := Color(0.07, 0.065, 0.06) if ci != 1 else Color(0.16, 0.045, 0.03)
						for sg in 12:
							var u0 := -0.45 + sg * 0.075
							var u1 := u0 + 0.075
							var y0 := cy0 - 0.15 * (1.0 - pow(u0 / 0.45, 2.0)) - ci * 0.05
							var y1 := cy0 - 0.15 * (1.0 - pow(u1 / 0.45, 2.0)) - ci * 0.05
							var mid := fc + nv * (0.04 + ci * 0.025) + lat * ((u0 + u1) * 0.5) + Vector3(0, (y0 + y1) * 0.5, 0)
							var ang := atan2(y1 - y0, 0.075)
							wq.box(Transform3D(Basis(nv, -ang if (vv.x + vv.y) > 0 else ang), mid), sz.call(0.085, 0.02, 0.02), cc, 0.0, 8)
				elif pr < 0.52:      # scatola di derivazione con la griglia
					var bc := fc + lat * off + nv * 0.1 + Vector3(0, 1.4 + _h(x + 1, y + 6) * 1.0, 0)
					wq.box(Transform3D(Basis.IDENTITY, bc), sz.call(0.42, 0.34, 0.2), Color(0.17, 0.17, 0.16), 0.02, 8)
					for gi in 3:
						wq.box(Transform3D(Basis.IDENTITY, bc + Vector3(0, -0.08 + gi * 0.08, 0) + nv * 0.105), sz.call(0.3, 0.02, 0.02), Color(0.04, 0.035, 0.03), 0.0, 8)
			if forte:      # il contrafforte: una fascia di ferro e la cima annerita dal fumo
				wq.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, h - 0.4, y + 0.5)), Vector3(1.08, 0.18, 1.08), FERRO, 0.04, 8)
				wq.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, h + 0.1, y + 0.5)), Vector3(0.9, 0.12, 0.9), FULIGGINE, 0.05, 8)
	# le bocche di forno: sporgono dal muro, brace dentro, la cappa e il camino acceso in cima
	for p: Dictionary in d["punti"]:
		if p["k"] != "forno":
			continue
		var w: Vector2i = p["muro"]
		if w == Vector2i.ZERO:
			continue
		var q: Vector2 = p["pos"] / 16.0
		var yaw := atan2(float(-w.x), float(-w.y))
		var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, 0, q.y) + Vector3(w.x, 0, w.y) * 0.5)
		_pz(wb, t, Vector3(0, 0.9, -0.05), Vector3(1.7, 1.8, 0.7), MATTONE * 0.9)
		_pz(wb, t, Vector3(0, 0.75, 0.31), Vector3(1.0, 1.0, 0.04), Color(0.03, 0.02, 0.02))      # la bocca buia
		_pz(ob, t, Vector3(0, 0.38, 0.27), Vector3(0.86, 0.2, 0.1), Color(1.0, 0.45, 0.08, 0.35))      # la brace
		_pz(ob, t, Vector3(0, 0.78, 0.31), Vector3(0.7, 0.5, 0.03), Color(0.9, 0.3, 0.05, 0.6))
		_pz(wb, t, Vector3(0, 1.32, 0.33), Vector3(1.2, 0.14, 0.12), FERRO)      # l'architrave
		_pz(wb, t, Vector3(0, 2.7, -0.15), Vector3(1.3, 1.9, 0.9), MATTONE_SCURO)      # la cappa
		_pz(wb, t, Vector3(0, 4.0, -0.25), Vector3(0.8, 1.0, 0.7), MATTONE_SCURO * 0.8)      # il camino
		_pz(ob, t, Vector3(0, 4.51, -0.25), Vector3(0.5, 0.03, 0.4), Color(0.6, 0.16, 0.04, 0.8))      # il fuoco in cima al camino
		var lp: Vector3 = t * Vector3(0, 0.8, 0.9)
		skin.decor_lights.append(lp)
		skin.decor_light_par[Vector2i(roundi(lp.x * 100.0), roundi(lp.z * 100.0))] = [2.9, LUCE_FORNO]
	# gli arredi della forgia (segnaposto "ArrediForgia" nella scena)
	for a: Array in d["arredi"]:
		var pa: Vector2 = a[0]
		var t := Transform3D(Basis(Vector3.UP, float(a[1])), Vector3(pa.x, 0, pa.y))
		_arredo(skin, ob, t, str(a[2]))
	# i ganci: pali di ferro piantati oltre la lava, con l'anello in cima
	for p: Dictionary in d["punti"]:
		var q: Vector2 = p["pos"] / 16.0
		match str(p["k"]):
			"gancio":
				ob.cyl(Transform3D(Basis.IDENTITY, Vector3(q.x, 0, q.y)), 0.09, 0.07, 2.1, 8, Color(0.2, 0.19, 0.2), 0.05, true)
				ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 2.1, q.y)), Vector3(0.36, 0.08, 0.36), Color(0.36, 0.33, 0.3), 0.05, 8)
				ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 0.06, q.y)), Vector3(0.5, 0.12, 0.5), Color(0.14, 0.12, 0.12), 0.1, 8)
			"scala":
				_scala(ob, q, str(p["nome"]))
			"valvola":
				_valvola(ob, Vector3(q.x, 0, q.y))
			"deposito":
				ob.cyl(Transform3D(Basis.IDENTITY, Vector3(q.x, 0, q.y - 0.6)), 1.3, 1.2, 2.6, 14, Color(0.2, 0.18, 0.17), 0.05, true)
				for hh in [0.5, 1.3, 2.1]:
					ob.cyl(Transform3D(Basis.IDENTITY, Vector3(q.x, hh, q.y - 0.6)), 1.34, 1.34, 0.12, 14, Color(0.33, 0.27, 0.2), 0.03, false)
				ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 1.35, q.y + 0.65)), Vector3(0.5, 0.7, 0.08), Color(0.3, 0.85, 1.0, 0.35), 0.0, 8)      # la spia del carburante del tempo
	# il tubo del carburante (vero e finti) corre basso lungo il pavimento
	var tubi: Array = [d["tubo"]] + d["finti"]
	for ti in tubi.size():
		var via: Array = tubi[ti]
		var cima := Color(0.5, 0.7, 0.82) if ti == 0 else Color(0.38, 0.33, 0.27)      # il tubo vero e' freddo: brina in cima
		for i in range(1, via.size()):
			var a: Vector2 = via[i - 1]
			var b: Vector2 = via[i]
			var mid := (a + b) * 0.5
			var lungo := a.distance_to(b) + 0.3
			var bas := Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y))
			ob.box(Transform3D(bas, Vector3(mid.x, 0.22, mid.y)), Vector3(0.3, 0.3, lungo), Color(0.27, 0.25, 0.23), 0.04, 8)
			ob.box(Transform3D(bas, Vector3(mid.x, 0.38, mid.y)), Vector3(0.1, 0.04, lungo), cima, 0.04, 8)
			if ti == 0:      # il tubo vero ha la brina anche ai lati: si riconosce da lontano
				ob.box(Transform3D(bas, Vector3(mid.x, 0.3, mid.y)), Vector3(0.34, 0.03, lungo), Color(0.42, 0.58, 0.68), 0.05, 8)


static func _scala(ob: W3DBuilder, q: Vector2, nome: String) -> void:
	# la bocca della scala: un pozzo scuro con i gradini che scendono e il parapetto di ferro
	ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 0.02, q.y)), Vector3(1.8, 0.04, 1.8), Color(0.015, 0.012, 0.012), 0.0, 8)
	for i in 4:
		ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x, 0.05, q.y - 0.7 + i * 0.4)), Vector3(1.4, 0.04, 0.16), Color(0.12, 0.1, 0.09).lerp(Color(0.02, 0.02, 0.02), i / 3.0), 0.0, 8)
	for s in [-1.0, 1.0]:
		ob.box(Transform3D(Basis.IDENTITY, Vector3(q.x + s * 0.95, 0.5, q.y)), Vector3(0.08, 1.0, 1.8), Color(0.28, 0.24, 0.2), 0.03, 8)
	if nome.ends_with("1") or nome.ends_with("2"):
		pass


static func _h(x: int, y: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)


## la faccia di un muro che guarda il pavimento (la si vede da vicino in prima persona). Tre fatture a zone di 3 x 3 celle,
## cosi' le pareti non sono tutte uguali: mattoni sfalsati col rilievo, lamiere ribattute con colature di ruggine, blocchi di
## pietra sbrecciata. Ogni pezzo e' una lastra sottile col solo lato in vista (2 triangoli); la malta e' il muro dietro.
static func _faccia(wq: W3DBuilder, x: int, y: int, vv: Vector2i, h: float) -> void:
	var nv := Vector3(vv.x, 0, vv.y)
	var lat := Vector3(absf(float(vv.y)), 0, absf(float(vv.x)))
	var fc := Vector3(x + 0.5, 0, y + 0.5) + nv * 0.5
	var lato := 0 if vv.x > 0 else (1 if vv.x < 0 else (4 if vv.y > 0 else 5))
	var skip := 63 & ~(1 << lato)
	var seme := x * 31 + y * 17 + vv.x * 5 + vv.y * 7
	var tipo := _h(int(floorf(x / 3.0)) + 11, int(floorf(y / 3.0)) + 5)
	var pz := func(u: float, yy: float, lu: float, hh: float, dp: float, col: Color) -> void:
		var c := fc + lat * u + Vector3(0, yy, 0) + nv * (dp * 0.5)
		var sz := Vector3(dp if vv.x != 0 else lu, hh, lu if vv.x != 0 else dp)
		wq.box(Transform3D(Basis.IDENTITY, c), sz, col, 0.03, skip)
	if tipo < 0.55:      # mattoni: corsi sfalsati, ogni mattone col suo tono e il suo rilievo, qualcuno mancante o sbrecciato
		var righe := int(h / 0.25)
		for r in righe:
			var yy := 0.125 + r * 0.25
			var sfal := 0.25 if r % 2 == 1 else 0.0
			var fuliggine := lerpf(1.05, 0.5, clampf(yy / h, 0.0, 1.0))      # il fumo annerisce verso l'alto
			for k in range(-1, 3):
				var cx := -0.25 + sfal + k * 0.5
				var lo := maxf(cx - 0.235, -0.5)
				var hi := minf(cx + 0.235, 0.5)
				if hi - lo < 0.1:
					continue
				var n := _h(seme + r * 13 + k * 7, r * 3 + k + 40)
				var col := MATTONE.lerp(MATTONE_SCURO, n) * (0.78 + 0.4 * _h(seme + k, r * 5 + 3)) * fuliggine
				col.a = 1.0
				var dp := 0.03 + 0.035 * _h(seme + r, k * 9 + 1)
				if n > 0.975:      # mattone caduto: resta il buco scuro
					col = MATTONE_SCURO * 0.3
					col.a = 1.0
					dp = 0.004
				elif n < 0.05:      # mattone annerito dal fuoco
					col = Color(0.07, 0.055, 0.05)
				pz.call((lo + hi) * 0.5, yy, hi - lo, 0.215 + 0.02 * _h(seme + k, r), dp, col)
	elif tipo < 0.8:      # lamiere ribattute: pannelli 1 x 1,1 con 4 ribattini e colate di ruggine
		var pannelli := int(ceilf(h / 1.1))
		for r in pannelli:
			var yy := 0.55 + r * 1.1
			var n := _h(seme + r * 5, r + 90)
			var col := Color(0.2, 0.2, 0.22).lerp(RUGGINE, 0.15 + 0.5 * n * n) * (0.7 + 0.4 * _h(seme + r, 7))
			col.a = 1.0
			pz.call(0.0, yy, 0.95, 1.05, 0.03, col)
			for sx in [-0.4, 0.4]:
				for sy in [-0.45, 0.45]:
					pz.call(sx, yy + sy, 0.055, 0.055, 0.055, Color(0.34, 0.31, 0.28))
			if _h(seme + r * 3, 61) < 0.5:      # colata di ruggine dal ribattino in alto
				var u := (_h(seme, r + 33) - 0.5) * 0.7
				var lg := 0.3 + 0.55 * _h(seme + r, 71)
				pz.call(u, yy + 0.45 - lg * 0.5, 0.05 + 0.05 * _h(seme, r), lg, 0.04, Color(0.2, 0.09, 0.045))
	else:      # blocchi di pietra: assise alte 0,36 con giunti irregolari e qualche scheggiatura
		var assise := int(h / 0.36)
		for r in assise:
			var yy := 0.18 + r * 0.36
			var taglio := (_h(seme + r * 11, 17) - 0.5) * 0.5
			for pezzo in 2:
				var lo := -0.5 if pezzo == 0 else taglio + 0.02
				var hi := taglio - 0.02 if pezzo == 0 else 0.5
				if hi - lo < 0.12:
					continue
				var n := _h(seme + r * 7 + pezzo * 3, 23)
				var col := Color(0.3, 0.25, 0.22).lerp(Color(0.18, 0.15, 0.14), n) * lerpf(1.0, 0.55, clampf(yy / h, 0.0, 1.0))
				col.a = 1.0
				pz.call((lo + hi) * 0.5, yy, hi - lo, 0.34, 0.035 + 0.04 * _h(seme + pezzo, r + 5), col)
				if n > 0.8:      # una scheggiatura scura sullo spigolo
					pz.call(lo + 0.06, yy + 0.1, 0.1, 0.1, 0.06, Color(0.09, 0.075, 0.07))
	# fuliggine: una striscia scura che cola dall'alto, su meta' delle facce
	if _h(seme, 55) < 0.5:
		var lg := 0.7 + 1.3 * _h(seme, 56)
		pz.call((_h(seme, 57) - 0.5) * 0.7, h - lg * 0.5, 0.07 + 0.13 * _h(seme, 58), lg, 0.05, Color(0.1, 0.085, 0.08))
	# lo zoccolo: una fascia bassa annerita e arrugginita
	pz.call(0.0, 0.1, 1.0, 0.2, 0.08, Color(0.1, 0.07, 0.06))


## un pezzo in coordinate locali di t (z avanti = lontano dal muro)
static func _pz(b: W3DBuilder, t: Transform3D, at: Vector3, size: Vector3, col: Color, giro := 0.0) -> void:
	b.box(t * Transform3D(Basis(Vector3.UP, giro), at), size, col, 0.05, 8)


static func _scuro(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## a quante celle (al massimo 3) c'e' qualcosa di speciale: lava, presse, nastri, scale, ganci
static func _vicino_speciale(d: Dictionary, c: Vector2i) -> int:
	var best := 3
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var q := c + Vector2i(dx, dy)
			if (d["lava"] as Dictionary).has(q) or (d["presse_c"] as Dictionary).has(q) or (d["est"] as Dictionary).has(q) or (d["ovest"] as Dictionary).has(q):
				best = mini(best, maxi(absi(dx), absi(dy)))
	return best


## gli arredi: carbone, lingotti, botte per tempra, crogiolo, incudine, rastrelliera di tenaglie
static func _arredo(skin, ob: W3DBuilder, t: Transform3D, k: String) -> void:
	ob.mat = W3DBuilder.M_WOOD if k in ["botte", "rastrelliera", "incudine"] else W3DBuilder.M_ROCK
	var legno := Color(0.24, 0.15, 0.09)
	match k:
		"carbone":
			for i in 6:
				var a := TAU * i / 6.0
				var r := 0.18 + 0.12 * _h(i, 3)
				ob.rock(t * Vector3(cos(a) * r, 0.12 + (0.1 if i % 2 == 0 else 0.0), sin(a) * r - 0.1), Vector3(0.36, 0.26, 0.32), Color(0.06, 0.055, 0.05), 0.2, 0.4, a)
			ob.rock(t * Vector3(0, 0.3, -0.1), Vector3(0.4, 0.3, 0.36), Color(0.07, 0.06, 0.055), 0.2, 0.4, 1.0)
			for i in 3:
				_pz(ob, t, Vector3(-0.2 + i * 0.2, 0.2 + 0.08 * i, 0.15 - i * 0.12), Vector3(0.08, 0.06, 0.08), Color(1.0, 0.4, 0.08, 0.4))
		"lingotti":
			for r in 3:
				for i in 3 - r:
					var lato := r % 2 == 1
					var o := -0.24 * (2 - r) * 0.5 + i * 0.24
					_pz(ob, t, Vector3(o if not lato else 0.0, 0.07 + r * 0.13, 0.0 if not lato else o), Vector3(0.2, 0.12, 0.55) if not lato else Vector3(0.55, 0.12, 0.2), Color(0.36, 0.32, 0.28).lerp(Color(0.45, 0.3, 0.16), _h(r, i)))
		"botte":
			ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 0.36, 0.33, 0.82, 10, legno, 0.06, true)
			for hh in [0.12, 0.62]:
				ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, hh, 0)), 0.38, 0.37, 0.07, 10, FERRO, 0.03, false)
			ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0)), 0.3, 0.3, 0.03, 10, Color(0.03, 0.04, 0.045), 0.0, true)      # l'acqua nera della tempra
		"crogiolo":
			for i in 3:
				var a := TAU * i / 3.0
				ob.box(t * Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP).normalized(), 0.25), Vector3(cos(a) * 0.28, 0.35, sin(a) * 0.28)), Vector3(0.06, 0.75, 0.06), FERRO, 0.03, 8)
			ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), 0.2, 0.3, 0.38, 10, Color(0.2, 0.18, 0.17), 0.05, true)
			ob.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.87, 0)), 0.25, 0.25, 0.03, 10, Color(1.0, 0.55, 0.12, 0.35), 0.0, true)
			var lp: Vector3 = t * Vector3(0, 1.0, 0)
			skin.decor_lights.append(lp)
			skin.decor_light_par[Vector2i(roundi(lp.x * 100.0), roundi(lp.z * 100.0))] = [1.3, LUCE_LAVA]
		"incudine":
			_pz(ob, t, Vector3(0, 0.22, 0), Vector3(0.4, 0.44, 0.34), legno)      # il ceppo
			_pz(ob, t, Vector3(0, 0.5, 0), Vector3(0.26, 0.14, 0.2), FERRO)
			_pz(ob, t, Vector3(0, 0.64, 0), Vector3(0.62, 0.14, 0.26), Color(0.22, 0.21, 0.21))
			_pz(ob, t, Vector3(0.4, 0.66, 0), Vector3(0.22, 0.08, 0.12), Color(0.22, 0.21, 0.21))      # il corno
			_pz(ob, t, Vector3(0.1, 0.75, 0.05), Vector3(0.38, 0.04, 0.05), Color(0.3, 0.27, 0.24), 0.4)      # un martello posato
		_:      # rastrelliera addossata al muro, con tenaglie e martelli appesi
			_pz(ob, t, Vector3(0, 0.75, -0.38), Vector3(1.1, 0.08, 0.1), legno)
			_pz(ob, t, Vector3(0, 1.45, -0.38), Vector3(1.1, 0.08, 0.1), legno)
			for s in [-0.5, 0.5]:
				_pz(ob, t, Vector3(s, 0.8, -0.4), Vector3(0.08, 1.6, 0.08), legno)
			for i in 4:
				_pz(ob, t, Vector3(-0.36 + i * 0.24, 1.0, -0.32), Vector3(0.04, 0.8, 0.04), FERRO, 0.1 * (i - 1.5))
				_pz(ob, t, Vector3(-0.36 + i * 0.24, 0.62, -0.3), Vector3(0.12, 0.08, 0.08), FERRO)


# ------------------------------------------------------------------ lo stato
func _ready() -> void:
	var st: Dictionary = main.persist.get(KEY, {})
	saracinesca = bool(st.get("saracinesca", false))
	_blocchi(main, saracinesca, false)
	piano = piano_di(Vector2i(main.player.position / 16.0))


func _salva() -> void:
	main.persist[KEY] = {"saracinesca": saracinesca}


func _exit_tree() -> void:
	_ronde_giu()
	if main != null and main.area == AREA:
		_luci_quadro(false)
	_look_salvato.clear()      # in un'altra area l'aspetto e' gia' il suo: niente da rimettere
	if vista != null and is_instance_valid(vista):
		vista.queue_free()


func _process(dt: float) -> void:
	if main == null or main.area != AREA:
		return
	clock += dt
	_vista(dt)
	if fase in ["andata", "fuga"] and esattore == null and ronde.is_empty() and main.state == "play" and main.skin is W3DSkin:
		_ronde_su()
	_lanterne()
	if main.state != "play":
		return
	var pl = main.player
	if indietro:
		_riavvolgi()
		return
	if volo > 0.0:
		volo = maxf(0.0, volo - dt / VOLO)
		var k := 1.0 - volo
		pl.position = volo_da.lerp(volo_a, k * k * (3.0 - 2.0 * k))
		pl.inv = maxf(float(pl.inv), 0.2)
		return
	if fase == "fine":
		_fine_t += dt
		if _fine_t > 2.6:
			main.change_area("world")
		return
	if fase in ["andata", "fuga", "esattore"]:
		if modo == "manometri":
			_manometri(dt)
			_ronde(dt)
			return
		if modo == "tubo":
			_tubo(dt)
			return
		_nastri(dt)
		_presse()
		_lava()
		_colata(dt)
		_scale()
		if not indietro and not (carica()["lava"] as Dictionary).has(_cella()):
			sicuro = main.player.position
		_registra(dt)
		_ronde(dt)
		if Input.is_action_just_pressed("interact") and _azione_testo() != "":
			_azione()


# ------------------------------------------------------------------ le ronde
## I sorveglianti delle Forge girano con la lanterna come le ronde del Sanatorio (furtivo.gd: stessa luce, stesso cono,
## stesso passo e stesso sospetto); qui pero' chi viene visto torna indietro nel tempo, niente allarme ne' rinforzi.
## Due per piano, sui passaggi obbligati. [piano, punti (celle del piano), sfasamento lungo il giro]
const RONDE := [
	[0, [Vector2(3.5, 16.5), Vector2(19.5, 16.5)], 0.0],
	[0, [Vector2(19.5, 6.5), Vector2(6.5, 6.5)], 0.5],
	[1, [Vector2(2.5, 8.5), Vector2(19.5, 8.5)], 0.3],
	[1, [Vector2(12.5, 21.5), Vector2(19.5, 21.5), Vector2(19.5, 23.5), Vector2(12.5, 23.5)], 0.0],
	[2, [Vector2(2.5, 16.5), Vector2(19.5, 16.5)], 0.6],
	[2, [Vector2(12.5, 10.5), Vector2(19.5, 10.5)], 0.0],
]
const RONDA := "ghoul"
const FUGA_SVELTE := 1.4           # nella fuga le ronde vanno piu' svelte
const ORIGINE := [Vector2(2, 2), Vector2(28, 2), Vector2(54, 2)]
var ronde: Array = []              # come Stealth.guards: {e, path, i, wait, face, sus, said, hp0, light, halo, cone, cmat}
var ciechi := false                # prove: le ronde non vedono


func _ronde_su() -> void:
	for r: Array in RONDE:
		var pts: Array = []
		for q: Vector2 in r[1]:
			pts.append(Stealth._free_spot(main, (ORIGINE[int(r[0])] + q) * 16.0))
		var e: Enemy = main.spawn_enemy(RONDA, pts[0], 1.0, false, Color.WHITE)
		if e == null:
			continue
		e.set_meta("ronda", true)
		e.set_meta("sorvegliante", true)
		e.awake = false
		var g := {"e": e, "path": pts, "i": 0, "wait": 0.0, "face": 0.0, "sus": 0.0, "said": false, "hp0": e.hp}
		var at := int(float(r[2]) * pts.size()) % pts.size()
		e.position = pts[at]
		g["i"] = (at + 1) % pts.size()
		g["face"] = ((pts[g["i"]] as Vector2) - e.position).angle()
		e.set_meta("guarda", Vector2.from_angle(float(g["face"])))
		Stealth._lantern(main, g)
		ronde.append(g)


func _ronde_giu() -> void:
	for g: Dictionary in ronde:
		for k in ["light", "halo", "cone"]:
			if g.has(k) and is_instance_valid(g[k]):
				(g[k] as Node).queue_free()
	ronde.clear()


func _ronde(dt: float) -> void:
	var k := FUGA_SVELTE if fase == "fuga" else 1.0
	for g: Dictionary in ronde:
		var e = g["e"]
		if not is_instance_valid(e) or e.dying:
			continue
		if e.awake or e.hp < float(g["hp0"]) - 0.01:      # colpita o svegliata: l'ha vista, e il tempo torna indietro
			e.awake = false
			e.hp = float(g["hp0"])
			_visto(e)
			return
		Stealth._patrol(main, g, dt * k)
		if indietro or volo > 0.0 or ciechi:
			continue
		var seen := Stealth.exposure(main, e.position, float(g["face"]))
		if seen > 0.0:
			g["sus"] = float(g["sus"]) + seen * dt / Stealth.FILL
			if float(g["sus"]) >= Stealth.DOUBT and not bool(g["said"]):
				g["said"] = true
				main.popup(e.position + Vector2(0, -26), "?", Color(1.0, 0.85, 0.3))
		else:
			g["sus"] = maxf(0.0, float(g["sus"]) - Stealth.DRAIN * dt)
			if float(g["sus"]) <= 0.0:
				g["said"] = false
		if float(g["sus"]) >= 1.0:
			_visto(e)
			return


func _visto(e: Enemy) -> void:
	main.popup(e.position + Vector2(0, -26), "!", Color(1.0, 0.25, 0.2))
	for g: Dictionary in ronde:
		g["sus"] = 0.0
		g["said"] = false
	_indietro("TI HANNO VISTO")


## come Stealth._lanterns, per le ronde delle Forge
func _lanterne() -> void:
	if not (main.skin is W3DSkin):
		return
	var sk: W3DSkin = main.skin
	for g: Dictionary in ronde:
		var e = g["e"]
		if not is_instance_valid(e) or not g.has("light"):
			continue
		var p: Vector2 = e.position / 16.0
		var face := float(g["face"])
		var hand := Vector3(p.x + cos(face) * 0.35, 1.5, p.y + sin(face) * 0.35)
		var sp: SpotLight3D = g["light"]
		sp.position = hand
		var aim := Vector3(p.x + cos(face) * 4.0, 0.0, p.y + sin(face) * 4.0)
		sp.look_at(aim, Vector3.UP)
		(g["halo"] as OmniLight3D).position = hand
		var cone: MeshInstance3D = g["cone"]
		cone.position = Vector3(p.x, 0.06, p.y)
		cone.rotation.y = -face
		var s := clampf(float(g["sus"]), 0.0, 1.0)
		(g["cmat"] as ShaderMaterial).set_shader_parameter("tint", Color(1.0, lerpf(0.7, 0.2, s), lerpf(0.3, 0.12, s), 1.0))
		(g["cmat"] as ShaderMaterial).set_shader_parameter("fade", 0.3 + 0.25 * s)



## la valvola del vapore: montante flangiato, corpo, e il volante vero (cerchio, razze, perno): il disco pieno, in prima
## persona, sembrava una palla rossa su un bastone
static func _valvola(ob: W3DBuilder, p: Vector3) -> void:
	var ghisa := Color(0.15, 0.135, 0.125)
	var ruggine := Color(0.20, 0.075, 0.052)
	ob.cyl(Transform3D(Basis.IDENTITY, p), 0.21, 0.19, 0.07, 8, ghisa, 0.05, true)
	ob.cyl(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.07, 0)), 0.09, 0.085, 0.66, 8, ghisa, 0.05, true)
	ob.cyl(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.40, 0)), 0.13, 0.13, 0.06, 8, ruggine, 0.05, true)
	ob.palla(p + Vector3(0, 0.84, 0), Vector3(0.15, 0.17, 0.14), ghisa, 8, 5, 0.04)
	var c := p + Vector3(0, 0.95, 0.20)
	ob.tubo([p + Vector3(0, 0.88, 0.08), c + Vector3(0, 0, 0.05)], [0.045, 0.04], 6, ghisa, 0.0)
	var giro: Array = []
	var gr: Array = []
	for k in 17:
		var a := TAU * k / 16.0
		giro.append(c + Vector3(cos(a), sin(a), 0.0) * 0.31)
		gr.append(0.034)
	ob.tubo(giro, gr, 6, ruggine, 0.04, false, 0.0)
	for k in 5:
		var a := TAU * k / 5.0 + 0.35
		var d := Vector3(cos(a), sin(a), 0.0)
		ob.tubo([c + d * 0.05, c + d * 0.17 + Vector3(0, 0, 0.02), c + d * 0.30], [0.026, 0.019, 0.022], 5, ruggine, 0.0, false)
	ob.palla(c + Vector3(0, 0, 0.03), Vector3(0.075, 0.075, 0.05), ghisa, 8, 4, 0.0)

# ------------------------------------------------------------------ i manometri, in prima persona
## Davanti al quadro si passa in prima persona (W3DSkin.fpv, concessa nelle Forge): i tre aghi oscillano, ognuno col
## suo ritmo; il tasto azione ferma l'ago di turno, che deve stare sulla fascia verde in alto. Fuori tacca la pressione
## scappa (sbuffi di vapore) e si ricomincia dal primo. Tre aghi fermi: si resta un attimo a guardare la saracinesca che
## sale, poi si torna dall'alto. Indietro (giu') si lascia il quadro.
## Il quadro e' la scena QUADRO (forge_manometri_costruisci.gd, poi si ritocca nell'editor), messa al segnaposto
## "Manometri": aghi, spie, vetri, sfiati e la lampada si cercano per nome.
const QUADRO := "res://scenes/forge/manometri.tscn"
const TACCA := 0.32                # radianti: quanto vicino alla tacca deve fermarsi l'ago
const USCITA := 1.6                # secondi davanti al quadro dopo il terzo ago
var modo := ""                     # "" dall'alto, "manometri" davanti al quadro
var aghi := 0                      # aghi gia' fermi
var quadro: Node3D
var _fermo := Vector2.ZERO
var _aghi3: Array = []
var _spie3: Array = []
var _vetri: Array = []             # i vetri veri dei quadranti: solo in prima persona (non si piegano col mondo)
var _sbuffi: Array = []            # per ogni sfiato: [vapore continuo, sbuffo]
var _uscita := 0.0
var _look_salvato := {}
# il tubo del carburante al terzo piano: il fumo nasconde il labirinto dall'alto, in prima persona si segue la brina
const TUBO_VIA := 1.5              # celle dall'inizio del tubo da cui si puo' cominciare a seguirlo
const TUBO_FINE := 2.0             # celle dal deposito: il tubo e' finito
const BRINA := 14                  # sbuffi di brina che corrono lungo il tubo vero, verso il deposito
var tubo_fatto := false
var fumo: MeshInstance3D
var brina: Array = []
var _velo := 1.0
static var _mat_vap: StandardMaterial3D


func ago(i: int) -> float:
	return sin(clock * (1.6 + 0.55 * i) + i * 2.0) * 2.2


func _entra_manometri() -> void:
	var man := punto("Manometri")
	var sk = main.skin
	if man.is_empty() or not sk is W3DSkin:
		return
	_fermo = man["pos"] + Vector2(0, 1.25 * 16.0)
	main.player.position = _fermo
	modo = "manometri"
	aghi = 0
	_uscita = 0.0
	(sk as W3DSkin).fpv_set(true)
	(sk as W3DSkin).fpv_yaw = 0.0
	(sk as W3DSkin).fpv_pitch = -0.33
	_luci_quadro(true)


func _esci_fpv() -> void:
	modo = ""
	_uscita = 0.0
	_luci_quadro(false)
	if main.skin is W3DSkin:
		(main.skin as W3DSkin).fpv_set(false)


## davanti al quadro meno luce dall'eroe e dall'ambiente, cosi' la lampada del quadro modella ghiere, tubi e aghi con
## le sue ombre (e' l'aspetto dell'area, che W3DSkin rilegge a ogni fotogramma); dall'alto si rimette com'era
func _luci_quadro(on: bool) -> void:
	if main == null:
		return
	var look: Dictionary = main.area_look
	if on:
		if _look_salvato.is_empty():
			for k: String in ["luce_eroe", "luce_ambiente", "esposizione", "energia_torce"]:
				_look_salvato[k] = look.get(k, null)
		look["luce_eroe"] = 0.12
		var amb = _look_salvato["luce_ambiente"]
		look["luce_ambiente"] = (float(amb) if amb != null else 0.44) * 0.32
		look["esposizione"] = 0.78
		var tor = _look_salvato["energia_torce"]
		look["energia_torce"] = (float(tor) if tor != null else 3.4) * 0.45
	elif not _look_salvato.is_empty():
		for k: String in _look_salvato:
			if _look_salvato[k] == null:
				look.erase(k)
			else:
				look[k] = _look_salvato[k]
		_look_salvato.clear()


## dove comincia il tubo vero (pixel), e dove finisce
func tubo_inizio() -> Vector2:
	var t: Array = carica()["tubo"]
	return (t[0] as Vector2) * 16.0 if not t.is_empty() else Vector2.INF


func tubo_fondo() -> Vector2:
	var t: Array = carica()["tubo"]
	return (t[t.size() - 1] as Vector2) * 16.0 if not t.is_empty() else Vector2.INF


func _entra_tubo() -> void:
	var sk = main.skin
	if not sk is W3DSkin:
		return
	modo = "tubo"
	(sk as W3DSkin).fpv_set(true)
	(sk as W3DSkin).fpv_yaw = 0.0        # il tubo parte verso nord
	(sk as W3DSkin).fpv_pitch = -0.4     # lo sguardo basso, sul tubo


## in prima persona si cammina come sempre (avanti e' dove si guarda); il tubo vero ha la brina che corre verso il deposito
func _tubo(dt: float) -> void:
	_ronde(dt)
	_registra(dt)
	if Input.is_action_just_pressed("interact"):
		_esci_fpv()
		return
	if main.player.position.distance_to(tubo_fondo()) < TUBO_FINE * 16.0:
		tubo_fatto = true
		_esci_fpv()
		main.snd("step")
		main.say("IL DEPOSITO. ORA SI RUBA")


func _manometri(dt: float) -> void:
	main.player.position = _fermo
	if main.skin is W3DSkin:
		(main.skin as W3DSkin).fpv_yaw = 0.0
		(main.skin as W3DSkin).fpv_pitch = -0.33
	if _uscita > 0.0:      # il terzo ago e' fermo: si guarda la saracinesca che sale, poi si torna dall'alto
		_uscita -= dt
		if _uscita <= 0.0:
			_esci_fpv()
		return
	if Input.is_action_just_pressed("interact"):
		ferma_ago()
	elif Input.is_action_just_pressed("move_down"):
		_esci_fpv()


func ferma_ago() -> void:
	if _uscita > 0.0 or aghi >= 3:
		return
	if absf(ago(aghi)) < TACCA:
		aghi += 1
		main.snd("step")
		if aghi >= 3:
			saracinesca = true
			_blocchi(main, true, false)
			_salva()
			main.snd("slam")
			main.shake(4.0)
			_uscita = USCITA
	else:
		aghi = 0          # la pressione scappa: sbuffi di vapore dai giunti, e da capo
		main.snd("slam")
		main.shake(5.0)
		for s: Array in _sbuffi:
			(s[1] as CPUParticles3D).restart()


## il vapore che sfiata dai giunti del quadro: un filo continuo (in prima persona) o uno sbuffo quando la pressione scappa
func _vapore(dove: Node3D, sbuffo: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.local_coords = false
	p.emitting = false
	p.one_shot = sbuffo
	p.amount = 28 if sbuffo else 10
	p.lifetime = 1.3 if sbuffo else 1.8
	p.explosiveness = 0.85 if sbuffo else 0.0
	p.direction = Vector3(0, 0.6, 1.0)
	p.spread = 35.0 if sbuffo else 16.0
	p.initial_velocity_min = 0.9 if sbuffo else 0.15
	p.initial_velocity_max = 1.8 if sbuffo else 0.35
	p.gravity = Vector3(0, 0.35, 0)
	p.damping_min = 0.8
	p.damping_max = 1.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var cresce := Curve.new()
	cresce.add_point(Vector2(0.0, 0.25))
	cresce.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = cresce
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	p.color_ramp = ramp
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32) if sbuffo else Vector2(0.2, 0.2)
	qm.material = _materiale_vapore()
	p.mesh = qm
	dove.add_child(p)
	return p


static func _materiale_vapore() -> StandardMaterial3D:
	if _mat_vap == null:
		_mat_vap = StandardMaterial3D.new()
		_mat_vap.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_vap.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_vap.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_vap.vertex_color_use_as_albedo = true
		_mat_vap.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_vap.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_vap.albedo_color = Color(0.78, 0.76, 0.74, 0.5)
		_mat_vap.albedo_texture = W3DFx.halo_tex()
	return _mat_vap


# ------------------------------------------------------------------ cosa si fa col tasto azione
func _vicino_gancio() -> Dictionary:
	var pl: Vector2 = main.player.position
	var meglio := {}
	var vicino := GANCIO * 16.0
	for p: Dictionary in carica()["punti"]:
		if p["k"] != "gancio" or piano_di(p["cella"]) != piano:
			continue
		if p["solo"] == "fuga" and fase == "andata" or p["solo"] == "andata" and fase != "andata":
			continue
		var d: float = pl.distance_to(p["pos"])
		if d < vicino and _lava_fra(pl, p["pos"]):
			vicino = d
			meglio = p
	return meglio


func _lava_fra(a: Vector2, b: Vector2) -> bool:
	var lava: Dictionary = carica()["lava"]
	for i in 24:
		var q := a.lerp(b, float(i) / 23.0)
		if lava.has(Vector2i((q / 16.0).floor())):
			return true
	return false


func _azione_testo() -> String:
	if esattore != null and esattore.testo() != "":
		return esattore.testo()
	if modo == "manometri":
		return "FERMA L'AGO"
	if modo == "tubo":
		return "TORNA ALL'ALTO"
	if indietro or volo > 0.0 or not fase in ["andata", "fuga", "esattore"]:
		return ""
	if not _vicino_gancio().is_empty():
		return "LANCIA IL RAMPINO"
	var pl: Vector2 = main.player.position
	if fase == "andata":
		var man := punto("Manometri")
		if not saracinesca and not man.is_empty() and pl.distance_to(man["pos"]) < 40.0:
			return "FERMA I MANOMETRI"
		if piano == 2 and not tubo_fatto and pl.distance_to(tubo_inizio()) < TUBO_VIA * 16.0:
			return "SEGUI IL TUBO"
		var dep := punto("Deposito")
		if not dep.is_empty() and pl.distance_to(dep["pos"]) < 48.0:
			return "RUBA IL CARBURANTE"
	return ""


func _azione() -> void:
	if esattore != null and esattore.testo() != "":
		esattore.paga()
		return
	var g := _vicino_gancio()
	if not g.is_empty():
		var pl: Vector2 = main.player.position
		var dir: Vector2 = (g["pos"] - pl).normalized()
		volo = 1.0
		volo_da = pl
		volo_g = g["pos"]
		volo_a = g["pos"] + dir * 14.0
		if main.solid(Vector2i((volo_a / 16.0).floor())) or carica()["lava"].has(Vector2i((volo_a / 16.0).floor())):
			volo_a = g["pos"]
		main.snd2("rampino_lancio", "swing")
		return
	var testo := _azione_testo()
	if testo == "FERMA I MANOMETRI":
		_entra_manometri()
	elif testo == "SEGUI IL TUBO":
		_entra_tubo()
	elif testo == "RUBA IL CARBURANTE":
		ruba()


## il carburante e' preso: comincia la fuga
func ruba() -> void:
	fase = "fuga"
	colata = -3.0
	scia.clear()
	_blocchi(main, saracinesca, true)
	main.snd("slam")
	main.shake(8.0)
	main.say("IL CARBURANTE E' TUO. LA COLATA SALE")


# ------------------------------------------------------------------ presse, nastri, lava, colata, scale
## a che punto e' il maglio i: 0 alzato, 1 battuto
func maglio(i: int) -> float:
	var per := BATTUTA_FUGA if fase == "fuga" else BATTUTA
	var k := fposmod(clock / per + i * 0.33, 1.0)
	if k < 0.5:
		return 0.0
	if k < 0.56:
		return (k - 0.5) / 0.06
	if k < 0.75:
		return 1.0
	return 1.0 - (k - 0.75) / 0.25


func _cella() -> Vector2i:
	return Vector2i((main.player.position / 16.0).floor())


func _presse() -> void:
	var pr: Array = carica()["presse"]
	for i in pr.size():
		if maglio(i) >= 0.85 and (pr[i] as Rect2i).has_point(_cella()):
			main.shake(6.0)
			_indietro("IL MAGLIO")
			return


func _nastri(dt: float) -> void:
	var d := carica()
	var c := _cella()
	var v := 0.0
	if (d["est"] as Dictionary).has(c):
		v = 1.0
	elif (d["ovest"] as Dictionary).has(c):
		v = -1.0
	if v == 0.0:
		return
	var dopo: Vector2 = main.player.position + Vector2(v * SPINTA * 16.0 * dt * (1.4 if fase == "fuga" else 1.0), 0)
	if not main.solid(Vector2i((dopo / 16.0).floor())):
		main.player.position = dopo


func _lava() -> void:
	if (carica()["lava"] as Dictionary).has(_cella()):
		_indietro("LA LAVA")


func _colata(dt: float) -> void:
	if fase != "fuga":
		return
	colata += dt * float(VEL_COLATA[piano])
	var riga := float(main.player.position.y) / 16.0 - 2.0      # i piani cominciano alla riga 2
	if riga < colata + 0.5:
		_indietro("LA COLATA")
	if piano == 0 and _cella() == main.exit_cell + Vector2i(0, -1):
		incontro()


# ------------------------------------------------------------------ l'Esattore
## l'uscita e' li' davanti, e lui pure: la colata si ferma, si combatte al primo piano e da li' per tutte le Forge
func incontro() -> void:
	if fase == "esattore":
		return
	if modo != "":
		_esci_fpv()
	fase = "esattore"
	Coinop.dice(main, "WARNING!!", {"dur": 3.0, "dopo": 0.9, "y": 0.4, "banda": true, "pal": Coinop.ROSSO, "sub": "A VERY SMALL COLLECTOR IS APPROACHING FAST", "snd": "alarm"})
	_da_capo()


func _da_capo() -> void:
	main.fade.color.a = 1.0
	main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.7)
	indietro = false
	volo = 0.0
	colata = -99.0
	scala_via = ""
	scia.clear()
	piano = 0
	main.player.position = main.cell_pos(main.free_near(main.exit_cell + Vector2i(0, -6)))      # lontano dal muro a sud, che coprirebbe chi combatte
	main.player.cam.reset_smoothing()
	sicuro = main.player.position
	main.player.inv = maxf(float(main.player.inv), 1.5)
	Esattore.comincia(self)


## finche' lui e' in giro dalle Forge non si esce (main.gd)
static func chiusa(m) -> bool:
	return m.area == AREA and is_instance_valid(istanza) and istanza.fase in ["esattore", "fine"]


## Kilgore e' caduto: si ricomincia lo scontro, non le Forge (main.game_over). Vero se ci ha pensato lui
static func ricomincia(m) -> bool:
	if m.area != AREA or not is_instance_valid(istanza) or istanza.fase != "esattore":
		return false
	var pl: Player = m.player
	pl.hp = pl.max_hp
	pl.st = pl.max_st
	pl.flasks = pl.max_flasks
	pl.inv = 3.0
	pl.kb = Vector2.ZERO
	istanza._rifai.call_deferred()      # il colpo che l'ha ucciso arriva da dentro l'Esattore: lo si toglie a giro finito
	return true


func _rifai() -> void:
	if fase != "esattore" or main.area != AREA:
		return
	if is_instance_valid(esattore):
		esattore.chiudi()
		esattore.queue_free()
	esattore = null
	main.player.hp = main.player.max_hp
	_da_capo()
	main.say("IL TEMPO TORNA INDIETRO. IL CONTO ANCHE")


## lo chiama l'Esattore quando sparisce: il terzo sigillo e' rotto, poi si torna al mondo
func vinto() -> void:
	esattore = null
	fase = "fine"
	_fine_t = 0.0
	PlayLog.note(main, "custode_sconfitto", "boss_forge")
	if not (main.persist["bosses"] as Dictionary).has("boss_forge"):
		main.persist["bosses"]["boss_forge"] = true
		main.guardians += 1
	main.say("CUSTODE SCONFITTO  %d / 3" % main.guardians)
	if main.guardians >= 3:
		main.say("I TRE SIGILLI SI SPEZZANO: LA CRIPTA E' APERTA")
	main.save_game()


const SCALE_ARRIVO := 1.6         # celle: dove si esce dalla scala, verso il centro del piano


func _scale() -> void:
	var pl: Vector2 = main.player.position
	if scala_via != "" and pl.distance_to(punto(scala_via)["pos"]) > 26.0:
		scala_via = ""
	for p: Dictionary in carica()["punti"]:
		if p["k"] != "scala" or p["nome"] == scala_via or pl.distance_to(p["pos"]) > 12.0:
			continue
		var dove := punto(str(p["verso"]))
		if dove.is_empty():
			continue
		var pa := piano_di(dove["cella"])
		if fase == "fuga" and pa > piano:
			main.say("LA COLATA SALE DA LAGGIU'")
			scala_via = str(p["nome"])
			return
		var alto := int(dove["cella"].y) < 20
		piano = pa
		main.player.position = dove["pos"] + Vector2(0, SCALE_ARRIVO * 16.0 * (1.0 if alto else -1.0))
		main.player.cam.reset_smoothing()
		scala_via = str(dove["nome"])
		main.fade.color.a = 1.0
		main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.45)
		main.snd("step")
		if fase == "fuga":
			colata = -3.0
		scia.clear()
		return


# ------------------------------------------------------------------ riavvolgimento
func _registra(dt: float) -> void:
	_scia_t += dt
	if _scia_t > 0.1:
		_scia_t = 0.0
		scia.append([main.player.position, colata, piano])
		if scia.size() > SCIA:
			scia.pop_front()


func _indietro(cosa: String) -> void:
	if indietro:
		return
	if modo != "":
		_esci_fpv()
	indietro = true
	perche = cosa
	main.player.inv = 1.0
	main.snd("laser_charge")
	main.burst(main.player.position, Color(0.55, 0.85, 1.0), 20, 60.0, 0.6)


func _riavvolgi() -> void:
	main.player.inv = maxf(float(main.player.inv), 0.5)
	for i in 2:
		if scia.size() > 1:
			var s: Array = scia.pop_back()
			main.player.position = s[0]
			colata = s[1]
			piano = int(s[2])
	main.player.cam.reset_smoothing()
	if scia.size() <= 1:
		indietro = false
		scia.clear()
		if sicuro != Vector2.INF and (carica()["lava"] as Dictionary).has(_cella()):
			main.player.position = sicuro
		if fase == "fuga":
			colata -= 6.0
		clock += 2.5          # presse e nastri sono altrove
		main.burst(main.player.position, Color(0.55, 0.85, 1.0), 30, 70.0, 0.7)


# ------------------------------------------------------------------ la vista: magli, nastri, saracinesca, crollo, fune, colata
func _vista(dt: float) -> void:
	var sk = main.skin
	if not sk is W3DSkin:
		return
	if vista == null or not is_instance_valid(vista):
		_costruisci_vista(sk)
	# il fumo del terzo piano: c'e' finche' il carburante non e' rubato, poi si dirada
	_velo = move_toward(_velo, 1.0 if fase == "andata" else 0.0, dt * 0.5)
	if fumo != null:
		fumo.visible = _velo > 0.01
		(fumo.material_override as ShaderMaterial).set_shader_parameter("velo", _velo)
	var via: Array = carica()["tubo"]
	if via.size() > 1:
		var tot := 0.0
		for i in range(1, via.size()):
			tot += (via[i] as Vector2).distance_to(via[i - 1])
		for i in brina.size():
			var s := fposmod(clock * 2.0 + tot * i / maxf(brina.size(), 1.0), tot)
			var q: Vector2 = via[via.size() - 1]
			for j in range(1, via.size()):
				var seg := (via[j] as Vector2).distance_to(via[j - 1])
				if s <= seg:
					q = (via[j - 1] as Vector2).lerp(via[j], s / maxf(seg, 0.001))
					break
				s -= seg
			var b := brina[i] as Node3D
			b.position = Vector3(q.x, 0.5 + 0.08 * sin(clock * 8.0 + i), q.y)
			b.scale = Vector3.ONE * (0.6 + 0.4 * sin(clock * 5.0 + i * 2.0))
			b.visible = fase == "andata"
	var davanti := modo == "manometri"
	for v: Node3D in _vetri:
		v.visible = davanti
	for s: Array in _sbuffi:
		(s[0] as CPUParticles3D).emitting = davanti
	var pr: Array = carica()["presse"]
	for i in magli.size():
		var k := maglio(i)
		(magli[i][0] as Node3D).position.y = lerpf(2.1, 0.0, k)
	for n: Array in nastri:
		var righe := n[0] as Node3D
		righe.position.x = fposmod(clock * SPINTA * (1.4 if fase == "fuga" else 1.0) * float(n[2]), 1.0)
	porta3.position.y = move_toward(porta3.position.y, -2.7 if saracinesca else 0.0, dt * 2.0)      # sale in poco piu' di un secondo
	for i in mini(_aghi3.size(), _spie3.size()):
		(_aghi3[i] as Node3D).rotation.z = 0.0 if (i < aghi or saracinesca) else -ago(i)
		(_spie3[i] as Node3D).visible = i < aghi or saracinesca
	crollo3.visible = fase != "andata"
	fune.visible = volo > 0.0
	if volo > 0.0:
		var a := Vector3(main.player.position.x / 16.0, 1.2, main.player.position.y / 16.0)
		var b := Vector3(volo_g.x / 16.0, 2.1, volo_g.y / 16.0)
		fune.position = (a + b) * 0.5
		fune.look_at_from_position(fune.position, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
		fune.scale = Vector3(1, 1, a.distance_to(b))
	onda.visible = fase == "fuga"
	if fase == "fuga":
		var r := Rect2i(Vector2i([2, 28, 54][piano], 2), Vector2i(22, 40))
		onda.position = Vector3(r.position.x + 11.0, 0.0, 2.0 + colata)
	if pr.is_empty():
		return


func _costruisci_vista(sk: W3DSkin) -> void:
	var d := carica()
	vista = Node3D.new()
	vista.name = "ForgeColpo"
	sk.vp.add_child(vista)
	magli.clear()
	nastri.clear()
	var i := 0
	for r: Rect2i in d["presse"]:
		var base := Node3D.new()
		base.position = Vector3(r.position.x + r.size.x * 0.5, 0, r.position.y + r.size.y * 0.5)
		vista.add_child(base)
		var b := _bld()
		# i montanti ai lati e la trave in alto restano fermi
		for s in [-1.0, 1.0]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(s * (r.size.x * 0.5 + 0.15), 2.0, 0)), Vector3(0.3, 4.0, 0.5), Color(0.18, 0.16, 0.15), 0.05, 8)
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 4.1, 0)), Vector3(r.size.x + 0.8, 0.4, 0.6), Color(0.2, 0.17, 0.15), 0.05, 8)
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(r.size.x, 0.05, r.size.y), Color(0.32, 0.2, 0.06), 0.0, 8)      # l'incudine a terra, gialla di sporco
		base.add_child(_mesh(b, sk))
		var testa := Node3D.new()
		base.add_child(testa)
		var tb := _bld()
		tb.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), Vector3(r.size.x - 0.1, 0.9, r.size.y - 0.1), Color(0.25, 0.22, 0.2), 0.05, 8)
		tb.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(r.size.x - 0.2, 0.06, r.size.y - 0.2), Color(0.55, 0.16, 0.05, 0.82), 0.0, 8)      # il ferro arroventato sotto la testa
		tb.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.6, 0)), Vector3(0.4, 3.4, 0.4), Color(0.3, 0.27, 0.24), 0.05, 8)
		testa.add_child(_mesh(tb, sk))
		magli.append([testa, r])
		i += 1
	for n: Array in d["nastri"]:
		var r: Rect2i = n[0]
		var fondo := _bld()
		fondo.box(Transform3D(Basis.IDENTITY, Vector3(r.position.x + r.size.x * 0.5, 0.06, r.position.y + r.size.y * 0.5)), Vector3(r.size.x, 0.1, r.size.y), Color(0.07, 0.065, 0.06), 0.0, 8)
		for s in [0.0, 1.0]:
			fondo.box(Transform3D(Basis.IDENTITY, Vector3(r.position.x + r.size.x * 0.5, 0.15, r.position.y + s * r.size.y)), Vector3(r.size.x, 0.2, 0.14), Color(0.24, 0.2, 0.15), 0.03, 8)
		vista.add_child(_mesh(fondo, sk))
		var righe := Node3D.new()
		var rb := _bld()
		for x in range(r.position.x, r.end.x - 1):
			rb.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, 0.12, r.position.y + r.size.y * 0.5)), Vector3(0.12, 0.03, r.size.y - 0.3), Color(0.2, 0.18, 0.16), 0.0, 8)
			if (x + r.position.y) % 3 == 0:      # frecce sbiadite dipinte sul nastro: dove spinge
				var fx := float(x) + 0.5 + 0.25 * float(n[1])
				for su in [-1.0, 1.0]:
					rb.box(Transform3D(Basis(Vector3.UP, su * 0.6 * float(n[1])), Vector3(fx, 0.125, r.position.y + r.size.y * 0.5 + su * 0.18)), Vector3(0.5, 0.02, 0.08), Color(0.62, 0.46, 0.12), 0.0, 8)
		righe.add_child(_mesh(rb, sk))
		vista.add_child(righe)
		nastri.append([righe, r, n[1]])
	# la saracinesca: lamiera a doghe che scende nel pavimento quando i manometri sono fermi
	porta3 = Node3D.new()
	vista.add_child(porta3)
	var pb := _bld()
	for c: Vector2i in d["saracinesca"]:
		for k in 6:
			pb.box(Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, 0.25 + k * 0.45, c.y + 0.5)), Vector3(1.0, 0.4, 0.2), Color(0.26, 0.24, 0.22).lerp(Color(0.2, 0.15, 0.1), _h(c.x, k)), 0.04, 8)
	porta3.add_child(_mesh(pb, sk))
	porta3.position.y = -2.7 if saracinesca else 0.0      # gia' aperta: niente salita al ritorno
	# il crollo: travi e blocchi che chiudono il corridoio delle presse nella fuga
	crollo3 = Node3D.new()
	vista.add_child(crollo3)
	var cb := _bld()
	for c: Vector2i in d["crollo"]:
		cb.rock(Vector3(c.x + 0.5, 0.4, c.y + 0.5), Vector3(1.1, 0.9, 1.0), Color(0.2, 0.17, 0.15), 0.25, 0.4, _h(c.x, c.y) * 7.0)
		cb.box(Transform3D(Basis(Vector3.FORWARD, 0.5 * (_h(c.y, c.x) - 0.5)), Vector3(c.x + 0.5, 1.1, c.y + 0.4)), Vector3(1.3, 0.22, 0.25), Color(0.16, 0.14, 0.13), 0.05, 8)
	crollo3.add_child(_mesh(cb, sk))
	# il quadro dei manometri: la sua scena al segnaposto; aghi, spie, vetri e sfiati si cercano per nome
	_aghi3.clear()
	_spie3.clear()
	_vetri.clear()
	_sbuffi.clear()
	var man := punto("Manometri")
	if not man.is_empty() and ResourceLoader.exists(QUADRO):
		var q: Vector2 = man["pos"] / 16.0
		quadro = (load(QUADRO) as PackedScene).instantiate() as Node3D
		quadro.position = Vector3(q.x, 0, q.y)
		vista.add_child(quadro)
		SceneBake.live_materials(quadro, {"forgia": sk.mat})
		for nq in 3:
			var ag := quadro.find_child("Ago%d" % nq, true, false) as Node3D
			var sp := quadro.find_child("Spia%d" % nq, true, false) as Node3D
			if ag != null and sp != null:
				_aghi3.append(ag)
				_spie3.append(sp)
			var ve := quadro.find_child("Vetro%d" % nq, true, false) as Node3D
			if ve != null:
				ve.visible = false
				_vetri.append(ve)
			var va := quadro.find_child("Vapore%d" % nq, true, false) as Node3D
			if va != null:
				_sbuffi.append([_vapore(va, false), _vapore(va, true)])
	# il fumo del terzo piano (shaders/fumo_forgia.gdshader): una coltre sopra i tubi, con un cerchio libero attorno a Kilgore;
	# pezzi da 1 x 1 cella perche' si pieghi con la curvatura come il pavimento
	var fb := W3DBuilder.new()
	var r3 := Rect2i(Vector2i(54, 2), Vector2i(22, 26))
	for zz in r3.size.y:
		for xx in r3.size.x:
			var x0 := float(r3.position.x + xx)
			var z0 := float(r3.position.y + zz)
			fb.quad(Vector3(x0, 3.0, z0), Vector3(x0 + 1, 3.0, z0), Vector3(x0 + 1, 3.0, z0 + 1), Vector3(x0, 3.0, z0 + 1), Color.WHITE)
	fumo = MeshInstance3D.new()
	fumo.mesh = fb.mesh()
	var mf := ShaderMaterial.new()
	mf.shader = load("res://shaders/fumo_forgia.gdshader") as Shader
	mf.render_priority = 20      # si disegna dopo la brina, i coni delle lanterne e l'eroe: li nasconde
	fumo.material_override = mf
	fumo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vista.add_child(fumo)
	# la brina: sbuffi freddi che corrono lungo il tubo vero verso il deposito
	brina.clear()
	var qb := QuadMesh.new()
	qb.size = Vector2(0.55, 0.55)
	for bi in BRINA:
		var bm := MeshInstance3D.new()
		bm.mesh = qb
		bm.material_override = W3DFx.particle_mat(Color(0.6, 0.92, 1.0, 0.9))
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista.add_child(bm)
		brina.append(bm)
	# la fune del rampino: un cilindro sottile lungo 1, tirato fra Kilgore e il gancio
	fune = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.04, 0.04, 1.0)
	fune.mesh = fm
	fune.material_override = sk.mat
	vista.add_child(fune)
	# la colata della fuga: un fronte di lava larga quanto il piano, che avanza. La superficie e' la lava per pixel
	# (piu' fusa di quella dei canali); 2 x 2 pezzi per cella perche' si pieghi col mondo
	onda = Node3D.new()
	var lv := W3DBuilder.new()
	for zz in 40:
		for xx in 44:
			var x0 := -11.0 + xx * 0.5
			var z0 := -20.0 + zz * 0.5
			lv.quad(Vector3(x0, 0.1, z0), Vector3(x0 + 0.5, 0.1, z0), Vector3(x0 + 0.5, 0.1, z0 + 0.5), Vector3(x0, 0.1, z0 + 0.5), LAVA)
	var superficie := MeshInstance3D.new()
	superficie.mesh = lv.mesh()
	superficie.material_override = materiale_lava(0.7)
	superficie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	onda.add_child(superficie)
	var ob := _bld()
	for x in 22:
		ob.rock(Vector3(-10.5 + x, 0.15, -0.2 + _h(x, 3) * 0.4), Vector3(0.9, 0.3, 0.8), Color(0.9, 0.3, 0.05, 0.3), 0.3, 0.4, _h(x, 7) * 6.0)
	onda.add_child(_mesh(ob, sk))
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.45, 0.15)
	luce.light_energy = 3.0
	luce.omni_range = 9.0
	luce.position = Vector3(0, 1.5, 1.0)
	onda.add_child(luce)
	vista.add_child(onda)


## i pezzi che si muovono: ferro sporco come il resto (con patt acceso, senza materiale avrebbero i giunti di muratura)
func _bld() -> W3DBuilder:
	var b := W3DBuilder.new()
	b.mat = W3DBuilder.M_ROCK
	return b


func _mesh(b: W3DBuilder, sk: W3DSkin) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	return mi


## il tasto da mostrare
static func tasto(m) -> String:
	return "A  " if m.use_pad else "E  "
