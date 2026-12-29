class_name Reazioni
extends Node2D
## REAZIONI DEL CRONOTONE: l'oggetto lanciato (la bomba spazio-temporale) lascia a terra una zona con la sua proprieta',
## e le zone reagiscono fra loro, col mondo (materiali di destruct.gd, acqua, pioggia) e con chi ci sta dentro, Kilgore
## compreso. Poche regole, niente combinazioni scritte a mano oggetto per oggetto. Si spegne dalle opzioni
## (settings["reazioni"]). Il disegno 3D e' in w3d_skin.gd (_reazione), lo shader in shaders/reazione.gdshader.

## cosa sprigiona ogni oggetto del Cronotone quando viene lanciato
const PROPRIETA := {
	"greco": "fuoco", "tostapane": "fuoco", "ferrostiro": "fuoco", "candeliere": "fuoco", "catapulta": "fuoco",
	"bazooka": "fuoco", "pompa": "fuoco", "carro": "fuoco", "tank": "fuoco",
	"secchio": "acqua", "caffe": "acqua", "energy": "acqua", "pentola": "acqua", "stivali": "acqua", "siringa": "acqua",
	"batteria": "elettricita", "chitarra": "elettricita", "plasma": "elettricita", "lampadario": "elettricita",
	"laserpistol": "elettricita", "spadalaser": "elettricita", "fucileplasma": "elettricita", "racchetta": "elettricita",
	"drone": "elettricita", "ufo": "elettricita",
	"phon": "vento", "ombrello": "vento", "fumo": "vento", "cuscino": "vento", "frullatore": "vento", "skateboard": "vento",
	"mazza": "vento", "mattarello": "vento", "ariete": "vento", "motosega": "vento", "pistola": "vento", "mitra": "vento",
	"mina": "magnete", "aspirapolvere": "magnete", "padella": "magnete", "casco_moto": "magnete", "giubbotto": "magnete",
	"asta_selfie": "magnete", "oplita": "magnete", "golem": "magnete",
}
const NOMI := {"fuoco": "FUOCO!", "acqua": "ACQUA!", "elettricita": "SCARICA!", "vento": "RAFFICA!", "magnete": "CALAMITA!",
	"vapore": "VAPORE!", "scossa": "ACQUA ELETTRIFICATA!"}
const COLORI := {"fuoco": Color(1.0, 0.45, 0.12), "acqua": Color(0.3, 0.5, 0.75), "elettricita": Color(0.65, 0.8, 1.0),
	"vento": Color(0.75, 0.75, 0.7), "magnete": Color(0.6, 0.35, 0.8), "vapore": Color(0.75, 0.77, 0.8),
	"scossa": Color(0.45, 0.75, 1.0)}
## raggio (px) e durata (s) di partenza, DA TARARE in partita
const RAGGIO := {"fuoco": 40.0, "acqua": 52.0, "elettricita": 46.0, "vento": 72.0, "magnete": 68.0, "vapore": 58.0, "scossa": 66.0}
const DURATA := {"fuoco": 6.0, "acqua": 11.0, "elettricita": 1.2, "vento": 1.4, "magnete": 3.0, "vapore": 4.5, "scossa": 4.0}
const PASSO := 0.4           # ogni quanto una zona fa effetto
const MAX_ZONE := 12
const MAX_CATENA := 3        # quante volte un incendio (o una scarica) puo' passare da un oggetto al successivo

var main
var tipo := "fuoco"
var radius := 40.0
var life := 5.0
var t := 0.0
var passo_t := 0.0
var catena := 0
var spenta := false
var _colpiti := {}           # nemici gia' presi (vapore e scarica colpiscono una volta sola)


static func attive(m) -> bool:
	return bool(m.settings.get("reazioni", true))


## chiamata da Chrono.throw_impact
static func da_oggetto(m, id: String, pos: Vector2) -> void:
	if not attive(m) or m.side_scroll_active or not PROPRIETA.has(id):
		return
	var tp: String = PROPRIETA[id]
	var z := nasce(m, tp, pos)
	if z != null:
		m.popup(pos + Vector2(0, -30), NOMI[z.tipo], COLORI[z.tipo])


static func zone(m) -> Array:
	return m.fx.get_children().filter(func(n): return n is Reazioni and not n.spenta and not n.is_queued_for_deletion())


static func _piove(m) -> bool:
	return str(m.area) == "world" and (str(m.weather) == "rain" or str(m.weather) == "storm")


static func _bagnato(m, pos: Vector2) -> bool:
	if str(m.area) != "world":
		return false
	var c := Vector2i(floori(pos.x / Game.TS), floori(pos.y / Game.TS))
	return m.inb(c) and m.water[m.idx(c)] == 1


## crea una zona applicando le reazioni con quelle gia' a terra e con il posto in cui cade
static func nasce(m, tp: String, pos: Vector2, gen := 0, scala := 1.0) -> Reazioni:
	var vicine: Array = []
	for z: Reazioni in zone(m):
		if z.position.distance_to(pos) < z.radius + float(RAGGIO[tp]) * scala * 0.6:
			vicine.append(z)
	# terreno: nell'acqua il fuoco diventa vapore e la scarica si spande
	if _bagnato(m, pos):
		if tp == "fuoco":
			tp = "vapore"
		elif tp == "elettricita":
			tp = "scossa"
		elif tp == "acqua":
			return null
	for z: Reazioni in vicine:
		if (tp == "fuoco" and z.tipo == "acqua") or (tp == "acqua" and z.tipo == "fuoco"):
			z.spegni()
			tp = "vapore"
		elif (tp == "elettricita" and z.tipo == "acqua") or (tp == "acqua" and z.tipo in ["elettricita", "scossa"]):
			pos = z.position.lerp(pos, 0.5)
			z.spegni()
			tp = "scossa"
		elif tp == "vento" and z.tipo == "fuoco":
			# il vento non spegne: allarga l'incendio e lo porta piu' in la'
			z.radius = minf(z.radius * 1.35, 90.0)
			z.life = z.t + float(DURATA["fuoco"])
			var via := (z.position - pos).normalized() if z.position.distance_squared_to(pos) > 1.0 else Vector2.from_angle(randf() * TAU)
			if z.catena < MAX_CATENA:
				_aggiungi(m, "fuoco", z.position + via * (z.radius + 12.0), z.catena + 1, 0.85)
		elif tp == "vento" and z.tipo == "vapore":
			z.radius *= 1.4
		elif tp == "fuoco" and z.tipo == "vento":
			scala *= 1.35
	if tp == "elettricita" and _piove(m):
		tp = "scossa"
	return _aggiungi(m, tp, pos, gen, scala)


static func _aggiungi(m, tp: String, pos: Vector2, gen: int, scala: float) -> Reazioni:
	var tutte := zone(m)
	if tutte.size() >= MAX_ZONE:
		(tutte[0] as Reazioni).spegni()
	var z := Reazioni.new()
	z.main = m
	z.tipo = tp
	z.position = pos
	z.radius = float(RAGGIO[tp]) * scala
	z.life = float(DURATA[tp])
	if tp == "fuoco" and _piove(m):
		z.life *= 0.5
	z.catena = gen
	z.z_index = -1
	m.fx.add_child(z)
	m.burst(pos, COLORI[tp], 16, 60.0, 0.5)
	VillageMind.disastro(pos, 110.0)
	return z


## un fulmine caduto qui: nell'acqua la accende tutta attorno, vicino al ferro corre fino a li'. All'asciutto niente
static func conduce(m, pos: Vector2) -> void:
	if not attive(m) or m.side_scroll_active or str(m.area) != "world":
		return
	var c := Vector2i((pos / 16.0).floor())
	for q: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _bagnato(m, Vector2(c + q) * 16.0 + Vector2(8, 8)):
			_aggiungi(m, "scossa", Vector2(c + q) * 16.0 + Vector2(8, 8), 0, 0.9)
			return
	if m.skin is W3DSkin:
		for v: Dictionary in (m.skin as W3DSkin).pezzi_vicini(pos, 40.0, ["metallo"]):
			m.add_bolt(pos + Vector2(0, -6), (v["px"] as Vector2) + Vector2(0, -14))
			_aggiungi(m, "elettricita", v["px"], 0, 0.8)
			return


func spegni() -> void:
	spenta = true
	queue_free()


func _process(dt: float) -> void:
	if spenta or main.state != "play" or main.player == null:
		return
	t += dt
	if t >= life:
		spegni()
		return
	_sposta_nemici(dt)
	passo_t -= dt
	if passo_t <= 0.0:
		passo_t = PASSO
		_effetto()
	queue_redraw()


## il vento spinge via, la calamita tira dentro (i custodi e i campioni restano dove sono)
func _sposta_nemici(dt: float) -> void:
	if tipo != "vento" and tipo != "magnete":
		return
	for e in main.enemies:
		if not is_instance_valid(e) or e.dying or e.is_boss or e.champ:
			continue
		var d: Vector2 = e.position - position
		var dist := d.length()
		if dist > radius + e.radius or dist < (10.0 if tipo == "magnete" else 0.0):
			continue
		var via := d / dist if dist > 0.1 else Vector2.UP
		main.move_body(e, via * (170.0 if tipo == "vento" else -75.0) * dt, e.radius)


func _effetto() -> void:
	var pl: Player = main.player
	for e in main.enemies.duplicate():
		if not is_instance_valid(e) or e.dying or e.position.distance_to(position) > radius + e.radius:
			continue
		match tipo:
			"fuoco":
				e.apply_status("burn", 2.0, pl.bd() * 0.5)
				e.awake = true
				e.set_process(true)
			"acqua":
				e.apply_status("slow", 1.0, 0.0)
			"scossa":
				e.hurt(pl.bd() * 0.35, Vector2.ZERO, 0.0, false)
				if not (e.is_boss or e.champ):
					e.stun = maxf(e.stun, 0.3)
				_arco_a(e.position)
			"elettricita":
				if not _colpiti.has(e):
					_colpiti[e] = true
					e.hurt(pl.bd() * 1.2, Vector2.ZERO, 0.0, false)
					if not (e.is_boss or e.champ):
						e.stun = maxf(e.stun, 1.2)
					_arco_a(e.position)
			"vapore":
				if not _colpiti.has(e):
					_colpiti[e] = true
					e.apply_status("slow", 3.0, 0.0)
					if not (e.is_boss or e.champ):
						e.stun = maxf(e.stun, 1.6)
	# vale anche per Kilgore: la sua stessa trappola puo' prenderlo
	if pl.position.distance_to(position) < radius:
		if tipo == "fuoco":
			pl.dot(pl.max_hp * 0.025)
		elif tipo == "scossa":
			pl.dot(pl.max_hp * 0.03, 0.4)
	if tipo == "acqua" or tipo == "vapore":
		Incendio.spegni(position, radius, 0.55, main)
	_mondo()


## legna e cose morbide bruciano (e il fuoco passa oltre), il metallo porta la scarica
func _mondo() -> void:
	for p: Prop in main.props.duplicate():       # botti, casse e bare degli interni
		if tipo == "fuoco" and p.breakable and is_instance_valid(p) and p.position.distance_to(position) < radius:
			main.break_prop(p)
	if str(main.area) != "world" or not (main.skin is W3DSkin) or (tipo != "fuoco" and tipo != "elettricita" and tipo != "scossa"):
		return
	var sk := main.skin as W3DSkin
	if tipo == "fuoco":
		if Incendio.pronto(main):      # grafica nuova: le cose prendono fuoco davvero, e da li' in poi fanno da se'
			Incendio.accendi(main, position, radius, 0.7, catena)
			return
		var presi := 0
		for v: Dictionary in sk.pezzi_vicini(position, radius, ["legno", "molle"]):
			presi += 1
			if presi > 6:
				break       # non tutto il bosco insieme
			main.burst(v["px"], COLORI["fuoco"], 4, 30.0, 0.5)
			if sk.danneggia_pezzo(v, 18.0 if v["mat"] == "molle" else 10.0) and catena < MAX_CATENA:
				nasce(main, "fuoco", v["px"], catena + 1, 0.75)
	elif catena < MAX_CATENA:
		for v: Dictionary in sk.pezzi_vicini(position, radius, ["metallo"]):
			var chiave: Vector2 = v["p"]
			if _colpiti.has(chiave):
				continue
			_colpiti[chiave] = true
			_arco_a(v["px"])
			_aggiungi(main, "elettricita", v["px"], catena + 1, 0.8)
			break


func _arco_a(a: Vector2) -> void:
	var ln := Line2D.new()
	ln.width = 1.5
	ln.default_color = COLORI["scossa"]
	ln.position = position
	var fine := a - position
	for i in 6:
		var k := i / 5.0
		ln.add_point(fine * k + (Vector2(randf_range(-5, 5), randf_range(-5, 5)) if i > 0 and i < 5 else Vector2.ZERO))
	main.fx.add_child(ln)
	var tw := ln.create_tween()
	tw.tween_property(ln, "modulate:a", 0.0, 0.25)
	tw.tween_callback(ln.queue_free)


## disegno della vista 2D (nel mondo 3D la zona la disegna w3d_skin.gd)
func _draw() -> void:
	var col: Color = COLORI[tipo]
	var a := clampf((life - t) * 2.0, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(col.r, col.g, col.b, 0.18 * a))
	draw_arc(Vector2.ZERO, radius, t * 2.0, t * 2.0 + 4.5, 32, Color(col.r, col.g, col.b, 0.7 * a), 1.5)
