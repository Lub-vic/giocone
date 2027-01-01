class_name Enemy
extends Node2D

# tipo: [sprite, hp, velocita', ia, raggio, anime, danno, (boss: scala, nome)]
const DEFS := {
	"skeleton": ["skeleton", 30.0, 38.0, "duelist", 5.0, 12, 16],
	"ghoul": ["ghoul", 50.0, 44.0, "pouncer", 5.0, 20, 24],
	"spider": ["spider", 24.0, 62.0, "ambusher", 5.0, 10, 12],
	"gargoyle": ["gargoyle", 90.0, 30.0, "diver", 6.0, 50, 34],
	"ooze": ["ooze", 40.0, 30.0, "chase", 6.0, 14, 14],
	"bat": ["bat", 20.0, 68.0, "bat", 4.0, 8, 10],
	"cultist": ["cultist", 30.0, 34.0, "caster", 5.0, 18, 18],
	"wraith": ["wraith", 40.0, 34.0, "phaser", 5.0, 25, 22],
	"zombie": ["zombie", 70.0, 22.0, "tank", 6.0, 16, 26],
	"skel_archer": ["skel_archer", 28.0, 32.0, "archer", 5.0, 15, 14],
	"rat": ["rat", 8.0, 60.0, "chase", 4.0, 3, 6],
	"imp": ["imp", 26.0, 46.0, "skirmish", 5.0, 16, 16],
	"wisp": ["wisp", 22.0, 52.0, "bat", 4.0, 14, 12],
	"toad": ["toad", 34.0, 38.0, "lunge", 6.0, 14, 18],
	"wolf": ["wolf", 30.0, 66.0, "flank", 5.0, 14, 16],
	"ooze_small": ["ooze", 14.0, 46.0, "chase", 4.0, 4, 8],
	"crow": ["crow", 10.0, 72.0, "bat", 4.0, 5, 8],
	# nemici fantasy classici
	"goblin": ["goblin", 22.0, 48.0, "skirmish", 5.0, 9, 12],
	"goblin_archer": ["goblin_archer", 20.0, 38.0, "archer", 5.0, 11, 11],
	"goblin_shaman": ["goblin_shaman", 24.0, 34.0, "caster", 5.0, 16, 14],
	"kobold": ["kobold", 12.0, 56.0, "chase", 4.0, 4, 8],
	"orc": ["orc", 62.0, 40.0, "duelist", 6.0, 24, 24],
	"troll": ["troll", 150.0, 26.0, "tank", 8.0, 60, 32],
	"ogre": ["ogre", 185.0, 23.0, "tank", 9.0, 70, 40],
	"harpy": ["harpy", 34.0, 60.0, "diver", 5.0, 18, 16],
	"lizardman": ["lizardman", 44.0, 52.0, "flank", 5.0, 18, 18],
	"vampire": ["vampire", 650.0, 30.0, "boss", 11.0, 2000, 34, 1.5, "IL SIGNORE DELLA CRIPTA"],
	"boss_jailer": ["knight_fallen", 260.0, 36.0, "boss", 9.0, 700, 17, 1.8, "IL CARCERIERE"],
	"boss_wraith": ["wraith", 380.0, 34.0, "boss", 10.0, 900, 26, 2.2, "IL FALCIATORE"],
	"boss_gargoyle": ["gargoyle", 520.0, 28.0, "boss", 12.0, 1400, 32, 2.4, "GARGOYLE COLOSSALE"],
	"boss_hanged": ["ghoul", 420.0, 40.0, "boss", 10.0, 1500, 28, 2.2, "L'IMPICCATO"],
	"boss_ooze": ["ooze", 520.0, 26.0, "boss", 12.0, 1500, 26, 2.6, "MADRE DELLE MELME"],
	"boss_cosa": ["ooze", 1600.0, 0.0, "part", 40.0, 2600, 30, 1.0, "ASSIMILAZIONE"],     # il colosso della palude (cosa_boss.gd): solo il corpo colpibile
	"boss_yeti": ["ghoul", 600.0, 34.0, "boss", 11.0, 1800, 30, 2.7, "IL GIGANTE DI GHIACCIO"],
	"boss_forge": ["skeleton", 640.0, 32.0, "boss", 12.0, 1900, 36, 2.8, "SHAI-HULUD DELLA FORGIA"],
	# Gigowatt (climb_gigowatt.gd) e le parti colpibili dei colossi: la vita la gestisce il loro nodo
	"boss_campanaro": ["camp_rest", 900.0, 0.0, "part", 14.0, 2600, 30, 1.0, "GIGOWATT"],
	# Fedele, il maggiordomo di Castel Malora (castello.gd lo muove): prima non puo' morire, a mezzanotte si'
	"maggiordomo": ["knight_fallen", 230.0, 0.0, "part", 6.0, 0, 30],
	"boss_malora": ["knight_fallen", 430.0, 0.0, "part", 7.0, 1500, 26, 1.12, "FEDELE, IL MAGGIORDOMO"],
	"camp_part": ["camp_rest", 999.0, 0.0, "part", 10.0, 0, 0],
}
# nemici speciali: attacchi unici, nome, barra della vita
const CHAMPS := {
	"knight_fallen": {"spr": "knight_fallen", "hp": 230.0, "spd": 40.0, "r": 8.0, "souls": 120, "dmg": 30.0, "scale": 1.35,
		"name": "CAVALIERE CADUTO", "atk": ["charge", "slam"], "kite": false},
	"reaper": {"spr": "reaper", "hp": 190.0, "spd": 44.0, "r": 8.0, "souls": 110, "dmg": 26.0, "scale": 1.35,
		"name": "MIETITORE", "atk": ["blink", "spin"], "kite": false},
	"summoner": {"spr": "summoner", "hp": 160.0, "spd": 34.0, "r": 7.0, "souls": 130, "dmg": 20.0, "scale": 1.25,
		"name": "EVOCATORE", "atk": ["summon", "fan"], "kite": true},
	"abomination": {"spr": "abomination", "hp": 340.0, "spd": 26.0, "r": 11.0, "souls": 180, "dmg": 34.0, "scale": 1.4,
		"name": "ABOMINIO", "atk": ["slam", "slam", "charge"], "kite": false},
	"frost_mage": {"spr": "frost_mage", "hp": 170.0, "spd": 34.0, "r": 7.0, "souls": 130, "dmg": 22.0, "scale": 1.25,
		"name": "STREGONE DEL GELO", "atk": ["nova", "fan"], "kite": true},
	"berserker": {"spr": "berserker", "hp": 210.0, "spd": 52.0, "r": 8.0, "souls": 140, "dmg": 26.0, "scale": 1.3,
		"name": "BERSERKER DI BRACE", "atk": ["charge", "charge", "spin"], "kite": false},
	"plague_doc": {"spr": "plague_doc", "hp": 180.0, "spd": 34.0, "r": 7.0, "souls": 130, "dmg": 18.0, "scale": 1.25,
		"name": "MEDICO DELLA PESTE", "atk": ["poison", "fan"], "kite": true},
}
# varianti: stesso comportamento di un tipo base ma con statistiche, taglia, colore e tratto diversi
const VARIANTS := {
	"skel_brute": {"b": "skeleton", "hp": 2.6, "spd": 0.75, "dmg": 1.4, "sc": 1.3, "tint": Color(1.0, 0.78, 0.7), "trait": ""},
	"skel_runner": {"b": "skeleton", "hp": 0.7, "spd": 1.7, "dmg": 0.8, "sc": 0.9, "tint": Color(0.8, 1.0, 0.8), "trait": ""},
	"ghoul_pale": {"b": "ghoul", "hp": 0.8, "spd": 1.4, "dmg": 1.0, "sc": 0.95, "tint": Color(1.25, 1.25, 1.3), "trait": ""},
	"cult_zealot": {"b": "cultist", "hp": 1.6, "spd": 1.0, "dmg": 1.2, "sc": 1.1, "tint": Color(1.4, 0.7, 0.7), "trait": ""},
	"wolf_dire": {"b": "wolf", "hp": 2.2, "spd": 0.9, "dmg": 1.4, "sc": 1.35, "tint": Color(0.75, 0.75, 0.9), "trait": ""},
	"bat_blood": {"b": "bat", "hp": 1.6, "spd": 1.1, "dmg": 1.3, "sc": 1.15, "tint": Color(1.5, 0.6, 0.6), "trait": ""},
	"zombie_bloated": {"b": "zombie", "hp": 1.2, "spd": 1.0, "dmg": 1.0, "sc": 1.2, "tint": Color(0.8, 1.3, 0.6), "trait": "esplosivo"},
	"spider_brood": {"b": "spider", "hp": 1.3, "spd": 0.9, "dmg": 1.0, "sc": 1.25, "tint": Color(0.9, 0.7, 1.3), "trait": "prolifico"},
	"gargoyle_obs": {"b": "gargoyle", "hp": 1.7, "spd": 0.9, "dmg": 1.2, "sc": 1.15, "tint": Color(0.6, 0.6, 0.75), "trait": ""},
	"orc_warlord": {"b": "orc", "hp": 2.1, "spd": 0.9, "dmg": 1.45, "sc": 1.25, "tint": Color(1.25, 0.85, 0.8), "trait": ""},
	"goblin_boss": {"b": "goblin", "hp": 2.4, "spd": 1.0, "dmg": 1.5, "sc": 1.3, "tint": Color(1.2, 1.1, 0.7), "trait": ""},
	"troll_frost": {"b": "troll", "hp": 1.2, "spd": 1.0, "dmg": 1.1, "sc": 1.0, "tint": Color(0.75, 0.95, 1.4), "trait": ""},
	"imp_cinder": {"b": "imp", "hp": 1.2, "spd": 1.2, "dmg": 1.1, "sc": 1.0, "tint": Color(1.6, 0.8, 0.4), "trait": "esplosivo"},
}
const TRAITS := {
	"veloce": Color(0.75, 1.25, 1.0), "corazzato": Color(0.8, 0.85, 1.05),
	"esplosivo": Color(1.5, 0.85, 0.5), "prolifico": Color(1.1, 0.8, 1.3),
}
var trait_ := ""
# arma moderna (anni '80): mira, avvisa con un lampo di puntamento, poi spara tre colpi veloci
const MODERN_KINDS := ["goblin", "kobold", "skeleton", "orc"]
const GUN_MIN := 34.0
const GUN_MAX := 175.0
var armed := false
var future_armed := false
var gun_cd := 1.5
var gun_aim := 0.0
var gun_burst := 0
var gun_next := 0.0
var gun_dir := Vector2.RIGHT
var future_weapon: Node2D


var inesperto := false      # non sa cosa ha in mano: finche' non impara, il colpo puo' finire male (_incidente)
var guasto := -1.0          # l'arma si sta surriscaldando: secondi allo scoppio


func arm_modern() -> void:
	armed = true
	inesperto = randf() < 0.55
	gun_cd = randf_range(0.8, 1.8)
	xp = int(xp * 1.3)


func arm_future() -> void:
	if future_armed or is_boss or champ:
		return
	future_armed = true
	armed = true
	inesperto = randf() < 0.6
	gun_cd = randf_range(1.2, 2.0)
	dmg *= 1.25
	xp = int(xp * 1.5)
	spr.modulate = spr.modulate * Color(0.68, 0.9, 1.25)
	future_weapon = Node2D.new()
	future_weapon.position = Vector2(7.0, -7.0)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-3.0, -2.0), Vector2(3.0, -2.0), Vector2(3.0, 1.0),
		Vector2(0.0, 1.0), Vector2(-1.0, 4.0), Vector2(-3.0, 3.0),
	])
	body.color = Color(0.22, 0.38, 0.5)
	future_weapon.add_child(body)
	var barrel := Polygon2D.new()
	barrel.polygon = PackedVector2Array([
		Vector2(2.0, -1.0), Vector2(7.0, -1.0), Vector2(7.0, 1.0), Vector2(2.0, 1.0),
	])
	barrel.color = Color(0.25, 0.9, 1.0)
	future_weapon.add_child(barrel)
	add_child(future_weapon)


## chi non ha mai visto un'arma del futuro: gli scoppia in mano, colpisce un amico, si spara addosso, vola all'indietro.
## Se gli va bene ha imparato. Vero se il colpo e' andato storto
func _incidente() -> bool:
	if not inesperto or is_boss or champ:
		return false
	var sorte := randf()
	if sorte < 0.35:
		inesperto = false
		return false
	var muso := position + Vector2(0, -6)
	if sorte < 0.55:      # la guarda da vicino, la scuote... e quella fischia sempre piu' forte
		guasto = 1.3
		main.snd2("arma_surriscalda", "laser_charge")
		return true
	if sorte < 0.80:      # il colpo parte dove non doveva: verso il compagno piu' vicino
		var amico: Enemy = null
		var vicino := 150.0
		for e in main.enemies:
			if is_instance_valid(e) and e != self and not e.dying and not e.is_boss and e.position.distance_to(position) < vicino:
				vicino = e.position.distance_to(position)
				amico = e
		if amico != null:
			gun_dir = (amico.position - position).normalized()
			main.spawn_projectile(muso + gun_dir * 10.0, gun_dir, 320.0, 0.0, 0.0, "plasma_bolt" if future_armed else "bullet")
			main.snd("laser" if future_armed else "shot")
			_ferisce(amico, amico.max_hp * 0.7, gun_dir)
			stun = 1.1      # resta li' a guardare
			return true
	if sorte < 0.92:      # il rinculo se lo porta via, e l'arma gli cade
		main.snd("laser" if future_armed else "shot")
		main.burst(muso, Color(1.0, 0.8, 0.4), 6, 60.0, 0.2)
		kb = -gun_dir * 420.0
		stun = 1.6
		_disarma()
		return true
	main.snd("laser" if future_armed else "shot")      # se la punta addosso
	_ferisce(self, max_hp * 0.6, -gun_dir)
	stun = 1.4
	return true


func _ferisce(chi: Enemy, quanto: float, verso: Vector2) -> void:
	chi.hurt(quanto, verso, 160.0, true)
	if chi.hp <= 0.0 and not chi.dying:
		chi.dying = true
		main.enemy_died(chi)


func _disarma() -> void:
	armed = false
	future_armed = false
	gun_aim = 0.0
	gun_burst = 0
	if future_weapon != null:
		future_weapon.queue_free()
		future_weapon = null


## l'arma impazzita: corre in tondo con le scintille in mano, poi salta in aria con chi gli sta attorno
func _guasto(dt: float) -> void:
	guasto -= dt
	main.move_body(self, Vector2.from_angle(t * 9.0) * speed * 1.7 * dt, radius)
	if fposmod(guasto, 0.12) < dt:
		main.burst(position + Vector2(0, -8), Color(0.5, 0.9, 1.0) if future_armed else Color(1.0, 0.7, 0.3), 3, 45.0, 0.2)
	if guasto <= 0.0:
		_disarma()
		Sorprese.esplode(main, position, 46.0)
		if not dying:
			_ferisce(self, max_hp * 2.5, Vector2.UP)


## vero mentre sta mirando o sparando: sta fermo, ed e' il momento per spostarsi o colpirlo
func _gun_update(dt: float, d: float) -> bool:
	if guasto > 0.0:
		_guasto(dt)
		return true
	if gun_burst > 0:
		gun_next -= dt
		if gun_next <= 0.0:
			gun_next = 0.13
			gun_burst -= 1
			var muzzle := position + Vector2(0, -6) + gun_dir * 10.0
			var way := gun_dir.rotated(randf_range(-0.05, 0.05))
			if clear_shot(muzzle, way):
				var color := Color(0.35, 0.9, 1.0) if future_armed else Color(1.0, 0.85, 0.4)
				main.spawn_projectile(muzzle, way, 250.0 if future_armed else 205.0, dmg * (0.65 if future_armed else 0.55), 0.0, "plasma_bolt" if future_armed else "bullet")
				main.burst(muzzle, color, 3, 35.0, 0.1)
				main.snd("laser" if future_armed else "shot")
		return true
	if gun_aim > 0.0:
		gun_aim -= dt
		if gun_aim > 0.18:      # nell'ultimo istante la mira non segue piu': si puo' schivare
			gun_dir = (main.player.position - position).normalized()
		if gun_aim <= 0.0:
			if _incidente():
				return true
			gun_burst = 3
			gun_next = 0.0
		return true
	gun_cd -= dt
	# senza linea di tiro non si ferma a mirare: continua a muoversi finche' non la trova
	if gun_cd <= 0.0 and d > GUN_MIN and d < GUN_MAX and clear_shot(position + Vector2(0, -6), (main.player.position - position).normalized()):
		gun_cd = randf_range(2.2, 3.2)
		gun_aim = 0.7
		gun_dir = (main.player.position - position).normalized()
		main.snd("cock")
		return true
	return false

const TEL := {"charge": 0.75, "slam": 0.85, "spin": 0.7, "summon": 0.9, "nova": 0.75, "fan": 0.55, "poison": 0.85, "blink": 0.5}
const LUNGE := {"wolf": [0.3, 200.0], "toad": [0.4, 230.0]}

var main
var kind := ""
var ai := "chase"
var hp := 3.0
var max_hp := 3.0
var speed := 30.0
var radius := 5.0
var xp := 3
var dmg := 1.0
var stun := 0.0
var touch_cd := 0.0
var lunge_hit := false
var awake := false
var kb := Vector2.ZERO
var flash := 0.0
var last_hp := -1.0
var tint_state := 0
var cd := 1.0
var tel := 0.0
var lunge := 0.0
var lunge_dir := Vector2.ZERO
var phase := randf() * 6.0
var t := randf() * 10.0
var is_boss := false
var champ := false
var elite := false
var souls_mult := 1.0
var zmult := 1.0           # forza della zona in cui e' nato (hp_mult): da qui il livello del nemico
var cyc_n := 0
var pattern := 0
var atk := ""
var summoner: Enemy = null
var spr: Sprite2D
var nm := ""
var scl := 1.0
var tel_wait := 0.5
var lunge_spd := 165.0
var base_speed := 30.0
var slow_t := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var dying := false
var horde := false
var sref: Dictionary = {}
var combo := 0
var orb := 1.0
var recover_t := 0.0
var blink_cd := 3.0
var dive_pos := Vector2.ZERO
var phase_n := 0
## il cambio di fase dei boss che hanno la mossa "furia": per quanti secondi restano fermi a farla (il colpo cade a 0,95, con l'onda)
const FURIA := {"boss_jailer": 1.15}
var furia_t := 0.0
var shield_state := 0      # scudo temporale (temporal_locks.gd): 0 nessuno, 1 alzato, 2 abbassato
var shield_t := 0.0
var shield_told := false
var pat_seen := {}
var col = null   # il colosso (cosa_boss.gd) a cui appartiene questa parte (null per i nemici normali)
var last_hit_t := -99.0
var fer := 1.0   # ferocia (0.68 ai primi livelli -> 1.0)   # il troll si rigenera se non lo colpisci per un po'


func setup(m, k: String, hp_mult := 1.0, is_elite := false, tint := Color.WHITE) -> void:
	main = m
	var vr: Dictionary = VARIANTS.get(k, {})
	if not vr.is_empty():
		k = str(vr["b"])
	kind = k
	var cyc: int = m.cycle
	zmult = hp_mult
	cyc_n = cyc
	var sprite_name := ""
	if CHAMPS.has(k):
		var c: Dictionary = CHAMPS[k]
		champ = true
		ai = "champ"
		hp = c["hp"] * hp_mult * 1.6
		speed = c["spd"]
		radius = c["r"]
		xp = c["souls"]
		dmg = c["dmg"] * 1.2
		scl = c["scale"]
		nm = c["name"]
		sprite_name = c["spr"]
		souls_mult = hp_mult
		if Story.has_chrono(m):
			shield_state = 1      # i piu' forti si aprono solo col Cronotone (temporal_locks.gd)
	else:
		var d: Array = DEFS[k]
		ai = d[3]
		hp = d[1] * hp_mult * 1.2
		speed = d[2]
		radius = d[4]
		xp = d[5]
		dmg = float(d[6]) * 1.3
		sprite_name = d[0]
		souls_mult = hp_mult
		is_boss = d.size() > 7
		if is_boss:
			scl = d[7]
			nm = d[8]
			souls_mult = 1.0
			var bmul := 2.35 if kind == "boss_jailer" else 2.0
			hp *= bmul
			dmg *= 1.3 if kind == "boss_jailer" else 1.25
			if kind == TemporalLocks.SHIELDED_BOSS and TemporalLocks.active(m):
				shield_state = 1
			speed *= 1.12
	if LUNGE.has(k):
		tel_wait = LUNGE[k][0]
		lunge_spd = LUNGE[k][1]
	hp *= 1.0 + 0.6 * cyc
	dmg *= 1.0 + 0.3 * cyc
	souls_mult *= 1.0 + 0.5 * cyc
	# difficolta' proporzionale al livello solo in parte: i nemici crescono piu' piano di te.
	# All'inizio colpiscono meno forte (si impara senza essere puniti), poi tornano a pieno danno.
	# la forza dipende soprattutto dalla ZONA (hp_mult): i nemici crescono con il livello solo un poco,
	# cosi' ad alto livello quelli delle zone iniziali si sconfiggono subito
	# salire di livello non li rinforza MAI: la loro forza viene dalla zona (solo nell'orda crescono col livello)
	var lvf := float(maxi(0, m.player.lv - 1)) if m.run_mode else 0.0
	var lsc := 0.6 if (is_boss or champ) else 1.0
	hp *= 1.0 + 0.016 * lvf * lsc
	dmg *= (0.97 + 0.03 * minf(1.0, lvf / 10.0)) * (1.0 + 0.008 * lvf * lsc)
	dmg *= 1.0 + 0.5 * (hp_mult - 1.0)   # le zone avanzate colpiscono anche piu' forte
	souls_mult *= 1.0 + 0.02 * float(maxi(0, m.player.lv - 1))
	hp *= 1.12      # difficolta' un po' piu' alta (+12% vita, +10% danno)
	dmg *= 1.10
	# l'inizio della storia e' un poco piu' morbido: -10% vita e -15% danno, niente dall'ottava tappa
	var green := 1.0 - clampf(float(m.journey_step()) / 7.0, 0.0, 1.0)
	hp *= 1.0 - 0.10 * green
	dmg *= 1.0 - 0.15 * green
	spr = Sprite2D.new()
	spr.texture = Game.tex(sprite_name)
	if k == "ooze_small":
		spr.scale = Vector2(0.62, 0.62)
	orb = 1.0 if randf() < 0.5 else -1.0
	spr.offset = Vector2(0, -8)
	if k in ["skeleton", "skel_archer", "boss_forge", "orc", "troll", "ogre"]:
		spr.offset.y -= (spr.texture.get_height() - 20) * 0.5
	add_child(spr)
	spr.modulate = tint
	if is_boss:
		spr.scale = Vector2(scl, scl)
		spr.offset = Vector2(0, -12)
		if k == "boss_forge":
			spr.modulate = Color(1.5, 0.8, 0.5)
	elif champ:
		spr.scale = Vector2(scl, scl)
	if is_elite and not is_boss and not champ:
		elite = true
		hp *= 2.2
		xp *= 3
		dmg *= 1.25
		spr.modulate = tint * Color(1.5, 1.25, 0.6)
		spr.scale = Vector2(1.25, 1.25)
	if not vr.is_empty():
		hp *= float(vr["hp"])
		speed *= float(vr["spd"])
		dmg *= float(vr["dmg"])
		xp = int(xp * (1.0 + 0.5 * (float(vr["hp"]) - 1.0)))
		spr.scale *= float(vr["sc"])
		spr.modulate = spr.modulate * (vr["tint"] as Color)
		trait_ = str(vr["trait"])
	elif not (is_boss or champ or elite) and k != "rat" and k != "ooze_small" and randf() < 0.22:
		trait_ = (TRAITS.keys() as Array).pick_random()
		match trait_:
			"veloce":
				speed *= 1.4
				hp *= 0.85
				spr.scale *= 0.92
			"corazzato":
				hp *= 1.9
				speed *= 0.85
				spr.scale *= 1.12
		spr.modulate = spr.modulate * (TRAITS[trait_] as Color)
		xp = int(xp * 1.4)
	Chrono.tune_enemy(self, is_boss or champ or elite)   # l'era del mondo rende i nemici piu' tecnologici
	if not (is_boss or champ) and kind in MODERN_KINDS and randf() < 0.42 * Chrono.eighties() and not Chrono.preview80:
		arm_modern()
	fer = m.ferocity(is_boss or champ)
	speed *= 0.55 + 0.45 * fer       # piu' lenti...
	dmg *= 0.8 + 0.2 * fer           # ...colpiscono un po' meno...
	max_hp = hp
	base_speed = speed
	cd = randf_range(0.6, 1.8)
	set_process(false)  # dorme finche' il giocatore non e' vicino (lo risveglia main)


func _process(dt: float) -> void:
	if main.state != "play":
		return
	if col != null:
		flash = maxf(0.0, flash - dt)
		return
	if kind == "troll" and hp < max_hp and t - last_hit_t > 3.0 and not dying:
		hp = minf(max_hp, hp + max_hp * 0.04 * dt)        # rigenerazione: va inseguito e abbattuto in fretta
		if int(t * 4.0) % 8 == 0:
			main.burst(position + Vector2(0, -10), Color(0.4, 0.9, 0.4), 1, 15.0, 0.4)
	t += dt
	flash = max(0.0, flash - dt)
	if slow_t > 0.0:
		slow_t -= dt
	speed = base_speed * (0.5 if slow_t > 0.0 else 1.0)
	if burn_t > 0.0:
		burn_t -= dt
		hp -= burn_dps * dt
		if has_meta("rialza") or has_meta("ora_ferma"):
			hp = maxf(hp, 1.0)      # il fuoco non li finisce
		if hp <= 0.0 and not dying:
			dying = true
			main.enemy_died(self)
			return
	spr.position.x = randf_range(-0.8, 0.8) if flash > 0.0 else 0.0   # al colpo trema, senza cambiare colore
	var tint_now := 0
	if slow_t > 0.0:
		tint_now = 1
	elif burn_t > 0.0:
		tint_now = 2
	if tint_now != tint_state:
		tint_state = tint_now
		spr.self_modulate = [Color.WHITE, Color(0.6, 0.85, 1.4), Color(1.5, 0.85, 0.55)][tint_now]
	var tgt: Node2D = main.pick_target(position)
	var to: Vector2 = tgt.position - position
	var d := to.length()
	var u: Vector2 = to / maxf(d, 0.001)
	spr.flip_h = to.x < 0.0
	if future_weapon != null:
		var aim := gun_dir if gun_aim > 0.0 or gun_burst > 0 else u
		future_weapon.rotation = aim.angle()
	if not awake:
		if has_meta("ronda"):      # di ronda nel buio: vede solo col suo cono (furtivo.gd)
			return
		if d < (80.0 + 30.0 * fer) * minf(sqrt(Gesti.vista(main)), 1.0):        # ai primi livelli ti notano un po' piu' tardi
			awake = true
			main.beast_note(kind)
		return
	if d > 280.0 and not is_boss and not has_meta("caccia") and not Gesti.chiamato(position):
		awake = false
		set_process(false)
		return
	if kb.length_squared() > 1.0:
		main.move_body(self, kb * dt, radius)
		kb = kb.move_toward(Vector2.ZERO, 500.0 * dt)
	touch_cd -= dt
	if stun > 0.0:
		stun -= dt
		return
	cd -= dt * fer                   # ...e attaccano meno spesso, finche' il giocatore e' di livello basso
	if armed and _gun_update(dt, d):
		return
	match ai:
		"chase":
			main.move_body(self, u * speed * dt, radius)
		"lunge":
			if tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					lunge = 0.25
					lunge_dir = u
					lunge_hit = false
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * lunge_spd * dt, radius)
			else:
				main.move_body(self, u * speed * dt, radius)
				if d < 46.0 and cd <= 0.0:
					tel = tel_wait
					cd = 1.9
		"bat":
			phase += dt * 7.0
			var a := to.angle() + sin(phase) * 1.2
			main.move_body(self, Vector2.from_angle(a) * speed * dt, radius)
		"range":
			var s := -1.0 if d < 70.0 else (1.0 if d > 105.0 else 0.0)
			main.move_body(self, (u * s * speed + u.orthogonal() * 10.0) * dt, radius)
			if tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					_shoot(position + Vector2(0, -6), u, 98.0, dmg)
			elif cd <= 0.0 and d < 170.0:
				tel = 0.4
				cd = 2.2
		"archer":
			var s2 := -1.0 if d < 85.0 else (1.0 if d > 125.0 else 0.0)
			main.move_body(self, (u * s2 * speed + u.orthogonal() * 8.0) * dt, radius)
			if tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					for i in range(-1, 2):
						_shoot(position + Vector2(0, -6), u.rotated(i * 0.22), 118.0, dmg)
			elif cd <= 0.0 and d < 190.0:
				tel = 0.5
				cd = 2.1
		"duelist":
			if recover_t > 0.0:
				recover_t -= dt
				main.move_body(self, -u * speed * 0.35 * dt, radius)
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					lunge = 0.13
					lunge_dir = u
					lunge_hit = false
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 150.0 * dt, radius)
				if lunge <= 0.0:
					combo -= 1
					if combo > 0:
						tel = 0.3
					else:
						recover_t = 0.8
						cd = 1.3
			else:
				if d > 36.0:
					main.move_body(self, u * speed * dt, radius)
				else:
					main.move_body(self, u.orthogonal() * orb * speed * 0.5 * dt, radius)
				if d < 46.0 and cd <= 0.0:
					combo = 2
					tel = 0.45
		"flank":
			if recover_t > 0.0:
				recover_t -= dt
				main.move_body(self, -u * speed * 0.3 * dt, radius)
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					lunge = 0.3
					lunge_dir = u
					lunge_hit = false
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 215.0 * dt, radius)
				if lunge <= 0.0:
					recover_t = 0.75
					cd = 1.2 + randf() * 1.2
			else:
				phase += dt
				if fmod(phase, 2.4) < dt:
					orb = -orb
				var radial: Vector2 = (u * (d - 64.0) * 0.9).limit_length(speed)
				main.move_body(self, (radial + u.orthogonal() * orb * speed * 0.85) * dt, radius)
				if cd <= 0.0 and d < 100.0:
					tel = 0.32
		"caster":
			blink_cd -= dt
			var sc := -1.0 if d < 80.0 else (1.0 if d > 125.0 else 0.0)
			main.move_body(self, (u * sc * speed + u.orthogonal() * orb * 10.0) * dt, radius)
			if tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					for i in range(-1, 2):
						_shoot(position + Vector2(0, -6), u.rotated(i * 0.3), 90.0, dmg)
					recover_t = 0.5
			elif recover_t > 0.0:
				recover_t -= dt
			elif d < 50.0 and blink_cd <= 0.0:
				blink_cd = 4.5
				var np: Vector2 = tgt.position + Vector2.from_angle(randf() * TAU) * 115.0
				if main.free_at(np, radius):
					main.burst(position, Color(0.5, 0.15, 0.6), 12, 40.0, 0.4)
					position = np
					main.burst(position, Color(0.5, 0.15, 0.6), 12, 40.0, 0.4)
			elif cd <= 0.0 and d < 190.0:
				tel = 0.55
				cd = 2.3
		"diver":
			if recover_t > 0.0:
				recover_t -= dt
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					lunge = 0.28
					lunge_dir = (dive_pos - position).normalized()
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 280.0 * dt, radius)
				if lunge <= 0.0:
					recover_t = 1.1
					cd = 1.6
			else:
				phase += dt
				if fmod(phase, 3.0) < dt:
					orb = -orb
				var radial2: Vector2 = (u * (d - 88.0) * 0.9).limit_length(speed)
				main.move_body(self, (radial2 + u.orthogonal() * orb * speed * 0.9) * dt, radius)
				if cd <= 0.0 and d < 140.0:
					dive_pos = tgt.position
					tel = 0.85
					main.spawn_hazard(dive_pos, 30.0, 0.85, 0.15, dmg, 0.0, Color(0.9, 0.3, 0.2))
		"ambusher":
			if recover_t > 0.0:
				recover_t -= dt
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					if atk == "web":
						_shoot(position + Vector2(0, -4), u, 105.0, dmg * 0.5, 1.5)
						recover_t = 0.45
						cd = 1.4
					else:
						lunge = 0.22
						lunge_dir = u
						lunge_hit = false
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 220.0 * dt, radius)
				if lunge <= 0.0:
					recover_t = 0.7
					cd = 1.1
			else:
				phase += dt * 6.0
				var sa := to.angle() + sin(phase) * 0.9
				main.move_body(self, Vector2.from_angle(sa) * speed * dt, radius)
				if cd <= 0.0:
					if d > 75.0 and d < 150.0:
						atk = "web"
						tel = 0.4
					elif d <= 75.0:
						atk = "bite"
						tel = 0.28
		"skirmish":
			if recover_t > 0.0:
				recover_t -= dt
				main.move_body(self, -u * speed * 1.6 * dt, radius)
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					_shoot(position + Vector2(0, -6), u.rotated(-0.12), 100.0, dmg)
					_shoot(position + Vector2(0, -6), u.rotated(0.12), 100.0, dmg)
					recover_t = 0.7
					cd = 1.7
			else:
				var s3 := -1.0 if d < 75.0 else (1.0 if d > 115.0 else 0.0)
				main.move_body(self, (u * s3 * speed + u.orthogonal() * orb * speed * 0.7) * dt, radius)
				if cd <= 0.0 and d < 170.0:
					tel = 0.4
		"phaser":
			if recover_t > 0.0:
				recover_t -= dt
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					recover_t = 0.9
					cd = 1.8
			else:
				main.move_body(self, u * speed * 0.7 * dt, radius)
				if cd <= 0.0 and d < 170.0:
					var behind: Vector2 = tgt.position - (main.player.face if tgt == main.player else u) * 38.0
					if main.free_at(behind, radius):
						main.burst(position, Color(0.4, 0.8, 1.0), 12, 40.0, 0.4)
						position = behind
						main.burst(position, Color(0.4, 0.8, 1.0), 12, 40.0, 0.4)
					var dv: Vector2 = (tgt.position - position).normalized()
					main.spawn_hazard(position + dv * 18.0, 32.0, 0.55, 0.15, dmg, 0.0, Color(0.5, 0.9, 1.0))
					tel = 0.6
		"pouncer":
			if recover_t > 0.0:
				recover_t -= dt
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					lunge = 0.34
					lunge_dir = u
					lunge_hit = false
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 250.0 * dt, radius)
				if lunge <= 0.0:
					recover_t = 1.0
					cd = 1.5
			else:
				if d > 100.0:
					main.move_body(self, u * speed * dt, radius)
				else:
					main.move_body(self, (-u * speed * 0.5 + u.orthogonal() * orb * speed * 0.5) * dt, radius)
				if cd <= 0.0 and d < 125.0 and d > 60.0:
					tel = 0.5
		"tank":
			if tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					recover_t = 1.0
			elif recover_t > 0.0:
				recover_t -= dt
			else:
				main.move_body(self, u * speed * dt, radius)
				# nelle orde (assalti e tappe della campagna) niente cerchi a terra: con venti zombi insieme non si poteva
				# piu' schivare nulla. Colpiscono al contatto, come gli altri
				if d < 40.0 and cd <= 0.0 and not (horde or has_meta("tappa")):
					tel = 0.8
					cd = 2.4
					main.spawn_hazard(position, 32.0, 0.8, 0.15, dmg, 0.0, Color(0.9, 0.3, 0.2))
		"champ":
			if shield_state > 0:
				TemporalLocks.champ_tick(self, dt)
			_champ_ai(dt, u, d)
		"boss":
			if shield_state > 0:
				TemporalLocks.boss_tick(self, dt)
			if furia_t > 0.0:
				furia_t -= dt
			elif recover_t > 0.0:
				recover_t -= dt
			elif tel > 0.0:
				tel -= dt
				if tel <= 0.0:
					_boss_attack(u)
					if lunge <= 0.0:
						recover_t = maxf(recover_t, 0.55)
			elif lunge > 0.0:
				lunge -= dt
				main.move_body(self, lunge_dir * 170.0 * dt, radius)
				if lunge <= 0.0:
					if combo > 0:
						combo -= 1
						tel = 0.35
						pattern = 2
					else:
						recover_t = 0.9
			else:
				main.move_body(self, u * speed * dt, radius)
				if cd <= 0.0:
					var pn := 0 if hp > max_hp * 0.66 else (1 if hp > max_hp * 0.33 else 2)
					if pn > phase_n:
						phase_n = pn
						main.say("%s: FURIA!" % nm)
						main.shake(9.0)
						main.snd2("%s_fase" % kind, "roar")
						_phase_burst()
						if FURIA.has(kind):      # lo si vede: urla e pianta l'arma quando parte l'onda (w3d_skin.gd, mossa "furia")
							furia_t = FURIA[kind]
							return
					pattern = randi() % (3 + pn * 1 + (1 if pn >= 1 else 0))
					if randf() < (0.3 + 0.2 * pn):
						pattern = 6   # mossa firma del boss
					pat_seen[pattern] = int(pat_seen.get(pattern, 0)) + 1
					tel = 0.6 if pn == 0 else 0.5
					cd = 1.5 if pn == 0 else (1.15 if pn == 1 else 0.9)
	var bob_base := -12.0 if is_boss else -8.0
	if kind == "skeleton" or kind == "skel_archer" or kind == "boss_forge":
		bob_base -= (spr.texture.get_height() - 20) * 0.5  # sprite piu' alti: i piedi restano allo stesso punto
	spr.offset.y = bob_base - (abs(sin(t * 9.0)) * 1.0 if ai != "bat" else sin(t * 12.0) * 2.0 - 4.0)
	if d < radius + 5.0 + (4.0 if is_boss else 0.0):
		if ai == "lunge" or ai == "boss" or ai == "champ" or ai == "duelist" or ai == "flank" or ai == "ambusher" or ai == "pouncer":
			if lunge > 0.0 and not lunge_hit:
				lunge_hit = true
				_hit_target(tgt, u, 3.0 if kind == "wisp" else 0.0)
		elif touch_cd <= 0.0:
			touch_cd = 0.75
			_hit_target(tgt, u, 2.5 if kind == "wisp" else 0.0)
	if hp != last_hp or tel > 0.0 or recover_t > 0.0:
		last_hp = hp
		queue_redraw()


# ---------------- nemici speciali
func _champ_ai(dt: float, u: Vector2, d: float) -> void:
	var c: Dictionary = CHAMPS[kind]
	if tel > 0.0:
		tel -= dt
		if tel <= 0.0:
			_champ_exec(u)
	elif lunge > 0.0:
		lunge -= dt
		main.move_body(self, lunge_dir * 210.0 * dt, radius)
		if lunge <= 0.0 and atk == "charge":
			main.spawn_hazard(position, 30.0, 0.12, 0.12, dmg, 0.0, Color(1.0, 0.5, 0.2))
	else:
		if c["kite"]:
			var s := -1.0 if d < 95.0 else (1.0 if d > 135.0 else 0.0)
			main.move_body(self, (u * s * speed + u.orthogonal() * 14.0) * dt, radius)
		else:
			main.move_body(self, u * speed * dt, radius)
		if cd <= 0.0 and d < (200.0 if c["kite"] else 120.0):
			_champ_start()


func _champ_start() -> void:
	var c: Dictionary = CHAMPS[kind]
	var list: Array = c["atk"]
	atk = list[randi() % list.size()]
	tel = TEL[atk]
	cd = 2.2 + randf() * 0.8
	var rr := 38.0 * scl / 1.3
	match atk:
		"slam":
			main.spawn_hazard(position, rr + 4.0, tel, 0.15, dmg, 0.0, Color(0.9, 0.25, 0.2))
		"spin":
			main.spawn_hazard(position, rr, tel, 0.12, dmg, 0.0, Color(0.95, 0.5, 0.2))
			main.spawn_hazard(position, rr, tel + 0.5, 0.12, dmg, 0.0, Color(0.95, 0.5, 0.2))
		"poison":
			main.spawn_hazard(main.player.position, 28.0, tel, 4.2, dmg * 0.3, 0.5, Color(0.4, 0.9, 0.3))


func _champ_exec(u: Vector2) -> void:
	var slow_f := 3.0 if kind == "frost_mage" else 0.0
	match atk:
		"charge":
			lunge = 0.5
			lunge_dir = u
			lunge_hit = false
		"summon":
			var alive := 0
			for e in main.enemies:
				if e.summoner == self:
					alive += 1
			if alive < 6:
				for i in 3:
					var a := TAU * i / 3.0 + randf()
					var pos := position + Vector2.from_angle(a) * 20.0
					if main.free_at(pos, 5.0):
						var m: Enemy = main.spawn_enemy("skeleton", pos, 0.6)
						m.awake = true
						m.set_process(true)
						m.summoner = self
			main.burst(position, Color(0.8, 0.3, 1.0), 20, 50.0, 0.5)
		"nova":
			for i in 16:
				_shoot(position + Vector2(0, -6), Vector2.from_angle(i * TAU / 16.0), 62.0, dmg * 0.8, slow_f)
			main.snd("roar")
		"fan":
			for i in range(-2, 3):
				_shoot(position + Vector2(0, -6), u.rotated(i * 0.24), 92.0, dmg * 0.8, slow_f)
		"blink":
			var tp: Vector2 = main.player.position - main.player.face * 26.0
			if main.free_at(tp, radius):
				main.burst(position, Color(0.5, 1.0, 0.8), 14, 40.0, 0.4)
				position = tp
				main.burst(position, Color(0.5, 1.0, 0.8), 14, 40.0, 0.4)
			main.spawn_hazard(position, 36.0, 0.35, 0.12, dmg, 0.0, Color(0.5, 1.0, 0.8))


## aspetto dei proiettili in base a chi li lancia
func shot_style(sl := 0.0) -> String:
	match kind:
		"skel_archer", "goblin_archer":
			return "arrow"
		"goblin", "orc":
			return "knife"
		"cultist", "goblin_shaman", "summoner":
			return "dark"
		"spider":
			return "web"
		"frost_mage", "boss_yeti":
			return "ice"
		"plague_doc":
			return "poison"
		"boss_wraith", "wraith":
			return "soul"
		"vampire":
			return "blood"
	return "fire"


## quanta strada deve avere libera davanti un colpo per partire: con un ostacolo a ridosso (staccionata, lapide, cassa)
## scoppierebbe addosso a chi lo tira, e sembra che i nemici si colpiscano da soli
const CLEAR_SHOT := 40.0


func clear_shot(from: Vector2, dir: Vector2) -> bool:
	var k := 0.0
	while k <= CLEAR_SHOT:
		if main.solid_at(from + dir * k):
			return false
		k += 4.0
	return true


func _shoot(pos: Vector2, dir: Vector2, spd: float, d: float, sl := 0.0) -> void:
	if not is_boss and not clear_shot(pos, dir):
		return
	main.spawn_projectile(pos, dir, spd, d, sl, shot_style(sl))


## nomi delle mosse dei boss per i suoni: audio/sfx/boss_<tipo>_<mossa>.mp3 (vedi audio/sfx/LEGGIMI.txt); se manca suona "roar"
const BOSS_MOVES := ["anello", "ventaglio", "scatto", "pioggia", "richiamo", "doppio_ventaglio"]
const BOSS_SIGNATURE := {"boss_jailer": "cariche", "boss_wraith": "teletrasporto", "boss_gargoyle": "picchiata", "boss_hanged": "corvi", "boss_ooze": "melme", "boss_yeti": "gelo", "boss_forge": "fiamme"}


func _boss_attack(u: Vector2) -> void:
	main.snd2("%s_%s" % [kind, BOSS_MOVES[pattern] if pattern < 6 else BOSS_SIGNATURE.get(kind, "firma")], "roar")
	var p := position + Vector2(0, -8)
	match pattern:
		0:
			for i in 14:
				_shoot(p, Vector2.from_angle(i * TAU / 14.0 + t), 70.0, dmg)
			main.shake(5.0)
		1:
			var n := 3 if hp > max_hp * 0.5 else 5
			for i in range(-n, n + 1):
				_shoot(p, u.rotated(i * 0.24), 85.0, dmg)
		2:
			lunge = 0.3
			lunge_dir = u
			lunge_hit = false
		3:
			# pioggia di colpi: cerchi di danno attorno al giocatore, scaglionati
			for i in 6:
				var off := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 70.0)
				main.spawn_hazard(main.player.position + off, 22.0, 0.7 + i * 0.16, 0.12, dmg, 0.0, Color(0.9, 0.25, 0.2))
		4:
			# richiamo: due servitori
			var cnt := 0
			for en in main.enemies:
				if en.horde == false and en.kind == "skeleton":
					cnt += 1
			if cnt < 6:
				for i in 2:
					var sp: Enemy = main.spawn_enemy("skeleton", position + Vector2.from_angle(randf() * TAU) * 26.0, 1.0, false, Color.WHITE)
					sp.awake = true
					sp.set_process(true)
		6:
			_boss_signature(u)
		5:
			# doppio ventaglio incrociato
			for i in range(-4, 5):
				_shoot(p, u.rotated(i * 0.2), 80.0, dmg)
				_shoot(p, u.rotated(i * 0.2 + 0.1), 105.0, dmg)


## cambio di fase: onda d'urto annunciata (si schiva allontanandosi) e due rinforzi
func _phase_burst() -> void:
	main.spawn_hazard(position, 64.0, 0.95, 0.2, dmg * 1.25, 0.0, Color(1.0, 0.35, 0.15))
	for i in 2:
		var minion: Enemy = main.spawn_enemy("skeleton", position + Vector2.from_angle(randf() * TAU) * 30.0, 1.0, false, Color.WHITE)
		minion.awake = true
		minion.set_process(true)


## mossa firma: ogni boss ha un attacco tutto suo
func _boss_signature(u: Vector2) -> void:
	var pl: Node2D = main.player
	match kind:
		"boss_jailer":
			combo = 2   # tre cariche di fila
			lunge = 0.3
			lunge_dir = u
			lunge_hit = false
		"boss_wraith":
			var behind: Vector2 = pl.position - main.player.face * 40.0
			if main.free_at(behind, radius):
				main.burst(position, Color(0.4, 0.8, 1.0), 16, 50.0, 0.4)
				position = behind
				main.burst(position, Color(0.4, 0.8, 1.0), 16, 50.0, 0.4)
			for i in 3:
				main.spawn_hazard(position + Vector2.from_angle(i * TAU / 3.0 + t) * 34.0, 24.0, 0.5 + i * 0.2, 0.15, dmg, 0.0, Color(0.5, 0.9, 1.0))
			main.spawn_hazard(position, 40.0, 0.7, 0.15, dmg, 0.0, Color(0.5, 0.9, 1.0))
		"boss_gargoyle":
			main.spawn_hazard(pl.position, 52.0, 1.0, 0.2, dmg * 1.4, 0.0, Color(0.9, 0.3, 0.2))
			dive_pos = pl.position
			recover_t = 1.5
		"boss_hanged":
			var n := 0
			for en in main.enemies:
				if en.kind == "crow":
					n += 1
			if n < 6:
				for i in 3:
					var cw: Enemy = main.spawn_enemy("crow", position + Vector2.from_angle(randf() * TAU) * 24.0, 1.0, false, Color.WHITE)
					cw.awake = true
					cw.set_process(true)
		"boss_ooze":
			for i in 3:
				var os: Enemy = main.spawn_enemy("ooze_small", position + Vector2.from_angle(i * TAU / 3.0) * 22.0, 1.0, false, Color.WHITE)
				os.awake = true
				os.set_process(true)
			for i in 3:
				main.spawn_hazard(pl.position + Vector2.from_angle(randf() * TAU) * 40.0, 26.0, 0.6, 4.0, dmg * 0.25, 0.5, Color(0.4, 0.9, 0.3), 0.5)
		"boss_yeti":
			for i in 16:
				_shoot(position + Vector2(0, -8), Vector2.from_angle(i * TAU / 16.0), 62.0, dmg * 0.7, 1.5)
			main.spawn_hazard(position, 60.0, 0.8, 0.2, dmg, 0.0, Color(0.6, 0.85, 1.0))
		"boss_forge":
			for i in 6:
				main.spawn_hazard(position + u * (28.0 * (i + 1)), 22.0, 0.45 + i * 0.14, 0.15, dmg, 0.0, Color(1.0, 0.5, 0.15))
		"vampire":
			var nb := 0
			for en in main.enemies:
				if en.kind == "bat":
					nb += 1
			if nb < 8:
				for i in 4:
					var bt: Enemy = main.spawn_enemy("bat", position + Vector2.from_angle(randf() * TAU) * 28.0, 1.0, false, Color.WHITE)
					bt.awake = true
					bt.set_process(true)
			var bh: Vector2 = pl.position - main.player.face * 44.0
			if main.free_at(bh, radius):
				position = bh
			main.spawn_hazard(position, 44.0, 0.6, 0.15, dmg, 0.0, Color(0.8, 0.1, 0.2))
		_:
			lunge = 0.3
			lunge_dir = u
			lunge_hit = false


func _draw() -> void:
	if col != null:
		return
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1, 0.4))
	var sh := radius + (8.0 if is_boss else 2.0) * (1.0 if not elite else 1.2) + (4.0 if champ else 0.0)
	draw_circle(Vector2.ZERO, sh, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tel > 0.0 and int(t * 20.0) % 2 == 0:
		var y := -34.0 if is_boss else (-28.0 if champ else -22.0)
		draw_rect(Rect2(-1, y, 2, 5), Color(1, 0.2, 0.2))
		draw_rect(Rect2(-1, y + 7, 2, 2), Color(1, 0.2, 0.2))
	if recover_t > 0.0:
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 6.0, -22.0 + sin(a) * 2.0), 1.1, Color(1.0, 0.9, 0.4))
	if champ and awake:
		var w := 26.0
		draw_rect(Rect2(-w / 2 - 1, -30, w + 2, 4), Color(0, 0, 0, 0.85))
		draw_rect(Rect2(-w / 2, -29, w * clampf(hp / max_hp, 0.0, 1.0), 2), Color(0.85, 0.5, 0.15))


func hurt(d: float, dir: Vector2, force: float, heavy := false) -> void:
	if col != null:
		d = col.part_hurt(self, d)
		if d <= 0.0:
			return
	if has_meta("esattore"):      # la porta del Debito para i colpi (esattore.gd)
		d = (get_meta("esattore") as Object).call("filtra", d)
		if d <= 0.0:
			return
	last_hit_t = t
	if shield_state == 1:
		d *= TemporalLocks.SHIELD_FACTOR
		heavy = false
	var crit: bool = randf() < main.player.crit_now()
	if crit:
		d *= 2.0
	if recover_t > 0.0:
		d *= 1.5 if not is_boss else 1.25
		main.popup(position + Vector2(0, -24), "PUNITO", Color(1.0, 0.85, 0.35))
	hp -= d
	flash = 0.1
	awake = true
	set_process(true)
	kb = dir * force * (0.2 if is_boss else (0.4 if champ else 1.0))
	if not (is_boss or champ):
		if heavy:
			stun = 0.55
			tel = 0.0
			lunge = 0.0
		elif tel <= 0.0 and lunge <= 0.0:
			stun = 0.18
	main.snd2("colpo_" + str(kind), "colpo_default")        # audio/sfx/colpo_<tipo>.ogg sostituisce il suono generico "hit"
	main.popup(position + Vector2(0, -14), str(int(round(d))) + ("!" if crit else ""),
		Color(1, 0.82, 0.3) if crit else Color(1, 1, 1))
	main.burst(position, Color(0.42, 0.06, 0.09) if kind != "skeleton" else Color(0.62, 0.59, 0.50), 4, 32.0, 0.24)      # poche gocce scure (richiesta del 28 dic: era troppo)
	if str(main.area) == "world":
		Tracce.sangue(position, dir, str(kind), hp <= 0.0 and not dying)
	if has_meta("esattore"):      # la proposta per il Debito (esattore.gd): ogni colpo va sul conto, e non muore mai cosi'
		(get_meta("esattore") as Object).call("colpo_preso" if hp > 0.0 else "abbattuto")
		return
	if hp <= 0.0 and not dying:
		if has_meta("rialza"):
			Campaign.rise_again(main, self)
			return
		if has_meta("ora_ferma"):      # il maggiordomo di Castel Malora: cade in ginocchio, non muore
			CastelMalora.in_ginocchio(main, self)
			return
		dying = true
		main.enemy_died(self)


func death_trait() -> void:
	match trait_:
		"esplosivo":
			main.burst(position, Color(1.0, 0.55, 0.2), 22, 90.0, 0.5)
			main.shake(3.0)
			main.snd("kill")
			var pl: Node2D = main.player
			if pl.position.distance_to(position) < 34.0:
				pl.hurt(dmg * 0.8, (pl.position - position).normalized(), 0.0)
		"prolifico":
			for i in 2:
				var sp: Enemy = main.spawn_enemy("rat", position + Vector2(randf_range(-8, 8), randf_range(-5, 5)), 1.0, false, Color.WHITE)
				sp.awake = true
				sp.set_process(true)


func apply_status(kind_: String, dur: float, val: float) -> void:
	if kind_ == "slow":
		slow_t = maxf(slow_t, dur * (0.4 if is_boss else 1.0))
	elif kind_ == "burn":
		burn_t = maxf(burn_t, dur)
		burn_dps = maxf(burn_dps, val)


func _hit_target(tgt: Node2D, u: Vector2, slow: float) -> void:
	if tgt == main.player and main.player.try_parry(self):
		return
	if tgt == main.player:
		main.player.hurt(dmg, u, slow)
		var th: float = main.player.arm("th")
		if th > 0.0 and not dying:
			hurt(dmg * th, -u, 30.0)   # spine dell'armatura
	elif tgt is Villager:
		(tgt as Villager).hurt(dmg * 1.6)
	elif tgt is Ally:
		(tgt as Ally).hurt(dmg * 0.8)


## livello del nemico: la forza viene dalla zona (come in un souls), non dal livello del giocatore. Zona iniziale ~2,
## ogni passo di zona piu' dura ~+6; campioni +3, elite +2, boss +8; ogni ciclo di gioco +8
func nivel() -> int:
	var l := 1.0 + (zmult - 1.0) * 12.0 + 8.0 * float(cyc_n)
	if is_boss:
		l += 8.0
	elif champ:
		l += 3.0
	elif elite:
		l += 2.0
	return clampi(roundi(l), 1, 60)


## le anime dipendono dal livello: chi e' molto piu' forte di te paga fino al +40%, chi e' molto piu' debole poco (almeno il 20%)
## (cosi' non conviene fare grinding nelle zone gia' superate)
func fattore_livello(plv: int) -> float:
	var d := nivel() - plv
	if d >= 0:
		return 1.0 + 0.04 * float(mini(d, 10))
	return clampf(1.0 + 0.12 * float(d), 0.2, 1.0)
