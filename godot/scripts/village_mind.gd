class_name VillageMind
extends RefCounted
## Mente del villaggio: i paesani hanno paura, coraggio e fiducia in Kilgore, reagiscono ai pericoli (fuggono, si
## nascondono, combattono) e durante l'assalto al fienile aiutano davvero. I caduti non tornano (salvati in persist).
## Niente e' mostrato al giocatore: si capisce solo da come si comportano.

const KEY := "villaggio"
const SEE := 90.0               # px: da quanto lontano un paesano nota un nemico
const POST_NEAR := 34.0         # px dal posto assegnato: da qui in poi e' "al suo posto"

## tratti per mestiere: coraggio (0..1), se combatte, vita, danno, ritmo dei colpi, quanta fiducia serve per accorrere
const TRAITS := {
	"guardia": {"c": 0.85, "fight": true, "hp": 46.0, "dmg": 7.0, "rate": 0.8, "need": 0.15},
	"cacciatore": {"c": 0.7, "fight": true, "hp": 30.0, "dmg": 6.0, "rate": 0.9, "need": 0.25},
	"fabbro": {"c": 0.6, "fight": true, "hp": 40.0, "dmg": 8.0, "rate": 1.1, "need": 0.35},
	"contadino": {"c": 0.4, "fight": false, "hp": 22.0, "dmg": 0.0, "rate": 1.0, "need": 0.45},
	"contadina": {"c": 0.4, "fight": false, "hp": 22.0, "dmg": 0.0, "rate": 1.0, "need": 0.45},
	"monaco": {"c": 0.5, "fight": false, "hp": 24.0, "dmg": 0.0, "rate": 1.0, "need": 0.4},
	"anziano": {"c": 0.3, "fight": false, "hp": 18.0, "dmg": 0.0, "rate": 1.0, "need": 2.0},      # non accorre mai
	"bambino": {"c": 0.1, "fight": false, "hp": 12.0, "dmg": 0.0, "rate": 1.0, "need": 2.0},
}
const DEFAULT := {"c": 0.4, "fight": false, "hp": 20.0, "dmg": 0.0, "rate": 1.0, "need": 2.0}

static var support := 0.0       # aiuto attivo al fienile in questo istante (si ricalcola a ogni ciclo)
static var douse_help := 0.0    # contadini accanto al fuoco
static var _trust := 0.3
static var _trust_at := -10000


static func traits(role: String) -> Dictionary:
	return TRAITS.get(role, DEFAULT)


static func data(m) -> Dictionary:
	if not m.persist.has(KEY):
		m.persist[KEY] = {"morti": {}}
	return m.persist[KEY]


static func is_dead(m, vid: String) -> bool:
	return vid != "" and (data(m)["morti"] as Dictionary).has(vid)


static func dead_count(m) -> int:
	return (data(m)["morti"] as Dictionary).size()


static func mark_dead(m, vid: String, who: String) -> void:
	(data(m)["morti"] as Dictionary)[vid] = who


## uno schianto, uno scoppio, un fulmine: chi e' vicino sobbalza e si allontana, poi torna a quello che faceva
static var _botti: Array = []      # [punto (px), raggio (px), quando]


static func disastro(px: Vector2, raggio: float) -> void:
	_botti.append([px, raggio, Time.get_ticks_msec()])
	if _botti.size() > 6:
		_botti.pop_front()


## il disastro degli ultimi istanti piu' vicino a chi guarda, oppure INF
static func spavento(px: Vector2) -> Vector2:
	var now := Time.get_ticks_msec()
	for i in range(_botti.size() - 1, -1, -1):
		if now - int(_botti[i][2]) < 1500 and px.distance_to(_botti[i][0]) < float(_botti[i][1]):
			return _botti[i][0]
	return Vector2.INF


## fiducia in Kilgore (0..1): cresce con quello che ha fatto per il villaggio, cala con chi e' caduto
static func trust(m) -> float:
	var now := Time.get_ticks_msec()
	if now - _trust_at < 1000:
		return _trust
	_trust_at = now
	var deeds := 0
	for v in m.villagers:
		if is_instance_valid(v) and not v.echo:
			deeds = v.deeds_done().size()
			break
	_trust = clampf(0.3 + 0.12 * deeds + 0.02 * mini(int(data(m).get("pieta", 0)), 5) - 0.05 * dead_count(m) - 0.10 * int(data(m).get("incendi", 0)), 0.0, 1.0)
	return _trust


## l'assalto al fienile e' in corso (con l'orologio di missione acceso)
static func barn_on(m) -> bool:
	return m.area == "world" and Story.barn_status(m) == "active" and BarnMission.full() and m.barn_pos.x >= 0.0


static func barn_px(m) -> Vector2:
	return (m.barn_pos as Vector2) * 16.0


## se il paesano accorre al fienile (per mestiere e fiducia)
static func will_help(m, v) -> bool:
	if v.echo or v.region != 0:
		return false
	return trust(m) >= float(traits(v.role)["need"])


## ricalcolo dell'aiuto: chi e' arrivato al suo posto abbatte le perdite di scorte e aiuta a spegnere il fuoco
static func tally(m) -> void:
	var s := 0.0
	var d := 0.0
	if barn_on(m):
		var fire_at: Vector2 = BarnMission.fire_pos(m) * 16.0
		for v in m.villagers:
			if not is_instance_valid(v) or v.state != "post" or v.dead:
				continue
			var at_fire: bool = int(Story.flags(m).get(BarnMission.FIRE, 0)) == 1 and not traits(v.role)["fight"] and v.position.distance_to(fire_at) < 56.0
			if at_fire:
				d += 1.0
			if at_fire or v.position.distance_to(v.post) <= POST_NEAR:
				s += 1.0 if traits(v.role)["fight"] else 0.6
	support = s
	douse_help = d


## quanto pesano le perdite di scorte con questo aiuto (1 = nessuno, minimo 0.4)
static func loss_factor() -> float:
	return maxf(0.4, 1.0 / (1.0 + 0.12 * support))


## la difesa del villaggio e' in corso (tappa "difendi"): i morti marciano sul paese
static func defence_on(m) -> bool:
	return m.area == "world" and Campaign.sheltering(m)


## qualcuno e' chiamato a un posto: il fienile assediato o il paese sotto attacco
static func mobilized(m) -> bool:
	return barn_on(m) or defence_on(m)


## dove si raduna chi accorre
static func rally_px(m) -> Vector2:
	return barn_px(m) if barn_on(m) else m.cell_pos(m.SEEDS[0])


## nella difesa del paese restano a combattere solo i mestieri d'armi di cui il villaggio si fida: gli altri si chiudono in casa
static func defends(m, v) -> bool:
	return defence_on(m) and bool(traits(v.role)["fight"]) and will_help(m, v)
