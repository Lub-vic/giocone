extends SceneTree
## Scrive scenes/aree/forge.tscn: le Forge del colpo al deposito (Atto III, terzo sigillo), nello stesso formato degli altri
## sotterranei (Pianta = GridMap dei pavimenti, Torce, Oggetti, aspetto copiato da d3.tscn). Una volta sola, poi si ritocca
## nell'editor (-- --forza per rifarla). Le parti speciali stanno in altre GridMap della stessa scena, celle che sono
## anche pavimento: "Lava", "Presse", "NastroEst", "NastroOvest", "Crollo" (muro solo nella fuga), "Saracinesca" (muro
## finche' i manometri non la aprono). I punti stanno nel nodo "Colpo" (Marker3D con meta "k": scala, gancio, valvola,
## manometri, deposito; le scale hanno "nome" e "verso", i ganci "solo" = andata/fuga). Il tubo vero e i rami finti
## sono Marker3D in "Tubo" e "TuboFinto*", in ordine.
## Lancio: Godot --headless --path godot -s res://scripts/forge_colpo_costruisci.gd [-- --forza]

const OUT := "res://scenes/aree/forge.tscn"
const LOOK := "res://scenes/aree/d3.tscn"
const MW := 80
const MH := 64

# Legenda: # muro, . pavimento, ~ lava, P presse, > < nastri, C crollo, X saracinesca, t torcia, E uscita,
# S scala (vedi SCALE), g gancio, f gancio solo nella fuga, a gancio solo all'andata, V valvola, M manometri, D deposito
const COLATA := [
	"######################",
	"#.t...............t..#",
	"#...............S....#",
	"#....................#",
	"#...........##.......#",
	"#...........##.......#",
	"#....................#",
	"#....g...............#",
	"#....................#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#....................#",
	"#....a..........f....#",
	"#....................#",
	"#t..................t#",
	"#....................#",
	"#.....##.............#",
	"#.....##.............#",
	"#....................#",
	"#....................#",
	"#..........g.........#",
	"#....................#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#....................#",
	"#..........g.........#",
	"#....................#",
	"#.V................V.#",
	"#t..................t#",
	"#....................#",
	"#.........V..........#",
	"#..........E.........#",
	"######################",
]
const PRESSE := [
	"######################",
	"#t..................t#",
	"#......S.............#",
	"#....................#",
	"######XX##############",
	"#...M................#",
	"#t..................t#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#~>>>>>>>>>>>>>>>>>>~#",
	"#~>>>>>>>>>>>>>>>>>>~#",
	"#~>>>>>>>>>>>>>>>>>>~#",
	"#~..................~#",
	"#~<<<<<<<<<<<<<<<<<<~#",
	"#~<<<<<<<<<<<<<<<<<<~#",
	"#~<<<<<<<<<<<<<<<<<<~#",
	"#....................#",
	"#t..CCCCCC..........t#",
	"####......#..........#",
	"####......#..........#",
	"####PPPPPP#..........#",
	"####PPPPPP#..........#",
	"####......#..........#",
	"####......#~~~~~~~~~~#",
	"####......#~~~~~~~~~~#",
	"####PPPPPP#~~~~~~~~~~#",
	"####PPPPPP#~~~~~~~~~~#",
	"####......#..........#",
	"####......#....f.....#",
	"####......#..........#",
	"####PPPPPP#..........#",
	"####PPPPPP#..........#",
	"####......#..........#",
	"#t..................t#",
	"#....................#",
	"#....................#",
	"#.........S..........#",
	"######################",
]
const DEPOSITO := [
	"######################",
	"#t..................t#",
	"#.........D..........#",
	"#....................#",
	"########.....#########",
	"#....................#",
	"#....................#",
	"#.........#..........#",
	"#.........#.#####....#",
	"#.........#..........#",
	"#.........#..........#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#############........#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#....................#",
	"#........#############",
	"#t...................#",
	"#....................#",
	"#....................#",
	"#......S............t#",
	"#....................#",
	"######################",
]
# LA CAMERA DEL DEBITO (quarto "piano", sotto il secondo): a nord la fossa di lava da cui sale il gigante (U = dove sta),
# tre valvole del vapore (V) da aprire dall'alto, a sud l'arrivo di Kilgore (s) da dove si mira al cuore in prima persona
const DEBITO := [
	"######################",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#~~~~~~~~~~U~~~~~~~~~#",
	"#~~~~~~~~~~~~~~~~~~~~#",
	"#....................#",
	"#....................#",
	"#..V..............V..#",
	"#t..................t#",
	"#....................#",
	"#....................#",
	"#.........V..........#",
	"#....................#",
	"#t..................t#",
	"#.........s..........#",
	"######################",
]
# dove sta ogni piano nella griglia dell'area (angolo in alto a sinistra)
const DOVE := [Vector2i(2, 2), Vector2i(28, 2), Vector2i(54, 2), Vector2i(28, 46)]
# le scale in ordine di comparsa nel piano: [nome, verso dove porta, piano di arrivo]
const SCALE := [[["Scala01", "Scala10"]], [["Scala12", "Scala21"], ["Scala10", "Scala01"]], [["Scala21", "Scala12"]]]
# il tubo del carburante nel piano del deposito (celle del piano), dalla scala al deposito, e i due rami finti
const TUBO := [Vector2i(7, 21), Vector2i(7, 17), Vector2i(15, 17), Vector2i(15, 11), Vector2i(5, 11), Vector2i(5, 6), Vector2i(10, 6), Vector2i(10, 3)]
const FINTI := [[Vector2i(7, 17), Vector2i(2, 17), Vector2i(2, 12)], [Vector2i(15, 11), Vector2i(18, 11), Vector2i(18, 5)]]

## l aspetto (metadati look_* della radice): fornace, calda e leggibile
const ASPETTO := {"luce_ambiente": 0.44, "colore_ambiente": Color(0.5, 0.54, 0.64), "luce_eroe": 0.9, "colore_eroe": Color(0.9, 0.86, 0.8),
	"colore_torce": Color(1.0, 0.55, 0.24), "energia_torce": 3.4, "tetto_luci_2d": 4.2, "molt_luci_2d": 1.0, "colore_torce_2d": Color(1.0, 0.6, 0.3),
	"fog_densita": 0.006, "fog_colore": Color(0.08, 0.06, 0.06), "esposizione": 1.2}
const ARREDI := ["carbone", "lingotti", "botte", "crogiolo", "incudine", "rastrelliera"]

var radice: Node3D
var griglie := {}
var errori := 0


func _initialize() -> void:
	if ResourceLoader.exists(OUT) and not OS.get_cmdline_user_args().has("--forza"):
		print("FORGE: c'e' gia' (-- --forza per rifarla)")
		quit()
		return
	radice = Node3D.new()
	radice.name = "Area"
	radice.set_script(load("res://scripts/vista_area.gd"))
	for k: String in ASPETTO:      # l aspetto delle Forge: luce calda di fornace, non quella dei sotterranei
		radice.set_meta("look_" + k, ASPETTO[k])
	radice.set_meta("nota", "Le Forge del colpo (forge_colpo.gd). Pianta = pavimenti. Lava, Presse, NastroEst, NastroOvest, Crollo, Saracinesca = celle speciali (anche nella Pianta). Colpo = punti (meta k). Tubo e TuboFinto* = il percorso, in ordine.")
	radice.set_meta("mw", MW)
	radice.set_meta("mh", MH)
	var stanze: Array = []
	for i in 4:
		var mappa: Array = [COLATA, PRESSE, DEPOSITO, DEBITO][i]
		stanze.append(Rect2i(DOVE[i] + Vector2i(1, 1), Vector2i((mappa[0] as String).length() - 2, mappa.size() - 2)))
	radice.set_meta("rooms", stanze)
	radice.set_meta("themes", [4, 4, 4, 4])
	radice.set_meta("temi", [])
	radice.set_meta("boss_kind", "")
	radice.set_meta("boss_pos", Vector2.ZERO)
	radice.set_meta("boss_tint", Color.WHITE)
	radice.set_meta("camp_locks", [])
	for nome in ["Pianta", "Lava", "Presse", "NastroEst", "NastroOvest", "Crollo", "Saracinesca"]:
		var tm := GridMap.new()
		tm.name = nome
		tm.mesh_library = load("res://scenes/aree/pianta3d.tres") as MeshLibrary
		tm.cell_size = Vector3.ONE
		tm.cell_center_x = false
		tm.cell_center_y = false
		tm.cell_center_z = false
		tm.visible = nome == "Pianta"
		_metti(tm, radice)
		griglie[nome] = tm
	_gruppo("Torce")
	var ogg := _gruppo("Oggetti")
	var colpo := _gruppo("Colpo")
	for i in 4:
		var mappa: Array = [COLATA, PRESSE, DEPOSITO, DEBITO][i]
		var scale_qui: Array = SCALE[i].duplicate() if i < SCALE.size() else []
		for y in mappa.size():
			var riga: String = mappa[y]
			if riga.length() != (mappa[0] as String).length():
				print("FORGE ERRORE: piano %d riga %d lunga %d" % [i, y, riga.length()])
				errori += 1
			for x in riga.length():
				var ch := riga[x]
				var c: Vector2i = DOVE[i] + Vector2i(x, y)
				if ch == "#":
					continue
				_cella("Pianta", c)
				var punto := Vector3(c.x + 0.5, 0, c.y + 0.5)
				match ch:
					"~":
						_cella("Lava", c)
					"P":
						_cella("Presse", c)
					">":
						_cella("NastroEst", c)
					"<":
						_cella("NastroOvest", c)
					"C":
						_cella("Crollo", c)
					"X":
						_cella("Saracinesca", c)
					"t":      # una bocca di forno nel muro accanto
						var verso := Vector2i.ZERO
						for dd: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
							if verso == Vector2i.ZERO and _ch(mappa, x + dd.x, y + dd.y) == "#":
								verso = dd
						_punto(colpo, "Forno", punto, {"k": "forno", "muro": verso})
					"E":
						var u := Marker3D.new()
						u.name = "portal"
						u.position = Vector3(c.x, 0, c.y)
						u.set_meta("via", "uscita")
						u.set_meta("kind", "portal")
						u.set_meta("dest", "world")
						_metti(u, ogg)
						radice.set_meta("exit_cell", c)
					"S":
						var sc: Array = scale_qui.pop_front()
						_punto(colpo, str(sc[0]), punto, {"k": "scala", "nome": sc[0], "verso": sc[1]})
					"g", "f", "a":
						_punto(colpo, "Gancio", punto, {"k": "gancio", "solo": {"g": "", "f": "fuga", "a": "andata"}[ch]})
					"V":
						_punto(colpo, "Valvola", punto, {"k": "valvola"})
					"U":
						_cella("Lava", c)
						_punto(colpo, "Debito", punto, {"k": "debito"})
					"s":
						_punto(colpo, "InizioDebito", punto, {"k": "inizio_debito"})
					"M":
						_punto(colpo, "Manometri", punto, {"k": "manometri"})
					"D":
						_punto(colpo, "Deposito", punto, {"k": "deposito"})
	for q: Array in [["Tubo", TUBO]] + [["TuboFinto0", FINTI[0]], ["TuboFinto1", FINTI[1]]]:
		var g := _gruppo(q[0])
		for c: Vector2i in q[1]:
			var mk := Marker3D.new()
			mk.name = "Punto"
			var cc: Vector2i = DOVE[2] + c
			mk.position = Vector3(cc.x + 0.5, 0, cc.y + 0.5)
			_metti(mk, g)
	_gruppo("Nemici")
	_arredi()
	if errori > 0:
		print("FORGE: %d errori, non salvo" % errori)
		quit()
		return
	var ps := PackedScene.new()
	ps.pack(radice)
	print(OUT, " ", error_string(ResourceSaver.save(ps, OUT)))
	quit()


func _ch(mappa: Array, x: int, y: int) -> String:
	if y < 0 or y >= mappa.size() or x < 0 or x >= (mappa[y] as String).length():
		return "#"
	return (mappa[y] as String)[x]


## gli arredi della forgia (meta k in ARREDI), addossati ai muri dove il passaggio resta largo: si spostano nell editor
func _arredi() -> void:
	var g := _gruppo("ArrediForgia")
	var tubo := {}
	for via: Array in [TUBO] + FINTI:
		for i in range(1, via.size()):
			var a: Vector2i = via[i - 1]
			var b: Vector2i = via[i]
			var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
			for k in n + 1:
				var q: Vector2i = a + (b - a) * k / maxi(n, 1)
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						tubo[q + Vector2i(dx, dy)] = true
	var n_arr := 0
	for i in 3:
		var mappa: Array = [COLATA, PRESSE, DEPOSITO][i]
		var messi: Array = []
		for y in mappa.size():
			for x in (mappa[y] as String).length():
				if _ch(mappa, x, y) != ".":
					continue
				if i == 2 and tubo.has(Vector2i(x, y)):
					continue
				var muri: Array = []
				for dd: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
					if _ch(mappa, x + dd.x, y + dd.y) == "#":
						muri.append(dd)
				if muri.size() != 1:
					continue
				var w: Vector2i = muri[0]
				if _ch(mappa, x - w.x, y - w.y) != "." or _ch(mappa, x - w.x * 2, y - w.y * 2) == "#" or _ch(mappa, x - w.x * 3, y - w.y * 3) == "#":
					continue
				var vicino := false
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						var ch := _ch(mappa, x + dx, y + dy)
						if ch != "." and ch != "#":
							vicino = true
				for q: Vector2i in messi:
					if absi(q.x - x) <= 2 and absi(q.y - y) <= 2:
						vicino = true
				var h := fposmod(sin(float(x + i * 31) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)
				if vicino or h > 0.3:
					continue
				messi.append(Vector2i(x, y))
				var c: Vector2i = DOVE[i] + Vector2i(x, y)
				var kind: String = ARREDI[int(h * 1000.0) % ARREDI.size()]
				var mk := Marker3D.new()
				mk.name = kind.capitalize()
				mk.position = Vector3(c.x + 0.5, 0, c.y + 0.5)
				mk.rotation.y = atan2(float(-w.x), float(-w.y))      # guarda lontano dal muro
				mk.gizmo_extents = 0.5
				mk.set_meta("k", kind)
				_metti(mk, g)
				n_arr += 1
	print("FORGE arredi: ", n_arr)

func _cella(nome: String, c: Vector2i) -> void:
	(griglie[nome] as GridMap).set_cell_item(Vector3i(c.x, 0, c.y), 0)


func _gruppo(nome: String) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	_metti(n, radice)
	return n


func _punto(padre: Node, nome: String, p: Vector3, meta: Dictionary) -> void:
	var mk := Marker3D.new()
	mk.name = nome
	mk.position = p
	mk.gizmo_extents = 0.5
	for k in meta:
		mk.set_meta(k, meta[k])
	_metti(mk, padre)


func _metti(n: Node, padre: Node) -> void:
	padre.add_child(n, true)
	n.owner = radice
