class_name PaesaniUrti
extends RefCounted
## GLI URTI FRA PAESANI: nessuno passa attraverso un altro. Chi cammina addosso a qualcuno si ferma al contatto e gli gira
## attorno; chi sta passando da una porta ha la precedenza e gli altri si spostano. Lo chiama Villager a ogni fotogramma,
## dopo il movimento. Contano anche i personaggi fissi (l'Anziano, chi porta notizie), che non si spostano.
##
## Ogni mestiere ha due raggi, misurati sulle figure 3D ferme e in cammino (in celle, a scala 1:
## il gioco le disegna W3DSkin.DISEGNO_SCALA volte):
##  largo: la figura intera con quello che ha in mano (zappa, scudo, bastone), da qualunque parte sia girata;
##  corpo: solo il corpo. Vale quando il largo non puo' bastare: chi combatte o fugge, e chi rincasa ed e' rimasto
##  bloccato in un passaggio stretto (STRETTO secondi, poi torna il largo).

const RAGGI := {
	"contadino": [1.22, 0.63], "contadina": [0.75, 0.35], "anziano": [1.22, 0.51], "fabbro": [1.10, 0.62], "guardia": [1.28, 0.61],
	"monaco": [0.79, 0.37], "bambino": [0.40, 0.26], "cacciatore": [0.64, 0.34],
	"eco_tron": [0.52, 0.31], "eco_tron_r": [0.52, 0.31], "eco_tron_g": [0.52, 0.31], "eco_marvin": [0.64, 0.28], "eco_vogon": [0.86, 0.56],
}
const ALTRI := [0.80, 0.50]
const ARIA := 0.5                  # px in piu' fra due figure
const BLOCCATO := 1.2              # secondi senza avanzare: chi rincasa o corre a un posto si stringe
const STRETTO := 2.5
const CEDE := 2.0                 # secondi: chi entra e non riesce a passare cede il turno
const PRECEDENZA := 5.0           # secondi di intoppo: in un vicolo uno torna indietro
const SOGLIA := 30.0              # px dalla porta: se c'e' ressa si entra da qui
const GIRO := 0.8                  # secondi senza avanzare: si cerca un'altra strada
const CODA := 8.0                 # secondi di pazienza davanti alla porta di casa
const RINUNCIA := 2.5              # secondi senza avanzare: chi passeggiava va altrove
const SPINTA := 60.0               # px al secondo: quanto e' svelto a scostarsi chi e' gia' addosso

static var spento := false         # solo per la prova: com'era prima
static var fissi: Array = []       # [posizione, mestiere] dei personaggi che non si muovono
static var _fissi_t := 0.0


static func raggio(role: String, stretto := false) -> float:
	return float((RAGGI.get(role, ALTRI) as Array)[1 if stretto else 0]) * 16.0 * W3DSkin.DISEGNO_SCALA


static func in_porta(v: Villager) -> bool:
	return v.state in ["entra", "esce"]


static func _stringe(v: Villager) -> bool:
	return v.stretto_t > 0.0 or v.state in ["flee", "fight", "spegni"]


## quanto devono stare lontani due paesani
static func distanza(a: Villager, b: Villager) -> float:
	var s := _stringe(a) or _stringe(b)
	return raggio(a.role, s) + raggio(b.role, s) + ARIA


## una volta al secondo: chi c'e' di fermo (PaeseVivo.step)
static func guarda_fissi(m, dt: float) -> void:
	_fissi_t -= dt
	if _fissi_t > 0.0:
		return
	_fissi_t = 1.0
	fissi.clear()
	for p in m.props:
		if not is_instance_valid(p) or not (str(p.kind) in ["elder", "npc"]) or p.has_meta("rintanato") or not p.visible:
			continue
		if str(p.kind) == "elder":
			fissi.append([p.position, "anziano"])
		elif Disegni.FISSI.has(str(p.npc_id)):
			fissi.append([p.position, str(p.npc_id)])


## chi c'e' attorno a un punto, tranne v: [posizione, distanza da tenere, ha la precedenza]
static func _attorno(v: Villager, p: Vector2) -> Array:
	var out: Array = []
	for o in v.main.villagers:
		if o == v or not is_instance_valid(o) or not o.visible or o.dead:
			continue
		var r := distanza(v, o)
		if absf(o.position.x - p.x) < r + 4.0 and absf(o.position.y - p.y) < r + 4.0:
			out.append([o.position, r, in_porta(o)])
	var s := _stringe(v)
	for f: Array in fissi:
		var rf := raggio(v.role, s) + raggio(str(f[1]), s) + ARIA
		if absf((f[0] as Vector2).x - p.x) < rf + 4.0 and absf((f[0] as Vector2).y - p.y) < rf + 4.0:
			out.append([f[0], rf, true])
	return out


## il posto e' preso da qualcuno che ci sta fermo (o e' gia' la meta di un altro)?
static func preso(m, v: Villager, p: Vector2) -> bool:
	for o in m.villagers:
		if o == v or not is_instance_valid(o) or o.state != "work":
			continue
		var dove: Vector2 = o.goal if o.goal != Vector2.ZERO else o.position
		if dove.distance_to(p) < raggio(v.role) + raggio(o.role) + 6.0:
			return true
	for f: Array in fissi:
		if (f[0] as Vector2).distance_to(p) < raggio(v.role) + raggio(str(f[1])) + 6.0:
			return true
	return false


## qualcuno sta proprio dove v vuole arrivare, e v e' gia' li' accanto
static func meta_occupata(v: Villager) -> bool:
	for a: Array in _attorno(v, v.position):
		if (a[0] as Vector2).distance_to(v.goal) < float(a[1]) - 2.0 and (a[0] as Vector2).distance_to(v.position) < float(a[1]) + 3.0:
			return true
	return false


## prima di mettere piede fuori (o dentro): la soglia dev'essere sgombra. Chi sta fermo li' davanti se ne va
static func soglia_libera(v: Villager, dentro: bool) -> bool:
	if spento:
		return true
	for o in v.main.villagers:
		if o == v or not is_instance_valid(o) or not o.visible or o.dead:
			continue
		if is_same(o.porta, v.porta) and in_porta(o):
			# lo stesso vano: passa prima chi e' piu' avanti
			if not dentro or o.state == "esce" or o.position.distance_to(v.porta["dentro"]) < v.position.distance_to(v.porta["dentro"]):
				return false
		elif not dentro and o.position.distance_to(v.porta["fronte"]) < distanza(v, o):
			if o.state == "work" and o.goal == Vector2.ZERO:
				o.st_t = minf(o.st_t, 0.0)
			return false
	return true


## la porta di casa e' occupata (o c'e' gia' qualcuno che entra): chi arriva aspetta a qualche passo, senza premere
static func aspetta(v: Villager) -> bool:
	if spento or v.porta.is_empty() or v.position.distance_to(v.home_door) > 100.0:
		return false
	for o in v.main.villagers:
		if o != v and is_instance_valid(o) and o.visible and in_porta(o) and is_same(o.porta, v.porta):
			return true
	return false


## chi intralcia una porta fa un passo indietro, via dalla casa
static func _scosta(v: Villager, o: Villager, dt: float) -> void:
	if in_porta(o) or v.porta.is_empty():
		return
	var fuori: Vector2 = v.porta["dir"]
	var lato := fuori.orthogonal() * (1.0 if (o.position - v.position).dot(fuori.orthogonal()) >= 0.0 else -1.0)
	for d: Vector2 in [(fuori + lato).normalized(), lato, fuori, (fuori - lato).normalized()]:
		var p := o.position + d * SPINTA * dt
		if v.main.free_at(p, o.radius) and p.distance_to(v.position) > o.position.distance_to(v.position) \
				and not _attorno(o, p).any(func(a): return a[0] != v.position and p.distance_to(a[0]) < minf(float(a[1]) * 0.6, o.position.distance_to(a[0]))):
			o.position = p
			return


## la strada e' sbarrata da qualcuno di fermo: se ne cerca una che gli passi attorno
static func _altra_strada(v: Villager) -> void:
	var evita: Array = []
	for o in v.main.villagers:
		if o != v and is_instance_valid(o) and o.visible and not o.dead and o.goal == Vector2.ZERO and o.position.distance_to(v.position) < 160.0:
			evita.append([o.position, distanza(v, o)])
	for f: Array in fissi:
		if (f[0] as Vector2).distance_to(v.position) < 160.0:
			evita.append([f[0], raggio(v.role) + raggio(str(f[1])) + ARIA])
	if evita.is_empty():
		return
	var via := PaeseVivo.strada(v.main, v.region, v.position, v.goal, evita)
	if not via.is_empty():
		v.via = via
		v.via_meta = v.goal
		v.lato = 0.0


## in un vicolo uno dei due deve tornare indietro: quale, lo decide un ordine fisso, cosi' non lo fanno insieme
static func _cede(v: Villager, att: Array) -> bool:
	for o in v.main.villagers:
		if o != v and is_instance_valid(o) and o.visible and o.state == "home" and o.get_instance_id() < v.get_instance_id() \
				and att.any(func(a): return a[0] == o.position):
			return true
	return false


## va ad aspettare nel posto libero piu' vicino che si raggiunge senza passare da chi gli sta davanti
static func _lascia_passare(v: Villager, att: Array) -> void:
	if not PaeseVivo.pronta(v.region):
		return
	var evita: Array = att.map(func(a): return [a[0], float(a[1])])
	var luoghi: Array = (PaeseVivo.zone[v.region]["luoghi"] as Array).filter(func(p): return p.distance_to(v.position) > 50.0 and not preso(v.main, v, p))
	luoghi.sort_custom(func(a, b): return a.distance_squared_to(v.position) < b.distance_squared_to(v.position))
	for p: Vector2 in luoghi.slice(0, 6):
		var via := PaeseVivo.strada(v.main, v.region, v.position, p, evita)
		if not via.is_empty():
			v.rifugio = p
			v.rifugio_t = 7.0
			v.via = via
			v.via_meta = p
			v.goal = p
			return


## dopo il movimento: v era in `prima` e ora e' in v.position
static func urta(v: Villager, prima: Vector2, dt: float) -> void:
	v.stretto_t = maxf(0.0, v.stretto_t - dt)
	if spento or not v.visible or v.dead:
		return
	if in_porta(v):      # ha la precedenza, ma non cammina sui corpi: aspetta che si scostino
		for o in v.main.villagers:
			if o != v and is_instance_valid(o) and o.visible and not o.dead:
				var c := raggio(v.role, true) + raggio(o.role, true) + ARIA
				if v.position.distance_to(o.position) < minf(c, prima.distance_to(o.position)):
					v.position = prima
					_scosta(v, o, dt)
					v.urto_t += dt
					if v.urto_t > CEDE and v.state == "entra" and (v.position - (v.porta["soglia"] as Vector2)).dot(v.porta["dir"]) > 8.0:
						# non si libera: gli cede il turno, se e' la porta di tutti e due, o torna ad aspettare
						v.urto_t = 0.0
						v.state = "home"
						if o.state == "home" and is_same(o.porta, v.porta):
							o.state = "entra"
							o.urto_t = 0.0
							o.via = PackedVector2Array()
					return
		v.urto_t = 0.0
		return
	var voluto := v.position - prima
	if voluto.length() > 24.0:
		voluto = Vector2.ZERO      # messo li' di colpo (lontano dagli occhi)
	var arrivo := v.position
	var toccato := false
	var att := _attorno(v, arrivo)
	for a: Array in att:
		var o: Vector2 = a[0]
		var r: float = a[1]
		var d := arrivo.distance_to(o)
		if d >= r:
			continue
		toccato = true
		var n := (arrivo - o) / d if d > 0.01 else Vector2.from_angle(float(absi(hash(v.get_instance_id())) % 628) / 100.0)
		if voluto != Vector2.ZERO and prima.distance_to(o) >= r - 0.6:
			# ci e' andato contro: resta sul bordo e gli gira attorno
			var tang := n.orthogonal()
			if v.lato == 0.0:
				var pende := voluto.normalized().dot(tang)
				v.lato = signf(pende) if absf(pende) > 0.25 else 1.0      # di fronte: tutti dalla stessa parte, cosi' ci si evita
			var q := o + n * r + tang * v.lato * voluto.length() * 0.9
			arrivo = o + (q - o).normalized() * (r + 0.02)
		else:
			# gia' addosso: ci si scosta; se dietro c'e' un muro, di lato
			var passo := minf(r - d, (SPINTA * 2.0 if bool(a[2]) else SPINTA) * dt)
			for ang: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var via := arrivo + n.rotated(ang * (v.lato if v.lato != 0.0 else 1.0)) * passo
				if v.main.free_at(via, v.radius):
					arrivo = via
					break
	if not toccato:
		v.urto_t = maxf(0.0, v.urto_t - dt * 0.5)
		if v.urto_t <= 0.0:
			if v.lato != 0.0 and not v.echo:
				v.via_meta = Vector2.INF      # si e' spostato dalla sua strada: la ricalcola da qui
			v.lato = 0.0
		return
	var incastrato: bool = not v.main.free_at(prima, v.radius)      # tagliando uno spigolo: deve poterne uscire
	if arrivo != v.position and not incastrato and not v.main.free_at(arrivo, v.radius):      # c'e' un muro: dall'altra parte
		v.lato = -v.lato
		arrivo = prima
	else:
		for a: Array in _attorno(v, arrivo):      # fra due persone: non si passa, e non si torna addosso alla prima
			if arrivo.distance_to(a[0]) < float(a[1]) - 0.05 and arrivo.distance_to(a[0]) < prima.distance_to(a[0]):
				v.lato = -v.lato
				arrivo = prima
				break
	v.position = arrivo
	if voluto == Vector2.ZERO:
		return
	if not incastrato:
		v.fermo_t = 0.0      # non e' uno spigolo: guai a tagliare per i muri
	v.stuck_t = 0.0
	if v.via.size() > 1 and v.position.distance_to(v.via[0]) < 64.0:      # il punto di passaggio e' occupato: si va al prossimo
		for a: Array in att:
			if (a[0] as Vector2).distance_to(v.via[0]) < float(a[1]):
				v.via.remove_at(0)
				break
	# avanza davvero verso dove vuole andare?
	var verso: Vector2 = v.via[0] if not v.via.is_empty() else v.goal
	if v.goal != Vector2.ZERO and prima.distance_to(verso) - v.position.distance_to(verso) < voluto.length() * 0.15:
		v.urto_t += dt
	else:
		v.urto_t = maxf(0.0, v.urto_t - dt * 0.5)
	v.giro_t = maxf(0.0, v.giro_t - dt)
	if v.state == "home" and v.rifugio == Vector2.INF and v.urto_t > 0.0:
		v.intoppo_t += dt
		if v.intoppo_t > PRECEDENZA * (1.0 if _cede(v, att) else 2.5):
			v.intoppo_t = 0.0
			_lascia_passare(v, att)
	if v.urto_t > GIRO and v.giro_t <= 0.0 and v.goal != Vector2.ZERO and not v.echo:
		v.giro_t = 3.0
		_altra_strada(v)
	if v.state == "work":
		if v.urto_t > RINUNCIA and not v.echo:      # passeggiava: di qui non si passa, va da un'altra parte
			v.goal = Vector2.ZERO
			v.st_t = randf_range(0.3, 1.5)
			v.urto_t = 0.0
	elif v.state == "post" and v.urto_t > BLOCCATO and v.position.distance_to(v.post) < 80.0:
		v.post = v.position      # il suo posto e' preso: difende da qui
		v.urto_t = 0.0
	elif v.state == "home" and v.urto_t < (CODA if v.position.distance_to(v.home_door) < 80.0 else CODA * 0.5):
		pass      # chi rincasa ha pazienza, soprattutto in coda davanti alla porta
	elif v.urto_t > BLOCCATO and v.stretto_t <= 0.0:
		v.stretto_t = STRETTO
		v.urto_t = 0.0
