class_name CasellanteDerby
extends RefCounted
## IL DERBY DELLA CENERE: lo scontro col Casellante (STORIA.md, 25 dic; mockup tools/mockup_casellante.html, numero 4).
## Il casello si e' fuso col Carro d'Argento e gira per il vecchio piazzale del pedaggio; Kilgore guida le auto sequestrate.
## Non ha fasi: lo si smonta pezzo per pezzo (sbarre ai fianchi, motore dietro, cannone, cabina), a sportellate o facendo
## roteare un rottame agganciato al rampino. Auto distrutta: si resta a piedi, e se ne prende un'altra.
## Misure in celle dal centro del piazzale: x a destra, z verso la camera, angolo 0 = muso verso +z.

const AR := 32.0                   # raggio dell'arena
const LIBERO := AR + 1.0           # fin dove cio' che sta in piedi non si disegna: oltre il bordo il mondo resta
const BW := 1.9                    # mezza larghezza e mezza lunghezza del mostro
const BL := 4.6
const MEZZI := {
	"auto": {"v": 19.0, "acc": 18.0, "st": 2.7, "grip": 3.6, "hp": 9.5, "r": 1.45, "m": 1.0, "tetto": 1.55},
	"camion": {"v": 15.5, "acc": 13.0, "st": 1.95, "grip": 4.4, "hp": 14.0, "r": 2.165, "m": 2.1, "tetto": 3.2},
	"moto": {"v": 23.0, "acc": 25.0, "st": 3.5, "grip": 4.2, "hp": 5.5, "r": 0.9, "m": 0.5, "tetto": 1.05},
	"pezzo": {"r": 0.955, "m": 1.7, "tetto": 1.0},
}
const PEZZI := {"sl": 12.0, "sr": 12.0, "mo": 22.0, "ca": 24.0, "cab": 30.0}      # quanto regge ogni pezzo
const NOMI := {"mo": "MOTORE", "ca": "CANNONE", "cab": "CABINA"}
const A_PIEDI := 0.2               # quanta vita toglie un colpo a chi e' rimasto senz'auto
const ARRIVO := 12.0   # la scena unica: la frase, la trasformazione sulla Via, i passi, il salto, la fusione col Carro
const SALITA := Vector2(7.0, 10.6)   # fra quali secondi la visuale passa dal fianco all'alto, senza stacchi
const TRASFORMA := Vector2(1.8, 7.2)   # quando il suo corpo cambia: fermo sulla Via, e per buona parte si vede da vicino, di lato
const PASSI := Vector2(7.2, 8.6)   # qualche passo pesante verso il Carro
const PASSO_LUNGO := 3.2           # celle per ogni giro della camminata (1.7 s): cosi' i piedi non scivolano
const PASSO_SVELTO := 1.6
const CARICA := Vector2(8.6, 9.05) # si accuccia
const VOLO := Vector2(9.05, 9.9)   # salta a mazza alzata e sfonda il tetto
const LANCIO := Vector2(2.9, 3.9)  # nel ritorno: quando il Carro scoppia, vola sulla Via
const ENTRA := Vector2(9.6, 10.8)   # la sua auto entra dal fondo (prima coprirebbe lui sulla Via)
const BALZO := Vector2(10.8, 11.6)   # Kilgore salta sulla sua auto
const CADUTA := 1.0   # quanto ci mette un pezzo del casello ad arrivare sul Carro
const TORNA := 14.0   # il ritorno: l'esplosione lo sbalza sulla Via, la visuale ridiscende, e li' finisce di morire
const SCESA := 7.0   # in quanti secondi si ripercorre all'indietro l'arrivo
const PEZZI_QUANDO := {"telaio": 7.6, "sl": 8.0, "sr": 8.3, "mo": 8.8}
const FINE := 3.4                  # il mostro che cede, prima della cutscene della morte
const TORRE := 2.1                 # altezza a cui spunta il gabelliere
const GRANDE := 1.35               # il gabelliere sul casello e' un po' piu' grande che sulla Via: si deve leggere dall'alto
const SCIE := 420

class Mezzo:
	var kind := "auto"
	var tinta := 0
	var x := 0.0
	var z := 0.0
	var y := 0.0
	var vy := 0.0
	var a := 0.0
	var vx := 0.0
	var vz := 0.0
	var roll := 0.0
	var pitch := 0.0
	var spin := 0.0
	var t := 0.0
	var foe := false
	var wreck := false
	var hook := false
	var free := 0.0      # lanciato: per quanto resta un proiettile
	var cool := 0.0
	var stordito := 0.0
	var dmg := 0.0
	var gone := false
	var slip := 0.0
	var r := 1.45
	var m := 1.0
	var node: Node3D
	var corpo: MeshInstance3D
	var fuoco: Node3D

var c: Casellante
var play: SidePlay
var sk: W3DSkin
var rng: RandomNumberGenerator
var centro := Vector3.ZERO         # y = il piano dell'asfalto
var t := 0.0
var fase := "arriva"               # arriva, lotta, fine, torna
var nodi: Array = []

var me: Mezzo                      # l'auto di Kilgore, o lui a piedi
var piedi := false
var hp := 0.0                      # quanto regge ancora l'auto
var inv := 0.0
var salto := 0.0                   # il balzo su un'altra auto (1 -> 0)
var salto_da := Vector3.ZERO
var guarda := 1.0
var cars: Array[Mezzo] = []
var shots: Array = []              # le cannonate: {x, z, a, t, node}
var near: Mezzo
var rope: Mezzo
var rope_l := 5.0
var rope_t := 0.0
var spawn := 2.0
var atk := 4.0
var charge := 0.0
var sparo := 9.0                   # da quanto ha sparato (per la posa)
var lento := 0.0
var ram_cd := 0.0
var scossa := 0.0
var fuoco := Vector2(0, 6)         # dove guarda la camera
var lampo := 0.0                   # sullo schermo, quando salta un pezzo

# il mostro
var bx := 0.0
var bz := -11.0
var ba := 0.0
var bv := 0.0
var bvx := 0.0
var bvz := 0.0
var bst := "caccia"                # caccia, indietro, mira, carica, stordito
var bt := 3.5
var vicino := 0.0
var pezzi := PEZZI.duplicate()
var flash := {}
var bar := [{"cd": 1.0, "t": 0.0, "hit": false}, {"cd": 1.0, "t": 0.0, "hit": false}]
var torre := 0.0                   # dove e' girato il gabelliere

var _dt := 0.0
var _fermo := 0.0                 # da quanto l'auto spinge senza muoversi
var _retro := 0.0
var auto := {}                     # comandi delle prove
var stat := {"subiti": 0, "a_piedi": 0, "lanci": 0, "colpi": 0}

var _mostro: Node3D
var _parti := {}
var _carro: Node3D
var _lame: Array = []
var _fari: Array = []
var _zona: MeshInstance3D
var _zone_bar: Array = []
var _cerchio: MeshInstance3D
var _catena: MultiMeshInstance3D
var _scie: MultiMeshInstance3D
var _scia_n := 0
var _monete: Array = []
var _tenuto := false
var _tinte := {}
var _lume: OmniLight3D             # segue Kilgore
var _lume_lui: OmniLight3D
var _da_strada := Vector3.ZERO     # dov'e' Kilgore quando tutto comincia (rispetto al centro)
var _lui_strada := Transform3D()   # e dov'e' il gabelliere
var _lui_tetto := Transform3D()    # da dove viene sbalzato
var _stordito_da := -1.0            # quando si e' schiantato (orologio del Casellante)
var _mossa := ""                   # la posa di adesso, e da dove ci si arriva (fusione fra una e l'altra)
var _mossa_t := 0.0
var _fusa := {}


## 0..1 fra due istanti della scena d'arrivo (1 a scontro cominciato)
func _fra(q: Vector2) -> float:
	return 1.0 if not _in_scena() else smoothstep(0.0, 1.0, clampf((_tv() - q.x) / (q.y - q.x), 0.0, 1.0))


func _in_scena() -> bool:
	return fase == "arriva" or fase == "torna"


## quanto del suo corpo e' cambiato (0..1), a passo costante
func _trasformato() -> float:
	return 1.0 if not _in_scena() else clampf((_tv() - TRASFORMA.x) / (TRASFORMA.y - TRASFORMA.x), 0.0, 1.0)


## il tempo della scena d'arrivo: avanti quando comincia, all'indietro quando finisce (la stessa strada, a rovescio)
func _tv() -> float:
	if fase == "torna":
		return ARRIVO * (1.0 - clampf((t - 0.3) / SCESA, 0.0, 1.0))
	return t if fase == "arriva" else ARRIVO


## prima dello scontro: il Carro sequestrato, in mezzo al piazzale (lo si vede dalla Via)
static func centro_mondo() -> Vector2:
	PiazzalePedaggio.leggi()
	return PiazzalePedaggio.centro


func setup(cas: Casellante, senza_arrivo := false, tolti: Array = []) -> void:
	c = cas
	play = c.play
	sk = play.sk
	rng = play.rng
	var o := centro_mondo()
	centro = Vector3(o.x, sk.elev_at(o.x, o.y), o.y)
	_da_strada = play.node_pos(play.x, 0.0) - centro
	c._piazza()
	_lui_strada = c.figura.transform
	_costruisci()
	for k: String in tolti:
		pezzi[k] = 0.0
	me = _nuova("auto", 0.0, 17.0, PI)
	me.corpo.material_override = _tinta(6.0)
	hp = MEZZI["auto"]["hp"]
	for i in 4:
		var a := i * PI * 0.5 + 0.8
		var w := _nuova(["auto", "camion", "moto", "auto"][i], sin(a) * 14.0, cos(a) * 14.0, rng.randf() * TAU)
		_brucia(w)
		cars.append(w)
	sk.fade_cine = 95.0
	if senza_arrivo:
		t = ARRIVO
	_vista(0.0)


func shutdown() -> void:
	for n in nodi:
		if is_instance_valid(n):
			play._free(n)
	nodi.clear()
	cars.clear()
	shots.clear()
	RenderingServer.global_shader_parameter_set("w3d_derby", Vector4.ZERO)
	sk.fade_cine = 0.0
	c.gambe(true)


# ------------------------------------------------------------------ nodi
## un punto dell'arena: la quota e' quella del terreno vero li' sotto, piu' "y"
func _mondo(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(centro.x + x, sk.elev_at(centro.x + x, centro.z + z) + y, centro.z + z)


func _metti(mesh: Mesh, padre: Node3D = null, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat if mat != null else _tinta(2.4)
	if padre != null:
		padre.add_child(mi)
	else:
		_nodo(mi)
	return mi


## il materiale del derby (shaders/derby.gdshader); "forza" schiarisce: l'auto di Kilgore e il mostro si staccano dal resto
func _tinta(forza: float) -> ShaderMaterial:
	if not _tinte.has(forza):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/derby.gdshader")
		m.set_shader_parameter("forza", forza)
		_tinte[forza] = m
	return _tinte[forza]


func _nodo(n: Node3D) -> void:
	sk.vp.add_child(n)
	play.nodes.append(n)
	nodi.append(n)


static func _luce(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	return m


## un quadrilatero a terra: da z = 0 a z = 1, largo da -1 a 1 (in fondo "apre" volte tanto)
static func _striscia(apre := 1.0) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(apre, 0, 1), Vector3(-1, 0, 0), Vector3(apre, 0, 1), Vector3(-apre, 0, 1)])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _costruisci() -> void:
	# niente piano d'asfalto ne' guardrail: si combatte sulla terra del piazzale, quella del mondo
	_lume = _omni(Color(0.95, 0.96, 1.0), 5.0, 6.0)
	_lume_lui = _omni(Color(0.9, 0.92, 1.0), 6.0, 9.0)
	_mostro = Node3D.new()
	_nodo(_mostro)
	_parti["telaio"] = _metti(DerbyModelli.maglia("mostro"), _mostro)
	_carro = _metti(sk.era80._mesh("auto_argento"), _mostro)
	_parti["sl"] = _metti(DerbyModelli.maglia("sbarre"), _mostro)
	_parti["sl"].rotation.y = PI
	_parti["sr"] = _metti(DerbyModelli.maglia("sbarre"), _mostro)
	_parti["mo"] = _metti(DerbyModelli.maglia("motore"), _mostro)
	for i in 2:
		var l := _metti(DerbyModelli.maglia("sbarra_lunga"), _mostro)
		l.position = Vector3(-BW if i == 0 else BW, 1.7, 0)
		l.rotation.y = PI if i == 0 else 0.0
		l.visible = false
		_lame.append(l)
		var z := _metti(_striscia(), _mostro, _luce(Color(1.0, 0.1, 0.92, 0.8)))
		z.transform = Transform3D(Basis(Vector3(0, 0, 3), Vector3.UP, Vector3(-6 if i == 0 else 6, 0, 0)), Vector3(-BW if i == 0 else BW, 0.06, 0))
		z.visible = false
		_zone_bar.append(z)
	c.gambe(false)
	_zona = _metti(_striscia(1.15), _mostro, _luce(Color(1.0, 0.1, 0.92, 0.8)))
	_zona.visible = false
	var toro := TorusMesh.new()
	toro.inner_radius = 0.92
	toro.outer_radius = 1.0
	toro.rings = 28
	toro.ring_segments = 4
	_cerchio = _metti(toro, null, _luce(Color(1, 1, 1, 0.85)))
	_cerchio.visible = false
	_catena = _molti(DerbyModelli.maglia("anello_catena"), 22, _tinta(2.4))
	var piano := PlaneMesh.new()
	piano.size = Vector2(0.34, 1.0)
	_scie = _molti(piano, SCIE, _luce(Color(0.01, 0.01, 0.012, 0.75)))
	for l: Array in [[Vector3(-26, 34, 26), Color(0.8, 0.84, 1.0), 4.0], [Vector3(24, 30, -30), Color(0.8, 0.7, 0.62), 4.5]]:
		var s := GargoyleAnteprima._luce(sk.vp, centro + l[0], centro, l[1], l[2], false)
		s.spot_angle = 50.0
		s.spot_range = 90.0
		play.nodes.append(s)
		nodi.append(s)


func _omni(col: Color, forza: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	_nodo(l)
	return l


func _molti(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = mat
	out.custom_aabb = AABB(Vector3(-2000, -600, -2000), Vector3(4000, 1200, 4000))
	_nodo(out)
	return out


func _nuova(kind: String, x: float, z: float, a: float) -> Mezzo:
	var q := Mezzo.new()
	q.kind = kind
	q.tinta = rng.randi() % 4
	q.x = x
	q.z = z
	q.a = a
	q.r = MEZZI[kind]["r"]
	q.m = MEZZI[kind]["m"]
	q.node = Node3D.new()
	_nodo(q.node)
	q.corpo = _metti(_maglia_di(q), q.node)
	if kind != "pezzo":
		for s: float in ([0.0] if kind == "moto" else [-0.6, 0.6]):      # i fari: magenta i dannati, bianchi Kilgore
			var f := _metti(BoxMesh.new(), q.node, _luce(Color(1, 1, 1)))
			f.scale = Vector3(0.42, 0.24, 0.1)
			f.position = Vector3(s, 0.8 if kind != "moto" else 0.95, {"auto": 1.88 if q.tinta == 3 else 2.13, "camion": 3.24, "moto": 0.74}[kind])
			f.name = "Faro%d" % int(s > 0)
	return q


func _maglia_di(q: Mezzo) -> ArrayMesh:
	var sana: ArrayMesh = sk.era80._mesh("auto%d" % q.tinta) if q.kind == "auto" else DerbyModelli.maglia("moto_sola" if q.kind == "moto" and q.wreck else q.kind)
	return DerbyModelli.relitto(sana, q.kind + str(q.tinta if q.kind == "auto" else 0)) if q.wreck and q.kind != "pezzo" else sana


func _via(q: Mezzo) -> void:
	nodi.erase(q.node)
	play._free(q.node)


func _scintille(x: float, z: float, n: int, forza := 60.0) -> void:
	sk.burst3d(Vector2(centro.x + x, centro.z + z) * Game.TS, Color(0.95, 0.93, 0.9), n, forza, 0.6)


func _botto(v: float) -> void:
	play.main.snd("boom_big" if v > 0.95 else "slam")


func _affondo(v: float) -> void:
	scossa = maxf(scossa, v)


func _piano(quanto: float) -> void:
	lento = maxf(lento, quanto)


# ------------------------------------------------------------------ comandi
func _comandi() -> Dictionary:
	if play.use_auto:
		var out := {"ax": 0.0, "ay": 0.0, "mano": false, "tira": false, "premi": false}
		out.merge(auto, true)
		return out
	var p: Player = play.main.player
	var spazio := Input.is_physical_key_pressed(KEY_SPACE)
	var mano := spazio or Input.is_action_pressed("dash")
	for pad in Input.get_connected_joypads():
		mano = mano or Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
	# la barra spaziatrice qui e' il freno a mano: non deve anche lanciare il rampino
	var tira := (p.act_held("attack") or p.act_held("heavy")) and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not spazio)
	var premi := tira and not _tenuto
	_tenuto = tira
	var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down")).limit_length(1.0)
	var out := {"ax": dir.x, "ay": -dir.y, "mano": mano, "tira": tira, "premi": premi}
	if not piedi:
		_dove_punta(dir, out)
	return out


## si guida con la sola levetta (o WASD): l'auto va dove si punta, frena e sbanda da se' per girarsi, e se resta contro
## qualcosa fa un pezzo di retromarcia. LT fa la retromarcia
func _dove_punta(dir: Vector2, out: Dictionary) -> void:
	out["ax"] = 0.0
	out["ay"] = -Input.get_action_strength("car_brake")
	if dir.length() < 0.3:
		_fermo = 0.0
		return
	var e := wrapf(atan2(dir.x, dir.y) - me.a, -PI, PI)
	out["ax"] = -clampf(e * 2.4, -1.0, 1.0)
	out["ay"] = 1.0 if absf(e) < 1.1 or Vector2(me.vx, me.vz).length() < 8.0 else 0.45
	out["mano"] = out["mano"] or absf(e) > 1.5
	_fermo = _fermo + _dt if Vector2(me.vx, me.vz).length() < 2.0 else maxf(0.0, _fermo - _dt)
	if _fermo > 0.45:
		_fermo = 0.0
		_retro = 0.7
	_retro -= _dt
	if _retro > 0.0:
		out["ay"] = -1.0
		out["mano"] = false
	if me.vx * sin(me.a) + me.vz * cos(me.a) < 0.0:      # all'indietro lo sterzo gira al contrario
		out["ax"] = -float(out["ax"])


# ------------------------------------------------------------------ il passo
func step(dt: float) -> void:
	_dt = dt
	var prima := t
	t += dt
	play.main.player.tick_flask(dt)
	lampo = maxf(0.0, lampo - dt * 2.0)
	scossa = lerpf(scossa, 0.0, 1.0 - exp(-dt * 7.0))
	match fase:
		"arriva":
			if t > 0.6 and CutSalta.chiesto():
				t = ARRIVO
			_arriva(prima)
			if t >= ARRIVO:
				fase = "lotta"
				t = 0.0
				Coinop.dice(play.main, "INSERT COIN", {"dur": 2.0, "dopo": 0.2, "blink": true, "snd": "buy"})      # il pedaggio
		"torna":
			if t > 0.6 and CutSalta.chiesto():
				t = TORNA
			_ritorno(prima)
			if t >= TORNA:
				c.torna_finita()
				return
		"lotta", "fine":
			var inp := _comandi() if fase == "lotta" else {"ax": 0.0, "ay": 0.0, "mano": false, "tira": false, "premi": false}
			var passi := maxi(1, ceili(dt / 0.018))
			for i in passi:
				_passo(dt / passi, inp)
				inp["premi"] = false
				if play.over != "":
					return
			if fase == "fine" and t >= FINE:
				c.derby_vinto()
				return
	_vista(dt)


func _arriva(prima: float) -> void:
	# i suoni e i contraccolpi della trasformazione: i marcatori della sua timeline, portati sui tempi di questa scena
	var q_anim := c.ap.get_animation("trasforma").length * _trasformato()
	while c.segnale < c.segnali.size() and float(c.segnali[c.segnale][0]) <= q_anim:
		var parti: PackedStringArray = str(c.segnali[c.segnale][1]).split(" ")
		if parti[0] == "suono" and parti.size() > 1:
			play.main.snd(parti[1])
		elif parti[0] == "botto":
			_affondo(1.2)
		c.segnale += 1
	if prima < PASSI.y and t >= PASSI.y:
		play.main.snd("slam")
	if prima < VOLO.x and t >= VOLO.x:      # lo stacco da terra
		var p := c.figura.position - centro
		_scintille(p.x, p.z, 14, 40.0)
		_affondo(0.5)
	for q: Array in [["telaio", PEZZI_QUANDO["telaio"] + CADUTA], ["sl", PEZZI_QUANDO["sl"] + CADUTA], ["sr", PEZZI_QUANDO["sr"] + CADUTA], ["mo", PEZZI_QUANDO["mo"] + CADUTA], ["figura", VOLO.y]]:
		if prima < float(q[1]) and t >= float(q[1]) and float(pezzi.get(q[0], 1.0)) > 0.0:
			_botto(1.0 if q[0] == "figura" else 0.6)
			_affondo(1.2 if q[0] == "figura" else 0.6)
			_scintille(0.0, -2.0, 16)
			if q[0] == "figura":
				play.main.snd2("casellante_fase", "roar")


func _ritorno(prima: float) -> void:
	var lung := c.ap.get_animation("morte").length
	var q_anim := lung * _morte_a()
	while c.segnale < c.segnali.size() and float(c.segnali[c.segnale][0]) <= q_anim:
		var parti: PackedStringArray = str(c.segnali[c.segnale][1]).split(" ")
		if parti[0] == "suono" and parti.size() > 1:
			play.main.snd(parti[1])
		elif parti[0] == "botto":
			_affondo(1.2)
		c.segnale += 1
	if prima < LANCIO.x and t >= LANCIO.x:      # il Carro va in pezzi
		_botto(1.0)
		_affondo(1.4)
		_scintille(bx, bz, 40, 90.0)
	if prima < LANCIO.y and t >= LANCIO.y:      # e lui sbatte sulla Via
		_botto(0.6)
		_affondo(0.9)


func _tocca(x: float, z: float, rad: float) -> Dictionary:
	# dove un cerchio tocca il mostro: normale nel mondo e lato (f davanti, b dietro, l e r i fianchi)
	var s := sin(ba)
	var k := cos(ba)
	var dx := x - bx
	var dz := z - bz
	var lf := dx * s + dz * k
	var ls := -dx * k + dz * s
	var qf := clampf(lf, -BL, BL)
	var qs := clampf(ls, -BW, BW)
	var nf := lf - qf
	var ns := ls - qs
	var d := sqrt(nf * nf + ns * ns)
	if d >= rad:
		return {}
	var lato := ("f" if lf > 0.0 else "b") if absf(lf) / BL > absf(ls) / BW else ("l" if ls > 0.0 else "r")
	var of := lf
	var os := ls
	if d < 0.001:
		if lato == "f" or lato == "b":
			nf = 1.0 if lf > 0.0 else -1.0
			ns = 0.0
			of = nf * (BL + rad)
		else:
			ns = 1.0 if ls > 0.0 else -1.0
			nf = 0.0
			os = ns * (BW + rad)
	else:
		nf /= d
		ns /= d
		of = qf + nf * rad
		os = qs + ns * rad
	return {"lato": lato, "nx": nf * s - ns * k, "nz": nf * k + ns * s, "x": bx + of * s - os * k, "z": bz + of * k + os * s}


## il danno va al pezzo che sta da quel lato; caduto quello, al cannone, poi alla cabina. I pezzi grossi chiedono il rottame
func _smonta(danno: float, lato: String, x: float, z: float, grosso: bool) -> void:
	if fase != "lotta":
		return
	var k: String = {"l": "sl", "r": "sr", "b": "mo", "f": ""}[lato]
	if k == "" and pezzi["ca"] > 0.0 and grosso:      # un rottame contro la lama: la forza passa al primo pezzo che regge ancora
		danno *= 0.5
		for q: String in ["sl", "sr", "mo"]:
			if pezzi[q] > 0.0:
				k = q
				break
		if k == "":
			k = "ca"
	if k == "" and pezzi["ca"] > 0.0:      # la lama davanti tiene
		play.main.snd2("derby_lama", "urto_metallo")
		_scintille(x, z, 8, 40.0)
		return
	if k == "" or pezzi[k] <= 0.0:
		k = "ca" if pezzi["ca"] > 0.0 else "cab"
	if not grosso and k in ["mo", "ca", "cab"]:
		danno *= 0.4
	if bst == "stordito":
		danno *= 1.5
	pezzi[k] -= danno
	flash[k] = 1.0
	stat["colpi"] += 1
	play.main.snd2("colpo_casellante", "colpo_default")
	_botto(clampf(danno / 8.0, 0.4, 0.9))
	_scintille(x, z, 10 + int(danno * 2.0), 60.0 + danno * 5.0)
	_affondo(0.25 + danno * 0.08)
	if pezzi[k] > 0.0:
		return
	pezzi[k] = 0.0
	_piano(0.45)
	_botto(1.3)
	play.main.snd2("derby_pezzo", "rottura_metallo")
	_affondo(1.6)
	_scintille(x, z, 28, 130.0)
	lampo = 1.0
	if k != "cab":      # il pezzo strappato resta a terra: e' una munizione
		var o := _nuova("pezzo", bx, bz, rng.randf() * TAU)
		var a := atan2(me.x - bx, me.z - bz) + rng.randf_range(-1.0, 1.0)
		_distruggi(o, sin(a) * 15.0, cos(a) * 15.0)
		o.vy = 13.0
		o.cool = 0.6
		cars.append(o)
		return
	fase = "fine"
	t = 0.0
	rope = null
	for q in cars:
		q.hook = false
		if q.foe:
			_distruggi(q, q.vx, q.vz)
	for s: Dictionary in shots:
		nodi.erase(s["node"])
		play._free(s["node"])
	shots.clear()
	play.main.snd2("morte_casellante", "boom_big")
	for i in 22:      # il resto: il pedaggio era il Carro
		var n := _metti(DerbyModelli.maglia("moneta"))
		_monete.append({"node": n, "p": Vector3(bx + rng.randf_range(-2, 2), 2.0, bz + rng.randf_range(-2, 2)),
				"v": Vector3((me.x - bx) * 0.35 + rng.randf_range(-5, 5), rng.randf_range(6, 13), (me.z - bz) * 0.35 + rng.randf_range(-5, 5))})


## quanti pezzi ha gia' perso, a coppie: piu' e' smontato, piu' dannati arrivano
func _furia() -> int:
	var persi := 0
	for k: String in pezzi:
		persi += int(pezzi[k] <= 0.0)
	return mini(2, persi >> 1)


func _brucia(q: Mezzo) -> void:
	q.wreck = true
	q.foe = false
	q.corpo.mesh = _maglia_di(q)
	q.corpo.material_override = _tinta(2.4)
	for f in q.node.get_children():
		if str(f.name).begins_with("Faro"):
			(f as Node3D).visible = false
	if q.fuoco == null and q.kind != "pezzo":
		q.fuoco = _metti(DerbyModelli.maglia("fiamma"), q.node)
		q.fuoco.position = Vector3(0, float(MEZZI[q.kind]["tetto"]) * 0.75, 0.9 if q.kind == "auto" else 0.0)


func _distruggi(q: Mezzo, vx: float, vz: float) -> void:
	_brucia(q)
	q.vx = vx
	q.vz = vz
	q.vy = rng.randf_range(5.0, 9.0)
	q.y = 0.1
	q.spin = rng.randf_range(-7.0, 7.0)
	q.t = 0.0
	_scintille(q.x, q.z, 20, 90.0)
	_botto(0.7)


func _ferito(danno := 1.5) -> void:
	if inv > 0.0 or fase != "lotta" or play.over != "":
		return
	stat["subiti"] += 1
	inv = 0.9
	_botto(0.6)
	play.main.snd("hit")
	_scintille(me.x, me.z, 14, 70.0)
	_affondo(0.7 + danno * 0.25)
	_piano(0.08)
	if piedi:
		var p: Player = play.main.player
		p.inv = 0.0
		p.hurt(p.max_hp * A_PIEDI, Vector2.ZERO)      # a zero il gioco chiama play.die()
		return
	hp -= danno
	if hp > 0.0:
		return
	# l'auto salta: si resta a piedi
	piedi = true
	stat["a_piedi"] += 1
	inv = 2.0
	if rope != null:
		rope.hook = false
		rope = null
	_distruggi(me, me.vx, me.vz)
	cars.append(me)
	var io := Mezzo.new()
	io.kind = "piedi"
	io.x = me.x
	io.z = me.z
	io.a = me.a
	io.r = 0.5
	io.m = 0.3
	me = io
	_piano(0.6)
	_botto(1.3)


func _cerca() -> Mezzo:
	var meglio := 8.0 if piedi else 9.0
	var out: Mezzo = null
	for q in cars:
		if piedi and q.kind == "pezzo":
			continue
		var d := Vector2(q.x - me.x, q.z - me.z).length() - (0.8 if q.wreck else 0.0)
		if d < meglio and q.y < 2.5:
			meglio = d
			out = q
	return out


func _passo(dt0: float, inp: Dictionary) -> void:
	lento = maxf(0.0, lento - dt0)
	var dt := dt0 * 0.22 if lento > 0.0 else dt0
	var vivo := fase == "lotta"
	inv = maxf(0.0, inv - dt)
	ram_cd = maxf(0.0, ram_cd - dt)
	salto = maxf(0.0, salto - dt0 * 3.5)
	sparo += dt
	near = null if rope != null else _cerca()
	if piedi:
		_a_piedi(dt, inp, vivo)
	else:
		_guida(dt, inp, vivo)
	if play.over != "":
		return
	_bordo(me, 1.5, true)
	_dannati(dt, vivo)
	_auto(dt)
	if play.over != "":
		return
	_contro_mostro()
	if play.over != "":
		return
	_lui(dt, dt0, vivo)
	_cannonate(dt)
	for i in range(cars.size() - 1, -1, -1):
		if cars[i].gone:
			if rope == cars[i]:
				rope = null
			_via(cars[i])
			cars.remove_at(i)
	# la camera sta fra i due, un poco avanti
	var k := minf(1.0, dt0 * 4.0)
	fuoco.x = lerpf(fuoco.x, me.x * 0.72 + bx * 0.28 + me.vx * 0.15, k)
	fuoco.y = lerpf(fuoco.y, me.z * 0.72 + bz * 0.28 - 2.0 + me.vz * 0.15, k)
	fuoco = fuoco.limit_length(15.0)


func _a_piedi(dt: float, inp: Dictionary, vivo: bool) -> void:
	if not vivo:
		me.vx = 0.0
		me.vz = 0.0
		return
	var v := Vector2(inp["ax"], -float(inp["ay"])).limit_length(1.0) * 8.0
	me.vx = v.x
	me.vz = v.y
	me.x += v.x * dt
	me.z += v.y * dt
	if absf(v.x) > 0.5:
		guarda = signf(v.x)
	if not inp["premi"] or near == null:
		return
	# si prende l'auto piu' vicina: chi c'e' al volante, o il fuoco, non conta
	var q := near
	cars.erase(q)
	salto = 1.0
	salto_da = Vector3(me.x, 0, me.z)
	q.foe = false
	q.wreck = false
	q.y = 0.0
	q.vy = 0.0
	q.roll = 0.0
	q.spin = 0.0
	q.dmg = 0.0
	q.free = 0.0
	q.corpo.mesh = _maglia_di(q)
	if q.fuoco != null:
		q.fuoco.queue_free()
		q.fuoco = null
	for f in q.node.get_children():
		if str(f.name).begins_with("Faro"):
			(f as Node3D).visible = true
	me = q
	me.corpo.material_override = _tinta(6.0)
	piedi = false
	hp = MEZZI[q.kind]["hp"]
	inv = 1.4
	play.main.snd("roll")
	_botto(0.5)
	_affondo(0.5)
	_piano(0.15)


func _guida(dt: float, inp: Dictionary, vivo: bool) -> void:
	var mz: Dictionary = MEZZI[me.kind]
	var fx := sin(me.a)
	var fz := cos(me.a)
	var f := me.vx * fx + me.vz * fz
	var l := me.vx * fz - me.vz * fx
	var ax: float = inp["ax"]
	var ay: float = inp["ay"]
	var mano: bool = vivo and inp["mano"]
	if vivo:
		f = clampf(f + ay * (float(mz["acc"]) if ay > 0.0 else 22.0) * dt, -11.0, mz["v"])
		var s := clampf(absf(f) / 7.0, 0.0, 1.0) * (1.45 if mano else 1.0) * (-1.0 if f < 0.0 else 1.0)
		me.a -= ax * float(mz["st"]) * s * dt
	f *= exp(-dt * (0.25 if absf(ay) > 0.05 else 1.1))
	l *= exp(-dt * (0.7 if mano else float(mz["grip"])))
	me.vx = fx * f + fz * l
	me.vz = fz * f - fx * l
	me.slip = absf(l)
	me.x += me.vx * dt
	me.z += me.vz * dt
	me.pitch = lerpf(me.pitch, -ay * 0.05, minf(1.0, dt * 6.0))
	me.roll = lerpf(me.roll, clampf(l * -0.03, -0.16, 0.16), minf(1.0, dt * 7.0))
	if me.slip > 3.0:
		for s: float in [-1.0, 1.0]:
			_scia(me.x - fx * 1.3 + fz * s * 0.8, me.z - fz * 1.3 - fx * s * 0.8, atan2(me.vx, me.vz), maxf(0.3, Vector2(me.vx, me.vz).length() * dt * 1.4))
	# il rampino
	if vivo and inp["premi"] and near != null:
		rope = near
		rope_l = clampf(Vector2(rope.x - me.x, rope.z - me.z).length(), 3.6, 5.6)
		rope_t = 0.0
		rope.foe = false
		rope.hook = true
		play.main.snd2("derby_aggancia", "urto_metallo")
	if rope == null:
		return
	rope_t += dt
	var q := rope
	var dx := q.x - me.x
	var dz := q.z - me.z
	var d := maxf(0.001, sqrt(dx * dx + dz * dz))
	if d > rope_l:
		var nx := dx / d
		var nz := dz / d
		var rv := (q.vx - me.vx) * nx + (q.vz - me.vz) * nz
		if rv > 0.0:
			q.vx -= nx * rv
			q.vz -= nz * rv
			me.vx += nx * rv * 0.07 * q.m
			me.vz += nz * rv * 0.07 * q.m
		q.x -= nx * (d - rope_l)
		q.z -= nz * (d - rope_l)
		var tv := q.vx * -nz + q.vz * nx      # in curva la palla prende velocita'
		if absf(tv) < 24.0:
			q.vx += -nz * tv * 0.9 * dt
			q.vz += nx * tv * 0.9 * dt
	if inp["tira"] and vivo:
		return
	# lasciato: vola verso di lui, dovunque stesse andando; solo chi lascia dalla parte opposta sbaglia
	stat["lanci"] += 1
	q.hook = false
	q.free = 1.6
	var a := atan2(q.vx, q.vz)
	var e := wrapf(atan2(bx - q.x, bz - q.z) - a, -PI, PI)
	var lontano := Vector2(bx - q.x, bz - q.z).length()
	var v := Vector2(q.vx, q.vz).length() * 1.35
	if absf(e) < 2.1 and lontano < 26.0:
		v = maxf(v, 20.0)
		var va := lontano / v      # dove sara' lui quando arriva
		a = atan2(bx + bvx * va * 0.7 - q.x, bz + bvz * va * 0.7 - q.z)
	q.vx = sin(a) * v
	q.vz = cos(a) * v
	rope = null
	play.main.snd("swing")


func _bordo(q: Mezzo, margine: float, mio := false) -> void:
	var d := Vector2(q.x, q.z).length()
	if d <= AR - margine:
		return
	var nx := q.x / d
	var nz := q.z / d
	var v := q.vx * nx + q.vz * nz
	q.x = nx * (AR - margine)
	q.z = nz * (AR - margine)
	if v > 0.0:
		q.vx -= nx * v * 1.5
		q.vz -= nz * v * 1.5
		if v > 7.0 and (mio or q.hook):
			_scintille(q.x, q.z, 7)
			play.main.snd2("derby_guardrail", "urto_metallo")
			_affondo(0.3)


func _dannati(dt: float, vivo: bool) -> void:
	spawn -= dt
	var f := _furia()
	var quanti := 0
	for q in cars:
		quanti += int(q.foe)
	if not vivo or spawn > 0.0 or quanti >= [1, 2, 3][f] or cars.size() >= 18:
		return
	spawn = [4.6, 3.8, 3.2][f]
	var a := atan2(me.x, me.z) + rng.randf_range(1.6, 4.6)
	var r := rng.randf()
	var q := _nuova("camion" if r < 0.2 else ("moto" if r < 0.42 else "auto"), sin(a) * (AR - 2.0), cos(a) * (AR - 2.0), a + PI)
	q.foe = true
	cars.append(q)


func _auto(dt: float) -> void:
	var f := _furia()
	for q in cars:
		q.t += dt
		q.cool -= dt
		q.free = maxf(0.0, q.free - dt)
		if q.foe:
			q.stordito -= dt
			var mira := Vector2(me.x + me.vx * 0.35, me.z + me.vz * 0.35)
			if Vector2(q.x - bx, q.z - bz).length() < 8.0:      # girano attorno al padrone, non gli vanno addosso
				mira = Vector2(q.x + (q.x - bx) + (q.z - bz), q.z + (q.z - bz) - (q.x - bx))
			var e := 0.0 if q.stordito > 0.0 else wrapf(atan2(mira.x - q.x, mira.y - q.z) - q.a, -PI, PI)
			q.a += clampf(e, -1.0, 1.0) * 2.0 * dt
			var v := (13.5 if q.kind == "moto" else (9.5 if q.kind == "camion" else 11.5)) + f * 0.8
			q.vx = lerpf(q.vx, sin(q.a) * v, minf(1.0, dt * 3.0))
			q.vz = lerpf(q.vz, cos(q.a) * v, minf(1.0, dt * 3.0))
		else:
			var fr := exp(-dt * (0.25 if q.hook else (0.35 if q.free > 0.0 else (0.2 if q.y > 0.0 else 2.6))))
			q.vx *= fr
			q.vz *= fr
			if q.y > 0.0 or q.vy > 0.0:
				q.vy -= 26.0 * dt
				q.y += q.vy * dt
				q.roll += q.spin * dt
				if q.y <= 0.0:
					q.y = 0.0
					if q.vy < -6.0:
						q.vy *= -0.35
						q.y = 0.05
					else:
						q.vy = 0.0
						q.roll = PI * roundf(q.roll / PI)
			if q.hook or q.free > 0.0:
				q.a += dt * Vector2(q.vx, q.vz).length() * 0.22
			if q.wreck and q.t > 45.0 and not q.hook:
				q.gone = true
		q.x += q.vx * dt
		q.z += q.vz * dt
		_bordo(q, 1.5)
		_auto_mostro(q)
		if (q.hook or q.free > 0.0) and not q.gone:
			_strage(q)
		if not q.hook and not q.gone and q.y < 1.6 and q.cool < 0.0:
			_auto_noi(q)
			if play.over != "":
				return
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var a := cars[i]
			var b := cars[j]
			if a.hook or b.hook:
				continue
			var dx := b.x - a.x
			var dz := b.z - a.z
			var d := maxf(0.001, sqrt(dx * dx + dz * dz))
			var r := (a.r + b.r) * 0.92
			if d < r:
				var k := (r - d) * 0.5 / d
				a.x -= dx * k
				a.z -= dz * k
				b.x += dx * k
				b.z += dz * k


## contro il Casellante conta la velocita' della palla demolitrice
func _auto_mostro(q: Mezzo) -> void:
	if q.y >= 6.0:
		return
	var h := _tocca(q.x, q.z, q.r)
	if h.is_empty():
		return
	var nx: float = h["nx"]
	var nz: float = h["nz"]
	var v := Vector2(q.vx, q.vz).length()
	var b := bvx * nx + bvz * nz
	if (q.hook or q.free > 0.0) and v > 9.0 and q.cool < 0.0:
		var danno := clampf((v - 6.0) * 0.5 * (0.55 + 0.45 * q.m), 2.0, 14.0)
		_smonta(danno, h["lato"], q.x, q.z, true)
		_piano(0.2 if danno > 6.0 else 0.1)
		if q.hook:
			rope = null
		q.hook = false
		q.free = 0.0
		q.cool = 0.5
		if danno > 6.0 and q.kind != "pezzo":
			q.gone = true
			_scintille(q.x, q.z, 28, 120.0)
		else:
			_distruggi(q, nx * 9.0, nz * 9.0)
		return
	q.x = h["x"]
	q.z = h["z"]
	if bv > 9.0 and b > 5.0 and q.cool < 0.0 and not q.hook:      # in carica travolge anche i suoi
		_distruggi(q, nx * 16.0, nz * 16.0)
		q.cool = 0.5
	elif q.vx * nx + q.vz * nz < b:
		var s := b - (q.vx * nx + q.vz * nz)
		q.vx += nx * s * 1.3
		q.vz += nz * s * 1.3


## la palla contro i dannati: strage a catena
func _strage(q: Mezzo) -> void:
	if Vector2(q.vx, q.vz).length() <= 6.0:
		return
	for o in cars:
		if o == q or o.gone or o.y >= 2.0 or o.cool >= 0.0 or Vector2(o.x - q.x, o.z - q.z).length() >= o.r + q.r + 0.25:
			continue
		var era := o.foe
		_distruggi(o, q.vx * 1.15 + (o.x - q.x) * 2.0, q.vz * 1.15 + (o.z - q.z) * 2.0)
		o.cool = 0.4
		o.free = 0.9
		if era:
			_piano(0.07)
			_affondo(0.5)


## chi arriva di muso fa male, chi e' preso di fianco lo subisce
func _auto_noi(q: Mezzo) -> void:
	var dx := q.x - me.x
	var dz := q.z - me.z
	var d := maxf(0.001, sqrt(dx * dx + dz * dz))
	if d >= q.r + me.r:
		return
	var nx := dx / d
	var nz := dz / d
	var a := me.vx * nx + me.vz * nz
	var b := -(q.vx * nx + q.vz * nz)
	q.x = me.x + nx * (q.r + me.r)
	q.z = me.z + nz * (q.r + me.r)
	q.cool = 0.35
	var mio := sin(me.a) * nx + cos(me.a) * nz
	var suo := -(sin(q.a) * nx + cos(q.a) * nz)
	if piedi:
		if q.foe:
			_ferito()
	elif a > 7.0 and mio > 0.55 and a > b * 0.7:
		q.dmg += (a - 3.0) / 7.0 / q.m
		var k := (a + 4.0) / sqrt(q.m)
		if not q.foe or q.dmg > 1.0:
			_distruggi(q, nx * k, nz * k)
			q.free = 0.8
			_piano(0.07)
		else:
			q.vx = nx * k
			q.vz = nz * k
			q.stordito = 0.9
			q.a += rng.randf_range(-1.0, 1.0)
			_botto(0.5)
			_scintille(q.x, q.z, 12)
		me.vx -= nx * a * 0.35 * q.m
		me.vz -= nz * a * 0.35 * q.m
		_affondo(0.6)
	elif q.foe and b > 5.0 and suo > 0.5:
		me.vx -= nx * b * 0.8
		me.vz -= nz * b * 0.8
		q.vx = nx * 5.0
		q.vz = nz * 5.0
		q.stordito = 0.8
		_ferito((0.4 if mio > 0.55 else 1.0) * sqrt(q.m))
	else:
		q.vx += nx * 5.0
		q.vz += nz * 5.0


func _contro_mostro() -> void:
	var h := _tocca(me.x, me.z, me.r)
	if h.is_empty() or fase != "lotta":
		return
	var nx: float = h["nx"]
	var nz: float = h["nz"]
	var a := -(me.vx * nx + me.vz * nz)
	var b := bvx * nx + bvz * nz
	var mio := -(sin(me.a) * nx + cos(me.a) * nz)
	me.x = h["x"]
	me.z = h["z"]
	if a + b > 0.0:
		me.vx += nx * (a + b) * 1.45
		me.vz += nz * (a + b) * 1.45
	if piedi:
		if bv > 3.0:
			_ferito()
	elif b > 7.5 and h["lato"] == "f":      # la lama
		_ferito(3.4 if bst == "carica" else 1.6)
		me.vx += nx * 8.0
		me.vz += nz * 8.0
		if inv > 0.85:
			bst = "indietro"
			bt = 1.1
			bv = -8.0
	elif a > 7.0 and mio > 0.5 and ram_cd <= 0.0:      # la sportellata
		ram_cd = 0.35
		_smonta((a - 4.0) * 0.62 * sqrt(me.m), h["lato"], me.x - nx, me.z - nz, false)
		_piano(0.09)
		if h["lato"] == "f":
			_ferito(1.0)


# ------------------------------------------------------------------ lui
func _lui(dt: float, dt0: float, vivo: bool) -> void:
	var ultimo: bool = pezzi["ca"] <= 0.0
	var motore: bool = pezzi["mo"] > 0.0
	var dx := me.x - bx
	var dz := me.z - bz
	var d := maxf(0.001, sqrt(dx * dx + dz * dz))
	var e := wrapf(atan2(dx, dz) - ba, -PI, PI)
	for k: String in flash:
		flash[k] = maxf(0.0, float(flash[k]) - dt0 * 4.0)
	var tv := 0.0
	var gira := 0.0
	if vivo:
		bt -= dt
		match bst:
			"caccia":
				vicino = vicino + dt if d < 8.5 else 0.0
				if vicino > 1.0:      # chi gli sta incollato: indietreggia per riprendere la mira
					vicino = 0.0
					bst = "indietro"
					bt = 1.5
				tv = 5.5 if d < 10.0 else (10.5 if motore else 8.0)
				gira = 1.7 if ultimo else 1.2
				if bt < 0.0 and absf(e) < 0.4 and d > 8.0:
					bst = "mira"
					bt = 0.85 if ultimo else 1.15
					play.main.snd2("casellante_carica", "aracron_tubo_carica")
			"indietro":
				tv = -8.0
				if bt < 0.0:
					bst = "caccia"
					bt = rng.randf_range(1.6, 3.0)
			"mira":
				gira = 1.9 if bt > 0.3 else 0.0
				if bt < 0.0:
					bst = "carica"
					bt = 2.0
					bv = 12.0
					play.main.snd2("derby_carica", "roar")
			"carica":
				tv = 27.0 if motore else 20.0
				gira = 0.22
				if bt < 0.0:
					bst = "caccia"
					bt = rng.randf_range(2.8, 4.4)
			_:
				if bt < 0.0:
					bst = "caccia"
					bt = rng.randf_range(1.0, 1.9) if ultimo else rng.randf_range(2.0, 3.4)
	ba += clampf(e * 2.0, -1.0, 1.0) * gira * dt
	bv = lerpf(bv, tv, minf(1.0, dt * (4.0 if bst == "carica" else 2.2)))
	bvx = sin(ba) * bv
	bvz = cos(ba) * bv
	bx += bvx * dt
	bz += bvz * dt
	var q := Vector2(bx, bz).length()
	if q > AR - 4.6:
		var nx := bx / q
		var nz := bz / q
		bx = nx * (AR - 4.6)
		bz = nz * (AR - 4.6)
		if bst == "carica" and bvx * nx + bvz * nz > 9.0:      # si schianta sul guardrail: e' il momento
			bst = "stordito"
			bt = 3.0
			bv = 0.0
			_scintille(bx + nx * 4.0, bz + nz * 4.0, 28, 120.0)
			_botto(1.3)
			_affondo(1.5)
			_piano(0.2)
	if not vivo:
		return
	# le sbarre ai fianchi scattano su chi gli si affianca
	var f := dx * sin(ba) + dz * cos(ba)
	var l := -dx * cos(ba) + dz * sin(ba)
	for i in 2:
		var b: Dictionary = bar[i]
		var sg := -1.0 if i else 1.0
		if pezzi["sr" if i else "sl"] <= 0.0 or bst == "stordito":
			b["t"] = 0.0
			continue
		b["cd"] -= dt
		if b["t"] <= 0.0 and b["cd"] < 0.0 and l * sg > 0.0 and l * sg < 8.0 and absf(f) < 4.5:
			b["t"] = 0.001
			b["hit"] = false
		if b["t"] <= 0.0:
			continue
		b["t"] += dt
		if b["t"] > 0.55 and b["t"] < 0.85:
			if not b["hit"]:
				b["hit"] = true
				play.main.snd2("casellante_spazzata", "swing")
			if l * sg > 0.0 and l * sg < BW + 6.0 and absf(f) < 3.2 and inv <= 0.0:
				me.vx -= cos(ba) * sg * 15.0
				me.vz += sin(ba) * sg * 15.0
				_ferito(1.6)
				if play.over != "":
					return
		if b["t"] > 1.3:
			b["t"] = 0.0
			b["cd"] = rng.randf_range(1.4, 2.4)
	# il cannone
	if ultimo or bst != "caccia":
		charge = 0.0
		return
	atk -= dt
	charge = clampf(1.0 - atk / 0.8, 0.0, 1.0)
	if atk >= 0.0:
		return
	var a := atan2(dx + me.vx * 0.55, dz + me.vz * 0.55)
	var n := 1 if _furia() > 0 else 0
	for i in range(-n, n + 1):
		shots.append({"x": bx, "z": bz, "a": a + i * 0.22, "t": 0.0, "node": _metti(DerbyModelli.maglia("palla"))})
	play.main.snd("boom_big")
	atk = rng.randf_range(3.0, 4.2) - _furia() * 0.5
	charge = 0.0
	sparo = 0.0


func _cannonate(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s["x"] += sin(s["a"]) * 17.0 * dt
		s["z"] += cos(s["a"]) * 17.0 * dt
		s["t"] += dt
		var via: bool = Vector2(s["x"], s["z"]).length() > AR
		if Vector2(s["x"] - me.x, s["z"] - me.z).length() < me.r + 0.4:
			via = true
			_ferito()
		for q in cars:
			if via or s["t"] < 0.12 or Vector2(s["x"] - q.x, s["z"] - q.z).length() >= q.r + 0.3:
				continue
			via = true
			if q.hook:
				_scintille(q.x, q.z, 12)
			else:
				_distruggi(q, sin(s["a"]) * 12.0, cos(s["a"]) * 12.0)
		if play.over != "":
			return
		if via:
			nodi.erase(s["node"])
			play._free(s["node"])
			shots.remove_at(i)


# ------------------------------------------------------------------ cio' che si vede
func _scia(x: float, z: float, a: float, lungo: float) -> void:
	_scie.multimesh.set_instance_transform(_scia_n, Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1, 1, lungo)), _mondo(x, z, 0.045)))
	_scia_n = (_scia_n + 1) % SCIE


## quanto e' gia' caduto al suo posto un pezzo (l'arrivo): 0 = lassu', 1 = a posto
func _caduto(quando: float) -> float:
	return 1.0 if not _in_scena() else smoothstep(0.0, 1.0, clampf((_tv() - quando) / CADUTA, 0.0, 1.0))


func _vista(dt: float) -> void:
	# il futuro sostituisce il piazzale: prima l'asfalto, poi il guardrail tutt'attorno
	var su := _fra(Vector2(SALITA.x, SALITA.x + 1.6))
	for n in nodi:      # le luci dell'arena si accendono con lei, non di colpo
		if is_instance_valid(n) and n is Light3D:
			var l := n as Light3D
			if not l.has_meta("piena"):
				l.set_meta("piena", l.light_energy)
			l.light_energy = float(l.get_meta("piena")) * su
	if _in_scena():      # il bianco e nero va e viene insieme alla visuale
		c.bn.set_shader_parameter("bn", _fra(SALITA))
		c.bn.set_shader_parameter("contrasto", lerpf(1.3, 1.05, _fra(SALITA)))
	RenderingServer.global_shader_parameter_set("w3d_derby", Vector4(centro.x, centro.z, LIBERO * su, 0.0))
	_vista_mostro(dt)
	var tutti: Array[Mezzo] = cars.duplicate()
	if not piedi:
		tutti.append(me)
	for q in tutti:
		q.node.visible = su > 0.0 and (q != me or not _in_scena() or _tv() > ENTRA.x)
		var alza := q.r * 0.55 * absf(sin(q.roll)) + (float(MEZZI[q.kind]["tetto"]) if absf(wrapf(q.roll, -PI, PI)) > 2.0 else 0.0)
		q.node.transform = Transform3D(Basis.from_euler(Vector3(q.pitch, q.a, q.roll)), _mondo(q.x, q.z + (14.0 * (1.0 - _fra(ENTRA)) if q == me else 0.0), q.y + alza - 1.2 * (1.0 - su) + (0.7 if q.kind == "pezzo" else 0.0)))
		if q.fuoco != null:
			q.fuoco.scale = Vector3.ONE * (0.9 + 0.35 * sin(c.clock * 17.0 + q.x))
		if q.foe or q == me:
			for f in q.node.get_children():
				if str(f.name).begins_with("Faro"):
					((f as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1) if q == me else Color(1.0, 0.14, 0.72)
	_vista_eroe(su)
	_cerchio.visible = near != null and fase == "lotta"
	if _cerchio.visible:
		_cerchio.transform = Transform3D(Basis.from_scale(Vector3(near.r * 1.35, 1.0, near.r * 1.35)), _mondo(near.x, near.z, 0.12))
	for s: Dictionary in shots:
		(s["node"] as Node3D).transform = Transform3D(Basis(Vector3.UP, float(s["t"]) * 9.0), _mondo(s["x"], s["z"], 1.0))
	for q: Dictionary in _monete:
		if q["p"].y > 0.3 or q["v"].y > 0.0:
			q["v"].y -= 26.0 * dt
			q["p"] += q["v"] * dt
			if q["p"].y <= 0.3:
				q["p"].y = 0.3
				q["v"] = Vector3(q["v"].x * 0.7, absf(q["v"].y) * 0.35 if q["v"].y < -4.0 else 0.0, q["v"].z * 0.7)
		else:
			q["v"] *= exp(-dt * 0.8)
			q["p"] += q["v"] * dt
		(q["node"] as Node3D).transform = Transform3D(Basis(Vector3.UP, atan2(q["v"].x, q["v"].z) + PI * 0.5), _mondo(q["p"].x, q["p"].z, q["p"].y))


func _vista_mostro(_dt: float) -> void:
	var giu := 1.0 if fase == "torna" else (minf(1.0, t * 0.35) if fase == "fine" else 0.0)
	_mostro.visible = fase != "torna" or t < LANCIO.x      # il Carro e' perso: va in pezzi e non resta
	var trema := sin(c.clock * 40.0) * 0.03 if bst == "mira" else 0.0
	# prima e' il Carro fermo in mezzo al piazzale; fatta la fusione, il mostro arretra al suo posto
	var indietro := 1.0 if fase == "torna" else _fra(Vector2(VOLO.y + 0.2, ARRIVO - 0.2))      # battuto, resta dov'e'
	var z := lerpf(-2.0, bz, indietro)
	_mostro.transform = Transform3D(Basis.from_euler(Vector3(trema, ba * indietro, giu * 0.12)), _mondo(bx * indietro, z, -giu * 0.5))
	for k: String in ["telaio", "sl", "sr", "mo"]:
		var n: Node3D = _parti[k]
		var q := _caduto(PEZZI_QUANDO[k])
		n.visible = q > 0.0 and float(pezzi.get(k, 1.0)) > 0.0
		# il casello si smembra e si stringe sul Carro: ogni pezzo arriva dalla sua parte
		var da: Vector3 = {"telaio": Vector3(0, -3.0, 0), "sl": Vector3(-13, 3, 0), "sr": Vector3(13, 3, 0), "mo": Vector3(0, 4, -14)}[k]
		n.position = Vector3(0, 1.75 if k == "mo" else 0.0, -4.0 if k == "mo" else 0.0) + da * (1.0 - q)
		n.scale = Vector3.ONE * (1.0 + 0.14 * float(flash.get(k, 0.0)))
	# il Carro d'Argento: prima e' li' fermo, poi il telaio se lo prende e diventa il muso
	var preso := _caduto(PEZZI_QUANDO["telaio"])
	_carro.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 1.25, preso)), Vector3(0, lerpf(0.0, 1.1, preso), lerpf(0.0, 2.35, preso)))
	_carro.scale *= 1.0 + 0.1 * float(flash.get("cab", 0.0))
	for i in 2:
		var bt_: float = bar[i]["t"]
		var fuori := clampf(1.0 - absf(bt_ - 0.75) / 0.5, 0.0, 1.0) if bt_ > 0.55 else 0.0
		(_lame[i] as Node3D).visible = fuori > 0.05
		(_lame[i] as Node3D).scale = Vector3(maxf(0.05, fuori), 1, 1)
		if fuori > 0.05:
			(_parti["sr" if i else "sl"] as Node3D).visible = false
		(_zone_bar[i] as Node3D).visible = bt_ > 0.0 and bt_ < 0.85 and fase == "lotta"
	_zona.visible = bst == "mira" and fase == "lotta"
	if _zona.visible:
		var k := clampf(1.0 - bt / 0.9, 0.05, 1.0)
		_zona.transform = Transform3D(Basis(Vector3(2.1, 0, 0), Vector3.UP, Vector3(0, 0, 34.0 * k)), Vector3(0, 0.05, BL + 0.4))
	# il gabelliere spunta dal tetto dalla vita in su, e si gira verso Kilgore
	var a_terra := (fase == "arriva" and t < VOLO.y) or (fase == "torna" and t >= LANCIO.x)      # non e' (o non e' piu') nel casello
	c.figura.visible = true
	c.gambe(a_terra)
	var ora := c.clock
	# le stesse fusioni delle scene (_posa): fra attesa, sbarra e cannone il corpo ci arriva in due decimi, non di scatto
	if fase == "lotta" and bst == "stordito":
		if _stordito_da < 0.0:
			_stordito_da = ora
		# il muso si pianta e lui ci si rovescia sopra: piegato in due, ansima, e si tira su solo alla fine
		var da := ora - _stordito_da
		_posa("spazzata", 1.64 + 0.36 * smoothstep(0.0, 0.7, da) + 0.09 * sin(maxf(0.0, da - 0.7) * 5.0))
	elif fase == "lotta" and (bar[0]["t"] > 0.0 or bar[1]["t"] > 0.0):
		_posa("spazzata", 0.9 + minf(0.85, maxf(bar[0]["t"], bar[1]["t"]) * 0.75))
	elif fase == "lotta" and sparo < 0.45:
		_posa("cannone", 1.42 + sparo * 0.75)
	elif fase == "lotta" and charge > 0.0:
		_posa("cannone", 0.6 + charge * 0.8)
	elif a_terra:
		pass      # ci pensa _lui_in_scena
	else:
		_posa("attesa", ora)
	if bst != "stordito":
		_stordito_da = -1.0
	if not a_terra:
		c.armi(pezzi["sl"] > 0.0 or pezzi["sr"] > 0.0, pezzi["ca"] > 0.0)
	var bersaglio := atan2(me.x - bx, me.z - bz) - ba
	if bst == "stordito":
		bersaglio = torre      # non cerca piu' Kilgore
	if fase == "lotta":
		torre = lerp_angle(torre, bersaglio, 0.12)
	var vita := (c.figura.get_node("Bacino") as Node3D).position.y * Casellante.SCALA * GRANDE
	var b := _mostro.transform.basis * Basis(Vector3.UP, torre - PI * 0.5)
	if fase == "arriva" and t >= VOLO.y:      # e' atterrato di spalle: si volta verso Kilgore
		b = b * Basis(Vector3.UP, PI * (1.0 - smoothstep(0.0, 1.0, clampf((t - VOLO.y - 0.25) / 0.8, 0.0, 1.0))))
	if bst == "stordito":
		var urto := maxf(0.0, ora - _stordito_da)      # il contraccolpo dondola e si spegne
		b = b * Basis(Vector3.RIGHT, 0.24 * exp(-urto * 1.9) * cos(urto * 7.0) * smoothstep(0.0, 0.1, urto))
	var alto := TORRE - vita - giu * 2.5
	c.figura.transform = Transform3D(b.scaled_local(Vector3.ONE * Casellante.SCALA * GRANDE * (1.0 + 0.08 * float(flash.get("ca", 0.0)))), _mostro.transform * Vector3(0, alto + 0.4, -1.0))
	if a_terra:
		_lui_in_scena(c.figura.transform)
	elif fase != "arriva":
		_lui_tetto = c.figura.transform
	_lume_lui.position = (c.figura.position + Vector3(0, 3.0, 0) if a_terra else _mostro.transform * Vector3(0, 5.0, -1.0)) + Vector3(-2.0, 2.5, 3.0)
	if fase == "fine" and int(ora * 12.0) % 3 == 0:
		_scintille(bx + rng.randf_range(-2, 2), bz + rng.randf_range(-3, 3), 6, 50.0)


## la figura girata verso "a" (0 = +z), grande "k"
func _verso(a: float, k: float) -> Basis:
	return Basis(Vector3.UP, a - PI * 0.5).scaled(Vector3.ONE * k)


func _angolo(b: Basis) -> float:
	return atan2(b.x.x, b.x.z)


const GIUNTI := ["Bacino", "Bacino/CosciaD", "Bacino/CosciaS", "Bacino/CosciaD/Stinco", "Bacino/CosciaS/Stinco", "Bacino/Vita", "Bacino/Vita/Torace",
	"Bacino/Vita/Torace/BraccioD", "Bacino/Vita/Torace/BraccioS", "Bacino/Vita/Torace/BraccioD/Avambraccio", "Bacino/Vita/Torace/BraccioS/Avambraccio"]


## una posa; cambiando mossa ci si arriva in due decimi, senza scatti. "piega" flette le gambe: 1 = accucciato
func _posa(nome: String, quando: float, piega := 0.0) -> void:
	if nome != _mossa:
		_fusa.clear()
		if _mossa != "":
			for g: String in GIUNTI:
				var n := c.figura.get_node(g) as Node3D
				_fusa[g] = [n.quaternion, n.position]
		_mossa = nome
		_mossa_t = c.clock      # non "t": quello riparte a ogni fase
	c.posa(nome, quando)
	var k := clampf((c.clock - _mossa_t) / 0.2, 0.0, 1.0)
	if k < 1.0:
		for g: String in _fusa:
			var n := c.figura.get_node(g) as Node3D
			n.quaternion = (_fusa[g][0] as Quaternion).slerp(n.quaternion, k)
			n.position = (_fusa[g][1] as Vector3).lerp(n.position, k)
	if piega > 0.0:
		for g: Array in [["Bacino/CosciaD", 88.0], ["Bacino/CosciaS", 62.0], ["Bacino/CosciaD/Stinco", -132.0], ["Bacino/CosciaS/Stinco", -112.0]]:
			var n := c.figura.get_node(g[0]) as Node3D
			n.rotation_degrees.z = lerpf(n.rotation_degrees.z, g[1], piega)


## il gabelliere quando non e' nel casello. All'arrivo: si trasforma fermo sulla Via, fa qualche passo, si accuccia, salta e
## sfonda il tetto. Al ritorno: lo scoppio lo sbalza sulla Via, dove muore
func _lui_in_scena(sul_tetto: Transform3D) -> void:
	var k0 := Casellante.SCALA
	var da := _lui_strada.origin
	var a0 := _angolo(_lui_strada.basis)
	if fase == "torna":
		var v := clampf((t - LANCIO.x) / (LANCIO.y - LANCIO.x), 0.0, 1.0)
		_posa("morte", c.ap.get_animation("morte").length * _morte_a())
		if v >= 1.0:
			c.figura.transform = _lui_strada
			return
		var su := _lui_tetto.origin.lerp(da, v) + Vector3(0, 4.0 * v * (1.0 - v) * 6.0, 0)
		# vola all'indietro, scomposto, e si raddrizza toccando terra
		var b := _verso(lerp_angle(_angolo(_lui_tetto.basis), a0, v), lerpf(k0 * GRANDE, k0, v)) * Basis(Vector3.BACK, sin(v * PI) * 0.9)
		c.figura.transform = Transform3D(b, su)
		return
	if t < PASSI.x:
		_posa("trasforma", c.ap.get_animation("trasforma").length * _trasformato())
		c.figura.transform = _lui_strada
		return
	var via := Vector2(sul_tetto.origin.x - da.x, sul_tetto.origin.z - da.z)
	var verso := atan2(via.x, via.y)
	# i passi avanzano a scatti come la figura (12 al secondo): piede e terreno vanno insieme
	var tp := floorf((clampf(t, PASSI.x, PASSI.y) - PASSI.x) * 12.0) / 12.0
	var fatti := minf(tp * PASSO_SVELTO / 1.7 * PASSO_LUNGO, via.length() * 0.5)
	var qui := Vector2(da.x, da.z) + via.normalized() * fatti
	var terra := Vector3(qui.x, sk.elev_at(qui.x, qui.y), qui.y)
	var a := lerp_angle(a0, verso, smoothstep(0.0, 1.0, clampf((t - PASSI.x) / 0.5, 0.0, 1.0)))
	if t < PASSI.y:
		_posa("cammina", tp * PASSO_SVELTO)
		c.figura.transform = Transform3D(_verso(a, k0), terra)
		return
	if t < CARICA.y:      # giu' sulle gambe, la mazza dietro
		var g := clampf((t - CARICA.x) / (CARICA.y - CARICA.x), 0.0, 1.0)
		var giu := sin(minf(1.0, g * 1.25) * PI * 0.5)
		_posa("mazzata", 0.4 * g, giu)
		c.figura.transform = Transform3D(_verso(a, k0), terra - Vector3(0, 0.95 * giu, 0))
		return
	# in volo si va dritti e a passo costante, e si sale e si scende come un peso; la mazza cala mentre atterra
	var v := clampf((t - VOLO.x) / (VOLO.y - VOLO.x), 0.0, 1.0)
	_posa("mazzata", lerpf(0.5, 1.6, v), 0.55 * sin(v * PI))
	var dove := (terra - Vector3(0, 0.95 * (1.0 - minf(1.0, v * 5.0)), 0)).lerp(sul_tetto.origin, v) + Vector3(0, 4.0 * v * (1.0 - v) * 6.5, 0)
	c.figura.transform = Transform3D(_verso(verso, lerpf(k0, k0 * GRANDE, v)) * Basis(Vector3.BACK, -0.35 * v), dove)


## quanto della morte si e' visto (0..1): comincia quando tocca terra
func _morte_a() -> float:
	return clampf((t - LANCIO.y) / (TORNA - LANCIO.y), 0.0, 1.0)


## Kilgore: in piedi sul tetto dell'auto, o a piedi. E' la figura di sempre: la si sposta e basta
func _vista_eroe(su: float) -> void:
	var p: Player = play.main.player
	var sale := _fra(BALZO)
	var y := 0.0 if piedi else float(MEZZI[me.kind]["tetto"])
	var q := Vector3(me.x, y - 1.2 * (1.0 - su), me.z)
	if salto > 0.0:
		var k := 1.0 - salto
		q = salto_da.lerp(q, k) + Vector3(0, sin(k * PI) * 3.0, 0)
	if not piedi and absf(sin(me.a)) > 0.2:
		guarda = signf(sin(me.a))
	if sale < 1.0:      # fino al balzo resta sulla Via, dove si e' fermato
		var da := Vector3(_da_strada.x, 0.0, _da_strada.z)
		q = da.lerp(q, sale) + Vector3(0, sin(sale * PI) * 4.0, 0)
		guarda = 1.0
	var m := _mondo(q.x, q.z, q.y)
	p.position = Vector2(m.x, m.z) * Game.TS
	_lume.position = m + Vector3(-1.0, 3.2, 2.5)
	p.face = Vector2(guarda, 0.0)
	p.aim_world = p.position + p.face * 80.0
	p.kb = Vector2.ZERO
	play.h = m.y - sk.elev_at(m.x, m.z)
	play.grounded = salto <= 0.0
	play.crouch = false
	play.vx = me.vx if piedi else 0.0
	p.spr.visible = play.over != "dead" and not (inv > 0.0 and inv < 0.85 and int(c.clock * 18.0) % 2 == 0)
	play.reticle.visible = false
	for i in 22:
		var x := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0))
		if rope != null:
			var da := m + Vector3(0, 1.3, 0)
			var a := _mondo(rope.x, rope.z, rope.y + 0.9)
			var molle := maxf(0.0, rope_l - Vector2(me.x - rope.x, me.z - rope.z).length()) * 0.5
			var k := (i + 0.5) / 22.0
			var dir := (a - da).normalized()
			if absf(dir.y) < 0.99:
				x = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.BACK, (i % 2) * PI * 0.5), da.lerp(a, k) - Vector3(0, sin(k * PI) * molle, 0))
		_catena.multimesh.set_instance_transform(i, x)


## dall'alto, da sud: come nel mockup. All'arrivo parte dalla visuale di lato (quella che side_road ha appena messo
## su "cam") e sale fin li' senza stacchi
func camera(cam: Camera3D) -> void:
	var k := _fra(SALITA)
	var pitch := 0.92
	var dist := 47.0
	var qui := fuoco
	if fase == "fine" or fase == "torna":      # nel ritorno si riparte da dove era rimasta
		var z := 1.0 if fase == "torna" else smoothstep(0.0, 1.0, clampf(t / 1.4, 0.0, 1.0))
		dist = lerpf(47.0, 30.0, z)
		pitch = lerpf(0.92, 0.7, z)
		qui = fuoco.lerp(Vector2(bx, bz), z)
	var tr := Vector3(sin(c.clock * 71.0), sin(c.clock * 83.0), 0) * scossa * 0.5
	var m := _mondo(qui.x, qui.y, 0.5) + tr
	var alta := Transform3D(Basis.IDENTITY, m + Vector3(0, sin(pitch), cos(pitch)) * dist).looking_at(m, Vector3.UP)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 38.0
	cam.near = 0.5
	cam.far = 200.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	if k < 1.0:
		# lo sguardo va da Kilgore al centro della visuale alta: cosi' lui non esce mai di quadro mentre si sale
		var di_lato := cam.global_transform
		var lui := centro + _da_strada + Vector3(0, 1.5, 0)
		var dove := di_lato.origin.lerp(alta.origin, k) + Vector3(0, sin(k * PI) * 5.0, 0)
		var mira := Transform3D(Basis.IDENTITY, dove).looking_at(lui.lerp(m, k), Vector3.UP)
		var preso := Transform3D(di_lato.basis.slerp(mira.basis, smoothstep(0.0, 0.35, k)), dove)
		cam.global_transform = preso
	else:
		cam.global_transform = alta
	RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)


# ------------------------------------------------------------------ un pilota finto per le prove (quello del mockup)
var _bot := {"gamba": 0, "fermo": 0.0, "retro": 0.0, "tira": false}


func pilota(dt: float) -> Dictionary:
	var out := {"ax": 0.0, "ay": 0.0, "mano": false, "tira": false, "premi": false}
	var va := func(x: float, z: float) -> void:
		var d := wrapf(atan2(x - me.x, z - me.z) - me.a, -PI, PI)
		out["ax"] = -1.0 if d > 0.08 else (1.0 if d < -0.08 else 0.0)
		out["ay"] = 0.4 if absf(d) > 1.6 else 1.0
		_bot["fermo"] = _bot["fermo"] + dt if Vector2(me.vx, me.vz).length() < 2.5 else maxf(0.0, _bot["fermo"] - dt)
		if _bot["fermo"] > 0.5:
			_bot["retro"] = 0.9
		_bot["retro"] -= dt
		if _bot["retro"] > 0.0:
			out["ay"] = -1.0
			out["ax"] = -out["ax"]
			_bot["fermo"] = 0.0
	var tira := func(si: bool) -> void:
		out["tira"] = si
		out["premi"] = si and not _bot["tira"]
		_bot["tira"] = si
	if piedi:
		var q: Mezzo = null
		var b := 99.0
		for o in cars:
			var d := Vector2(o.x - me.x, o.z - me.z).length()
			if o.y <= 0.0 and o.kind != "pezzo" and d < b:
				b = d
				q = o
		if q != null:
			_bot["gamba"] = 0
			out["ax"] = signf(q.x - me.x)
			out["ay"] = -signf(q.z - me.z)
			tira.call(b < 7.0 and not _bot["tira"])
		return out
	var dx := me.x - bx
	var dz := me.z - bz
	var d := maxf(0.001, sqrt(dx * dx + dz * dz))
	if (bst == "mira" or bst == "carica") and d < 34.0:      # in carica ci si toglie di mezzo
		var f := wrapf(atan2(dx, dz) - ba, -PI, PI)
		if absf(f) < 0.5:
			var sg := 1.0 if sin(f) >= 0.0 else -1.0
			var px := cos(ba) * sg
			var pz := -sin(ba) * sg
			var verso := -1.0 if Vector2(me.x + px * 8.0, me.z + pz * 8.0).length() > 27.0 else 1.0
			va.call(me.x + px * 8.0 * verso, me.z + pz * 8.0 * verso)
			tira.call(rope != null)
			return out
	if rope == null:
		if bst == "stordito":
			va.call(bx, bz)
			tira.call(false)
			return out
		var q: Mezzo = null
		var b := 99.0
		for o in cars:
			var w := Vector2(o.x - me.x, o.z - me.z).length() + (9.0 if Vector2(o.x, o.z).length() > 23.0 else 0.0)
			if o.y <= 0.0 and o.kind != "moto" and w < b:
				b = w
				q = o
		if q != null:
			va.call(q.x + 2.4 * cos(me.a), q.z)
		_bot["gamba"] = 0
		tira.call(b < 7.0 and not _bot["tira"])
		return out
	var lascia := false
	var v := Vector2(rope.vx, rope.vz).length()
	if rope_t > 0.6 and v > 11.0 and Vector2(rope.x - bx, rope.z - bz).length() < 13.0 \
			and absf(wrapf(atan2(bx - rope.x, bz - rope.z) - atan2(rope.vx, rope.vz), -PI, PI)) < 0.6:
		lascia = true
	tira.call(not lascia)
	if _bot["gamba"] == 0:
		if d < 15.0:
			va.call(-bx * 0.8 + 6.0 * cos(c.clock * 0.3), -bz * 0.8 + 6.0 * sin(c.clock * 0.3))
		else:
			_bot["gamba"] = 1
	else:
		var nx := dz / d
		var nz := -dx / d
		if _bot["gamba"] == 1:
			va.call(bx + nx * 6.0 - dx / d * 2.0, bz + nz * 6.0 - dz / d * 2.0)
			if d < 6.0:
				_bot["gamba"] = 2
		else:
			out["ay"] = 1.0
			if d > 13.0:
				_bot["gamba"] = 0
	return out
