extends SceneTree
## Scrive scenes/forge/debito.tscn: IL DEBITO, il gigante delle Forge profonde (Atto III). Una volta sola, poi si ritocca
## nell'editor (-- --forza per rifarlo). E' fatto di tutto cio' che Kilgore ha evocato dal futuro e che ha preso fuoco:
## frigoriferi, televisori, ruote e lamiere d'auto, un segnale di stop, neon. Una sagoma umana annerita e arrugginita
## che guarda verso +z (verso Kilgore) ed esce dalla lava: i piedi non ci sono, sta a mezzo busto nella fossa.
## Struttura (forge_debito.gd cerca i nodi per nome):
##   Busto (perno al bacino, gira e si china) > Torso, Ventre, Spalle, Collo (pezzi fermi),
##     Testa (perno al collo), BraccioSx / BraccioDx (perni alle spalle) > AvambraccioSx / AvambraccioDx (perni ai
##     gomiti) > Mano (segnaposto da dove parte il rottame), Cuore (la sfera accesa nel petto aperto, punto debole)
##   Anim (AnimationPlayer): riposo (in giro), lancio_dx, lancio_sx, colpito, muore
## Ogni MeshInstance con la meta "mat" = "forgia" prende nel gioco il materiale del mondo (SceneBake).
## Lancio: Godot --headless --path godot -s res://scripts/forge_debito_costruisci.gd [-- --forza]

const OUT := "res://scenes/forge/debito.tscn"
const PY := 3.2                    # altezza del bacino: i pezzi del busto sono costruiti in quote assolute e poi abbassati

const BIANCO := Color(0.47, 0.42, 0.37)           # il bianco dei frigoriferi, bruciacchiato
const FULIGGINE := Color(0.06, 0.055, 0.05)
const RUGGINE := Color(0.38, 0.17, 0.08)
const FERRO := Color(0.17, 0.165, 0.165)
const FERRO_CH := Color(0.3, 0.29, 0.28)
const GOMMA := Color(0.045, 0.045, 0.05)
const CROMO := Color(0.46, 0.45, 0.44)
const BLU := Color(0.07, 0.1, 0.19)               # la vernice di una portiera, sbiadita
const ROSSO := Color(0.3, 0.05, 0.04)
const AVORIO := Color(0.55, 0.5, 0.4)
const BRACE := Color(1.0, 0.4, 0.07, 0.42)         # alfa < 1: luce propria
const BRACE_PALLIDA := Color(1.0, 0.8, 0.4, 0.3)
const NEON_C := Color(0.4, 0.95, 1.0, 0.33)
const NEON_M := Color(1.0, 0.22, 0.75, 0.33)
const SCHERMO := Color(0.85, 0.17, 0.03, 0.72)       # lo schermo del volto: braci dietro il vetro
const SCHERMO_SPENTO := Color(0.05, 0.06, 0.055)

var scena: Node3D
var busto: Node3D
var n_b := 0
var ax_x := Basis(Vector3.BACK, -PI * 0.5)      # cyl lungo +x
var ax_z := Basis(Vector3.RIGHT, PI * 0.5)      # cyl lungo +z


func _initialize() -> void:
	if ResourceLoader.exists(OUT):
		if not OS.get_cmdline_user_args().has("--forza"):
			print("DEBITO: c'e' gia' (-- --forza per rifarlo)")
			quit()
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT))
	scena = Node3D.new()
	scena.name = "Debito"
	root.add_child(scena)
	await process_frame
	busto = Node3D.new()
	busto.name = "Busto"
	busto.position = Vector3(0, PY, 0)
	scena.add_child(busto)
	_torso()
	_ventre()
	_spalle()
	_testa()
	_braccio(-1.0)
	_braccio(1.0)
	_cuore()
	_animazioni()
	print("DEBITO ", SceneBake.save(scena, OUT))
	quit()


# ------------------------------------------------------------------ attrezzi
func _b(m := W3DBuilder.M_ROCK) -> W3DBuilder:
	var b := W3DBuilder.new()
	n_b += 1
	b.rn.seed = 9100 + n_b
	b.mat = m
	return b


## un pezzo: il nome, il costruttore, il padre; i pezzi del busto sono in quote assolute, quindi si abbassano del bacino
func _pezzo(nome: String, b: W3DBuilder, padre: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = b.mesh()
	mi.position = pos
	mi.set_meta("mat", "forgia")
	padre.add_child(mi)
	return mi


static func _k(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


func _bx(b: W3DBuilder, at: Vector3, size: Vector3, col: Color, j := 0.06, yaw := 0.0, tilt := 0.0) -> void:
	b.box(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), at), size, col, j, 0)


## cilindro con l'asse lungo +x o +z, centrato in `c`
func _cil(b: W3DBuilder, c: Vector3, r: float, lung: float, asse: String, col: Color, segs := 14, j := 0.05) -> void:
	if asse == "x":
		b.cyl(Transform3D(ax_x, c + Vector3(-lung * 0.5, 0, 0)), r, r, lung, segs, col, j, true)
	else:
		b.cyl(Transform3D(ax_z, c + Vector3(0, 0, -lung * 0.5)), r, r, lung, segs, col, j, true)


## una ruota con l'asse lungo x: gomma, cerchione scuro, bulloni
func _ruota(b: W3DBuilder, c: Vector3, r: float, larg: float, lato: float) -> void:
	_cil(b, c, r, larg, "x", GOMMA, 18)
	_cil(b, c + Vector3(lato * (larg * 0.5 + 0.02), 0, 0), r * 0.62, 0.05, "x", FERRO_CH, 16)
	_cil(b, c + Vector3(lato * (larg * 0.5 + 0.06), 0, 0), r * 0.22, 0.08, "x", CROMO, 10)
	for k in 5:
		var a := TAU * k / 5.0
		_cil(b, c + Vector3(lato * (larg * 0.5 + 0.06), sin(a) * r * 0.4, cos(a) * r * 0.4), r * 0.06, 0.07, "x", CROMO, 6)


# ------------------------------------------------------------------ il petto: tre frigoriferi
func _frigo(b: W3DBuilder, c: Vector3, w: float, h: float, d: float, lato: float, ruggine: float) -> void:
	var base := BIANCO.lerp(RUGGINE, ruggine)
	_bx(b, c, Vector3(w, h, d), _k(base, 0.8), 0.07)
	var zf := c.z + d * 0.5
	_bx(b, Vector3(c.x, c.y + h * 0.2, zf + 0.04), Vector3(w - 0.08, h * 0.54, 0.08), base, 0.06)      # lo sportello di sopra (il freezer)
	_bx(b, Vector3(c.x, c.y - h * 0.28, zf + 0.04), Vector3(w - 0.08, h * 0.4, 0.08), _k(base, 0.94), 0.06)
	_bx(b, Vector3(c.x, c.y - h * 0.065, zf + 0.085), Vector3(w - 0.08, 0.035, 0.02), BRACE, 0.0)      # la fessura fra gli sportelli: brace
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(c.x + lato * w * 0.36, c.y - h * 0.02, zf + 0.12)), 0.032, 0.032, 0.8, 6, CROMO, 0.05, true)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(c.x + lato * w * 0.36, c.y + h * 0.3, zf + 0.12)), 0.032, 0.032, 0.5, 6, CROMO, 0.05, true)
	for k in 6:      # le bruciature sulla faccia e le colature di ruggine
		var px := c.x + b.rn.randf_range(-w * 0.4, w * 0.4)
		var py := c.y + b.rn.randf_range(-h * 0.42, h * 0.42)
		_bx(b, Vector3(px, py, zf + 0.092), Vector3(b.rn.randf_range(0.2, 0.6), b.rn.randf_range(0.25, 0.9), 0.012), FULIGGINE, 0.2)
	for k in 3:
		var px2 := c.x + b.rn.randf_range(-w * 0.4, w * 0.4)
		_bx(b, Vector3(px2, c.y + h * 0.15 - b.rn.randf() * h * 0.3, zf + 0.093), Vector3(0.05, b.rn.randf_range(0.5, 1.4), 0.012), _k(RUGGINE, 1.1), 0.1)


## il frigorifero senza sportelli: dentro, buio e bruciato, i ripiani come costole e la brace in fondo
func _cavita(b: W3DBuilder, c: Vector3, w: float, h: float, d: float) -> void:
	var t := 0.09
	var dentro := Color(0.075, 0.05, 0.045)
	_bx(b, Vector3(c.x, c.y, c.z - d * 0.5 + t * 0.5), Vector3(w, h, t), dentro, 0.05)
	for s: float in [-1.0, 1.0]:
		_bx(b, Vector3(c.x + s * (w * 0.5 - t * 0.5), c.y, c.z), Vector3(t, h, d), _k(BIANCO, 0.55), 0.07)
	_bx(b, Vector3(c.x, c.y + h * 0.5 - t * 0.5, c.z), Vector3(w, t, d), _k(BIANCO, 0.5), 0.07)
	_bx(b, Vector3(c.x, c.y - h * 0.5 + t * 0.5, c.z), Vector3(w, t, d), _k(BIANCO, 0.45), 0.07)
	for k in 4:      # i ripiani di filo: le costole
		var y := c.y - h * 0.36 + k * h * 0.24
		_bx(b, Vector3(c.x, y, c.z + 0.05), Vector3(w - 0.14, 0.035, d - 0.25), _k(CROMO, 0.65), 0.05)
		for s2: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			_bx(b, Vector3(c.x + s2 * (w - 0.3), y + 0.03, c.z + 0.06), Vector3(0.018, 0.018, d - 0.3), _k(CROMO, 0.6), 0.05)
	for s3: float in [-1.0, 1.0]:      # i cardini senza sportello, anneriti
		_bx(b, Vector3(c.x + s3 * (w * 0.5 + 0.03), c.y + h * 0.32, c.z + d * 0.5), Vector3(0.06, 0.18, 0.1), FULIGGINE, 0.1)
		_bx(b, Vector3(c.x + s3 * (w * 0.5 + 0.03), c.y - h * 0.32, c.z + d * 0.5), Vector3(0.06, 0.18, 0.1), FULIGGINE, 0.1)
	_bx(b, Vector3(c.x, c.y, c.z - d * 0.5 + t + 0.02), Vector3(w * 0.7, h * 0.8, 0.02), BRACE, 0.0)      # la brace sul fondo, dietro al cuore


## una faccia pallida schiacciata contro una superficie, rivolta in avanti (+z): ovale, orbite, bocca, mani sul bordo
func _faccia(b: W3DBuilder, c: Vector3, k: float, tilt := 0.0) -> void:
	var pall := Color(0.5, 0.6, 0.66, 0.86)
	var T := Transform3D(Basis(Vector3.BACK, tilt), c)
	b.palla(c, Vector3(0.34, 0.46, 0.06) * k, pall, 10, 6, 0.0)
	for ex: float in [-0.12, 0.13]:
		b.box(T * Transform3D(Basis(Vector3.BACK, ex * 2.0), Vector3(ex * k, 0.12 * k, 0.05 * k)), Vector3(0.1, 0.15 + absf(ex), 0.03) * k, FULIGGINE, 0.0, 0)
	b.palla(c + Vector3(0.02 * k, -0.16 * k, 0.05 * k), Vector3(0.1, 0.2, 0.03) * k, FULIGGINE, 8, 5, 0.0)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			b.box(T * Transform3D(Basis(Vector3.BACK, s * (0.3 - i * 0.14)), Vector3(s * (0.5 + i * 0.04) * k, (0.12 + i * 0.1) * k, 0.0)), Vector3(0.06, 0.27, 0.03) * k, pall, 0.1, 0)


## una mano bruciata con dita troppo lunghe, in `p`, rivolta lungo `dir`
func _mano_b(b: W3DBuilder, p: Vector3, dir: Vector3, k: float) -> void:
	var col := Color(0.26, 0.19, 0.15)
	var d := dir.normalized()
	var lat := d.cross(Vector3.UP).normalized()
	b.palla(p, Vector3(0.2, 0.2, 0.2) * k, col, 6, 4, 0.1)
	for i in 5:
		var o := lat * (float(i) - 2.0) * 0.09 * k
		var curva := Vector3(0, -0.15 * k, 0) * (1.0 + b.rn.randf())
		b.tubo([p + o, p + o + d * 0.45 * k + curva * 0.4, p + o + d * 0.85 * k + curva, p + o + d * 1.1 * k + curva * 2.2], [0.04 * k, 0.034 * k, 0.026 * k, 0.015 * k], 5, col, 0.05, true, 0.0)


## un cono di stoffa chiara teso (come i muscoli del WEEE Man): base in `base`, punta lungo `dir`
func _cono(b: W3DBuilder, base: Vector3, dir: Vector3, rb: float, lung: float, col: Color) -> void:
	b.cyl(Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), base), rb, 0.02, lung, 6, col, 0.1, false)


func _cavi(b: W3DBuilder, n: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, l0: float, l1: float, spessore: float) -> void:
	var r := b.rn
	for k in n:
		var x := r.randf_range(x0, x1)
		var y := r.randf_range(y0, y1)
		var z := r.randf_range(z0, z1)
		var lung := r.randf_range(l0, l1)
		var col := FULIGGINE if k % 9 != 4 else NEON_M
		b.tubo([Vector3(x, y, z), Vector3(x + r.randf_range(-0.3, 0.3), y - lung * 0.5, z + r.randf_range(-0.2, 0.3)), Vector3(x + r.randf_range(-0.6, 0.6), y - lung, z + r.randf_range(-0.3, 0.5))],
			[spessore, spessore * 0.9, spessore * 0.6], 5, col, 0.12, true, 0.0)


func _torso() -> void:
	var b := _b()
	var r := b.rn
	var TUBO_G := Color(0.34, 0.35, 0.37)
	var PANNO := Color(0.6, 0.55, 0.44)
	# il cuore sta in un frigorifero senza sportelli, dentro una gabbia toracica di tubi come costole
	_cavita(b, Vector3(0.1, 6.0, 0.15), 1.5, 3.7, 1.5)
	var colonna: Array = []
	var rc: Array = []
	for k in 9:
		colonna.append(Vector3(sin(k * 0.8) * 0.2, 3.7 + k * 0.58, -0.9 - 0.15 * sin(k * 0.5)))
		rc.append(0.16)
	b.tubo(colonna, rc, 7, _k(TUBO_G, 0.85), 0.05, true, 0.0)
	for k in 8:
		var y := 4.3 + k * 0.5
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and k in [2, 5, 6]:      # a destra alcune costole sono spezzate: il petto e' storto
				b.tubo([Vector3(0.15, y, -0.85), Vector3(1.5, y + 0.12, -0.7), Vector3(2.2, y - 0.1, -0.25)], [0.09, 0.09, 0.06], 6, TUBO_G, 0.06, true, 0.0)
				continue
			var fine := 0.95 if (k % 2 == 0 or s < 0.0) else 0.45
			b.tubo([Vector3(s * 0.15, y, -0.85), Vector3(s * 1.5, y + 0.12, -0.7), Vector3(s * 2.5, y - 0.05, -0.1), Vector3(s * 2.3, y - 0.3, 0.7), Vector3(s * 1.4, y - 0.55, 1.15), Vector3(s * fine, y - 0.65, 1.25)],
				[0.1, 0.1, 0.1, 0.095, 0.09, 0.08], 6, TUBO_G, 0.06, true, 0.0)
	# organi di scarto incastrati fra le costole: frigoriferi, lavatrici, radiatori, televisori, portiere
	var n := 0
	while n < 13:
		var x := r.randf_range(-2.3, 2.5)
		var y := r.randf_range(4.3, 7.8)
		if absf(x - 0.1) < 1.3:
			x += 1.45 * signf(x - 0.1 + 0.001)
		var z := r.randf_range(-0.7, 0.1)
		var T := Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.35, 0.35), r.randf_range(-0.5, 0.5), r.randf_range(-0.55, 0.55))), Vector3(x, y, z))
		var tipo := n % 5
		if tipo == 0:
			var w := r.randf_range(0.9, 1.4)
			var h := r.randf_range(1.2, 2.2)
			var base := BIANCO.lerp(RUGGINE, r.randf_range(0.0, 0.8))
			b.box(T, Vector3(w, h, 1.2), _k(base, r.randf_range(0.5, 0.9)), 0.12, 0)
			b.box(T * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.1, 0.62)), Vector3(w - 0.1, h * 0.5, 0.06), _k(base, 0.9), 0.1, 0)
			b.box(T * Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.12, 0.66)), Vector3(w - 0.12, 0.03, 0.03), BRACE, 0.0, 0)
		elif tipo == 1:
			b.box(T, Vector3(1.3, 1.3, 1.2), _k(BIANCO, 0.85), 0.1, 0)      # la lavatrice: oblo' di vetro nero
			b.cyl(T * Transform3D(ax_z, Vector3(0, 0, 0.6)), 0.5, 0.5, 0.1, 14, _k(CROMO, 0.8), 0.05, true)
			b.cyl(T * Transform3D(ax_z, Vector3(0, 0, 0.66)), 0.38, 0.38, 0.08, 14, GOMMA, 0.05, true)
		elif tipo == 2:
			_tv(b, Vector3(x, y, z), r.randf_range(1.0, 1.5), r.randf_range(0.9, 1.2), 1.2, SCHERMO_SPENTO, r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
		elif tipo == 3:
			b.box(T, Vector3(1.0, 1.1, 0.3), _k(BIANCO, 1.1), 0.08, 0)      # un radiatore a lamelle
			for q in 6:
				b.box(T * Transform3D(Basis.IDENTITY, Vector3(-0.42 + q * 0.17, 0, 0.2)), Vector3(0.07, 1.0, 0.18), _k(BIANCO, 1.2), 0.05, 0)
		else:
			b.box(T, Vector3(0.14, r.randf_range(1.6, 2.6), r.randf_range(0.8, 1.2)), _k(BLU if r.randf() < 0.5 else ROSSO, r.randf_range(0.7, 1.1)), 0.14, 0)
		n += 1
	# i muscoli: coni di stoffa tesa, come tende strappate, che partono dalle spalle e dal petto
	for c: Array in [[Vector3(-2.2, 7.6, 0.3), Vector3(-1.0, 1.2, 0.6), 0.6, 2.4], [Vector3(2.3, 7.2, 0.4), Vector3(0.9, 1.0, 0.7), 0.5, 2.0], [Vector3(-0.6, 8.0, 0.5), Vector3(-0.2, 1.0, 1.3), 0.45, 1.8],
			[Vector3(1.7, 5.0, 1.0), Vector3(1.0, -0.9, 1.2), 0.5, 2.2], [Vector3(-2.4, 5.3, 0.9), Vector3(-1.0, -0.9, 1.0), 0.55, 2.4], [Vector3(0.3, 4.3, 1.1), Vector3(0.2, -1.0, 1.3), 0.4, 1.7]]:
		_cono(b, c[0], c[1], c[2], c[3], PANNO)
	# tubi corrugati che si avvolgono sul busto, e fili blu e rossi
	for k in 8:
		var hx := r.randf_range(-2.6, 2.8)
		b.tubo([Vector3(hx, 8.0, -0.9), Vector3(hx + r.randf_range(-1.2, 1.2), 7.0, 0.9), Vector3(hx + r.randf_range(-1.5, 1.5), 5.4, 1.3), Vector3(hx + r.randf_range(-1.0, 1.0), 4.2, 0.8)],
			[0.16, 0.16, 0.15, 0.13], 7, _k(TUBO_G, 0.9) if k % 2 == 0 else _k(TUBO_G, 0.65), 0.1, true, 0.0)
	for k in 18:
		var p0 := Vector3(r.randf_range(-2.6, 2.8), r.randf_range(4.3, 8.0), r.randf_range(0.6, 1.3))
		b.tubo([p0, p0 + Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.2), 0.2), p0 + Vector3(r.randf_range(-1.6, 1.6), r.randf_range(-1.6, 0.3), 0.1)], [0.025, 0.025, 0.02], 4,
			Color(0.08, 0.16, 0.6) if k % 2 == 0 else Color(0.6, 0.06, 0.05), 0.12, true, 0.0)
	# il collo: tre tubi spessi, protesi in avanti
	for k in 3:
		b.tubo([Vector3(-0.5 + k * 0.5, 7.4, -0.4), Vector3(0.0 + k * 0.4, 8.2, 0.1), Vector3(0.35 + k * 0.2, 8.9, 0.75)], [0.25, 0.22, 0.2], 7, _k(TUBO_G, 0.8), 0.08, true, 0.0)
	# plastica fusa e piccole luci rosse sparse sul corpo, come occhi
	for k in 16:
		b.palla(Vector3(r.randf_range(-2.8, 3.1), r.randf_range(3.8, 8.2), r.randf_range(0.5, 1.1)), Vector3(r.randf_range(0.12, 0.45), r.randf_range(0.2, 0.6), r.randf_range(0.1, 0.25)), Color(0.05, 0.035, 0.035), 6, 4, 0.2)
	for k in 30:
		b.palla(Vector3(r.randf_range(-2.8, 3.0), r.randf_range(3.9, 8.3), r.randf_range(0.6, 1.4)), Vector3.ONE * 0.065, Color(1.0, 0.1, 0.18, 0.3), 5, 3, 0.0)
	# volti pallidi schiacciati qua e la', di grandezze diverse, mai allineati
	_faccia(b, Vector3(-1.9, 5.6, 0.62), 1.1, 0.25)
	_faccia(b, Vector3(2.3, 4.7, 0.7), 0.7, -0.4)
	_faccia(b, Vector3(-0.4, 3.5, 0.75), 0.9, 0.1)
	# braccia in piu' che spuntano dal mucchio e annaspano
	for ba: Array in [[Vector3(-1.6, 7.0, 0.5), Vector3(-1.2, 1.5, 1.3)], [Vector3(2.0, 5.2, 0.6), Vector3(1.8, 0.6, 1.5)], [Vector3(0.9, 7.9, 0.4), Vector3(0.7, 1.6, 0.9)]]:
		var p0: Vector3 = ba[0]
		var d: Vector3 = ba[1]
		var p1 := p0 + d * 0.35 + Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(0.0, 0.3))
		var p2 := p0 + d * 0.7 + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(0.0, 0.3))
		b.tubo([p0, p1, p2, p0 + d], [0.09, 0.08, 0.07, 0.06], 6, Color(0.22, 0.16, 0.13), 0.06, true, 0.0)
		_mano_b(b, p0 + d, d, 1.0)
	_mano_b(b, Vector3(-1.5, 6.4, 0.95), Vector3(0.1, 1.0, 0.1), 1.2)
	# i capelli: una cascata di cavi neri dalla schiena e dalle spalle, lunghissimi, che finiscono nella lava
	var hd := _b()
	_cavi(hd, 46, -3.0, 3.3, 6.2, 8.4, -1.0, 0.0, 3.5, 8.0, 0.065)
	var cd := Node3D.new()
	cd.name = "CapelliDorso"
	cd.position = Vector3(0, 8.3 - PY, -0.5)
	busto.add_child(cd)
	_pezzo("Capelli", hd, cd, Vector3(0, -8.3, 0.5))
	_pezzo("Torso", b, busto, Vector3(0, -PY, 0))


func _tv(b: W3DBuilder, c: Vector3, w: float, h: float, d: float, schermo: Color, yaw := 0.0, tilt := 0.0) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), c)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -d * 0.12)), Vector3(w, h, d * 0.74), _k(AVORIO.lerp(FERRO, 0.55), 0.85), 0.08, 0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -d * 0.6)), Vector3(w * 0.66, h * 0.68, d * 0.5), _k(FERRO, 0.9), 0.08, 0)      # il tubo catodico dietro
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.28)), Vector3(w * 0.96, h * 0.96, 0.1), _k(AVORIO.lerp(FERRO, 0.6), 0.9), 0.06, 0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.02, d * 0.34)), Vector3(w * 0.76, h * 0.72, 0.04), schermo, 0.0, 0)
	for k in 2:      # le manopole
		b.cyl(t * Transform3D(ax_z, Vector3(w * 0.38, -h * 0.34 + k * h * 0.14, d * 0.33)), 0.04, 0.04, 0.05, 8, CROMO, 0.05, true)


func _ventre() -> void:
	var b := _b()
	# il bacino: un asse con due ruote, mezzo affondato
	_bx(b, Vector3(0.0, 2.85, 0.0), Vector3(3.6, 0.32, 0.9), FERRO, 0.06)
	_ruota(b, Vector3(-2.1, 3.0, 0.1), 1.15, 0.6, -1.0)
	_ruota(b, Vector3(1.8, 2.5, -0.1), 0.7, 0.5, 1.0)
	_pezzo("Ventre", b, busto, Vector3(0, -PY, 0))


func _spalle() -> void:
	var b := _b()
	for s: float in [-1.0, 1.0]:
		_ruota(b, Vector3(s * 2.85, 7.45, 0.0), 0.95, 0.8, s)      # un pneumatico per spalla
		_bx(b, Vector3(s * 2.45, 8.2, 0.0), Vector3(1.5, 0.12, 1.2), _k(ROSSO, 1.1), 0.1, s * 0.15, s * 0.12)      # un pezzo di carrozzeria sopra la gomma
		# la marmitta che sale dietro la spalla, con la brace in cima
		b.cyl(Transform3D(Basis(Vector3.BACK, s * 0.25), Vector3(s * 1.7, 7.7, -0.85)), 0.22, 0.2, 2.5 - (s + 1.0) * 0.5, 10, FERRO_CH, 0.05, true)
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(s * 1.7 + s * 0.6, 10.1 - (s + 1.0) * 0.6, -0.85)), 0.26, 0.26, 0.06, 10, BRACE, 0.0, true)
	# il collo: due tubi di scarico
	for s2: float in [-0.3, 0.3]:
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(s2, 7.9, 0.0)), 0.2, 0.2, 0.7, 8, _k(RUGGINE, 0.9), 0.05, true)
	# il segnale di stop dietro la testa, storto e arrugginito (senza scritte)
	var ott: Array = []
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		ott.append(Vector2(cos(a), sin(a)) * 1.55)
	b.lastra(Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 0.42), Vector3(0.0, 9.35, -0.85)), ott, 0.08, ROSSO)
	var ott2: Array = []
	for k in 8:
		var a2 := TAU * (k + 0.5) / 8.0
		ott2.append(Vector2(cos(a2), sin(a2)) * 1.33)
	b.lastra(Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 0.42), Vector3(0.0, 9.35, -0.8)), ott2, 0.03, _k(AVORIO, 0.8))
	b.lastra(Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 0.42), Vector3(0.0, 9.35, -0.78)), ott2.map(func(p: Vector2): return p * 0.88), 0.02, _k(ROSSO, 0.9))
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0.0, 7.9, -0.9)), 0.07, 0.07, 0.9, 6, FERRO, 0.05, true)
	_pezzo("Spalle", b, busto, Vector3(0, -PY, 0))


func _testa() -> void:
	var t := Node3D.new()
	t.name = "Testa"
	t.position = Vector3(0.55, 7.7 - PY, 0.2)
	t.scale = Vector3.ONE * 1.5      # una faccia enorme: da lontano deve leggersi
	busto.add_child(t)
	var b := _b()
	var r := b.rn
	var DENTE := Color(0.62, 0.57, 0.46)
	var GR := Color(0.3, 0.31, 0.33)
	# un teschio di elettrodomestici: cranio di lamiera e pannelli, due lenti da obiettivo per occhi (una piu' grande), una parabola per orecchio
	b.palla(Vector3(0, 1.0, 0.0), Vector3(0.95, 0.8, 0.9), GR, 12, 8, 0.1)
	for k in 6:
		b.box(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.6, 0.6), r.randf_range(-0.5, 0.5))), Vector3(r.randf_range(-0.8, 0.8), r.randf_range(1.0, 1.7), r.randf_range(-0.5, 0.4))),
			Vector3(r.randf_range(0.5, 1.0), r.randf_range(0.2, 0.5), r.randf_range(0.5, 0.9)), _k(BIANCO, r.randf_range(0.7, 1.1)), 0.1, 0)
	_cil(b, Vector3(-0.45, 1.1, 0.75), 0.46, 0.36, "z", _k(CROMO, 0.8), 16)
	_cil(b, Vector3(-0.45, 1.1, 0.95), 0.34, 0.1, "z", GOMMA, 16)
	b.palla(Vector3(-0.38, 1.05, 1.03), Vector3(0.06, 0.06, 0.04), Color(1.0, 0.1, 0.15, 0.3), 5, 3, 0.0)
	_cil(b, Vector3(0.55, 0.85, 0.68), 0.3, 0.3, "z", _k(CROMO, 0.7), 14)
	_cil(b, Vector3(0.55, 0.85, 0.85), 0.22, 0.1, "z", GOMMA, 14)
	b.palla(Vector3(0.6, 0.8, 0.92), Vector3(0.05, 0.05, 0.04), NEON_C, 5, 3, 0.0)
	_cil(b, Vector3(-1.05, 1.3, 0.0), 0.5, 0.08, "x", _k(CROMO, 0.65), 18)
	# il muso: uno scheletro di muso con la bocca nera e un fondo di brace, i denti umani storti
	b.box(Transform3D(Basis(Vector3.BACK, -0.06), Vector3(0.05, 0.45, 0.75)), Vector3(1.05, 0.5, 0.6), GR, 0.1, 0)
	b.box(Transform3D.IDENTITY.translated(Vector3(0.0, 0.1, 0.95)), Vector3(0.95, 0.5, 0.1), FULIGGINE, 0.0, 0)
	b.box(Transform3D.IDENTITY.translated(Vector3(0.1, 0.0, 0.97)), Vector3(0.6, 0.18, 0.04), BRACE, 0.0, 0)
	for k in 12:
		b.box(Transform3D(Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)), Vector3(-0.5 + k * 0.09, 0.32, 1.02)), Vector3(0.082, r.randf_range(0.11, 0.16), 0.06), DENTE, 0.06, 0)
	# la mascella inferiore pende slogata, di sbieco, con i suoi denti e tendini di cavo
	var J := Transform3D(Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, 0.25), Vector3(0.15, -0.28, 0.85))
	b.box(J, Vector3(0.95, 0.22, 0.55), _k(CROMO, 0.7), 0.1, 0)
	for k in 9:
		b.box(J * Transform3D(Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)), Vector3(-0.38 + k * 0.095, 0.2, 0.25)), Vector3(0.082, r.randf_range(0.1, 0.15), 0.06), _k(DENTE, 0.85), 0.06, 0)
	for k in 5:
		b.tubo([Vector3(-0.4 + k * 0.2, 0.2, 0.75), Vector3(-0.4 + k * 0.2 + r.randf_range(-0.1, 0.1), -0.1, 0.9), Vector3(-0.35 + k * 0.2, -0.3, 0.95)], [0.025, 0.02, 0.02], 4, FULIGGINE, 0.1, true, 0.0)
	# cavi: dalla nuca e dai lati, lunghissimi, come capelli; un'antenna spezzata
	var ht := _b()
	_cavi(ht, 24, -0.9, 0.9, 1.3, 1.7, -0.7, 0.5, 3.0, 6.5, 0.05)
	var ct := Node3D.new()
	ct.name = "CapelliTesta"
	ct.position = Vector3(0, 1.5, -0.2)
	t.add_child(ct)
	_pezzo("Capelli", ht, ct, Vector3(0, -1.5, 0.2))
	b.tubo([Vector3(0.5, 1.7, 0.0), Vector3(0.85, 2.2, 0.0), Vector3(1.25, 2.35, 0.0)], [0.03, 0.025, 0.018], 5, CROMO, 0.0, true, 0.0)
	_pezzo("Volto", b, t)
	var luce := OmniLight3D.new()
	luce.name = "Luce"
	luce.light_color = Color(1.0, 0.45, 0.2)
	luce.light_energy = 0.5
	luce.omni_range = 4.0
	luce.position = Vector3(0, 0.8, 1.4)
	t.add_child(luce)


const OSSO := Color(0.3, 0.25, 0.2)
const GIUNTO := Color(0.13, 0.1, 0.09)


## un braccio articolato come uno umano ma troppo lungo: spalla (Braccio) -> omero -> gomito (Avambraccio) -> polso (Polso) -> dita (due falangi ciascuna).
## Pivot, dall'alto: Braccio{Sx,Dx}, Avambraccio{..}, Polso, Dito{..}{0-4}, Dito{..}{0-4}b. Le animazioni li piegano uno per uno.
## lato: -1 = ovest (a sinistra, vista da sud), +1 = est
func _braccio(lato: float) -> void:
	var sfx := "Sx" if lato < 0.0 else "Dx"
	var PANNO := Color(0.6, 0.55, 0.44)
	var TG := Color(0.34, 0.35, 0.37)
	var perno := Node3D.new()
	perno.name = "Braccio" + sfx
	perno.position = Vector3(lato * 2.85, (7.8 if lato < 0.0 else 7.1) - PY, 0.0)
	perno.scale = Vector3.ONE * (0.82 if lato < 0.0 else 1.22)      # due braccia diverse
	busto.add_child(perno)
	# la spalla: una sfera arrugginita su un puntone di clavicola che sale verso il collo
	var b := _b()
	b.palla(Vector3.ZERO, Vector3(0.6, 0.6, 0.6), RUGGINE, 9, 6, 0.05)
	b.tubo([Vector3(0, 0.1, 0), Vector3(-lato * 0.9, 0.5, -0.1), Vector3(-lato * 1.7, 0.7, 0.0)], [0.18, 0.16, 0.14], 6, TG, 0.04, true, 0.0)
	# omero: osso di tubo che si assottiglia, con muscoli di stoffa, anelli da grattugia e cavi
	b.tubo([Vector3(0, 0, 0), Vector3(lato * 0.04, -1.7, 0.1), Vector3(0, -3.2, 0.05)], [0.24, 0.2, 0.15], 8, _k(TG, 0.8), 0.03, true, 0.0)
	_cono(b, Vector3(lato * 0.05, -0.2, 0.25), Vector3(0, -1.0, 0.08), 0.42, 2.4, PANNO)
	_cono(b, Vector3(-lato * 0.1, -0.5, -0.25), Vector3(0, -1.0, -0.06), 0.3, 1.9, _k(PANNO, 0.8))
	for hy: float in [-0.95, -1.65, -2.35]:
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, hy, 0.02)), 0.3, 0.27, 0.42, 14, _k(CROMO, 0.8), 0.04, true)
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, hy + 0.22, 0.02)), 0.33, 0.33, 0.05, 14, FERRO, 0.03, true)
	b.tubo([Vector3(0.3, -0.1, 0.1), Vector3(-0.35, -1.0, 0.25), Vector3(0.35, -2.0, 0.2), Vector3(-0.1, -3.0, 0.1)], [0.1, 0.1, 0.1, 0.09], 6, _k(TG, 0.6), 0.06, true, 0.0)
	_cavi(b, 5, -0.2, 0.2, -0.3, -0.8, 0.1, 0.3, 1.0, 2.2, 0.035)
	# la portiera: una lamiera blu storta fissata a metà omero, a ricordo dell'auto
	b.box(Transform3D(Basis.from_euler(Vector3(0.1, 0.0, lato * 0.18)), Vector3(lato * 0.38, -1.5, 0.0)), Vector3(0.08, 1.5, 0.5), _k(BLU, 1.0), 0.12, 0)
	_pezzo("Omero", b, perno)
	# il gomito: mozzo e perno visibili
	var gomito := Node3D.new()
	gomito.name = "Avambraccio" + sfx
	gomito.position = Vector3(0, -3.25, 0.05)
	perno.add_child(gomito)
	var g := _b()
	_cil(g, Vector3.ZERO, 0.34, 0.6, "x", FERRO_CH, 14)
	_cil(g, Vector3(lato * 0.33, 0, 0), 0.16, 0.1, "x", CROMO, 8)
	g.palla(Vector3.ZERO, Vector3(0.3, 0.3, 0.3), GIUNTO, 8, 5, 0.04)
	# avambraccio: due ossi paralleli (radio e ulna) legati da traverse, due anelli e un cavo
	for sx2: float in [-0.14, 0.14]:
		g.tubo([Vector3(sx2, 0, 0), Vector3(sx2 * 1.2, -1.7, 0.08), Vector3(sx2, -3.3, 0.1)], [0.1, 0.085, 0.07], 6, _k(TG, 0.85), 0.03, true, 0.0)
	for hy2: float in [-0.5, -1.5, -2.6]:
		g.box(Transform3D(Basis.IDENTITY, Vector3(0, hy2, 0.04)), Vector3(0.38, 0.07, 0.18), FERRO, 0.05, 0)
	for hy3: float in [-0.7, -2.0]:
		g.cyl(Transform3D(Basis.IDENTITY, Vector3(0, hy3, 0.06)), 0.27, 0.24, 0.4, 12, _k(CROMO, 0.7), 0.04, true)
	_cono(g, Vector3(0, -0.15, 0.2), Vector3(0, -1.0, 0.05), 0.3, 1.7, _k(PANNO, 0.9))
	g.tubo([Vector3(0.2, -0.1, 0.15), Vector3(-0.2, -1.2, 0.22), Vector3(0.15, -2.4, 0.15), Vector3(0, -3.2, 0.12)], [0.07, 0.07, 0.06, 0.06], 6, Color(0.28, 0.04, 0.04), 0.06, true, 0.0)
	_pezzo("Avambraccio", g, gomito)
	# il polso: un nodo con il palmo (un piccolo radiatore) e le dita snodate
	var polso := Node3D.new()
	polso.name = "Polso"
	polso.position = Vector3(0, -3.35, 0.1)
	gomito.add_child(polso)
	var p := _b()
	p.palla(Vector3.ZERO, Vector3(0.2, 0.2, 0.2), GIUNTO, 8, 5, 0.04)
	p.box(Transform3D.IDENTITY.translated(Vector3(0, -0.32, 0.05)), Vector3(0.78, 0.5, 0.3), _k(RUGGINE, 0.8), 0.08, 0)
	for q in 5:
		p.box(Transform3D.IDENTITY.translated(Vector3(-0.28 + q * 0.14, -0.32, 0.22)), Vector3(0.06, 0.42, 0.06), _k(BIANCO, 0.9), 0.05, 0)
	_pezzo("Palmo", p, polso)
	var mano := Marker3D.new()
	mano.name = "Mano"
	mano.position = Vector3(0, -0.5, 0.35)
	polso.add_child(mano)
	for k in 5:
		var pollice := k == 4
		var fx := -lato * 0.34 if pollice else (-0.27 + k * 0.18)
		var l1 := (0.7 if pollice else 1.15 + 0.25 * sin(k * 1.7))
		var l2 := (0.65 if pollice else 1.0 + 0.2 * cos(k * 1.3))
		var d1 := Node3D.new()
		d1.name = "Dito%s%d" % [sfx, k]
		d1.position = Vector3(fx, -0.5, 0.1 if not pollice else 0.15)
		polso.add_child(d1)
		var f1 := _b()
		f1.palla(Vector3.ZERO, Vector3(0.09, 0.09, 0.09), GIUNTO, 6, 4, 0.04)
		f1.tubo([Vector3(0, 0, 0), Vector3(0, -l1 * 0.5, 0.02), Vector3(0, -l1, 0.0)], [0.07, 0.062, 0.055], 6, OSSO, 0.04, true, 0.0)
		_pezzo("F1", f1, d1)
		var d2 := Node3D.new()
		d2.name = "Dito%s%db" % [sfx, k]
		d2.position = Vector3(0, -l1, 0)
		d1.add_child(d2)
		var f2 := _b()
		f2.palla(Vector3.ZERO, Vector3(0.075, 0.075, 0.075), GIUNTO, 6, 4, 0.04)
		f2.tubo([Vector3(0, 0, 0), Vector3(0, -l2 * 0.5, 0.0), Vector3(0, -l2, 0.0)], [0.055, 0.045, 0.03], 5, OSSO, 0.04, true, 0.0)
		f2.cyl(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -l2 - 0.2, 0)), 0.035, 0.0, 0.22, 4, Color(0.16, 0.12, 0.1), 0.0, false)      # l'unghia a punta
		_pezzo("F2", f2, d2)


func _cuore() -> void:
	var c := Node3D.new()
	c.name = "Cuore"
	c.position = Vector3(0, 5.9 - PY, 0.05)
	busto.add_child(c)
	var b := _b(W3DBuilder.M_PLAIN)
	b.palla(Vector3.ZERO, Vector3(0.46, 0.5, 0.42), Color(1.0, 0.42, 0.07, 0.42), 10, 6, 0.0)
	b.palla(Vector3(0, 0.02, 0.1), Vector3(0.26, 0.28, 0.24), BRACE_PALLIDA, 8, 5, 0.0)
	_pezzo("Brace", b, c)
	var luce := OmniLight3D.new()
	luce.name = "Luce"
	luce.light_color = Color(1.0, 0.5, 0.18)
	luce.light_energy = 2.6
	luce.omni_range = 7.0
	luce.position = Vector3(0, 0, 0.9)
	c.add_child(luce)


# ------------------------------------------------------------------ le animazioni (modificabili nell'editor)
## le tracce stanno tutte in ogni animazione, cosi' una posa non lascia nulla della precedente
var RIPOSO := {}


## una posa di un braccio articolato: spalla, gomito (negativo = piegato in avanti), polso, dita (curl = quanto si chiudono, aperto = quanto si divaricano)
func _pose(l: String, sp: Vector3, gom: float, pol: Vector3, curl: float, aperto := 0.0) -> Dictionary:
	var s := 1.0 if l == "Dx" else -1.0
	var base := "Busto/Braccio%s" % l
	var av := base + "/Avambraccio%s" % l
	var po := av + "/Polso"
	var d := {base + ":rotation": sp, av + ":rotation": Vector3(gom, 0.0, 0.0), po + ":rotation": pol}
	for k in 5:
		var p1 := po + "/Dito%s%d" % [l, k]
		if k == 4:
			d[p1 + ":rotation"] = Vector3(-curl * 0.5, 0.0, -s * (0.5 + 0.4 * aperto))
			d[p1 + "/Dito%s%db:rotation" % [l, k]] = Vector3(-curl * 0.9, 0.0, 0.0)
		else:
			var v := 0.85 + 0.15 * sin(k * 2.1)
			d[p1 + ":rotation"] = Vector3(-curl * v, 0.0, (k - 1.5) * 0.16 * aperto)
			d[p1 + "/Dito%s%db:rotation" % [l, k]] = Vector3(-curl * 1.25 * v, 0.0, 0.0)
	return d


func _riposo_base() -> Dictionary:
	var d := {"Busto:position": Vector3(0, PY, 0), "Busto:rotation": Vector3(0.14, 0.0, 0.07), "Busto:scale": Vector3.ONE, "Busto/Testa:rotation": Vector3(0.0, -0.1, 0.24),
		"Busto/CapelliDorso:rotation": Vector3.ZERO, "Busto/Testa/CapelliTesta:rotation": Vector3.ZERO}
	d.merge(_pose("Dx", Vector3(0.05, 0.0, 0.12), -0.35, Vector3(-0.1, 0.0, 0.0), 0.5))
	d.merge(_pose("Sx", Vector3(0.05, 0.0, -0.12), -0.35, Vector3(-0.1, 0.0, 0.0), 0.5))
	return d


func _anim(durata: float, ciclo: bool, chiavi: Array) -> Animation:
	# chiavi: [[tempo, {percorso: valore, ...}], ...]; cio' che manca resta a riposo. Interpolazione morbida ovunque
	var a := Animation.new()
	a.length = durata
	a.loop_mode = Animation.LOOP_LINEAR if ciclo else Animation.LOOP_NONE
	for percorso: String in RIPOSO:
		var i := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(i, NodePath(percorso))
		a.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
		var ultimo: Variant = RIPOSO[percorso]
		for k: Array in chiavi:
			var posa: Dictionary = k[1]
			if posa.has(percorso):
				ultimo = posa[percorso]
			a.track_insert_key(i, float(k[0]), ultimo)
	return a


func _m(a: Dictionary, b := {}, c := {}, d := {}) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	r.merge(c, true)
	r.merge(d, true)
	return r


func _animazioni() -> void:
	RIPOSO = _riposo_base()
	var lib := AnimationLibrary.new()
	var P := PY
	# in giro: respira, il peso passa da un fianco all'altro, la testa ritarda e cerca; le due braccia si muovono sfasate, con le dita che si
	# chiudono e si aprono piano e i cavi che ondeggiano
	var T := [[0.05, 0.12, -0.35, -0.1, 0.5], [0.18, 0.22, -0.65, -0.3, 0.75], [-0.12, 0.1, -0.25, 0.05, 0.35], [0.1, 0.26, -0.75, -0.35, 0.85], [-0.05, 0.14, -0.3, -0.05, 0.45]]
	var ord_dx := [0, 1, 2, 3, 4, 0]
	var ord_sx := [2, 4, 1, 3, 0, 2]
	var bpos := [0.0, 0.1, -0.02, 0.08, 0.0, 0.0]
	var brot := [Vector3(0.14, 0, 0.07), Vector3(0.2, 0.1, 0.02), Vector3(0.1, 0.04, 0.13), Vector3(0.18, -0.1, 0.05), Vector3(0.12, -0.04, 0.1), Vector3(0.14, 0, 0.07)]
	var bsc := [Vector3.ONE, Vector3(1.02, 1.035, 1.02), Vector3.ONE, Vector3(1.015, 1.03, 1.015), Vector3.ONE, Vector3.ONE]
	var tes := [Vector3(0, -0.1, 0.24), Vector3(0.08, 0.15, 0.1), Vector3(-0.04, -0.22, 0.32), Vector3(0.12, 0.12, 0.14), Vector3(0, -0.15, 0.26), Vector3(0, -0.1, 0.24)]
	var hd := [Vector3.ZERO, Vector3(0.08, 0, 0.1), Vector3(-0.06, 0, -0.12), Vector3(0.1, 0, 0.08), Vector3(-0.08, 0, -0.1), Vector3.ZERO]
	var ht := [Vector3.ZERO, Vector3(-0.1, 0, -0.18), Vector3(0.12, 0, 0.2), Vector3(-0.12, 0, -0.2), Vector3(0.1, 0, 0.15), Vector3.ZERO]
	var chiavi: Array = []
	for i in 6:
		var td: Array = T[ord_dx[i]]
		var ts: Array = T[ord_sx[i]]
		chiavi.append([i * 1.3, _m({"Busto:position": Vector3(0, P + bpos[i], 0), "Busto:rotation": brot[i], "Busto:scale": bsc[i], "Busto/Testa:rotation": tes[i],
			"Busto/CapelliDorso:rotation": hd[i], "Busto/Testa/CapelliTesta:rotation": ht[i]},
			_pose("Dx", Vector3(td[0], 0.0, td[1]), td[2], Vector3(td[3], 0.0, 0.0), td[4]),
			_pose("Sx", Vector3(ts[0], 0.0, -ts[1]), ts[2], Vector3(ts[3], 0.0, 0.0), ts[4]))])
	lib.add_animation("riposo", _anim(6.5, true, chiavi))
	# il lancio, come un lancio vero: anticipo (si accoscia, il braccio va indietro), carica (spalla alta dietro, gomito piegato, pugno chiuso),
	# la spalla parte per prima e il gomito resta indietro, poi il gomito si distende, il polso schiocca e le dita si aprono; l'altro braccio bilancia.
	# La mano molla a 0,6 s (forge_debito.gd fa partire il rottame in quel momento)
	for lato in ["Dx", "Sx"]:
		var s := 1.0 if lato == "Dx" else -1.0
		var o := "Sx" if lato == "Dx" else "Dx"
		var os := -s
		lib.add_animation("lancio_" + lato.to_lower(), _anim(1.7, false, [
			[0.0, {}],
			[0.25, _m({"Busto:position": Vector3(0, P - 0.22, 0), "Busto:rotation": Vector3(-0.12, s * 0.25, 0.1), "Busto:scale": Vector3(1.04, 0.95, 1.04), "Busto/Testa:rotation": Vector3(0.1, s * -0.1, 0.3), "Busto/CapelliDorso:rotation": Vector3(0.2, 0, 0)},
				_pose(lato, Vector3(0.9, 0.0, s * 0.35), -0.6, Vector3(0.3, 0, 0), 0.6), _pose(o, Vector3(0.1, 0.0, os * 0.45), -0.7, Vector3(0, 0, 0), 0.6))],
			[0.5, _m({"Busto:position": Vector3(0, P - 0.1, 0), "Busto:rotation": Vector3(-0.15, s * 0.5, 0.05), "Busto:scale": Vector3(1.02, 0.98, 1.02), "Busto/Testa:rotation": Vector3(-0.1, s * -0.35, 0.1), "Busto/CapelliDorso:rotation": Vector3(0.3, 0, s * 0.1)},
				_pose(lato, Vector3(2.5, 0.0, s * 0.3), -1.5, Vector3(0.6, 0, 0), 1.0), _pose(o, Vector3(0.1, 0.0, os * 0.75), -0.9, Vector3(0.2, 0, 0), 0.8, 0.5))],
			[0.6, _m({"Busto:position": Vector3(0, P + 0.15, 0), "Busto:rotation": Vector3(0.28, s * -0.2, 0.0), "Busto:scale": Vector3(0.98, 1.07, 0.98), "Busto/Testa:rotation": Vector3(0.0, s * -0.15, 0.2), "Busto/CapelliDorso:rotation": Vector3(-0.2, 0, 0)},
				_pose(lato, Vector3(0.4, 0.0, s * 0.2), -1.1, Vector3(0.5, 0, 0), 1.0), _pose(o, Vector3(-0.3, 0.0, os * 0.5), -0.6, Vector3(0, 0, 0), 0.6))],
			[0.72, _m({"Busto:rotation": Vector3(0.3, s * -0.35, 0.0), "Busto:scale": Vector3(1.0, 1.03, 1.0), "Busto/Testa:rotation": Vector3(0.15, s * -0.25, 0.1), "Busto/Testa/CapelliTesta:rotation": Vector3(-0.3, 0, 0)},
				_pose(lato, Vector3(-0.8, 0.0, s * 0.15), -0.25, Vector3(-0.5, 0, 0), 0.1, 1.0))],
			[0.95, _m({"Busto:rotation": Vector3(0.3, s * -0.42, 0.0), "Busto/CapelliDorso:rotation": Vector3(-0.3, 0, s * -0.1)},
				_pose(lato, Vector3(-1.3, 0.0, s * 0.12), 0.1, Vector3(-0.7, 0, 0), 0.0, 1.0), _pose(o, Vector3(0.2, 0.0, os * 0.3), -0.4, Vector3(0, 0, 0), 0.4))],
			[1.3, _m({"Busto:rotation": Vector3(0.2, s * -0.15, 0.05), "Busto/Testa:rotation": Vector3(0.0, s * -0.05, 0.25)}, _pose(lato, Vector3(-0.5, 0.0, s * 0.15), -0.5, Vector3(-0.2, 0, 0), 0.5, 0.3))],
			[1.7, {}],
		]))
	# colpito al cuore: si piega all'indietro come strattonato, le braccia si spalancano e le dita si aprono, poi si richiudono a ondate
	lib.add_animation("colpito", _anim(1.2, false, [
		[0.0, {}],
		[0.1, _m({"Busto:rotation": Vector3(-0.26, 0.0, 0.0), "Busto:scale": Vector3(0.97, 1.06, 0.97), "Busto/Testa:rotation": Vector3(-0.55, 0.0, 0.1), "Busto/CapelliDorso:rotation": Vector3(0.4, 0, 0), "Busto/Testa/CapelliTesta:rotation": Vector3(0.5, 0, 0)},
			_pose("Dx", Vector3(0.5, 0.0, 0.7), -0.9, Vector3(0.3, 0, 0), 0.1, 1.0), _pose("Sx", Vector3(0.5, 0.0, -0.7), -0.9, Vector3(0.3, 0, 0), 0.1, 1.0))],
		[0.4, _m({"Busto:rotation": Vector3(0.28, 0.05, 0.1), "Busto:scale": Vector3(1.03, 0.97, 1.03), "Busto/Testa:rotation": Vector3(0.25, 0.1, 0.3), "Busto/CapelliDorso:rotation": Vector3(-0.3, 0, 0)},
			_pose("Dx", Vector3(-0.3, 0.0, 0.3), -0.4, Vector3(-0.3, 0, 0), 0.9), _pose("Sx", Vector3(-0.2, 0.0, -0.3), -0.4, Vector3(-0.3, 0, 0), 0.9))],
		[0.8, _m({"Busto:rotation": Vector3(0.1, 0.0, 0.05), "Busto/Testa:rotation": Vector3(-0.05, 0.0, 0.18)})],
		[1.2, {}],
	]))
	# la fine: spasmi a ondate, si piega all'indietro, la testa cade, le braccia ciondolano molli con le dita abbandonate; la posa resta (poi affonda, lo fa il codice)
	lib.add_animation("muore", _anim(3.2, false, [
		[0.0, {}],
		[0.3, _m({"Busto:rotation": Vector3(-0.25, 0.1, 0.1), "Busto:scale": Vector3(0.97, 1.05, 0.97), "Busto/Testa:rotation": Vector3(-0.5, 0.2, 0.3)}, _pose("Dx", Vector3(0.6, 0.0, 0.6), -0.9, Vector3(0.3, 0, 0), 0.1, 1.0), _pose("Sx", Vector3(0.5, 0.0, -0.5), -0.8, Vector3(0.3, 0, 0), 0.1, 1.0))],
		[0.8, _m({"Busto:rotation": Vector3(0.15, -0.1, 0.0), "Busto:scale": Vector3(1.03, 0.97, 1.03), "Busto/Testa:rotation": Vector3(0.2, -0.3, 0.1)}, _pose("Dx", Vector3(0.0, 0.0, 0.5), -0.3, Vector3(0, 0, 0), 0.8), _pose("Sx", Vector3(0.2, 0.0, -0.7), -0.5, Vector3(0, 0, 0), 0.8))],
		[1.5, _m({"Busto:rotation": Vector3(-0.4, 0.1, 0.1), "Busto:scale": Vector3.ONE, "Busto/Testa:rotation": Vector3(-0.6, 0.15, 0.2)}, _pose("Dx", Vector3(0.5, 0.0, 0.8), -0.5, Vector3(0.2, 0, 0), 0.3, 0.6), _pose("Sx", Vector3(0.3, 0.0, -0.6), -0.7, Vector3(0.1, 0, 0), 0.3, 0.6))],
		[3.2, _m({"Busto:position": Vector3(0, P - 0.5, 0), "Busto:rotation": Vector3(-0.6, 0.0, 0.1), "Busto:scale": Vector3.ONE, "Busto/Testa:rotation": Vector3(-0.85, 0.0, 0.2)},
			_pose("Dx", Vector3(0.9, 0.0, 0.85), -0.2, Vector3(0.2, 0, 0), 0.25, 0.4), _pose("Sx", Vector3(0.7, 0.0, -0.85), -0.25, Vector3(0.2, 0, 0), 0.25, 0.4))],
	]))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	ap.playback_default_blend_time = 0.3      # nessuno scatto fra una posa e l'altra
	ap.add_animation_library("", lib)
	ap.autoplay = "riposo"
	scena.add_child(ap)
