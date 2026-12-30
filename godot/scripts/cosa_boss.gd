class_name CosaBoss
extends Node2D
## LO SCONTRO CON LA COSA (STORIA.md, «L'ospite della vetta»): il cane della vetta, partito per la frattura della
## palude, e' diventato il colosso. Lo si affronta in un luogo suo, l'area "cosa": la conca di palude oltre la frattura.
## Ci si arriva dall'ingresso delle Caverne (portale "d5") quando il cane se n'e' andato e la Cosa non e' ancora vinta;
## il portale a sud della conca riporta nel mondo davanti alle Caverne.
##
## LA CONCA: si cammina dentro l'ellisse (meta "centro" e "raggi") della scena ARENA (scenes/cosa/arena.tscn, si
## cambia nell'editor di Godot: alberi, canne, sassi, fango sono istanze degli oggetti del mondo; la crepa e le luci
## sono nodi). Il suolo e la crepa li disegna disegna_arena() qui sotto.
##
## Il corpo e' la scena res://scenes/cosa/cosa.tscn (scheletro e mosse: si cambiano li', nell'editor o con
## cosa_costruisci.gd) messa nella vista 3D del gioco, grande SCALA volte. La logica resta quella del gioco 2D:
## - il corpo colpibile e' un Enemy invisibile "boss_cosa" (vita e barra del boss); la testa e' un punto debole
##   "camp_part" che passa il danno al corpo moltiplicato. Come il Campanaro: Enemy.col = questo nodo, part_hurt();
## - gli attacchi sono le mosse della scena; le zone colpite si ricavano UNA volta dalle ossa all'istante d'impatto
##   (meta "impatto" delle animazioni) e diventano cerchi d'avviso a terra (Hazard) che scoppiano in quel momento;
## - durante lo scontro la camera del gioco si inclina (almeno 60 gradi), si alza e tiene in quadro tutti e due
##   (W3DSkin.colosso_fuoco).
## Vinta, la frattura della palude e' chiusa: persist["bosses"]["boss_cosa"] e ["boss_ooze"].

const SCENA := "res://scenes/cosa/cosa.tscn"
const ARENA := "res://scenes/cosa/arena.tscn"
const AREA := "cosa"
const DUN := {"n": "OLTRE LA FRATTURA", "rows": [0], "boss": "", "rooms": 1, "mult": 2.0, "bio": 3,
	"amb": Color(0.10, 0.13, 0.12), "mw": 72, "mh": 64}
const SCALA := 2.0                 # la scena e' alta circa 4,5: cosi' e' cinque volte Kilgore
const SVEGLIA := 16.0 * 16.0       # a questa distanza si desta (sta nel nido in fondo alla tana)
const MARGINE := 4.5               # celle fra la Cosa e il bordo della conca
const GIRO := 0.8                  # radianti al secondo
const GIRO_LIBERA := 0.6           # quando cammina sulle zampe: un corpo cosi' grande non ruota sul posto come una torretta
const PASSO_K := 1.5               # la camminata della scena, piu' svelta nello scontro
const ALTO := 3.0                  # quanto si alza la camera durante lo scontro (poco: si sta addosso al colosso)
const CAMERA_GRADI := 38.0         # la camera nella conca: gradi sull'orizzonte (quasi isometrica)
const CAMERA_FOV := 24.0           # obiettivo stretto: le cose lontane non rimpiccioliscono, come in isometria
# la camera nelle tre fasi, sempre alle spalle di Kilgore: la seconda con un angolo diverso (piu' bassa, obiettivo piu' largo, un po' di lato)
const CAMERA_GRADI_FASE := [38.0, 27.0, 38.0]
const CAMERA_FOV_FASE := [24.0, 31.0, 24.0]
const CAMERA_LATO_FASE := [0.0, 2.2, 0.0]      # celle di lato rispetto all'eroe
const CAMERA_LONTANA := 2.0        # quanto piu' lontana della camera dei sotterranei (lo stretto la riavvicina)
## lo scontro in tre fasi (vita sopra 2/3, fra 2/3 e 1/3, sotto 1/3), ognuna con la sua inquadratura; fra una e l'altra
## stacco netto. Le inquadrature girano con l'asse fra la Cosa e Kilgore:
## [giro (gradi; 0 = alle spalle di Kilgore, dalla parte opposta alla Cosa), alzo (gradi), distanza (m), fov, rollio (gradi),
##  perno (0 = la camera gira attorno a Kilgore, 1 = attorno alla Cosa), mira (0 = guarda Kilgore, 1 = la Cosa), altezza della mira (m)]
## I comandi seguono la camera: "su" e' sempre "lontano dalla camera".
const INQUADRATURE := [
	[0.0, 42.0, 11.0, 56.0, 0.0, 0.0, 0.55, 2.2],       # 1 dall alto alle spalle di Kilgore, dritta: si leggono i cerchi a terra e la Cosa resta in quadro
	[0.0, 44.0, 11.0, 56.0, 0.0, 0.0, 0.55, 2.2],       # 2 come la 1, un po piu alta
	[0.0, 42.0, 10.0, 58.0, 0.0, 0.45, 0.6, 2.6],       # 3 alle spalle di Kilgore, alta, tiene in quadro lui, i cerchi a terra e la Cosa
]
## prima e seconda fase: addosso a Kilgore, da dietro una spalla. [lato (m, + destra), altezza dell'occhio, quanto dietro,
## fov, rollio (gradi), mira: quanto verso l'asse del nido (0 = dritto davanti a lui), altezza, distanza davanti]
const SPALLA := [
	[1.35, 0.7, 3.7, 66.0, 9.0, 0.45, 3.1, 9.0],       # 1 rasoterra, dalla spalla destra, storta: il nido incombe
	[-2.7, 1.7, 4.3, 62.0, -6.5, 0.6, 3.1, 8.0],       # 2 dall'altra spalla, piu' alta, storta al contrario: si vede lei
]
## il cielo della conca (shaders/cielo_conca.gdshader): 0 squarcio verde, 1 cielo infettato, 2 luna enorme, 3 la vetta
static var cielo := 1      # 1 il cielo infettato (scelto 16 dic), 2 la luna mangiata di riserva
static var morente := 0.0      # 0..1: il cielo infetto si spegne mentre la Cosa muore (cutscene)
var _braccia: CosaBraccia
var _passi: CosaPassi
var _giro_v := 0.0                 # quanto sta girando adesso (rad/s): parte e si ferma piano, col suo peso
var _morte_scena := false
## la luce per ogni cielo: [alzo luna (gradi), giro, colore, forza, colore riempimento, forza riempimento, cielo alto,
## cielo all'orizzonte]. La luce principale viene da nord, da dietro il nido (controluce); il riempimento da Kilgore.
const LUCI_CIELO := [
	[-30.0, 180.0, Color(0.5, 1.0, 0.58), 1.0, Color(0.32, 0.4, 0.6), 0.28, Color(0.015, 0.03, 0.035), Color(0.06, 0.12, 0.1)],
	[-24.0, 170.0, Color(1.0, 0.35, 0.55), 1.15, Color(0.40, 0.38, 0.52), 0.62, Color(0.03, 0.015, 0.035), Color(0.13, 0.06, 0.1)],
	[-12.0, 155.0, Color(0.85, 0.88, 1.0), 1.3, Color(0.28, 0.32, 0.5), 0.22, Color(0.02, 0.025, 0.05), Color(0.1, 0.12, 0.16)],
]
const FASCIA := 6.0               # celle: quanto Kilgore si sposta di lato davanti al nido (prima e seconda fase)
const CAM_LATO := 0.5              # quanto la camera fissa segue Kilgore di lato (0 ferma, 1 tutto)
const ARRETRA := 14.8              # celle dal nido: nelle prime due fasi non arretra oltre (dietro c'e' la collina, la camera ci entrerebbe)
const NIDO := 9.0                 # celle a nord del centro: il nido fra le radici, dove sta nella prima fase
const AVANTI := 4.0                # celle che avanza quando sfonda le radici (seconda fase)


## quale inquadratura (0, 1, 2) secondo la vita che resta alla Cosa
static func fase_camera() -> int:
	if istanza == null or not is_instance_valid(istanza.body) or istanza.body.max_hp <= 0.0:
		return 0
	var v: float = istanza.body.hp / istanza.body.max_hp
	return 0 if v > 0.66 else (1 if v > 0.33 else 2)
const DRAMMA := 0.0                # chiaroscuro da cutscene sulla Cosa: 0 = spento (la schiariva tutta); luce vera della luna
const LUCE_COSA := 1.9             # la luce che prende: come gli altri personaggi (di piu' sembrava metallo)
const BORDO := Vector3.ZERO      # niente contorno verde: dava riflessi da metallo
const COLORI_PROPRI := 0.04        # quanto dei suoi colori resta sempre visibile anche al buio (disegno.gdshader)
const CONTROLUCE := Vector3(0.9, 3.2, 1.7)     # il filo verde della frattura sul bordo in ombra
const MIASMI := 12                 # veli di vapore verde nella conca
const EMERGE := 2.6                # m al secondo: quando si sveglia sale da sotto le radici
const SEPOLTA := 9.0               # mentre dorme non si vede: tutta sotto
const AFFONDO := [5.0, 3.5, 0.0]   # m sotto terra nelle tre fasi (alta ~9): nascosta, a mezzo busto senza zampe (CosaSepolte), intera
const COLORE := Color(0.55, 0.12, 0.16)
const VITA_K := 2.8                # quanta vita in piu' di quella scritta in enemy.gd
const COLPI_VITA := 430.0          # e mai meno di tanti colpi dell'arma di Kilgore: chi arriva forte non la butta giu' in due minuti
# mossa -> [danno (parte della vita di Kilgore, _danno), peso nella scelta]; misurato con --bilancia=cosa (bilancia_test.gd)
const ATTACCHI := {
	"corona": [0.14, 1.0],
	"morso": [0.16, 1.2],
	"frusta": [0.12, 1.0],
	"impennata": [0.18, 0.8],
	"urlo": [0.09, 0.0],           # lo sceglie a parte: sputa fuori quello che il cane ha assimilato
	"sotto": [0.105, 0.0],          # lo sceglie a parte: le mani nel terreno spuntano sotto Kilgore (_sotto_inizia)
}

static var istanza: CosaBoss = null

var main
var arena := Vector2.ZERO          # px
var raggi := Vector2(18, 13)       # celle
var corpo3: Node3D                 # posizione e direzione nel mondo 3D
var cosa: Node3D                   # la scena
var scheletro: Skeleton3D
var _sepolte: CosaSepolte      # toglie le zampe finche' sta a mezzo busto (prima e seconda fase)
var ap: AnimationPlayer
var carne_mat: ShaderMaterial
var zone := {}                     # mossa -> [[Vector3 nella scena, raggio]]
var body: Enemy
var testa: Enemy
var yaw := 0.0
var n_sotto := 0                   # quante volte le mani da sotto (cosa_test)
var n_tentacoli := 0               # quante frustate di tentacoli (cosa_test)
var _tentacoli: Array = []          # i tentacoli fuori: {n, t, avviso, dir, arrivo, alto, dove} (_muovi_tentacoli)
var _carne_v: ShaderMaterial
var _mani: Array = []              # le mani dal fango e i blocchi in volo (CosaMano)
var n_lanci := 0                   # quante volte ha scagliato pezzi del nido (cosa_test)
var _in_scena := false
var scena_attiva := false           # un passaggio fra le fasi (cosa_passaggio.gd) sta girando
var stato := "dorme"             # dorme, sveglia, lotta, attacco, muore
var mossa := ""
var cd := 2.0
var conto := 0                     # attacchi dall'ultimo urlo
var ultima := ""                   # l'ultima mossa
var fase := 1
var colpi: Array = []              # [secondi che mancano, mossa] per la scossa all'impatto
var t := 0.0
var fine_t := 0.0
var _affondo := SEPOLTA             # quanto sta sotto terra adesso (m): solo mentre dorme e quando si sveglia
var nido := Vector2.ZERO           # px: dove sta nella prima fase, fra le radici
var _vel_pl := Vector2.ZERO        # px al secondo: come si sta muovendo Kilgore (_anticipo)
var _pl_prima := Vector2.INF
var _alterna := false
var _fase_vista := 0           # l'ultima fase dell'emersione: quando cresce si solleva gridando


# ------------------------------------------------------------------ dal gioco
## a ogni fotogramma di gioco (main.gd, accanto a CaneAlleato.step): nella conca la mette, se non e' ancora vinta
static func step(m, _dt: float) -> void:
	if istanza != null and not is_instance_valid(istanza):
		istanza = null
	if istanza != null or m.area != AREA or m.state != "play" or (m.persist["bosses"] as Dictionary).has("boss_cosa"):
		return
	var s := arena_dati()
	var c := CosaBoss.new()
	c.main = m
	c.raggi = s["raggi"]
	c.arena = (s["centro"] as Vector2) * 16.0 + Vector2(8, 8)
	c.position = c.arena + Vector2(0, -NIDO * 16)
	c.nido = c.position
	m.ents.add_child(c)
	istanza = c


## l'ingresso delle Caverne porta nella conca (main.gd, portale "d5")
static func deve_esserci(m) -> bool:
	return CaneAlleato.stato(m) == "andato" and not (m.persist["bosses"] as Dictionary).has("boss_cosa")


# ------------------------------------------------------------------ la conca
static var _dati := {}
static var _ingombro := {}           # _inviluppo: dove passa il corpo nel nido
const VOX := 0.5
const GABBIA_RADICI := 70          # radici del nido (_gabbia)
const GABBIA_COSTOLE := 45         # archi alti davanti al nido (_gabbia)
const MURO := 11.0                 # m: nella prima fase Kilgore non passa le radici del nido (il corpo arriva a 7,5 davanti)
const YAW_NIDO := 0.12              # quanto si gira nel nido (radianti per lato)
const MOSSE_NIDO := ["attesa", "urlo"]       # le mosse della prima fase: braccia dai varchi, urlo, mani da sotto


static func arena_dati() -> Dictionary:
	if not _dati.is_empty():
		return _dati
	_dati = {"centro": Vector2(36, 31), "raggi": Vector2(18, 13), "oggetti": [], "frattura": Transform3D(Basis.IDENTITY, Vector3(37, 0, 8.5)),
		"lunghezza": 16.0, "luci": []}
	if not ResourceLoader.exists(ARENA):
		return _dati
	var root := (load(ARENA) as PackedScene).instantiate() as Node3D
	_dati["centro"] = root.get_meta("centro", _dati["centro"])
	_dati["raggi"] = root.get_meta("raggi", _dati["raggi"])
	var fr := root.get_node_or_null("Frattura") as Node3D
	if fr != null:
		_dati["frattura"] = fr.transform
		_dati["lunghezza"] = float(fr.get_meta("lunghezza", 16.0))
	var luci := root.get_node_or_null("Luci")
	if luci != null:
		for l in luci.get_children():
			if l is Node3D and l.has_meta("colore"):
				_dati["luci"].append([Vector2((l as Node3D).position.x, (l as Node3D).position.z), l.get_meta("colore"), float(l.get_meta("forza", 2.0))])
	var og := root.get_node_or_null("Oggetti")
	if og != null:
		for o in og.get_children():
			if o is Node3D and (o as Node3D).visible and o.scene_file_path != "":
				_dati["oggetti"].append([o.scene_file_path, (o as Node3D).transform])
	root.free()
	return _dati


static func dentro(c: Vector2, centro: Vector2, r: Vector2) -> bool:
	var q := (c - centro) / r
	var bordo := 1.0 + 0.05 * sin(atan2(q.y, q.x) * 5.0) + 0.03 * sin(atan2(q.y, q.x) * 11.0 + 1.3)
	return q.length() <= bordo


## il reticolo della conca (main.build_area): una stanza sola, l'ellisse, e il portale a sud per tornare
static func genera(m) -> void:
	_dati = {}
	var s := arena_dati()
	var cen: Vector2 = s["centro"]
	var r: Vector2 = s["raggi"]
	m.dun = DUN
	# notte nella tana: buio vero, niente nebbia, luna debole con ombre lunghe, la luce calda attorno a Kilgore e il verde
	# della frattura che pulsa (W3DSkin._L e la conca in W3DSkin._process_inner)
	m.area_look = {"luce_ambiente": 0.012, "colore_ambiente": Color(0.22, 0.27, 0.36), "esposizione": 1.15, "fog_densita": 0.0, "fog_colore": Color(0, 0, 0),
		"sole_energia": 0.4, "luce_eroe": 1.1, "colore_eroe": Color(1.0, 0.78, 0.52)}
	m.area_arredi_on = false
	m.area_arredi = []
	m.carved.clear()
	Game.MW = int(DUN["mw"])
	Game.MH = int(DUN["mh"])
	var n := Game.MW * Game.MH
	m.grid.resize(n)
	m.grid.fill(0)
	m.room_of.resize(n)
	m.room_of.fill(-1)
	m.biome.resize(n)
	m.biome.fill(int(DUN["bio"]))
	m.rooms.clear()
	m.themes.clear()
	m.rooms.append(Rect2i(int(cen.x - r.x) - 1, int(cen.y - r.y) - 1, int(r.x * 2.0) + 3, int(r.y * 2.0) + 3))
	m.themes.append(0)
	for y in range(2, Game.MH - 2):
		for x in range(2, Game.MW - 2):
			if dentro(Vector2(x, y), cen, r):
				m.grid[m.idx(Vector2i(x, y))] = 1
				m.room_of[m.idx(Vector2i(x, y))] = 0
	m.boss_kind = ""
	m.exit_cell = Vector2i(int(cen.x), int(cen.y + r.y) - 2)
	var p: Prop = m.add_prop("portal", m.exit_cell)
	if p != null:
		p.dest = "world"


## il suolo, gli oggetti e la crepa della conca (W3DSkin._rebuild_static, al posto di muri e pavimenti)
static func disegna_arena(skin: W3DSkin, fb: W3DBuilder, ob: W3DBuilder) -> void:
	var s := arena_dati()
	var cen: Vector2 = s["centro"]
	var r: Vector2 = s["raggi"]
	var fango := Color(0.065, 0.058, 0.045)
	var bagnato := Color(0.03, 0.036, 0.03)
	var fuori := Color(0.02, 0.02, 0.018)
	# il suolo per vertici: il colore sfuma da un punto all'altro, niente celle ne' trame di muratura
	var nuova: bool = skin.fwd and int(skin.gm.settings.get("materia", 0)) == 1
	fb.mat = W3DBuilder.M_ROCK if nuova else W3DBuilder.M_PLAIN
	if nuova:      # il fango deve reggere la trama e la luce radente: piu' chiaro, stessa tinta
		fango = Color(0.120, 0.104, 0.086)
		bagnato = Color(0.062, 0.064, 0.062)
	var rumore := FastNoiseLite.new()
	rumore.seed = 31
	rumore.frequency = 0.06
	rumore.fractal_octaves = 3
	var col_a := func(x: float, y: float) -> Color:
		var q := (Vector2(x, y) - cen) / r
		var nz := 0.5 + 0.5 * rumore.get_noise_2d(x, y)
		var nz2 := 0.5 + 0.5 * rumore.get_noise_2d(x * 3.1 + 100.0, y * 3.1)
		var c := fango.lerp(bagnato, smoothstep(0.45, 0.7, nz))
		c = c * (0.9 + nz2 * 0.2)
		return c.lerp(fuori, smoothstep(0.92, 1.2, q.length()))
	for y in range(-24, Game.MH + 24):
		for x in range(-24, Game.MW + 24):
			var c00: Color = col_a.call(float(x), float(y))
			var c10: Color = col_a.call(float(x + 1), float(y))
			var c11: Color = col_a.call(float(x + 1), float(y + 1))
			var c01: Color = col_a.call(float(x), float(y + 1))
			fb.tri3(Vector3(x, 0, y), Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1), c00, c10, c11)
			fb.tri3(Vector3(x, 0, y), Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1), c00, c11, c01)
	# niente alberi e cespugli della scena (con la camera bassa coprivano lo scontro): la tana di radici della cutscene
	_nuova = skin.fwd and int(skin.gm.settings.get("materia", 0)) == 1
	var ing := _inviluppo(skin)
	var nido3 := Vector3(cen.x + 0.5, 0, cen.y + 0.5 - NIDO)
	_radici(ob, cen, r, ing, nido3)
	# la crepa: un solco nero a zig zag con la luce verde in fondo, e schegge di roccia sollevate ai lati
	var ft: Transform3D = s["frattura"]
	var lung := float(s["lunghezza"])
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var prev := Vector3(-lung * 0.5, 0, 0)
	var k := 0
	while prev.x < lung * 0.5:
		var nxt := Vector3(prev.x + rn.randf_range(0.8, 1.6), 0, rn.randf_range(-0.7, 0.7))
		var mid := (prev + nxt) * 0.5
		var dir := nxt - prev
		var b := Basis(Vector3.UP, -atan2(dir.z, dir.x))
		var w := 0.35 + 0.6 * sin(PI * clampf((mid.x + lung * 0.5) / lung, 0.0, 1.0))
		ob.box(ft * Transform3D(b, mid + Vector3(0, 0.02, 0)), Vector3(dir.length() + 0.1, 0.04, w + 0.5), Color(0.03, 0.03, 0.035), 0.05, 8)
		ob.box(ft * Transform3D(b, mid + Vector3(0, 0.05, 0)), Vector3(dir.length() + 0.05, 0.03, w * 0.30), Color(0.20, 0.035, 0.055, 0.8), 0.0, 8)      # appena accesa: di piu' era una riga bianca
		for lato in [-1.0, 1.0]:
			if rn.randf() < 0.7:
				var sp := mid + Vector3(rn.randf_range(-0.3, 0.3), 0, lato * (w * 0.5 + 0.35))
				var alto := rn.randf_range(0.5, 1.8) * (0.6 + w)
				ob.shard(ft * sp, ft * (sp + Vector3(rn.randf_range(-0.3, 0.3), alto, lato * 0.4)), 0.45, 0.08, Color(0.13, 0.13, 0.12))
		prev = nxt
		k += 1
	for l: Array in s["luci"]:
		skin.room_lamps.append([l[0], l[1]])
	# i miasmi: veli verdi bassi e sottili sul fango, piu' fitti verso la frattura (shaders/miasma.gdshader)
	var sh := load("res://shaders/miasma.gdshader")
	var rm := RandomNumberGenerator.new()
	rm.seed = 404
	for i in MIASMI:
		var a := rm.randf() * TAU
		var f := rm.randf_range(0.0, 1.05)
		var at := cen + Vector2(cos(a) * r.x, sin(a) * r.y) * f
		if i < 3:
			at = Vector2(ft.origin.x, ft.origin.z) + Vector2(rm.randf_range(-6, 6), rm.randf_range(-1, 3))
		var pm := PlaneMesh.new()
		pm.size = Vector2(rm.randf_range(7, 13), rm.randf_range(4, 8))
		var mm := ShaderMaterial.new()
		mm.shader = sh
		mm.set_shader_parameter("seme", float(i) * 1.37)
		mm.set_shader_parameter("forza", rm.randf_range(0.03, 0.06) * (1.4 if i < 3 else 1.0))
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(at.x, rm.randf_range(0.25, 0.9), at.y)
		mi.rotation.y = rm.randf() * TAU
		skin.static_root.add_child(mi)
	# il nido: un groviglio di radici davanti e sopra la Cosa nella prima fase (nella seconda le sfonda: _sfonda)
	var gb := W3DBuilder.new()
	gb.sat = ob.sat
	gb.con = ob.con
	var mb := W3DBuilder.new()
	mb.sat = ob.sat
	mb.con = ob.con
	_gabbia(gb, nido3, ing, mb)
	_buca(mb, nido3 + Vector3(0, 0, AVANTI))      # da dove esce a meta' nella seconda fase
	_sagome(ob, cen, r)
	var gm := MeshInstance3D.new()
	gm.name = "Gabbia"
	gm.mesh = gb.mesh()
	gm.material_override = skin.mat
	skin.static_root.add_child(gm)
	var mm3 := MeshInstance3D.new()      # i monconi: si vedono quando la Cosa ha sfondato (_sfonda)
	mm3.name = "Monconi"
	mm3.mesh = mb.mesh()
	mm3.material_override = skin.mat
	mm3.visible = false
	skin.static_root.add_child(mm3)
	if bool((skin.gm.persist.get("bosses", {}) as Dictionary).get("boss_cosa", false)):      # gia vinta: il muro resta sfondato
		gm.visible = false
		mm3.visible = true
	# la luce rosa del cielo infetto sulla frattura, con le ombre: pulsa e a tratti lampeggia (W3DSkin._luce_frattura)
	var verde := OmniLight3D.new()
	verde.name = "LuceFrattura"
	verde.light_color = Color(1.0, 0.32, 0.55)
	verde.omni_range = 16.0
	verde.light_energy = 0.6
	verde.shadow_enabled = true
	verde.position = ft.origin + Vector3(0, 1.0, 0)
	skin.static_root.add_child(verde)


## dove passa il corpo nella prima fase: la carne vera (vertici pelle per pelle) in tutte le mosse del nido, girata
## quanto puo' girarsi li' (YAW_NIDO). Celle da VOX m attorno al nido; le radici non ci entrano (_tubo_libero).
static func _inviluppo(skin: W3DSkin) -> Dictionary:
	if not _ingombro.is_empty():
		return _ingombro
	var t0 := Time.get_ticks_msec()
	var c := (load(SCENA) as PackedScene).instantiate() as Node3D
	c.scale = Vector3.ONE * SCALA
	var tieni := Node3D.new()
	tieni.add_child(c)
	skin.vp.add_child(tieni)
	var sk := c.find_child("Scheletro", true, false) as Skeleton3D
	var mo := c.find_child("Mosse", true, false) as AnimationPlayer
	var carne := c.find_child("Carne", true, false) as MeshInstance3D
	var locali := {}
	if sk != null and mo != null and carne != null and carne.mesh != null:
		var pelle: Skin = carne.skin
		var vv := PackedVector3Array()
		var bb := PackedInt32Array()
		var ww := PackedFloat32Array()
		for s in carne.mesh.get_surface_count():
			var ar := carne.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bo = ar[Mesh.ARRAY_BONES]
			var we = ar[Mesh.ARRAY_WEIGHTS]
			if bo == null or we == null or v.is_empty():
				continue
			var per := int(bo.size() / v.size())
			var salto := 3 * maxi(1, int(round(v.size() / 42000.0))) + (1 if v.size() > 50000 else 0)
			for i in range(0, v.size(), salto):      # un vertice su tre (o quattro) basta: le celle sono larghe mezzo metro
				vv.append(v[i])
				for k in 4:
					bb.append(int(bo[i * per + k]) if k < per else 0)
					ww.append(float(we[i * per + k]) if k < per else 0.0)
		var nb := pelle.get_bind_count() if pelle != null else sk.get_bone_count()
		var base := tieni.global_transform.affine_inverse() * sk.global_transform
		for nome: String in MOSSE_NIDO:
			if not mo.has_animation(nome):
				continue
			var an := mo.get_animation(nome)
			mo.play(nome)
			var passi := maxi(int(an.length * 8.0), 2)
			for q in passi + 1:
				mo.seek(an.length * float(q) / float(passi), true)
				var mt: Array = []
				for bi in nb:
					if pelle != null:
						var osso := pelle.get_bind_bone(bi)
						mt.append(base * sk.get_bone_global_pose(osso) * pelle.get_bind_pose(bi))
					else:
						mt.append(base * sk.get_bone_global_pose(bi) * sk.get_bone_global_rest(bi).affine_inverse())
				for i in vv.size():
					var p := Vector3.ZERO
					for k in 4:
						var w := ww[i * 4 + k]
						if w > 0.0:
							p += (mt[bb[i * 4 + k]] as Transform3D) * vv[i] * w
					locali[Vector3i((p / VOX).floor())] = true
	tieni.queue_free()
	# girata: tutte le direzioni in cui puo' guardare dal nido, e mezzo metro di margine attorno
	var ingombro := {}
	var giri := maxi(int(ceil(YAW_NIDO * 2.0 / 0.05)), 1)
	for gi in giri + 1:
		var g := -YAW_NIDO + YAW_NIDO * 2.0 * float(gi) / float(giri)
		for cel: Vector3i in locali:
			var p := ((Vector3(cel) + Vector3(0.5, 0.5, 0.5)) * VOX).rotated(Vector3.UP, g)
			var b := Vector3i((p / VOX).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						ingombro[b + Vector3i(dx, dy, dz)] = true
	_ingombro = ingombro
	print("COSA ingombro: %d celle in %d ms" % [ingombro.size(), Time.get_ticks_msec() - t0])
	return ingombro


## una radice che non entra nel corpo: dove lo tocca e' spezzata (la Cosa ci e' passata attraverso), e i pezzi
## restano attaccati a terra o in alto, con la scheggia sul taglio
## fango smosso: nella grafica nuova tinta e trama del suolo della conca, e la zolla grande e' fatta di pezzi piccoli
static func _zolla(b: W3DBuilder, p: Vector3, r: Vector3, col: Color, rng: RandomNumberGenerator) -> void:
	if not _nuova:
		b.palla(p, r, col, 6, 3)
		return
	var prima := b.mat
	b.mat = W3DBuilder.M_ROCK
	var c := Color(col.r * 2.1, col.g * 2.0, col.b * 2.1)
	b.palla(p, r, c, 9, 5, 0.09)
	if rng != null:
		var q := RandomNumberGenerator.new()      # suo: non sposta la disposizione di sempre
		q.seed = hash(p)
		for i in 3:
			var a := q.randf() * TAU
			b.palla(p + Vector3(cos(a) * r.x, 0.0, sin(a) * r.z) * 0.85, r * q.randf_range(0.25, 0.42), c * q.randf_range(0.85, 1.1), 7, 4, 0.12)
	b.mat = prima


static var _nuova := false      # grafica nuova: radici a costole, storte, con la vena del legno


## una radice o un tronco: nella grafica nuova la curva si infittisce, si storce e prende le costole di NaturaNuova.fusto
static func _legno(b: W3DBuilder, pts: Array, rr: Array, sides: int, col: Color, wob: float) -> void:
	if not _nuova or pts.size() < 2:
		b.tubo(pts, rr, sides, col, wob)
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(pts[0])
	var passi := 1 if pts.size() > 12 else 3
	var p2: Array = []
	var r2: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var z: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for s in passi:
			var f := float(s) / passi
			var g := lerpf(float(rr[i]), float(rr[i + 1]), f)
			var storto := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * g * (0.22 if i > 0 or s > 0 else 0.0)
			p2.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], a, z, f) + storto)
			r2.append(g * r.randf_range(0.88, 1.16))
	p2.append(pts[-1])
	r2.append(float(rr[-1]))
	var prima := b.mat
	b.mat = W3DBuilder.M_WOOD
	var c := Color(col.r * 1.9, col.g * 1.8, col.b * 1.8)
	NaturaNuova.fusto(b, r, p2, r2, c, 9 if float(rr[0]) > 0.35 else 6)
	b.tubo([(p2[-2] as Vector3).lerp(p2[-1], 0.6), p2[-1]], [float(r2[-1]) * 0.9, float(r2[-1]) * 0.8], 6, c, wob)      # il taglio, chiuso
	b.mat = prima


static func _tubo_libero(b: W3DBuilder, ing: Dictionary, nido: Vector3, pts: Array, rr: Array, sides: int, col: Color, wob := 0.18) -> void:
	var fitti: Array = []
	var rf: Array = []
	for i in pts.size() - 1:
		for s in 3:
			var f := float(s) / 3.0
			fitti.append((pts[i] as Vector3).lerp(pts[i + 1], f))
			rf.append(lerpf(float(rr[i]), float(rr[i + 1]), f))
	fitti.append(pts[-1])
	rf.append(rr[-1])
	var pezzo: Array = []
	var rp: Array = []
	for i in fitti.size():
		var p: Vector3 = fitti[i]
		if _tocca(ing, p - nido, float(rf[i])):
			_pezzo_radice(b, pezzo, rp, sides, col, wob, true)
			pezzo = []
			rp = []
		else:
			pezzo.append(p)
			rp.append(rf[i])
	_pezzo_radice(b, pezzo, rp, sides, col, wob, false)


static func _pezzo_radice(b: W3DBuilder, pezzo: Array, rp: Array, sides: int, col: Color, wob: float, rotto: bool) -> void:
	if pezzo.size() < 3:
		return
	_legno(b, pezzo, rp, sides, col, wob)
	if rotto:      # sul taglio: schegge chiare di legno vivo
		var fine: Vector3 = pezzo[-1]
		var dir: Vector3 = (fine - (pezzo[-2] as Vector3)).normalized()
		b.shard(fine, fine + dir * 0.5 + Vector3(0, 0.1, 0), float(rp[-1]) * 0.8, 0.04, Color(0.24, 0.19, 0.13))


static func _tocca(ing: Dictionary, p: Vector3, r: float) -> bool:
	var c := Vector3i((p / VOX).floor())
	var n := int(ceil(maxf(r - VOX, 0.0) / VOX))
	for dx in range(-n, n + 1):
		for dy in range(-n, n + 1):
			for dz in range(-n, n + 1):
				if ing.has(c + Vector3i(dx, dy, dz)):
					return true
	return false


## il groviglio del nido: radici ad arco che passano davanti alla Cosa da un lato all'altro, a varie altezze, e altre
## che scendono dall'alto; fra l'una e l'altra si vedono pezzi del corpo
static func _gabbia(b: W3DBuilder, n: Vector3, ing: Dictionary, mo: W3DBuilder = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var legno := Color(0.07, 0.054, 0.04)
	# tante radici provate, tenute solo quelle che restano intere fuori dal corpo in ogni mossa del nido: il groviglio
	# si stringe da solo attorno a dove passano braccia, testa e tentacoli, e li' restano i varchi
	var prese := 0
	for i in 2500:
		if prese >= GABBIA_RADICI:
			break
		# attorno al nido, davanti e ai fianchi, fra il corpo (7,5 m) e il limite di Kilgore (MURO): archi di traverso
		var th := rng.randf_range(-1.9, 1.9)
		var dir := Vector3(sin(th), 0, cos(th))
		var tan := Vector3(cos(th), 0, -sin(th))
		var cc := n + dir * rng.randf_range(7.6, MURO - 0.6)
		var lato := rng.randf_range(1.8, 5.0)
		var da := cc - tan * lato + dir * rng.randf_range(-0.8, 0.8)
		var a := cc + tan * lato * rng.randf_range(0.6, 1.4) + dir * rng.randf_range(-0.8, 0.8)
		var alto := rng.randf_range(0.6, 6.5) * (1.0 if rng.randf() < 0.6 else 0.45)
		var avanti := rng.randf_range(-0.6, 0.9)
		var pts: Array = []
		var rr: Array = []
		var g := rng.randf_range(0.22, 0.6)
		for q in 8:
			var f := float(q) / 7.0
			var p := da.lerp(a, f)
			p += dir * (avanti * sin(f * PI) + rng.randf_range(-0.3, 0.3))
			p.y = alto * sin(f * PI) + rng.randf_range(-0.25, 0.25)
			pts.append(p)
			rr.append(g * (1.0 - 0.45 * sin(f * PI)))
		_interra(b, pts, rr)
		if _radice_fuori(ing, n, pts, rr):
			_legno(b, pts, rr, 7, legno.lightened(rng.randf_range(0.0, 0.05)), 0.18)
			_moncone(mo, pts, rr, rng)
			_moncone(mo, _rovescia(pts), _rovescia(rr), rng)
			prese += 1
	# le costole: archi stretti e alti davanti, piegati verso di lei, che chiudono la vista del corpo dal basso; da
	# sopra e dai varchi spuntano solo braccia, tentacoli e pezzi
	var costole := 0
	for i in 3000:
		if costole >= GABBIA_COSTOLE:
			break
		var th := rng.randf_range(-1.15, 1.15)
		var dir := Vector3(sin(th), 0, cos(th))
		var tan := Vector3(cos(th), 0, -sin(th))
		var cc := n + dir * rng.randf_range(7.8, MURO - 0.5)
		var w := rng.randf_range(0.5, 1.8)
		var h := rng.randf_range(4.0, 8.0)
		var pende := rng.randf_range(0.5, 2.8)      # quanto la cima si piega verso il nido
		var piede1 := cc - tan * w
		var piede2 := cc + tan * w * rng.randf_range(0.6, 1.5)
		var cima := cc - dir * pende + Vector3(0, h, 0) + tan * rng.randf_range(-0.6, 0.6)
		var pts: Array = []
		var rr: Array = []
		var g := rng.randf_range(0.3, 0.7)
		for q in 9:
			var f := float(q) / 8.0
			var su := sin(f * PI)
			var base: Vector3 = piede1.lerp(piede2, f)
			var p := base.lerp(cima, pow(su, 0.7))
			p += Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			pts.append(p)
			rr.append(g * (1.0 - 0.6 * su))
		_interra(b, pts, rr)
		if _radice_fuori(ing, n, pts, rr):
			_legno(b, pts, rr, 7, legno.lightened(rng.randf_range(0.0, 0.05)), 0.18)
			_moncone(mo, pts, rr, rng)
			_moncone(mo, _rovescia(pts), _rovescia(rr), rng)
			costole += 1
	print("COSA nido: %d radici, %d costole" % [prese, costole])


## i due piedi di una radice finiscono sotto il fango, con una zolla attorno: niente aria sotto il muro
static func _interra(b: W3DBuilder, pts: Array, rr: Array) -> void:
	for i in [0, pts.size() - 1]:
		var p: Vector3 = pts[i]
		pts[i] = Vector3(p.x, -0.6, p.z)
		var g: float = clampf(float(rr[i]) * 1.4, 0.3, 0.8)      # piccole e basse: la camera passa li' accanto
		_zolla(b, Vector3(p.x, 0.0, p.z), Vector3(g, g * 0.35, g), Color(0.05, 0.045, 0.034), null)


static func _rovescia(a: Array) -> Array:
	var r := a.duplicate()
	r.reverse()
	return r


## quello che resta di una radice del nido quando la Cosa la sfonda: il piede fino a poco sopra terra, col taglio a schegge
static func _moncone(mo: W3DBuilder, pts: Array, rr: Array, rng: RandomNumberGenerator) -> void:
	if mo == null:
		return
	var tronco: Array = [pts[0]]
	var raggi: Array = [rr[0]]
	var alto := rng.randf_range(0.6, 1.8)
	for i in range(1, pts.size()):
		var p: Vector3 = pts[i]
		if p.y > alto:
			var q: Vector3 = (pts[i - 1] as Vector3).lerp(p, clampf((alto - (pts[i - 1] as Vector3).y) / maxf(p.y - (pts[i - 1] as Vector3).y, 0.01), 0.0, 1.0))
			tronco.append(q)
			raggi.append(rr[i])
			break
		tronco.append(p)
		raggi.append(rr[i])
	if tronco.size() < 2:
		return
	_legno(mo, tronco, raggi, 7, Color(0.07, 0.054, 0.04), 0.18)
	var fine: Vector3 = tronco[-1]
	var dir: Vector3 = (fine - (tronco[-2] as Vector3)).normalized()
	for k in (1 if rng.randf() < 0.6 else 2):      # poche schegge, scure: tante sembravano una fila di spine
		var off := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		mo.shard(fine + off - dir * 0.1, fine + off + dir * rng.randf_range(0.25, 0.5), float(raggi[-1]) * 0.5, 0.02, Color(0.13, 0.09, 0.05))


## la buca da cui esce a meta' nella seconda fase: un solco dal nido fin dove arriva, orlato di zolle di fango
## rivoltate e radici strappate che puntano in fuori (nasconde dove il corpo entra nel terreno). Nei Monconi: si vede
## da quando sfonda.
static func _buca(b: W3DBuilder, arrivo: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var c := arrivo - Vector3(0, 0, AVANTI * 0.5)
	var rx := 6.2
	var rz := 6.2 + AVANTI * 0.5
	for i in 34:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 34.0
		var k := rng.randf_range(0.92, 1.12)
		var p := c + Vector3(cos(a) * rx * k, 0.0, sin(a) * rz * k)
		var col := Color(0.05, 0.045, 0.034).lerp(Color(0.03, 0.04, 0.03), rng.randf())
		_zolla(b, p + Vector3(0, rng.randf_range(0.1, 0.35), 0), Vector3(rng.randf_range(0.9, 2.0), rng.randf_range(0.45, 1.1), rng.randf_range(0.9, 1.8)), col, rng)
	for i in 12:       # radici strappate che puntano in fuori dall'orlo
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a) * rx * 0.95, 0.3, sin(a) * rz * 0.95)
		var fuori := Vector3(cos(a), 0, sin(a))
		var cima := p + fuori * rng.randf_range(0.8, 1.6) + Vector3(0, rng.randf_range(0.5, 1.2), 0)      # basse: non coprono il corpo
		_legno(b, [p, p.lerp(cima, 0.5) + Vector3(0, 0.2, 0), cima], [0.32, 0.22, 0.1], 6, Color(0.07, 0.054, 0.04), 0.18)
	for i in 8:       # zolle spaccate, di taglio
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a) * rx * 1.05, 0, sin(a) * rz * 1.05)
		b.shard(p, p + Vector3(cos(a) * 0.6, rng.randf_range(0.9, 1.6), sin(a) * 0.6), rng.randf_range(0.7, 1.2), 0.15, Color(0.06, 0.05, 0.038))


## attorno alla conca: alberi morti alti e spogli e speroni di roccia, scuri contro il cielo (W3DSkin._cielo_conca)
static func _sagome(b: W3DBuilder, cen: Vector2, r: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var scuro := Color(0.028, 0.03, 0.034)
	for i in 38:
		var a := TAU * (float(i) + rng.randf_range(-0.4, 0.4)) / 38.0
		var k := rng.randf_range(1.45, 2.1)
		var p := Vector3(cen.x + cos(a) * r.x * k, -0.3, cen.y + sin(a) * r.y * k)
		var h := rng.randf_range(9.0, 17.0)
		var piega := Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
		var cima := p + Vector3(0, h, 0) + piega
		var g := rng.randf_range(0.45, 0.85)
		_legno(b, [p, p.lerp(cima, 0.4) + piega * 0.2, p.lerp(cima, 0.75) + piega * 0.5, cima], [g, g * 0.75, g * 0.45, g * 0.15], 6, scuro, 0.15)
		for q in rng.randi_range(3, 5):      # rami spogli, storti verso l'alto
			var f := rng.randf_range(0.45, 0.9)
			var da := p.lerp(cima, f)
			var ar := rng.randf() * TAU
			var fuori := Vector3(cos(ar), 0, sin(ar))
			var lr := rng.randf_range(2.0, 5.0) * (1.2 - f * 0.6)
			var a2 := da + fuori * lr + Vector3(0, lr * rng.randf_range(0.5, 1.1), 0)
			_legno(b, [da, da.lerp(a2, 0.5) + Vector3(0, -0.3, 0), a2], [g * 0.35, g * 0.22, g * 0.06], 5, scuro, 0.15)
			var a3 := a2 + fuori.rotated(Vector3.UP, rng.randf_range(-0.9, 0.9)) * lr * 0.5 + Vector3(0, lr * 0.4, 0)
			b.tubo([a2, a3], [g * 0.08, g * 0.03], 4, scuro, 0.1)
	for i in 14:       # speroni di roccia piu' lontano
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 14.0
		var k := rng.randf_range(2.2, 2.7)
		var p := Vector3(cen.x + cos(a) * r.x * k, -0.5, cen.y + sin(a) * r.y * k)
		b.shard(p, p + Vector3(rng.randf_range(-2, 2), rng.randf_range(6.0, 14.0), rng.randf_range(-2, 2)), rng.randf_range(4.0, 8.0), 0.6, Color(0.035, 0.037, 0.042))


## la radice intera resta fuori dal corpo (punti fitti lungo la curva)
static func _radice_fuori(ing: Dictionary, nido: Vector3, pts: Array, rr: Array) -> bool:
	for i in pts.size() - 1:
		for s in 3:
			var f := float(s) / 3.0
			if _tocca(ing, (pts[i] as Vector3).lerp(pts[i + 1], f) - nido, lerpf(float(rr[i]), float(rr[i + 1]), f)):
				return false
	return not _tocca(ing, (pts[-1] as Vector3) - nido, float(rr[-1]))


## la tana: radici ad arco tutto attorno all'ellisse (verso la camera, cioe' a sud, basse; a nord alte e curve sopra la
## conca), monconi spezzati, i corpi presi dal cane impigliati fra le radici. Come in scenes/cosa/cutscene.tscn.
static func _radici(b: W3DBuilder, cen: Vector2, r: Vector2, ing: Dictionary, nido: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var legno := Color(0.075, 0.058, 0.042)
	var n := 76
	for i in n:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(n)
		var basse := sin(a) > 0.15      # +z e' il sud, da dove guardano le camere dello scontro
		var R := rng.randf_range(1.02, 1.18)
		var h := rng.randf_range(0.8, 1.8) if basse else rng.randf_range(4.0, 8.5)
		var dentro := rng.randf_range(0.7, 0.85) if not basse else 0.93
		var a2 := a + rng.randf_range(-0.25, 0.25)
		var pts: Array = []
		var rr: Array = []
		var g := rng.randf_range(0.4, 0.95)
		for q in 7:
			var f := float(q) / 6.0
			var aa := lerpf(a, a2, f)
			var k := R * lerpf(1.0, dentro, sin(f * PI) * 0.9 + f * 0.1)
			var y := h * sin(f * PI) + rng.randf_range(-0.3, 0.3)
			pts.append(Vector3(cen.x + cos(aa) * r.x * k + rng.randf_range(-0.3, 0.3), maxf(y, 0.0), cen.y + sin(aa) * r.y * k + rng.randf_range(-0.3, 0.3)))
			rr.append(g * lerpf(1.3, 0.5, f))
		_tubo_libero(b, ing, nido, pts, rr, 7, legno.lightened(rng.randf_range(0.0, 0.06)))
	for i in 10:       # monconi spezzati lungo il bordo
		var a := rng.randf() * TAU
		var p := Vector3(cen.x + cos(a) * r.x * 0.9, 0, cen.y + sin(a) * r.y * 0.9)
		var top := p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.8, 2.2) * (0.5 if sin(a) > 0.15 else 1.0), rng.randf_range(-0.6, 0.6))
		b.tubo([p, top], [0.45, 0.3], 6, legno)
		b.shard(top, top + Vector3(0.1, 0.6, 0.05), 0.25, 0.04, Color(0.3, 0.24, 0.17))
	for i in 7:       # i corpi presi dal cane, a nord fra le radici alte
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var p := Vector3(cen.x + cos(a) * r.x * 1.02, rng.randf_range(0.5, 2.2), cen.y + sin(a) * r.y * 1.02)
		b.palla(p, Vector3(0.55, 0.4, 0.45), Color(0.45, 0.41, 0.36))
		b.tubo([p, p + Vector3(rng.randf_range(-0.8, 0.8), 0.5, 0.6)], [0.13, 0.08], 5, Color(0.43, 0.4, 0.34))


# ------------------------------------------------------------------ nascita
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # anche col mondo messo da parte: deve nascondere il corpo 3D
	body = main.spawn_enemy("boss_cosa", position, 1.0, false, Color.WHITE)
	body.col = self
	body.hp = maxf(body.hp * VITA_K, main.player.dmg() * COLPI_VITA)
	body.max_hp = body.hp
	body.spr.visible = false
	testa = main.spawn_enemy("camp_part", position, 1.0, false, Color.WHITE)
	testa.col = self
	testa.radius = 16.0
	testa.spr.visible = false
	testa.is_boss = true
	yaw = atan2(main.player.position.x - position.x, main.player.position.y - position.y)
	_crea_3d()


func _crea_3d() -> void:
	var skin := main.skin as W3DSkin
	if skin == null or corpo3 != null:
		return
	corpo3 = Node3D.new()
	cosa = (load(SCENA) as PackedScene).instantiate()
	cosa.scale = Vector3.ONE * SCALA
	corpo3.add_child(cosa)
	skin.vp.add_child(corpo3)
	scheletro = cosa.find_child("Scheletro", true, false) as Skeleton3D
	if scheletro != null:      # a mezzo busto nel fango finche' non esce tutta
		_sepolte = CosaSepolte.new()
		scheletro.add_child(_sepolte)
		_braccia = CosaBraccia.new()      # le braccia sulla schiena si torcono e scattano, mai ferme
		scheletro.add_child(_braccia)
		_passi = CosaPassi.new()      # le zampe a terra non scivolano (per ultimo)
		_passi.sepolte = _sepolte
		_braccia.passi = _passi
		scheletro.add_child(_passi)
		CosaBoss.morente = 0.0
	ap = cosa.find_child("Mosse", true, false) as AnimationPlayer
	var carne := cosa.find_child("Carne", true, false) as MeshInstance3D
	if carne != null and not (carne.material_override is ShaderMaterial):
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/disegno.gdshader")
		mt.set_shader_parameter("colori_vertici", true)
		mt.set_shader_parameter("boil", 0.0)
		carne.material_override = mt
	skin._disegno_luce(cosa)
	if carne != null:
		carne_mat = carne.material_override as ShaderMaterial
		carne_mat.set_shader_parameter("luce_k", LUCE_COSA)
		carne_mat.set_shader_parameter("trama", 1.0)      # vene e chiazze dipinte a pixel (disegno.gdshader)
		carne_mat.set_shader_parameter("trama_viva", 1.0)      # fibre, vene, pelo e osso secondo la materia (cosa_carne.gd)
		carne_mat.set_shader_parameter("bordo_luce", BORDO)      # la sagoma si legge anche nel buio
		carne_mat.set_shader_parameter("colori_propri", COLORI_PROPRI)      # i suoi colori, non quelli della luce
		carne_mat.set_shader_parameter("dramma", DRAMMA)      # vedo/non vedo: un lato alla luna, il resto al buio
	_misura_zone()
	CosaMano.prepara()
	ap.play("attesa")
	_metti()


## le zone colpite da ogni mossa: dove sono le ossa che colpiscono quando arriva il colpo
func _misura_zone() -> void:
	zone.clear()
	for nome: String in ATTACCHI:
		if not ap.has_animation(nome):
			continue
		var an := ap.get_animation(nome)
		ap.play(nome)
		ap.seek(float(an.get_meta("impatto", an.length * 0.5)), true)
		var z: Array = []
		match nome:
			"corona":
				for i in 6:
					_zona(z, _osso("mano_%d" % i), 0.75)
			"morso":
				var mj := _osso("mandibola")
				var dir := mj - _osso("collo2")
				dir.y = 0.0
				_zona(z, mj + dir.normalized() * 0.7, 1.0)
				_zona(z, mj, 0.8)
			"frusta":
				for k in 14:
					var a := _osso("tent_%d_1" % k)
					var b := _osso("tent_%d_2" % k)
					_zona(z, b + (b - a) * 0.7, 0.85)
			"urlo":
				var c := _osso("corpo")
				_zona(z, Vector3(c.x, 0.0, c.z), 2.8)
			"impennata":
				_zona(z, _osso("mano_zampa_s"), 1.0)
				_zona(z, _osso("mano_zampa_d"), 1.0)
				var c := _osso("corpo")
				_zona(z, Vector3(c.x, 0.0, c.z + 1.2), 1.5)
		zone[nome] = z
	ap.stop()


var _mira_testa: BoneAttachment3D      # segue la testa com'e' disegnata, col collo alzato da CosaBraccia


## il punto agganciato dalla mira: nella prima fase la testa e' nel nido, si mira sopra il bordo delle radici; poi la testa
func punto_mira() -> Vector3:
	var terra := (main.skin as W3DSkin)._disegno_y(position.x / 16.0, position.y / 16.0)
	if CosaBoss.fase_camera() == 0 or scheletro == null:
		return Vector3(position.x / 16.0, terra + 3.6, position.y / 16.0)
	if _mira_testa == null:
		_mira_testa = BoneAttachment3D.new()
		scheletro.add_child(_mira_testa)
		_mira_testa.bone_name = "testa"
	return _mira_testa.global_position


func _osso(nome: String) -> Vector3:
	var i := scheletro.find_bone(nome)
	if i < 0:
		return Vector3.ZERO
	return scheletro.transform * scheletro.get_bone_global_pose(i).origin


## una zona sola dove le ossa si toccano; non quelle in aria
func _zona(z: Array, p: Vector3, r: float) -> void:
	if p.y > 2.4:
		return
	p.y = 0.0
	for q: Array in z:
		if (q[0] as Vector3).distance_to(p) < float(q[1]) * 0.6:
			return
	z.append([p, r])


# ------------------------------------------------------------------ ogni fotogramma
func _process(dt: float) -> void:
	var skin := main.skin as W3DSkin
	var qui: bool = get_parent() == main.ents and main.area == AREA and skin != null
	if corpo3 != null:
		corpo3.visible = qui
	if not qui:
		if skin != null and istanza == self:
			skin.colosso_fuoco = Vector2.INF
		_togli_tentacoli()
		return
	if corpo3 == null:
		_crea_3d()
	if carne_mat != null and DRAMMA > 0.0:
		carne_mat.set_shader_parameter("chiave", skin.sun.global_transform.basis.z)      # verso la luna
		carne_mat.set_shader_parameter("filo", CONTROLUCE)
	var gioca: bool = main.state == "play"
	ap.speed_scale = (PASSO_K if ap.current_animation == "cammina" else (0.95 if fase == 2 else 0.85)) * (1.0 if gioca or scena_attiva else 0.0)
	_calma_braccia(dt)
	if stato == "muore":
		_muori_passo(dt if gioca else 0.0)
		return
	if stato == "muore" or scena_attiva:
		_togli_tentacoli()
	if not gioca:
		if scena_attiva:
			_affondo = move_toward(_affondo, _affondo_voluto(), EMERGE * 0.6 * dt)      # nel passaggio sale piano
			_metti()      # la regia la muove (cosa_passaggio.gd)
		return
	t += dt
	_muovi_tentacoli(dt)
	_muovi_mani(dt)
	if not is_instance_valid(body) or body.dying:
		_muori()
		return
	var pl: Vector2 = main.player.position
	if _pl_prima != Vector2.INF and dt > 0.0:
		_vel_pl = _vel_pl.lerp(((pl - _pl_prima) / dt).limit_length(100.0), 1.0 - exp(-dt * 6.0))
	_pl_prima = pl
	var d := pl - position
	var dist := d.length()
	skin.colosso_fuoco = position if stato != "dorme" else Vector2.INF
	skin.colosso_alto = ALTO
	if fase == 1 and body.hp < body.max_hp * 0.5:
		fase = 2
		conto = 99          # appena ferita grida e rigetta quello che ha preso
	_impatti(dt)
	# le fasi: dorme sotto terra e si alza fra le radici del nido; nella seconda sfonda le radici e viene avanti di AVANTI
	# celle; nella terza e' libera di camminare per la tana
	var fe := CosaBoss.fase_camera()
	_affondo = move_toward(_affondo, _affondo_voluto(), EMERGE * dt)
	if fe == 1:
		position = position.move_toward(nido + Vector2(0, AVANTI * 16.0), 2.2 * 16.0 * dt)
	if fe > _fase_vista:
		_fase_vista = fe
		if _passaggio(fe):
			return
		main.shake(10.0)
		main.snd("roar")
		_sfonda()      # le radici del nido si spezzano (anche se si passa dritto alla terza fase)
		if stato == "lotta":
			_attacca("urlo")      # si fa largo gridando
	match stato:
		"dorme":
			if dist < SVEGLIA and not Story.flags(main).has("cosa_vista") and not _in_scena:
				_in_scena = true      # la prima volta si mostra (scenes/cosa/cutscene.tscn): finita la scena si sveglia
				if load("res://scripts/cosa_cine.gd").play(main, func(): t = 0.0) != null:
					return
			if dist < SVEGLIA:
				_attacca("urlo")
				stato = "sveglia"
				body.awake = true
				body.set_process(true)
				testa.awake = true
				main.snd("roar")
				main.shake(8.0)
		"sveglia", "attacco":
			var presto: bool = ultima == "sotto" and stato == "attacco" and ap.current_animation_position > float(ap.get_animation(mossa).get_meta("impatto", 2.0)) + 0.7
			if not ap.is_playing() or ap.current_animation != mossa or presto:      # dopo "sotto" torna subito in guardia
				stato = "lotta"
				cd = (randf_range(0.6, 1.0) if presto else randf_range(1.3, 2.0)) if fase == 1 else (randf_range(0.5, 0.9) if presto else randf_range(1.0, 1.6))
				ap.play("attesa", 0.9 if presto else 0.4)
		"lotta":
			_lotta(dt, d, dist)
	_metti()
	_spingi(pl)


## il moto inquieto delle braccia si somma alla mossa: pieno in attesa, poco mentre attacca, niente mentre le mani
## stanno colpendo o reggono il peso a terra
func _calma_braccia(dt: float) -> void:
	if _braccia == null:
		return
	var q := 1.0
	var ora := str(ap.current_animation)
	if ora in ["corona", "impennata"]:
		var imp := float(ap.get_animation(ora).get_meta("impatto", 2.0))
		q = 0.25 if ap.current_animation_position < imp - 0.7 else 0.0
	elif ora in ["morso", "frusta", "urlo", "morte"]:
		q = 0.25
	_braccia.quiete = lerpf(_braccia.quiete, q, 1.0 - exp(-dt * 5.0))
	# seconda fase: mezzo sepolta, in guardia tiene il collo alto (se no la testa resterebbe nel fango); nelle mosse no
	var su := 1.0 if CosaBoss.fase_camera() == 1 and ora == "attesa" and stato != "muore" and not scena_attiva else 0.0
	_braccia.capo = lerpf(_braccia.capo, su, 1.0 - exp(-dt * 2.2))


## quanto sta sotto terra: tutta mentre dorme; nel nido solo la parte alta sopra le radici, poi mezzo corpo fuori
## dalla buca, poi intera (AFFONDO)
func _affondo_voluto() -> float:
	if stato == "dorme":
		return SEPOLTA
	return float(AFFONDO[CosaBoss.fase_camera()])


## il passaggio a una nuova fase: la scena scenes/cosa/passaggio_<fase>.tscn, girata qui nell'arena. Falso se non parte
## (allora il passaggio si fa subito, senza scena)
func _passaggio(fe: int) -> bool:
	if stato == "dorme" or stato == "muore":
		return false
	var scena := "res://scenes/cosa/passaggio_%d.tscn" % (fe + 1)
	if fe == 2:      # la scena vuole le radici gia' rotte e lei uscita: con colpi molto forti poteva esserci ancora il muro davanti alla camera
		_sfonda()
		position = nido + Vector2(0.0, AVANTI) * 16.0
		_monconi(false)
		_affondo = minf(_affondo, float(AFFONDO[1]))
	var c = load("res://scripts/cosa_passaggio.gd").play(main, self, scena, func():
		scena_attiva = false
		stato = "lotta"
		cd = 0.6
		ap.play("attesa", 0.5)
		if fe == 2:      # solo adesso che si e' svelata
			Coinop.dice(main, "HERE COMES A NEW CHALLENGER!", {"dur": 1.9, "dopo": 0.3, "y": 0.2, "wide": 0.44}))
	if c == null:
		return false
	scena_attiva = true
	colpi.clear()
	_togli_tentacoli()
	if fe == 1:      # Kilgore a due metri dal muro, girato verso di lei: la scena e' ripresa dalle sue spalle
		main.player.position = nido + Vector2(-1.2, 13.0) * 16.0
		main.player.face = (nido - main.player.position).normalized()
	elif fe == 2:    # davanti a lei, a nove metri: la terza scena la svela da dietro di lui e dal basso
		main.player.position = position + Vector2(-1.2, 9.5) * 16.0
		main.player.face = (position - main.player.position).normalized()
	for h in main.fx.get_children():      # gli avvisi a terra degli attacchi in corso coprirebbero la scena
		if h is Hazard:
			h.queue_free()
	return true


## seconda fase: le radici davanti al nido (il nodo "Gabbia" della tana, disegna_arena) si spezzano e volano schegge;
## restano i monconi
## il muro di radici, i monconi e le zolle della buca coprivano le inquadrature della morte: via (lo stacco lo copre)
func _campo_libero() -> void:
	var skin := main.skin as W3DSkin
	if skin != null and skin.static_root != null:
		var g := skin.static_root.get_node_or_null("Gabbia") as Node3D
		if g != null:
			g.visible = false
	_monconi(false)


func _monconi(visibili: bool) -> void:
	var skin := main.skin as W3DSkin
	if skin != null and skin.static_root != null:
		var mc := skin.static_root.get_node_or_null("Monconi") as Node3D
		if mc != null:
			mc.visible = visibili


func _sfonda() -> void:
	var skin := main.skin as W3DSkin
	if skin == null or skin.static_root == null:
		return
	var g := skin.static_root.get_node_or_null("Gabbia") as Node3D
	if g == null or not g.visible:
		return
	g.visible = false
	var mc := skin.static_root.get_node_or_null("Monconi") as Node3D
	if mc != null:
		mc.visible = true
	for i in 10:
		main.burst(nido + Vector2(randf_range(-4, 4), randf_range(1, 5)) * 16.0, Color(0.16, 0.12, 0.08), 8, 70.0, 0.8)


func _lotta(dt: float, d: Vector2, dist: float) -> void:
	var voglio := atan2(d.x, d.y)
	var diff := wrapf(voglio - yaw, -PI, PI)
	cd -= dt * (1.25 + 0.5 * _furia())
	if cd <= 0.0:
		var scelta := _scegli(diff)
		if scelta != "":
			_attacca(scelta)
			return
	# verso Kilgore: gira e cammina finche' non lo ha a tiro
	var lontano := dist > 5.5 * 16.0      # cosi' vicino arrivano anche le braccia e le zampe
	var gira := absf(diff) > (0.2 if ap.current_animation == "cammina" else 0.35)      # non cambia idea a ogni istante
	var giro_max := GIRO if CosaBoss.fase_camera() < 2 else GIRO_LIBERA
	_giro_v = move_toward(_giro_v, clampf(diff * 2.0, -giro_max, giro_max), 1.6 * dt)
	yaw += _giro_v * dt
	if CosaBoss.fase_camera() == 0:      # nel nido si gira poco: le radici sono costruite attorno a questo (_inviluppo)
		yaw = clampf(wrapf(yaw, -PI, PI), -YAW_NIDO, YAW_NIDO)
	if CosaBoss.fase_camera() < 2:
		# nelle prime due fasi sta nel nido fra le radici: non cammina, si gira e allunga braccia, testa e tentacoli
		if ap.current_animation != "attesa":
			ap.play("attesa", 0.6)
		return
	if lontano or gira:
		if ap.current_animation != "cammina":
			ap.play("cammina", 0.5)
		if lontano and absf(diff) < 0.8:
			var v: float = float(cosa.get_meta("velocita_passo", 0.5)) * SCALA * 16.0 * ap.speed_scale      # quanto i passi: i piedi non scivolano
			var nuova := position + Vector2(sin(yaw), cos(yaw)) * v * dt
			if dentro(nuova / 16.0, arena / 16.0, raggi - Vector2(MARGINE, MARGINE)):
				position = nuova
	elif ap.current_animation != "attesa":
		ap.play("attesa", 0.6)


## la mossa che raggiunge Kilgore dov'e' adesso (la frusta anche di fianco e alle spalle)
func _scegli(diff: float) -> String:
	if conto >= ((7 if CosaBoss.fase_camera() == 0 else 4) if fase == 1 else 3):
		return "urlo"
	var fc := CosaBoss.fase_camera()
	var pl: Vector2 = main.player.position
	if fc == 0:      # nel nido solo quello che esce dalle radici, dal fango o vola fuori: si legge anche rasoterra
		var s := randf() * 3.0
		for k: Array in [["tentacoli", 1.3], ["sotto", 0.8], ["lancio", 0.9]]:
			s -= float(k[1])
			if s <= 0.0:
				return str(k[0]) if str(k[0]) != ultima or randf() < 0.3 else str({"tentacoli": "lancio", "sotto": "tentacoli", "lancio": "sotto"}[k[0]])
		return "tentacoli"
	var tot := 0.0
	var buone := {}
	for nome: String in ATTACCHI:
		var peso := float(ATTACCHI[nome][1]) * (0.2 if nome == ultima else 1.0)      # di rado la stessa mossa due volte
		if peso <= 0.0 or not zone.has(nome):
			continue
		if fc == 0 and not nome in MOSSE_NIDO:
			continue      # nel nido solo le mosse che escono dai varchi fra le radici (_inviluppo)
		if nome != "frusta" and absf(diff) > 0.5:
			continue
		for z: Array in zone[nome]:
			if _a_terra(z[0]).distance_to(pl) < float(z[1]) * SCALA * 16.0 + 14.0:
				buone[nome] = peso
				tot += peso
				break
	# i tentacoli escono dalle radici e frustano a terra dove sta Kilgore: nel nido la mossa principale, poi meno
	var pt: float = [1.6, 0.7, 0.35][fc] * (0.35 if ultima == "tentacoli" else 1.0)
	if buone.is_empty():
		# fuori tiro non si e' al sicuro: tentacoli, mani nel terreno sotto Kilgore, o l'urlo gli sputa contro i presi
		if cd < -0.4:
			if conto >= 2 and randf() < (0.12 if fc == 0 else 0.25):
				return "urlo"
			if fc == 1 and randf() < 0.3:
				return "lancio"
			return "tentacoli" if randf() < pt / (pt + 0.8) else "sotto"
		return ""
	# le mani da sotto anche a tiro: nel nido sono la mossa principale (poche le altre), dopo una fra tante
	var ps := (0.9 if fc == 0 else 0.6) * (0.3 if ultima == "sotto" else 1.0)
	buone["sotto"] = ps
	buone["tentacoli"] = pt
	tot += pt
	tot += ps
	var r := randf() * tot
	for nome: String in buone:
		r -= float(buone[nome])
		if r <= 0.0:
			return nome
	return buone.keys()[0]


## il danno e' una parte della vita di Kilgore: a livello 8 o 16 si cade dopo lo stesso numero di errori
func _danno(quota: float) -> float:
	return quota * float(main.player.max_hp) * (1.3 if fase == 2 else 1.12)


## 0 all'inizio di ogni fase, 1 quando sta per cambiare: piu' e' ferita, meno respira
func _furia() -> float:
	return clampf(1.0 - fposmod(body.hp / body.max_hp * 3.0 - 0.001, 1.0), 0.0, 1.0)


## dove sara' Kilgore fra `sec` secondi se continua cosi': chi corre sempre dalla stessa parte ci finisce dentro
func _anticipo(sec: float) -> Vector2:
	var p: Vector2 = main.player.position + _vel_pl * sec
	if CosaBoss.fase_camera() < 2:
		p.x = clampf(p.x, nido.x - FASCIA * 16.0, nido.x + FASCIA * 16.0)
	return p


## da un quarto di ogni fase le mosse si accavallano: mentre i tentacoli frustano arrivano anche i blocchi o le mani
func _intreccia(nome: String) -> void:
	if _furia() < 0.25:
		return
	if nome == "tentacoli":
		colpi.append([1.5, "lancia" if CosaBoss.fase_camera() < 2 else "segno"])
	elif nome in ["lancio", "frusta", "corona"]:
		colpi.append([1.1, "segno"])


func _attacca(nome: String) -> void:
	_giro_v = 0.0
	_intreccia(nome)
	if nome == "tentacoli":      # non usa il corpo: escono dalle radici mentre lei resta dov'e'
		conto += 1
		ultima = nome
		n_tentacoli += 1
		_frusta_tentacoli()
		return
	if nome == "lancio":      # pezzi del nido scagliati uno dopo l'altro dove sta Kilgore
		conto += 1
		ultima = nome
		n_lanci += 1
		cd = 2.6
		main.snd("rumble")
		for i in LANCI:
			colpi.append([0.3 + float(i) * LANCIO_FRA, "lancia"])
		return
	if nome == "sotto" and CosaBoss.fase_camera() == 0:      # nel nido le mani salgono da sole: lei non si muove
		conto += 1
		ultima = nome
		n_sotto += 1
		colpi.append([0.25, "sotto"])
		cd = 1.4
		return
	var anim := nome
	if nome == "sotto":      # pianta le mani nel terreno (la corona che crolla); nel nido urla e le mani salgono da sole
		anim = "urlo" if CosaBoss.fase_camera() == 0 else "corona"
	mossa = anim
	stato = "attacco"
	conto = 0 if nome == "urlo" else conto + 1
	ultima = nome
	if nome == "sotto":
		n_sotto += 1
	ap.play(anim, 0.3)
	var an := ap.get_animation(anim)
	var imp := float(an.get_meta("impatto", an.length * 0.5)) / maxf(ap.speed_scale, 0.01)
	colpi.append([imp, nome])
	if nome == "sotto":
		return      # le zone le decide dove si trova Kilgore, dopo l'impatto (_impatti)
	var dmg := _danno(float(ATTACCHI[nome][0]))
	for z: Array in zone.get(nome, []):
		_disco(_a_terra(z[0]), float(z[1]) * SCALA * 16.0, imp, 0.15, dmg)


## l avviso a terra di un colpo: rosso, non un pentacolo
func _disco(dove: Vector2, r: float, ritardo: float, durata: float, dmg: float) -> Hazard:
	main.spawn_hazard(dove, r, ritardo, durata, dmg, 0.0, COLORE)
	var h := main.fx.get_child(main.fx.get_child_count() - 1) as Hazard
	h.forma = 1 if CosaBoss.fase_camera() == 2 else 3      # con la camera bassa niente segni: l'avviso lo da' il corpo
	h.nascosto = h.forma == 3
	return h


## "tentacoli": uno, due o tre tentacoli escono dalle radici attorno a lei, si alzano e frustano a terra lungo una
## linea che passa per dove sta Kilgore (segnata dai cerchi): si schivano spostandosi di lato. Uno dopo l'altro.
func _frusta_tentacoli() -> void:
	var fc := CosaBoss.fase_camera()
	var n: int = [2, 3, 3][fc] if fase == 1 else [2, 3, 3][fc]
	cd = [2.0, 2.1, 2.4][fc]
	for i in n:
		colpi.append([float(i) * TENT_FRA, "tentacolo", i, n])


func _tentacolo(i: int, n: int) -> void:
	var skin := main.skin as W3DSkin
	if skin == null:
		return
	var fc := CosaBoss.fase_camera()
	var pl: Vector2 = main.player.position
	var verso := (pl - position).normalized()
	var a := atan2(verso.x, verso.y) + (float(i) - float(n - 1) * 0.5) * 0.55 + randf_range(-0.2, 0.2)
	var dir2 := Vector2(sin(a), cos(a))
	var esce := TENT_ESCE if fc == 0 else 5.0      # nel nido dal muro di radici; dopo, da terra attorno a lei
	var base2 := position + dir2 * esce * 16.0
	var mira := pl + Vector2(randf_range(-10, 10), randf_range(-10, 10))
	var linea := (mira - base2)
	if linea.length() < 32.0:
		linea = dir2 * 32.0
	var dl := linea.normalized()
	var fine2 := mira + dl * 2.5 * 16.0      # oltre Kilgore: non basta indietreggiare
	var avviso: float = TENT_AVVISO[fc]
	var segue := fc < 2      # camera bassa: si alza, segue Kilgore, si blocca (li' si schiva) e frusta
	var dmg := _danno(TENT_DANNO)
	var lun := (fine2 - base2).length()
	if not segue:
		_scia(base2 + dl * 16.0, fine2, avviso, dmg)
	var ten := CosaTentacolo.new()
	ten.radicato = true
	ten.lunghezza = lun / 16.0 + 3.0
	ten.spessore = randf_range(0.55, 0.8)
	if carne_mat != null:
		ten.materiale = _carne_vicina()
	var x := base2.x / 16.0
	var z := base2.y / 16.0
	ten.position = Vector3(x, skin._disegno_y(x, z) - 0.7, z)      # nasce sotto terra, fra le radici
	ten.punta = Vector3(dl.x, 0, dl.y) * 0.1
	skin.vp.add_child(ten)
	var d3 := Vector3(dl.x, 0, dl.y)
	var fx := fine2.x / 16.0
	var fz := fine2.y / 16.0
	var arrivo := Vector3(fx, skin._disegno_y(fx, fz) + 0.35, fz) - ten.position
	_tentacoli.append({"n": ten, "t": 0.0, "avviso": avviso, "dir": d3, "arrivo": arrivo,
			"alto": d3 * randf_range(1.5, 3.0) + Vector3(randf_range(-1.0, 1.0), randf_range(4.5, 6.5), 0), "dove": fine2, "segue": segue, "base": base2, "dmg": dmg})
	main.snd("rumble")


func _scia(da: Vector2, fino: Vector2, ritardo: float, dmg: float) -> void:
	var s := _disco(da, TENT_LARGO * 16.0, ritardo, 0.25, dmg)      # una sola lunga scia
	s.nascosto = s.forma == 3
	s.forma = 2
	s.punta = fino


## il tentacolo segue Kilgore mentre si alza; quando si blocca la traiettoria e' decisa e parte il colpo
func _punta_kilgore(d: Dictionary, dt: float, blocca: bool) -> void:
	var base: Vector2 = d["base"]
	var pl: Vector2 = main.player.position
	var dl := (pl - base).normalized()
	var fine2: Vector2 = pl + dl * 2.5 * 16.0
	d["dove"] = (d["dove"] as Vector2).lerp(fine2, 1.0 if blocca else 1.0 - exp(-dt * 5.0))
	fine2 = d["dove"]
	dl = (fine2 - base).normalized()
	d["dir"] = Vector3(dl.x, 0, dl.y)
	var skin := main.skin as W3DSkin
	var x := fine2.x / 16.0
	var z := fine2.y / 16.0
	d["arrivo"] = Vector3(x, skin._disegno_y(x, z) + 0.35, z) - (d["n"] as Node3D).position
	if blocca:
		d["bloccato"] = true
		_scia(base + dl * 16.0, fine2, maxf(float(d["avviso"]) - float(d["t"]), 0.05) + TENT_COLPO * 0.7, float(d["dmg"]))
		main.snd("swing")


## le mani dal fango e i blocchi in volo
func _muovi_mani(dt: float) -> void:
	for n: CosaMano in _mani.duplicate():
		if not is_instance_valid(n) or not n.avanza(dt):
			_mani.erase(n)
			if is_instance_valid(n):
				n.queue_free()


## la carne di tentacoli e mani: nelle fasi con la camera addosso, in controluce, tiene un po' piu' dei suoi colori
func _carne_vicina() -> ShaderMaterial:
	if CosaBoss.fase_camera() == 2 or carne_mat == null:
		return carne_mat
	if _carne_v == null:
		_carne_v = carne_mat.duplicate() as ShaderMaterial
		_carne_v.set_shader_parameter("colori_propri", 0.30)
		_carne_v.set_shader_parameter("trama_viva", 0.45)      # da vicino le fibre erano righe troppo nette
		(main.skin as W3DSkin).disegno_mats[_carne_v.get_instance_id()] = _carne_v      # la luce del mondo a ogni fotogramma
	return _carne_v


func _crea_mano(avviso: float) -> CosaMano:
	var n := CosaMano.new()
	n.avviso = avviso
	n.materiale = _carne_vicina()
	_mani.append(n)
	return n


## un pezzo strappato al nido vola ad arco dove sta Kilgore adesso
func _lancia() -> void:
	var skin := main.skin as W3DSkin
	if skin == null:
		return
	_alterna = not _alterna      # uno dove sta, uno dove sta andando
	var pl: Vector2 = (_anticipo(LANCIO_VOLO * 0.8) if _alterna else main.player.position) + Vector2(randf_range(-8, 8), randf_range(-6, 6))
	var x := pl.x / 16.0
	var z := pl.y / 16.0
	var n := _crea_mano(LANCIO_VOLO)
	n.sasso = true
	n.a = Vector3(x, skin._disegno_y(x, z) + 0.4, z)
	n.da = Vector3(position.x / 16.0 + randf_range(-5.0, 5.0), 4.5, position.y / 16.0 + 6.5)
	n.arco = randf_range(3.5, 5.5)
	skin.vp.add_child(n)
	_disco(pl, LANCIO_RAGGIO * 16.0, LANCIO_VOLO, 0.12, _danno(LANCIO_DANNO))
	main.burst(Vector2(n.da.x, n.da.z) * 16.0, Color(0.16, 0.12, 0.08), 8, 70.0, 0.6)
	main.snd("swing")
	colpi.append([LANCIO_VOLO, "schianto", pl])


## la vita di un tentacolo: esce e si alza (l'avviso), frusta a terra, resta disteso un momento, rientra
func _muovi_tentacoli(dt: float) -> void:
	for d: Dictionary in _tentacoli.duplicate():
		var ten: CosaTentacolo = d["n"]
		if not is_instance_valid(ten):
			_tentacoli.erase(d)
			continue
		d["t"] = float(d["t"]) + dt
		var t: float = d["t"]
		var av: float = d["avviso"]
		var blocco := av - TENT_BLOCCO
		if bool(d["segue"]) and not d.has("bloccato"):
			_punta_kilgore(d, dt, t >= blocco)
		var dir: Vector3 = d["dir"]
		var alto: Vector3 = d["alto"]
		var arrivo: Vector3 = d["arrivo"]
		if t < av:      # esce dalle radici e si alza, cercando
			var f := smoothstep(0.0, av * 0.7, t)
			ten.punta = (dir * 0.2).lerp(alto, f)
			ten.uscita = dir * 0.4 + Vector3(0, 3.4, 0)
			ten.arco = Vector3(0, 1.2, 0) - dir * 0.8
			ten.ondula = 0.55
			if bool(d["segue"]):      # si inarca all'indietro verso il nido e si irrigidisce: sta per colpire
				var ca := smoothstep(blocco - 0.25, blocco + 0.2, t)
				var guida := Vector3(dir.x * 1.0, alto.y * 0.25 + 3.6, dir.z * 1.0)
				ten.punta = (dir * 0.2).lerp(guida, f) + (Vector3(0, 0.7, 0) - dir * 1.9) * ca
				ten.ondula = lerpf(0.55, 0.03, ca)
				d["alto"] = ten.punta if t > blocco else alto
		elif t < av + TENT_COLPO:      # frusta
			var f := (t - av) / TENT_COLPO
			ten.punta = alto.lerp(arrivo, f * f)
			ten.arco = (Vector3(0, 1.2, 0) - dir * 0.8).lerp(Vector3(0, 0.6, 0), f)
			ten.uscita = (dir * 0.4 + Vector3(0, 3.4, 0)).lerp(dir * 1.6 + Vector3(0, 2.4, 0), f)
			ten.ondula = 0.1
			if not d.has("colpito") and f > 0.85:
				d["colpito"] = true
				main.shake(5.0)
				main.snd("slam")
				main.burst(d["dove"], Color(0.2, 0.15, 0.1), 12, 70.0, 0.5)
		elif t < av + TENT_COLPO + 0.55:      # disteso, si torce un poco
			ten.punta = arrivo
			ten.ondula = 0.2
		elif t < av + TENT_COLPO + 1.5:      # rientra strisciando
			var f := smoothstep(av + TENT_COLPO + 0.55, av + TENT_COLPO + 1.5, t)
			ten.punta = arrivo.lerp(dir * 0.1, f)
			ten.ondula = 0.3
		else:
			ten.queue_free()
			_tentacoli.erase(d)


func _togli_tentacoli() -> void:
	for d: Dictionary in _tentacoli:
		if is_instance_valid(d["n"]):
			(d["n"] as Node).queue_free()
	_tentacoli.clear()
	for n in _mani:
		if is_instance_valid(n):
			n.queue_free()
	_mani.clear()


## "sotto": dopo che le mani sono entrate nel terreno, una dopo l'altra spuntano sotto Kilgore (inseguendolo), ognuna
## annunciata da un cerchio. Quante e quanto in fretta dipende dalla fase.
const TENT_FRA := 0.6                       # secondi fra un tentacolo e il successivo
const TENT_AVVISO := [1.5, 1.35, 1.0]        # secondi fra quando esce (o la linea a terra) e la frustata
const TENT_BLOCCO := 0.44                     # prima e seconda fase: secondi in cui sta fermo, gia' puntato: si schiva li'
const LANCI := 3                              # blocchi scagliati, uno dopo l'altro
const LANCIO_FRA := 0.6
const LANCIO_VOLO := 1.05                     # secondi in aria: si vede arrivare
const LANCIO_RAGGIO := 1.3                    # celle
const LANCIO_DANNO := 0.09
const TENT_COLPO := 0.16
const TENT_DANNO := 0.10
const TENT_LARGO := 1.05                      # celle: mezza larghezza della frustata
const TENT_ESCE := 10.2                       # m dal nido: escono dal fango ai piedi del muro, davanti (dietro le radici non si vedrebbero caricare)
const SOTTO_QUANTE := [4, 4, 5]
const SOTTO_AVVISO := [1.0, 0.9, 0.85]       # secondi fra il cerchio e le mani che escono
const SOTTO_FRA := 0.68                       # secondi fra un cerchio e il successivo
const SOTTO_RAGGIO := 1.5                     # celle
const SOTTO_DANNO := 0.105


func _sotto_inizia() -> void:
	var fc := CosaBoss.fase_camera()
	for i in int(SOTTO_QUANTE[fc]):
		colpi.append([0.15 + float(i) * SOTTO_FRA, "segno"])


func _impatti(dt: float) -> void:
	for c: Array in colpi.duplicate():
		c[0] = float(c[0]) - dt
		if float(c[0]) > 0.0:
			continue
		colpi.erase(c)
		var nome := str(c[1])
		match nome:
			"sotto":
				main.shake(5.0)
				main.snd("slam")
				_sotto_inizia()
				continue
			"tentacolo":
				_tentacolo(int(c[2]), int(c[3]))
				continue
			"segno":
				var fc := CosaBoss.fase_camera()
				_alterna = not _alterna
				var dove: Vector2 = (_anticipo(float(SOTTO_AVVISO[fc]) * 0.8) if _alterna else main.player.position) + Vector2(randf_range(-6, 6), randf_range(-6, 6))
				_disco(dove, SOTTO_RAGGIO * 16.0, float(SOTTO_AVVISO[fc]), 0.2, _danno(SOTTO_DANNO))
				colpi.append([float(SOTTO_AVVISO[fc]), "spunta", dove])
				var sk := main.skin as W3DSkin
				if fc < 2 and sk != null:
					var n := _crea_mano(float(SOTTO_AVVISO[fc]))
					n.position = Vector3(dove.x / 16.0, sk._disegno_y(dove.x / 16.0, dove.y / 16.0), dove.y / 16.0)
					sk.vp.add_child(n)
				continue
			"lancia":
				_lancia()
				continue
			"spunta", "schianto":
				var dove: Vector2 = c[2]
				main.shake(4.0)
				main.snd("slam")
				main.burst(dove, Color(0.2, 0.15, 0.1), 14, 80.0, 0.6)
				main.burst(dove, Color(0.45, 0.12, 0.14), 6, 50.0, 0.4)
				continue
		main.shake(7.0 if nome != "urlo" else 10.0)
		main.snd("slam" if nome != "urlo" else "roar")
		for z: Array in zone.get(nome, []):
			main.burst(_a_terra(z[0]), Color(0.3, 0.32, 0.22), 10, 60.0, 0.5)
		if nome == "urlo" and stato != "sveglia":
			_rigetta()


## l'urlo sputa fuori quello che il cane aveva assimilato (o i morti della palude, se non aveva preso niente)
func _rigetta() -> void:
	var presi: Array = main.persist.get(CaneAlleato.ASSIMILATI, [])
	var n := 2 if fase == 1 else 3
	if CosaBoss.fase_camera() < 2:      # camera addosso: uno alla volta, due al massimo, se no coprono gli attacchi
		var vivi := 0
		for e in main.enemies:
			if is_instance_valid(e) and e != body and e != testa and not (e as Enemy).dying:
				vivi += 1
		n = clampi(2 - vivi, 0, 1)
	for i in n:
		var k := str(presi.pick_random()) if not presi.is_empty() else "zombie"
		if not Enemy.DEFS.has(k) or Enemy.DEFS[k].size() > 7:
			k = "zombie"
		var p := Vector2.INF
		for prova in 6:      # nel nido escono oltre il muro di radici, se no restano incastrati fra le radici
			var a := yaw + randf_range(-1.2, 1.2)
			var r := randf_range(MURO + 0.8, MURO + 3.0) if fase_camera() == 0 else randf_range(3.0, 4.5) * SCALA
			var q := position + Vector2(sin(a), cos(a)) * r * 16.0
			if main.free_at(q, 6.0):
				p = q
				break
		if p == Vector2.INF:
			continue
		var e: Enemy = main.spawn_enemy(k, p, 1.0, false, Color.WHITE)
		e.awake = true
		e.set_process(true)
		main.burst(p, Color(0.35, 0.05, 0.1), 14, 40.0, 0.6)


# ------------------------------------------------------------------ corpo nel mondo
## punto della scena (senza scala) -> px a terra nel mondo del gioco
func _a_terra(p: Vector3) -> Vector2:
	var v := Basis(Vector3.UP, yaw) * (p * SCALA)
	return position + Vector2(v.x, v.z) * 16.0


func _metti() -> void:
	if corpo3 == null:
		return
	var skin := main.skin as W3DSkin
	var x := position.x / 16.0
	var z := position.y / 16.0
	corpo3.position = Vector3(x, skin._disegno_y(x, z) - fine_t * 1.6 - maxf(_affondo, 0.0), z)
	corpo3.rotation.y = yaw
	if _sepolte != null:
		_sepolte.sotto = CosaBoss.fase_camera() < 2 and stato != "muore"
	if is_instance_valid(body):
		body.position = _a_terra(Vector3(0, 0, 0.3))
	if is_instance_valid(testa):
		testa.position = _a_terra(_osso("testa"))


## Kilgore non entra nel corpo
func _spingi(pl: Vector2) -> void:
	if CosaBoss.fase_camera() < 2 and stato != "muore":
		# prima e seconda fase: Kilgore resta in una fascia davanti alle radici, non le passa e non ci gira attorno
		# (la camera e' fissa, W3DSkin._cam_cosa). Nella seconda il muro e' rotto ma lei e' venuta avanti di AVANTI.
		var dn: Vector2 = pl - nido
		var vicino := (MURO if CosaBoss.fase_camera() == 0 else MURO + 1.0) * 16.0
		var q := Vector2(clampf(dn.x, -FASCIA * 16.0, FASCIA * 16.0), maxf(dn.y, vicino))
		if q != dn:
			main.player.position = nido + q
		var troppo: float = main.player.position.y - (nido.y + ARRETRA * 16.0)
		if troppo > 0.0 and stato != "dorme":      # il fango lo riporta avanti, senza scatti
			main.player.position.y -= minf(troppo, 7.0 * 16.0 * get_process_delta_time())
		return
	var c := _a_terra(Vector3(0, 0, 0.1))
	var r := 1.35 * SCALA * 16.0
	var d: Vector2 = pl - c
	if d.length() < r and d.length() > 0.01:
		main.player.position = c + d.normalized() * r


## danno a una parte: il corpo lo prende com'e', la testa lo passa al corpo piu' forte
func part_hurt(e: Enemy, d: float) -> float:
	if stato == "dorme" or stato == "muore" or not is_instance_valid(body):
		return 0.0
	if e == body:
		return d
	var dd := d * 1.6
	body.hp -= dd
	body.flash = 0.1
	main.snd("hit")
	main.popup(e.position + Vector2(0, -12), str(int(round(dd))) + "!", Color(1.0, 0.8, 0.35))
	main.burst(e.position, Color(0.5, 0.08, 0.12), 8, 45.0, 0.35)
	if body.hp <= 0.0 and not body.dying:
		body.dying = true
		main.enemy_died(body)
	return 0.0


# ------------------------------------------------------------------ fine
func _muori() -> void:
	stato = "muore"
	fine_t = 0.0
	colpi.clear()
	_togli_tentacoli()
	(main.persist["bosses"] as Dictionary)["boss_cosa"] = true
	(main.persist["bosses"] as Dictionary)["boss_ooze"] = true       # la frattura della palude si chiude
	if is_instance_valid(testa):
		main.enemies.erase(testa)
		testa.queue_free()
	_scena_morte()


## la morte e' una cutscene (scenes/cosa/morte.tscn) girata nell'arena: la Cosa torna al centro, Kilgore le sta
## davanti; finita (o saltata) sparisce. Se la scena non parte, affonda gridando come prima.
func _scena_morte() -> void:
	if ap == null:
		return
	_campo_libero()
	position = nido + Vector2(0.0, AVANTI) * 16.0      # dove esce nella seconda fase: davanti resta spazio per le camere
	yaw = 0.0
	_affondo = 0.0
	_metti()
	var c = load("res://scripts/cosa_passaggio.gd").play(main, self, "res://scenes/cosa/morte.tscn", func():
		CosaBoss.morente = 1.0
		scena_attiva = false
		if is_instance_valid(self):
			_monconi(true)
		if is_instance_valid(self):
			queue_free())
	if c == null:
		ap.play("urlo", 0.3)
		ap.speed_scale = 0.45
		main.snd("roar")
		main.shake(12.0)
		return
	_morte_scena = true
	scena_attiva = true
	main.player.position = position + Vector2(-1.2, 12.5) * 16.0
	main.player.face = (position - main.player.position).normalized()
	for h in main.fx.get_children():
		if h is Hazard:
			h.queue_free()
	ap.play("morte", 0.25)


## affonda nella palude gridando
func _muori_passo(dt: float) -> void:
	if _morte_scena:      # la regia (cosa_passaggio.gd) fa tutto: qui la Cosa resta al suo posto e si muove
		ap.speed_scale = 1.0
		_metti()
		(main.skin as W3DSkin).colosso_fuoco = position
		return
	fine_t += dt / 6.0
	ap.speed_scale = 0.45 if dt > 0.0 else 0.0
	if int(fine_t * 40.0) % 3 == 0 and dt > 0.0:
		main.burst(position + Vector2(randf_range(-40, 40), randf_range(-20, 30)), Color(0.12, 0.16, 0.1), 6, 40.0, 0.6)
	_metti()
	var skin := main.skin as W3DSkin
	skin.colosso_fuoco = position if fine_t < 0.7 else Vector2.INF
	if fine_t >= 1.0:
		queue_free()


func _exit_tree() -> void:
	if is_queued_for_deletion() or stato == "muore":
		_libera()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_libera()


func _libera() -> void:
	if corpo3 != null and is_instance_valid(corpo3):
		corpo3.queue_free()
	corpo3 = null
	if main != null and main.skin is W3DSkin:
		(main.skin as W3DSkin).colosso_fuoco = Vector2.INF
	if istanza == self:
		istanza = null
