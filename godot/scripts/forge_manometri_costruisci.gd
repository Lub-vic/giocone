extends SceneTree
## Scrive scenes/forge/manometri.tscn: il quadro dei manometri delle Forge del colpo (Atto III), quello che si guarda in
## prima persona per fermare i tre aghi. Una volta sola, poi si ritocca nell'editor (-- --forza per rifarlo).
## L'origine e' il segnaposto "Manometri" della scena delle Forge (sul pavimento, al centro della cella): il muro sta a
## z = -0,5 e il quadro guarda verso +z, verso Kilgore. A destra (x > 1,5) c'e' la saracinesca: il quadro si allarga a
## sinistra. forge_colpo.gd lo mette al segnaposto e cerca i nodi per nome: Ago0..2 (perni degli aghi: girano attorno a
## z, a riposo l'ago punta in alto, sulla tacca verde), Spia0..2 (le spie accese, spente all'inizio), Vetro0..2 (i vetri
## dei quadranti, visibili solo in prima persona), Lampada (la luce che fa le ombre), Vapore0..2 (da dove sfiata il
## vapore). Ogni MeshInstance con la meta "mat" = "forgia" prende nel gioco il materiale del mondo (SceneBake).
## Lancio: Godot --headless --path godot -s res://scripts/forge_manometri_costruisci.gd [-- --forza]

const OUT := "res://scenes/forge/manometri.tscn"
const GX := [-0.7, 0.0, 0.7]       # i tre quadranti; l'altezza dei centri e' CY (la prima persona guarda li')
const CY := 1.25
const TACCA := 0.32                # come ForgeColpo.TACCA: la fascia verde dove va fermato l'ago

const LAMIERA := Color(0.2, 0.19, 0.18)
const RUGGINE := Color(0.32, 0.16, 0.08)
const FULIGGINE := Color(0.08, 0.075, 0.07)
const FERRO := Color(0.15, 0.145, 0.14)
const LUCIDO := Color(0.4, 0.4, 0.42)
const RIBATTINO := Color(0.3, 0.285, 0.27)
const SMALTO := Color(0.11, 0.19, 0.17)            # lo smalto verde scuro delle macchine, scrostato
const SCROSTATO := Color(0.32, 0.31, 0.29)
const OTTONE := Color(0.56, 0.41, 0.16)
const OTTONE_SCURO := Color(0.3, 0.21, 0.09)
const OTTONE_LUCE := Color(0.8, 0.64, 0.32)
const AVORIO := Color(0.8, 0.76, 0.63)
const NERO := Color(0.045, 0.04, 0.035)
const VERDE := Color(0.14, 0.5, 0.22)
const GIALLO := Color(0.66, 0.5, 0.1)
const ROSSO := Color(0.62, 0.08, 0.05)
const MINIO := Color(0.36, 0.13, 0.07)              # i tubi verniciati al minio
const RAME := Color(0.6, 0.33, 0.16)
const RIFLESSO := Color(0.86, 0.9, 0.95, 0.9)       # il riflesso dipinto sul vetro: un filo di luce propria
const NEON := Color(0.55, 0.92, 1.0, 0.4)
const SPIA_SPENTA := Color(0.2, 0.06, 0.04)
const SPIA_ACCESA := Color(0.42, 1.0, 0.48, 0.45)
const LAMPADINA := Color(1.0, 0.86, 0.6, 0.3)
const GESSO := Color(0.6, 0.58, 0.54)

var scena: Node3D
var n_b := 0
var ax_x := Basis(Vector3.BACK, -PI * 0.5)     # cyl lungo +x
var ax_z := Basis(Vector3.RIGHT, PI * 0.5)     # cyl lungo +z (verso Kilgore)
var mat_vetro: StandardMaterial3D


func _initialize() -> void:
	if ResourceLoader.exists(OUT):
		if not OS.get_cmdline_user_args().has("--forza"):
			print("MANOMETRI: c'e' gia' (-- --forza per rifarlo)")
			quit()
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT))
	scena = Node3D.new()
	scena.name = "QuadroManometri"
	root.add_child(scena)
	await process_frame
	_rivestimento()
	_montanti()
	_armadio()
	for i in 3:
		_quadrante(i)
	_tubi()
	_volantino()
	_lume()
	_attrezzi()
	_vapori()
	print("MANOMETRI ", SceneBake.save(scena, OUT))
	quit()


# ------------------------------------------------------------------ attrezzi del costruttore
func _b(m := W3DBuilder.M_ROCK) -> W3DBuilder:
	var b := W3DBuilder.new()
	n_b += 1
	b.rn.seed = 7100 + n_b
	b.mat = m
	return b


func _pezzo(nome: String, b: W3DBuilder, padre: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = b.mesh()
	mi.set_meta("mat", "forgia")
	(padre if padre != null else scena).add_child(mi)
	return mi


static func _k(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


func _ribattino(b: W3DBuilder, at: Vector3) -> void:
	b.cyl(Transform3D(ax_z, at), 0.017, 0.01, 0.012, 6, RIBATTINO, 0.12, true)


func _bullone(b: W3DBuilder, at: Vector3, r := 0.022, col := RIBATTINO) -> void:
	b.cyl(Transform3D(ax_z, at), r, r * 0.85, r * 0.9, 6, col, 0.05, true)


## un disco nel piano del quadro (guarda +z); il colore sfuma dal centro al bordo
func _disco(b: W3DBuilder, c: Vector3, r: float, col_c: Color, col_b: Color, segs := 36) -> void:
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		b.tri3(c, c + Vector3(sin(a0), cos(a0), 0) * r, c + Vector3(sin(a1), cos(a1), 0) * r, col_c, col_b, col_b)


## una fascia ad arco nel piano del quadro; gli angoli partono da mezzogiorno in senso orario, come gli aghi
func _arco(b: W3DBuilder, c: Vector3, r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var n := maxi(2, ceili(absf(a1 - a0) / 0.07))
	for i in n:
		var u0 := lerpf(a0, a1, float(i) / n)
		var u1 := lerpf(a0, a1, float(i + 1) / n)
		b.quad(c + Vector3(sin(u0), cos(u0), 0) * r0, c + Vector3(sin(u0), cos(u0), 0) * r1,
			c + Vector3(sin(u1), cos(u1), 0) * r1, c + Vector3(sin(u1), cos(u1), 0) * r0, col)


## la ghiera: un anello a due falde attorno al quadrante (una falda prende la luce, l'altra l'ombra)
func _ghiera(b: W3DBuilder, c: Vector3, r_in: float, r_cima: float, r_out: float, alto: float, col: Color, segs := 40) -> void:
	var su := Vector3(0, 0, alto)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(sin(a0), cos(a0), 0)
		var d1 := Vector3(sin(a1), cos(a1), 0)
		b.quad(c + d0 * r_out, c + d1 * r_out, c + d1 * r_cima + su, c + d0 * r_cima + su, col)
		b.quad(c + d0 * r_cima + su, c + d1 * r_cima + su, c + d1 * r_in + su * 0.3, c + d0 * r_in + su * 0.3, _k(col, 0.86))


## un anello tondo nel piano del quadro (volantini): raggio grande rr, sezione r
func _toro(b: W3DBuilder, c: Vector3, rr: float, r: float, col: Color, n := 22, m := 6) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector3(sin(a0), cos(a0), 0)
		var d1 := Vector3(sin(a1), cos(a1), 0)
		for k in m:
			var t0 := TAU * k / m
			var t1 := TAU * (k + 1) / m
			var p00 := c + d0 * rr + (d0 * cos(t0) + Vector3.BACK * sin(t0)) * r
			var p01 := c + d0 * rr + (d0 * cos(t1) + Vector3.BACK * sin(t1)) * r
			var p10 := c + d1 * rr + (d1 * cos(t0) + Vector3.BACK * sin(t0)) * r
			var p11 := c + d1 * rr + (d1 * cos(t1) + Vector3.BACK * sin(t1)) * r
			b.quad(p00, p10, p11, p01, col)


# ------------------------------------------------------------------ i pezzi
## la lamiera ribattuta sul muro: sei lastre, fuliggine in alto e ruggine in basso, la ruggine che cola dai ribattini
func _rivestimento() -> void:
	var b := _b()
	var colonne := [-2.0, -0.9, 0.2, 1.3]
	var righe := [0.0, 1.5, 2.95]
	var z := -0.464
	for ci in 3:
		for ri in 2:
			var x0: float = float(colonne[ci]) + 0.012
			var x1: float = float(colonne[ci + 1]) - 0.012
			var y0: float = float(righe[ri]) + 0.012
			var y1: float = float(righe[ri + 1]) - 0.012
			var base := _k(LAMIERA.lerp(RUGGINE, b.rn.randf_range(0.05, 0.3)), b.rn.randf_range(0.85, 1.08))
			b.box(Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -0.482)), Vector3(x1 - x0, y1 - y0, 0.036), _k(base, 0.7), 0.0, 16 | 32)
			var alto := base.lerp(FULIGGINE, 0.6 if ri == 1 else 0.25)
			var basso := base.lerp(RUGGINE, 0.3 if ri == 0 else 0.1)
			b.tri3(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), basso, basso, alto)
			b.tri3(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), basso, alto, alto)
			var nx := int((x1 - x0 - 0.1) / 0.17)
			var ny := int((y1 - y0 - 0.1) / 0.17)
			for k in nx + 1:
				var x: float = x0 + 0.05 + (x1 - x0 - 0.1) * k / maxf(nx, 1)
				_ribattino(b, Vector3(x, y0 + 0.05, z))
				_ribattino(b, Vector3(x, y1 - 0.05, z))
				if b.rn.randf() < 0.22:      # la ruggine che cola dal ribattino di sopra
					var lungo := b.rn.randf_range(0.1, 0.45)
					b.box(Transform3D(Basis.IDENTITY, Vector3(x, y1 - 0.08 - lungo * 0.5, z + 0.001)), Vector3(b.rn.randf_range(0.012, 0.026), lungo, 0.002), _k(RUGGINE, b.rn.randf_range(0.7, 1.05)), 0.0, 0)
			for k in range(1, ny):
				var y: float = y0 + 0.05 + (y1 - y0 - 0.1) * k / maxf(ny, 1)
				_ribattino(b, Vector3(x0 + 0.05, y, z))
				_ribattino(b, Vector3(x1 - 0.05, y, z))
	_pezzo("Rivestimento", b)
	# i segni di gesso di chi ha contato i tentativi
	var g := _b(W3DBuilder.M_PLAIN)
	for k in 4:
		g.box(Transform3D(Basis(Vector3.BACK, 0.05 * (k - 1.5)), Vector3(-1.835 + k * 0.025, 1.72, -0.4625)), Vector3(0.006, 0.13, 0.002), GESSO, 0.15, 0)
	g.box(Transform3D(Basis(Vector3.BACK, -1.1), Vector3(-1.797, 1.72, -0.4615)), Vector3(0.006, 0.15, 0.002), GESSO, 0.15, 0)
	_pezzo("Gesso", g)


## i due montanti a doppia T e la traversa in alto: incorniciano il quadro
func _montanti() -> void:
	var b := _b()
	var col := FERRO.lerp(RUGGINE, 0.25)
	for x: float in [-2.0, 1.3]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.5, -0.39)), Vector3(0.05, 3.0, 0.2), _k(col, 0.8), 0.03, 0)        # l'anima
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.5, -0.272)), Vector3(0.26, 3.0, 0.036), col, 0.03, 0)            # l'ala davanti
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.5, -0.482)), Vector3(0.26, 3.0, 0.036), _k(col, 0.7), 0.03, 0)   # l'ala sul muro
		for k in 12:
			for s: float in [-0.08, 0.08]:
				_ribattino(b, Vector3(x + s, 0.15 + k * 0.25, -0.254))
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.02, -0.34)), Vector3(0.42, 0.04, 0.34), _k(FERRO, 0.9), 0.04, 0)      # la piastra a terra
		for s: Vector2 in [Vector2(-0.16, -0.47), Vector2(0.16, -0.47), Vector2(-0.16, -0.21), Vector2(0.16, -0.21)]:
			b.cyl(Transform3D(Basis.IDENTITY, Vector3(x + s.x, 0.04, s.y)), 0.025, 0.02, 0.03, 6, RIBATTINO, 0.05, true)
	var tc := FERRO.lerp(RUGGINE, 0.2)
	b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35, 3.0, -0.39)), Vector3(3.6, 0.22, 0.05), _k(tc, 0.85), 0.03, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35, 2.89, -0.38)), Vector3(3.6, 0.035, 0.24), tc, 0.03, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35, 3.11, -0.38)), Vector3(3.6, 0.035, 0.24), tc, 0.03, 0)
	for k in 14:
		_ribattino(b, Vector3(-2.05 + k * 0.26, 3.0, -0.365))
	_pezzo("Montanti", b)


## l'armadio dei manometri: smalto verde scrostato, cornice imbullonata, strisce gialle e nere, tettoia, griglia,
## interruttori; sopra, sotto la tettoia, un neon freddo (il futuro che entra nelle Forge)
func _armadio() -> void:
	var b := _b()
	var x0 := -1.3
	var x1 := 1.14
	var cx := (x0 + x1) * 0.5
	var y0 := 0.6
	var y1 := 1.9
	var zf := -0.2      # la faccia davanti
	b.box(Transform3D(Basis.IDENTITY, Vector3(cx, (y0 + y1) * 0.5, -0.33)), Vector3(x1 - x0, y1 - y0, 0.26), SMALTO, 0.03, 0)
	var cor := _k(SMALTO, 1.25)
	b.box(Transform3D(Basis.IDENTITY, Vector3(cx, y1 - 0.04, zf + 0.018)), Vector3(x1 - x0, 0.08, 0.036), cor, 0.03, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(cx, y0 + 0.04, zf + 0.018)), Vector3(x1 - x0, 0.08, 0.036), cor, 0.03, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(x0 + 0.04, (y0 + y1) * 0.5, zf + 0.018)), Vector3(0.08, y1 - y0 - 0.16, 0.036), cor, 0.03, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(x1 - 0.04, (y0 + y1) * 0.5, zf + 0.018)), Vector3(0.08, y1 - y0 - 0.16, 0.036), cor, 0.03, 0)
	# le scrostature: il ferro chiaro che si vede sotto lo smalto, lungo la cornice
	for k in 16:
		var sx := b.rn.randf_range(x0 + 0.05, x1 - 0.05)
		var sy := (y1 - 0.04 if k % 2 == 0 else y0 + 0.04) + b.rn.randf_range(-0.025, 0.025)
		b.box(Transform3D(Basis.IDENTITY, Vector3(sx, sy, zf + 0.037)), Vector3(b.rn.randf_range(0.02, 0.08), b.rn.randf_range(0.01, 0.03), 0.003), SCROSTATO, 0.1, 0)
	for k in 6:
		var sx := x0 + 0.04 if k % 2 == 0 else x1 - 0.04
		b.box(Transform3D(Basis.IDENTITY, Vector3(sx, b.rn.randf_range(y0 + 0.2, y1 - 0.2), zf + 0.037)), Vector3(b.rn.randf_range(0.01, 0.03), b.rn.randf_range(0.03, 0.09), 0.003), SCROSTATO, 0.1, 0)
	# i bulloni della cornice
	var bx := x0 + 0.04
	while bx < x1:
		_bullone(b, Vector3(bx, y0 + 0.04, zf + 0.036))
		_bullone(b, Vector3(bx, y1 - 0.04, zf + 0.036))
		bx += 0.4
	for y: float in [0.95, 1.25, 1.55]:
		_bullone(b, Vector3(x0 + 0.04, y, zf + 0.036))
		_bullone(b, Vector3(x1 - 0.04, y, zf + 0.036))
	# le strisce gialle e nere sulla cornice di sotto
	var sw := 0.12
	var zs := zf + 0.0365
	for k in int((x1 - x0 - 0.06) / sw):
		var xa := x0 + k * sw
		b.quad(Vector3(xa, y0 + 0.012, zs), Vector3(xa + sw, y0 + 0.012, zs), Vector3(xa + sw + 0.05, y0 + 0.068, zs), Vector3(xa + 0.05, y0 + 0.068, zs), GIALLO if k % 2 == 0 else NERO)
	# la tettoia inclinata sopra il quadro
	b.box(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(cx, 1.975, -0.27)), Vector3(x1 - x0 + 0.06, 0.03, 0.48), _k(SMALTO, 0.85), 0.03, 0)
	# la griglia di sfiato a sinistra: il buio dietro e le lamelle inclinate
	b.box(Transform3D(Basis.IDENTITY, Vector3(-1.13, 1.22, zf + 0.002)), Vector3(0.15, 0.5, 0.004), NERO, 0.0, 0)
	for k in 6:
		b.box(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(-1.13, 1.02 + k * 0.08, zf + 0.014)), Vector3(0.14, 0.012, 0.04), _k(SMALTO, 0.7), 0.02, 0)
	# le levette fra i quadranti e il pulsante rosso
	for x: float in [-0.35, 0.35]:
		var piede := Vector3(x, 0.78, zf + 0.012)
		var su := Vector3(0, cos(0.6), sin(0.6))
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.78, zf + 0.006)), Vector3(0.07, 0.11, 0.012), _k(FERRO, 1.25), 0.03, 0)
		b.box(Transform3D(Basis(Vector3.RIGHT, 0.6), piede + su * 0.04), Vector3(0.013, 0.08, 0.013), OTTONE_LUCE, 0.03, 0)
		b.box(Transform3D(Basis(Vector3.RIGHT, 0.6), piede + su * 0.085), Vector3(0.024, 0.024, 0.024), NERO, 0.03, 0)
	b.cyl(Transform3D(ax_z, Vector3(0.98, 0.77, zf)), 0.042, 0.04, 0.016, 12, NERO, 0.03, true)
	b.cyl(Transform3D(ax_z, Vector3(0.98, 0.77, zf + 0.016)), 0.028, 0.026, 0.022, 12, ROSSO, 0.03, true)
	# la targhetta di ottone in cima alla cornice
	b.box(Transform3D(Basis.IDENTITY, Vector3(0.0, y1 - 0.04, zf + 0.04)), Vector3(0.32, 0.055, 0.006), OTTONE, 0.02, 0)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0.0, y1 - 0.04, zf + 0.0435)), Vector3(0.22, 0.012, 0.002), _k(OTTONE_SCURO, 0.6), 0.0, 0)
	_pezzo("Armadio", b)
	# il neon sotto la tettoia, con i portalampada e le staffe
	var nb := _b(W3DBuilder.M_PLAIN)
	nb.cyl(Transform3D(ax_x, Vector3(-1.0, 1.86, -0.09)), 0.018, 0.018, 1.84, 8, NEON, 0.0, true)
	for x: float in [-1.04, 0.88]:
		nb.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.86, -0.09)), Vector3(0.07, 0.05, 0.05), NERO, 0.03, 0)
	for x: float in [-0.6, 0.45]:
		nb.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.86, -0.145)), Vector3(0.025, 0.025, 0.1), FERRO, 0.03, 0)
	var neon := _pezzo("Neon", nb)
	var ln := OmniLight3D.new()
	ln.name = "Luce"
	ln.light_color = Color(0.55, 0.9, 1.0)
	ln.light_energy = 0.7
	ln.omni_range = 1.8
	ln.position = Vector3(-0.08, 1.84, -0.04)
	neon.add_child(ln)


## un quadrante: cassa e ghiera d'ottone, quadrante d'avorio annerito sul bordo, fasce verde/gialla/rossa, tacche, il
## riflesso sul vetro, la targhetta e la spia in gabbia sopra; poi l'ago (perno a parte), la spia accesa e il vetro vero
func _quadrante(i: int) -> void:
	var gx: float = GX[i]
	var b := _b()
	var c := Vector3(gx, CY, -0.2)
	b.cyl(Transform3D(ax_z, c), 0.34, 0.335, 0.05, 32, OTTONE_SCURO, 0.03, true)
	_ghiera(b, c + Vector3(0, 0, 0.05), 0.28, 0.31, 0.335, 0.045, OTTONE)
	for k in 6:      # le viti della ghiera
		var a := TAU * k / 6.0 + 0.5
		_bullone(b, Vector3(gx + sin(a) * 0.322, CY + cos(a) * 0.322, -0.126), 0.011, OTTONE_LUCE)
	# il quadrante e i suoi segni (niente trama dipinta: deve leggersi)
	b.mat = W3DBuilder.M_PLAIN
	var f := Vector3(gx, CY, -0.135)
	_disco(b, f, 0.284, AVORIO, _k(AVORIO, 0.6))
	var z1 := Vector3(0, 0, 0.0015)
	var z2 := Vector3(0, 0, 0.003)
	_arco(b, f + z1, 0.236, 0.262, -TACCA, TACCA, VERDE)
	_arco(b, f + z1, 0.236, 0.262, 0.95, 1.5, GIALLO)
	_arco(b, f + z1, 0.236, 0.262, 1.5, 2.25, ROSSO)
	_arco(b, f + z2, 0.226, 0.232, -2.25, 2.25, NERO)      # la linea della scala
	for k in 33:
		var a := -2.25 + 4.5 * k / 32.0
		var grande := k % 4 == 0
		var lung := 0.05 if grande else 0.024
		var r := 0.229 - lung * 0.5
		b.box(Transform3D(Basis(Vector3.BACK, -a), f + z2 + Vector3(sin(a) * r, cos(a) * r, 0)), Vector3(0.012 if grande else 0.006, lung, 0.002), NERO, 0.0, 0)
		if grande:      # al posto dei numeri, un segno
			b.box(Transform3D(Basis(Vector3.BACK, -a), f + z2 + Vector3(sin(a) * 0.158, cos(a) * 0.158, 0)), Vector3(0.024, 0.014, 0.002), _k(NERO, 1.6), 0.0, 0)
	b.box(Transform3D(Basis.IDENTITY, f + z2 + Vector3(0, -0.1, 0)), Vector3(0.07, 0.016, 0.002), _k(NERO, 1.6), 0.0, 0)
	b.box(Transform3D(Basis.IDENTITY, f + z2 + Vector3(0, -0.132, 0)), Vector3(0.04, 0.012, 0.002), ROSSO, 0.0, 0)
	# il riflesso sul vetro, sottile, in alto a sinistra
	_arco(b, Vector3(gx, CY, -0.104), 0.238, 0.254, -1.3, -0.62, RIFLESSO)
	_arco(b, Vector3(gx, CY, -0.104), 0.212, 0.22, -1.08, -0.86, RIFLESSO)
	# la targhetta sotto, con la scritta consumata
	b.mat = W3DBuilder.M_ROCK
	b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.83, -0.196)), Vector3(0.22, 0.06, 0.008), OTTONE, 0.02, 0)
	for s: float in [-0.095, 0.095]:
		_bullone(b, Vector3(gx + s, 0.83, -0.192), 0.008, OTTONE_SCURO)
	b.mat = W3DBuilder.M_PLAIN
	b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.83, -0.1915)), Vector3(0.13, 0.012, 0.002), _k(OTTONE_SCURO, 0.6), 0.0, 0)
	# la spia sopra, spenta, in gabbia
	var sp := Vector3(gx, CY + 0.47, -0.2)
	b.mat = W3DBuilder.M_ROCK
	b.cyl(Transform3D(ax_z, sp), 0.066, 0.06, 0.03, 12, FERRO, 0.03, true)
	b.mat = W3DBuilder.M_PLAIN
	b.palla(sp + Vector3(0, 0, 0.035), Vector3(0.05, 0.05, 0.045), SPIA_SPENTA, 10, 6, 0.0)
	b.mat = W3DBuilder.M_ROCK
	_toro(b, sp + Vector3(0, 0, 0.034), 0.06, 0.004, FERRO, 14, 4)
	for k in 2:
		b.box(Transform3D(Basis(Vector3.BACK, PI * 0.25 + k * PI * 0.5), sp + Vector3(0, 0, 0.088)), Vector3(0.006, 0.12, 0.006), FERRO, 0.03, 0)
	_pezzo("Quadrante%d" % i, b)
	# l'ago: rosso, con il contrappeso, sul suo perno (forge_colpo.gd lo gira attorno a z)
	var perno := Node3D.new()
	perno.name = "Ago%d" % i
	perno.position = Vector3(gx, CY, -0.12)
	scena.add_child(perno)
	var nb := _b(W3DBuilder.M_PLAIN)
	nb.lastra(Transform3D.IDENTITY, [Vector2(0, 0.24), Vector2(0.01, 0.03), Vector2(0.013, -0.02), Vector2(0.024, -0.058), Vector2(0, -0.078),
		Vector2(-0.024, -0.058), Vector2(-0.013, -0.02), Vector2(-0.01, 0.03)], 0.005, Color(0.55, 0.06, 0.04))
	nb.cyl(Transform3D(ax_z, Vector3(0, 0, -0.006)), 0.024, 0.02, 0.014, 14, OTTONE_LUCE, 0.03, true)
	_pezzo("Lancetta", nb, perno)
	# la spia accesa (spenta all'inizio): vetro verde e un poco di luce sul quadro
	var spia := Node3D.new()
	spia.name = "Spia%d" % i
	spia.position = sp + Vector3(0, 0, 0.035)
	spia.visible = false
	scena.add_child(spia)
	var vb := _b(W3DBuilder.M_PLAIN)
	vb.palla(Vector3.ZERO, Vector3(0.054, 0.054, 0.049), SPIA_ACCESA, 10, 6, 0.0)
	_pezzo("Accesa", vb, spia)
	var lu := OmniLight3D.new()
	lu.name = "Luce"
	lu.light_color = Color(0.45, 1.0, 0.5)
	lu.light_energy = 0.8
	lu.omni_range = 1.0
	lu.position = Vector3(0, 0, 0.08)
	spia.add_child(lu)
	# il vetro vero, appena bombato: fa il riflesso della lampada (solo in prima persona: non si piega col mondo)
	var vetro := MeshInstance3D.new()
	vetro.name = "Vetro%d" % i
	var sm := SphereMesh.new()
	sm.radius = 0.283
	sm.height = 0.566
	sm.radial_segments = 32
	sm.rings = 12
	vetro.mesh = sm
	vetro.scale = Vector3(1, 1, 0.075)
	vetro.position = Vector3(gx, CY, -0.13)
	vetro.material_override = _vetro()
	vetro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scena.add_child(vetro)


func _vetro() -> StandardMaterial3D:
	if mat_vetro == null:
		mat_vetro = StandardMaterial3D.new()
		mat_vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_vetro.albedo_color = Color(0.75, 0.8, 0.85, 0.07)
		mat_vetro.roughness = 0.06
		mat_vetro.metallic_specular = 1.0
	return mat_vetro


## i tubi: il collettore al minio sotto il quadro, i tubetti con le valvoline, la colonna grossa a sinistra, il rame
func _tubi() -> void:
	var b := _b()
	var zt := -0.33
	b.cyl(Transform3D(ax_x, Vector3(-1.46, 0.36, zt)), 0.065, 0.065, 2.54, 14, MINIO, 0.03, false)
	for x: float in [-0.98, 0.36]:      # le flange del collettore
		b.cyl(Transform3D(ax_x, Vector3(x - 0.025, 0.36, zt)), 0.1, 0.1, 0.05, 14, _k(MINIO, 0.85), 0.03, true)
		for k in 6:
			var a := TAU * k / 6.0
			b.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.36 + sin(a) * 0.082, zt + cos(a) * 0.082)), Vector3(0.07, 0.018, 0.018), RIBATTINO, 0.05, 0)
	b.palla(Vector3(1.08, 0.36, zt), Vector3(0.08, 0.08, 0.08), MINIO, 10, 6, 0.0)      # la curva a destra
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(1.08, 0.0, zt)), 0.065, 0.065, 0.36, 14, MINIO, 0.03, false)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(1.08, 0.0, zt)), 0.12, 0.12, 0.035, 14, _k(FERRO, 1.1), 0.03, true)
	for i in 3:      # da ogni manometro un tubetto scende al collettore, con la sua valvolina
		var gx: float = GX[i]
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(gx, 0.42, -0.3)), 0.026, 0.026, 0.19, 8, _k(OTTONE, 0.8), 0.03, false)
		b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.5, -0.3)), Vector3(0.07, 0.07, 0.07), OTTONE_SCURO, 0.04, 0)
		b.cyl(Transform3D(ax_z, Vector3(gx, 0.5, -0.265)), 0.008, 0.008, 0.035, 6, FERRO, 0.03, true)
		_toro(b, Vector3(gx, 0.5, -0.228), 0.038, 0.0065, ROSSO, 14, 4)
		b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.5, -0.228)), Vector3(0.07, 0.008, 0.008), ROSSO, 0.03, 0)
		b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.5, -0.228)), Vector3(0.008, 0.07, 0.008), ROSSO, 0.03, 0)
	# la colonna grossa a sinistra, fino al soffitto, con le flange imbullonate e la ruggine che cola
	var xc := -1.55
	var zc := -0.3
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(xc, 0.0, zc)), 0.11, 0.11, 3.0, 16, _k(MINIO, 0.9), 0.03, false)
	for y: float in [0.0, 1.4, 2.5]:
		b.cyl(Transform3D(Basis.IDENTITY, Vector3(xc, y, zc)), 0.16, 0.16, 0.06, 16, _k(MINIO, 0.75), 0.03, true)
		for k in 8:
			var a := TAU * k / 8.0
			b.cyl(Transform3D(Basis.IDENTITY, Vector3(xc + cos(a) * 0.135, y + 0.06, zc + sin(a) * 0.135)), 0.014, 0.012, 0.02, 6, RIBATTINO, 0.05, true)
	for k in 3:
		var a := 1.2 + k * 0.35
		b.box(Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(xc + cos(a) * 0.112, 1.15, zc + sin(a) * 0.112)), Vector3(0.025, 0.4 - k * 0.1, 0.004), _k(RUGGINE, 0.8), 0.0, 0)
	# due fili di rame lungo il muro sopra la tettoia, con le fascette; scendono nella tettoia a destra
	for k in 2:
		var y := 2.17 + k * 0.07
		b.tubo([Vector3(xc + 0.1, y, -0.42), Vector3(0.98, y, -0.42), Vector3(1.06 + k * 0.03, y - 0.05, -0.42), Vector3(1.06 + k * 0.03, 2.05, -0.42)],
			[0.013, 0.013, 0.013, 0.013], 6, RAME, 0.0, true, 0.0)
	for x: float in [-1.2, -0.6, 0.0, 0.6]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 2.205, -0.43)), Vector3(0.03, 0.14, 0.04), FERRO, 0.03, 0)
	_pezzo("Tubi", b)


## la valvola grossa sulla colonna, col volantino rosso
func _volantino() -> void:
	var b := _b()
	var c := Vector3(-1.55, 1.0, -0.3)
	b.box(Transform3D(Basis.IDENTITY, c), Vector3(0.27, 0.3, 0.24), _k(MINIO, 0.8), 0.04, 0)
	b.cyl(Transform3D(ax_z, c + Vector3(0, 0, 0.12)), 0.06, 0.05, 0.12, 10, _k(FERRO, 1.1), 0.03, true)
	b.cyl(Transform3D(ax_z, c + Vector3(0, 0, 0.24)), 0.016, 0.016, 0.1, 6, _k(OTTONE, 0.9), 0.03, true)
	var w := c + Vector3(0, 0, 0.31)
	_toro(b, w, 0.16, 0.017, ROSSO, 24, 6)
	for k in 3:
		b.box(Transform3D(Basis(Vector3.BACK, PI * k / 3.0 + 0.3), w), Vector3(0.02, 0.32, 0.016), _k(ROSSO, 0.9), 0.03, 0)
	b.cyl(Transform3D(ax_z, w - Vector3(0, 0, 0.02)), 0.032, 0.028, 0.045, 10, _k(ROSSO, 0.8), 0.03, true)
	_pezzo("Volantino", b)


## la lampada da officina appesa davanti, a sinistra: braccio dalla traversa, piatto smaltato, lampadina, gabbia.
## La luce vera (Lampada) punta al quadrante di mezzo e fa le ombre di ghiere, tubi e aghi
func _lume() -> void:
	var b := _b()
	var p := Vector3(-0.95, 2.45, 0.55)
	b.box(Transform3D(Basis.IDENTITY, Vector3(p.x, 2.93, (p.z - 0.4) * 0.5)), Vector3(0.05, 0.05, p.z + 0.4), FERRO, 0.03, 0)
	b.box(Transform3D(Basis(Vector3.RIGHT, 0.82), Vector3(p.x, 2.715, -0.23)), Vector3(0.035, 0.63, 0.035), FERRO, 0.03, 0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(p.x, 2.64, p.z)), 0.012, 0.012, 0.27, 6, FERRO, 0.03, false)
	b.cyl(Transform3D(Basis.IDENTITY, p), 0.25, 0.07, 0.2, 18, SMALTO, 0.03, true)
	b.cyl(Transform3D(Basis.IDENTITY, p - Vector3(0, 0.008, 0)), 0.255, 0.255, 0.016, 18, _k(SMALTO, 1.35), 0.03, false)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		b.box(Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 0.11, -0.05, sin(a) * 0.11)), Vector3(0.008, 0.1, 0.008), FERRO, 0.03, 0)
	b.mat = W3DBuilder.M_PLAIN
	b.palla(p + Vector3(0, -0.03, 0), Vector3(0.06, 0.07, 0.06), LAMPADINA, 10, 6, 0.0)
	var lume := _pezzo("Lume", b)
	var sl := SpotLight3D.new()
	sl.name = "Lampada"
	sl.light_color = Color(1.0, 0.85, 0.64)
	sl.light_energy = 1.5
	sl.spot_range = 4.6
	sl.spot_angle = 48.0
	sl.spot_angle_attenuation = 0.8
	sl.shadow_enabled = true
	sl.shadow_blur = 1.5
	var da := p + Vector3(0, -0.05, 0)
	sl.transform = Transform3D(Basis.looking_at(Vector3(0.0, CY, -0.15) - da, Vector3.UP), da)
	lume.add_child(sl)


## per terra davanti al quadro: la cassetta degli attrezzi, la latta dell'olio, la chiave, il secchio con lo straccio
func _attrezzi() -> void:
	var b := _b()
	var t := Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.6, 0.0, -0.17))
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)), Vector3(0.42, 0.18, 0.2), Color(0.42, 0.09, 0.05), 0.05, 0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.185, 0)), Vector3(0.43, 0.02, 0.21), Color(0.36, 0.08, 0.05), 0.05, 0)
	for s: float in [-0.12, 0.12]:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(s, 0.22, 0)), Vector3(0.02, 0.05, 0.02), FERRO, 0.03, 0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(0.26, 0.02, 0.025), FERRO, 0.03, 0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0.98, 0, -0.3)), 0.075, 0.07, 0.2, 10, Color(0.3, 0.27, 0.12), 0.05, true)
	b.cyl(Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.98, 0.2, -0.27)), 0.012, 0.006, 0.16, 6, Color(0.3, 0.27, 0.12), 0.05, true)
	var tk := Transform3D(Basis(Vector3.UP, 0.7), Vector3(-0.38, 0.012, -0.06))
	b.box(tk, Vector3(0.04, 0.012, 0.3), LUCIDO, 0.03, 0)
	b.box(tk * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.17)), Vector3(0.09, 0.014, 0.06), LUCIDO, 0.03, 0)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(-1.12, 0, -0.22)), 0.11, 0.13, 0.22, 12, _k(FERRO, 1.3), 0.04, false)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(-1.12, 0.17, -0.22)), 0.122, 0.122, 0.002, 12, NERO, 0.0, true)
	b.palla(Vector3(-1.1, 0.22, -0.2), Vector3(0.1, 0.05, 0.08), Color(0.2, 0.17, 0.12), 7, 4, 0.12)
	b.mat = W3DBuilder.M_PLAIN      # le macchie d'olio sul pavimento
	for m: Vector3 in [Vector3(0.75, 0.0, 0.05), Vector3(-0.2, 0.0, -0.25)]:
		b.cyl(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.003, 0)), 0.16 + m.z * 0.2, 0.16, 0.001, 10, Color(0.035, 0.03, 0.025), 0.15, true)
	_pezzo("Attrezzi", b)


## da dove sfiata il vapore (forge_colpo.gd ci attacca le particelle)
func _vapori() -> void:
	var dove := [Vector3(-1.55, 1.46, -0.16), Vector3(-0.98, 0.42, -0.25), Vector3(0.36, 0.42, -0.25)]
	for i in 3:
		var mk := Marker3D.new()
		mk.name = "Vapore%d" % i
		mk.position = dove[i]
		scena.add_child(mk)
