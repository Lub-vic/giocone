class_name Materia
extends RefCounted
## LA GRAFICA NUOVA (materia vera, luci vere), prima tappa: il mondo aperto mentre si gioca.
## Si accende da Impostazioni > GRAFICA (settings["materia"]). Spenta non cambia nulla. Vale anche per gli scontri di fianco
## sulle strade del mondo (di_lato). Cutscene, UFO, prima persona e VR restano com'erano. I materiali stanno in shaders/materia.gdshaderinc.

const RIS := Vector2i(960, 540)      # la stessa di sempre: a 640x360 sgranava tutto (28 dic)

static var ris := RIS      # quella della voce scelta in PIXEL (di base la 2, voluta il 28 dic)

## quanto e' pixellato il mondo: [nome, risoluzione, pixel dipinti per cella]. Si sceglie dal menu debug (METEO E GRAFICA) o con ALT+F7
const PIXEL := [["960x540, GRANA FINE", Vector2i(960, 540), 28.0], ["960x540, GRANA MEDIA", Vector2i(960, 540), 18.0], ["960x540, GRANA GROSSA", Vector2i(960, 540), 12.0],
	["800x450 (NON ESATTA)", Vector2i(800, 450), 28.0], ["640x360", Vector2i(640, 360), 28.0], ["640x360, GRANA GROSSA", Vector2i(640, 360), 12.0]]


static func pixel(i: int) -> void:
	var q: Array = PIXEL[clampi(i, 0, PIXEL.size() - 1)]
	ris = q[1]
	RenderingServer.global_shader_parameter_set("materia_grana", q[2])

const TRAMA_CASA := 0.4      # dentro casa la trama e' tenue (richiesta del 28 dic: era troppo marcata)
const TRAMA_MONDO := 0.5     # e fuori dal villaggio
const FUOCHI := 7            # fiamme con luce vera insieme (di sempre: 4); le ombre restano ai due fuochi piu' vicini
const CALDO := Color(1.0, 0.66, 0.40)       # fuoco vero, fra la tinta di sempre e quella della piazzetta
## LE OMBRE (2 gen): la luce bassa e di lato le allunga, quella diffusa le cancella. fuoco = quota delle fiamme sopra il terreno;
## il mondo e' cupo (2 gen, «troppo luminoso»): giorno livido e basso, i fuochi sono pozze strette nel buio (raggio, cala).
## fioche = quanto fanno i fuochi senza ombre; luna = [inclinazione, giro] da nord-ovest, dalla parte del disco nel cielo
static var luci := {"fuoco": 5.0, "forza": 1.0, "ombre": 3, "fioche": 0.8, "riverbero": 0.22, "luna": Vector2(-36, -118), "luna_notte": 1.35, "fondo_notte": 0.13, "sole_k": 2.0, "fondo_k": 0.6, "freddo": 0.75, "fuochi_giorno": 0.55, "raggio": 12.0, "cala": 1.4}
const PIAZZA := 8.5          # raggio dello spiazzo lastricato attorno al falo' del villaggio

## quanto e' morbida la resa: [nome, forza]. Si sceglie dal menu debug o con MAIUSC+F7
const MORBIDEZZA := [["COM'E' ORA", 0.0], ["VIA DI MEZZO", 0.5], ["PIU' CARAMELLOSA", 1.0]]
static var morbida := 0.0           # 0 = netta (com'e'), 1 = la piu' morbida: in prova dal 29 dic
static var accesa := false          # in questo fotogramma
static var ripresa := false         # una cutscene nel mondo: pezzi, terreno, erba e trame nuovi, ma le luci restano della regia
static var mantello: MantelloVivo = null
static var erba: ErbaMondo = null
static var prova_senza: Array = []      # solo per la prova --profilo: pezzi da tenere spenti
static var pozze := 0.0
static var pf := {}               # tempi per istruzione, solo nelle prove (materia_prova --costi)
static var crono: Array = []


## LE FIGURE RESTANO QUELLE DI SEMPRE (scelta del 28 dic): tinte piatte e sagoma netta le staccano dallo sfondo; con grana,
## pieghe e ombre morbide si confondevano col terreno.
static func voluta(sk: W3DSkin) -> bool:
	if sk.gm.ufo is ClimbTower and torre(sk):
		return true
	if not sk.fwd or int(sk.gm.settings.get("materia", 0)) == 0:
		return false
	if conca(sk):
		return true
	if in_scena(sk) or (sk.in_cine and CasaNuova.accesa and sk.active):
		return true
	return (sk.world_on or CasaNuova.accesa) and sk.active and not sk.in_cine and (sk.gm.ufo == null or di_lato(sk)) and (sk.gm.side_road == null or di_lato(sk)) \
			and (sk.gm.side_road != null or not sk.gm.side_scroll_active or di_lato(sk)) and not (sk.cine != null and sk.cine.active) and not (sk.ed != null and sk.ed.on)


## la tana di Assimilazione, scontro e scene: pezzi e trame nuovi, luci sue (W3DSkin._luci_conca)
static func conca(sk: W3DSkin) -> bool:
	return str(sk.gm.area) == CosaBoss.AREA and sk.active and not sk.world_on


## una cutscene girata nel mondo aperto (non i set propri: sogno, Loggia, Assimilazione)
static func in_scena(sk: W3DSkin) -> bool:
	if not sk.world_on or not sk.active or str(sk.gm.area) != "world" or not di_lato(sk):
		return false
	if sk.cine != null and sk.cine.active:
		return sk.cine.dream == null or sk.cine.dream is W3DRitual      # la collina del rito e' fatta coi pezzi nuovi
	return sk.in_cine


## lo scorrimento di fianco nel mondo (Via della Cenere, fonderie): stessi pezzi e stesse trame
static func di_lato(_sk: W3DSkin) -> bool:
	return not "--senzalato" in OS.get_cmdline_user_args()


static func di_fianco(sk: W3DSkin) -> bool:
	return sk.gm.side_scroll_active or sk.gm.side_road != null or sk.gm.ufo != null


## le case dentro: si costruiscono coi pezzi veri (casa_nuova.gd)
static func interno(sk: W3DSkin) -> bool:
	_celle(sk)
	return sk.fwd and int(sk.gm.settings.get("materia", 0)) == 1 and CasaNuova.voluta(str(sk.gm.area), sk.gm.area_look)


## le Celle dell'inizio non dichiarano muri e pavimento (nella grafica di sempre hanno i loro): qui si', come gli altri sotterranei
const CELLE := {"pavimento": "conci", "muro": "secco", "colore_pavimento": Color(0.185, 0.176, 0.186), "colore_muri": Color(0.300, 0.288, 0.320), "luce_malata": 0.15}
static var _celle_prima := {}


static func _celle(sk: W3DSkin) -> void:
	if not str(sk.gm.area) in ["voce", "d0"]:
		return
	var lk: Dictionary = sk.gm.area_look
	var su: bool = sk.fwd and int(sk.gm.settings.get("materia", 0)) == 1
	if su == lk.has("pavimento"):
		return
	for k: String in CELLE:
		if su:
			_celle_prima[k] = lk.get(k)
			lk[k] = CELLE[k]
		elif _celle_prima.get(k) != null:
			lk[k] = _celle_prima[k]
		else:
			lk.erase(k)


## la torre della scalata (torre_gotica.gd)
static func torre(sk: W3DSkin) -> bool:
	return sk != null and sk.fwd and int(sk.gm.settings.get("materia", 0)) == 1


## a fine giro, dopo meteo e luci di sempre: accende o spegne, e regola le luci
static func giro(sk: W3DSkin, dt: float) -> void:
	var on := voluta(sk)
	if on != accesa:
		accesa = on
		RenderingServer.global_shader_parameter_set("materia", 1.0 if on else 0.0)
		_misura(sk, ris if on else Vector2i(960, 540))
		# ombre del sole a 2048: 34 punti per cella, gia' piu' fini di un pixel della vista. Vale circa 3 ms, che ripagano erba e trame
		RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true)
		if not on:
			_spegni(sk)
	if not on:
		return
	var scena := in_scena(sk)
	if scena != ripresa:
		ripresa = scena
		_spegni(sk)
	for mt: ShaderMaterial in [sk.mat, sk.mat_prop]:
		mt.set_shader_parameter("trama_k", _trama(sk))
		if sk.world_on:
			mt.set_shader_parameter("malato", 0.0)
	if sk.vp.size != ris:
		_misura(sk, ris)
	RenderingServer.global_shader_parameter_set("materia_morbida", morbida)
	var wet: float = sk.weather3d.wet if sk.weather3d != null else 0.0
	RenderingServer.global_shader_parameter_set("materia_bagnato", clampf(wet, 0.0, 1.0))
	# le pozzanghere si riempiono in mezzo minuto di pioggia e ci mettono cinque minuti ad asciugare
	pozze = clampf(pozze + (dt / 35.0 * wet if wet > 0.3 else -dt / 300.0), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("materia_pozze", pozze if sk.world_on else 0.0)
	if sk.gm.ufo is ClimbTower:      # la torre ha luna e torce sue (climb_tower.gd): qui solo l'alone delle fiamme
		if sk.luci_giu != 0.0 or erba != null:
			_spegni(sk)
		sk.env.glow_enabled = true
		sk.env.glow_intensity = 0.45
		sk.env.glow_bloom = 0.02
		sk.env.glow_hdr_threshold = 1.1
		sk.env.glow_hdr_luminance_cap = 1.7
		return
	if conca(sk):
		if sk.luci_giu != 0.0 or erba != null:
			_spegni(sk)
		if not "mantello" in prova_senza:
			_mantello(sk, dt)
		return
	if not sk.world_on:
		_giro_casa(sk, dt)
		return
	if scena:
		_semina(sk)
		return
	# forme e ombre della piazzetta, tinte del gioco di sempre (richiesta del 28 dic: niente saturazione in piu'). Il chiarore finto attorno all'eroe lo spengono gli shader.
	sk.world_real = FUOCHI
	var fianco := di_fianco(sk)      # duelli di fianco, inseguimento, volo: luci gia' regolate per la loro camera
	sk.sun.rotation_degrees = Vector3(-36, -35, 0) if fianco else Vector3(luci["luna"].x, luci["luna"].y, 0)
	sk.luci_giu = lerpf(4.7, 2.9, morbida)      # il gioco le tiene alte sette celle: da li' schiacciano tutto, piu' basse scolpiscono
	var e: Environment = sk.env
	var buio: float = 1.0 - (sk.weather3d.daylight if sk.weather3d != null else 0.0)
	e.glow_enabled = not _senza("alone")
	e.glow_intensity = 0.45
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.1
	e.glow_hdr_luminance_cap = 1.7      # uno scoppio bianco resta uno scoppio: senza tetto diventava un faro
	e.ambient_light_color = e.ambient_light_color.lerp(Color(0.42, 0.45, 0.54), 0.6)
	e.ambient_light_energy = lerpf(e.ambient_light_energy * (1.3 if fianco else float(luci["fondo_k"])), 0.22 if fianco else float(luci["fondo_notte"]), buio)
	sk.sun.light_color = sk.sun.light_color.lerp(Color(0.62, 0.70, 0.86), 0.6 * buio)
	if not fianco:      # il giorno e' livido, mai dorato: il caldo lo danno solo i fuochi
		sk.sun.light_color = sk.sun.light_color.lerp(Color(0.60, 0.68, 0.78), float(luci["freddo"]) * (1.0 - buio))
	sk.sun.light_energy = lerpf(sk.sun.light_energy * (1.3 if fianco else float(luci["sole_k"])), 0.20 if fianco else float(luci["luna_notte"]), buio)
	if Stealth.fade > 0.0:      # la notte senza luna del Sanatorio: le luci delle ronde sono le sole vere
		e.ambient_light_energy *= lerpf(1.0, 0.42 if fianco else 0.71, Stealth.fade)
		sk.sun.light_energy *= lerpf(1.0, 0.18 if fianco else 0.027, Stealth.fade)
	e.ambient_light_energy *= 1.0 + 0.55 * morbida
	if morbida > 0.0:      # le fiamme si allargano in un alone
		e.glow_intensity = lerpf(0.45, 0.95, morbida)
		e.glow_bloom = lerpf(0.02, 0.10, morbida)
		e.glow_hdr_threshold = lerpf(1.1, 0.8, morbida)
	var t: float = sk.lamp_t
	for i in sk.pool.size():
		var l: OmniLight3D = sk.pool[i]
		if not l.visible:
			continue
		var opaca: float = (1.0 - 0.38 * morbida) * sk.ombra_q[i]
		if not is_equal_approx(l.shadow_opacity, opaca):
			l.shadow_opacity = opaca
			l.shadow_blur = 1.6 + 1.8 * morbida
		l.light_color = l.light_color.lerp(CALDO, 0.8)
		l.light_energy *= lerpf(0.34 if fianco else float(luci["fuochi_giorno"]), 1.05, buio) * (0.92 + 0.05 * sin(t * 7.3 + l.position.x) + 0.03 * sin(t * 13.1 + l.position.z))
		var raggio: float = 17.0 if fianco else float(luci["raggio"])
		if not is_equal_approx(l.omni_range, raggio):      # riscriverlo uguale fa ridisegnare le ombre: solo quando cambia
			l.omni_range = raggio
			l.omni_attenuation = 1.2 if fianco else float(luci["cala"])
	_semina(sk)
	# niente SSAO: nel mondo aperto costringe a ridisegnare tutta la geometria (quasi il doppio del tempo di scheda video)
	if not "mantello" in prova_senza:
		var t0 := Time.get_ticks_usec()
		_mantello(sk, dt)
		crono.append((Time.get_ticks_usec() - t0) / 1000.0)


static var patina := Vector3(-1, 0, 0)      # meno di zero: appena entrati, subito quella giusta


static func _semina(sk: W3DSkin) -> void:
	if erba == null or not is_instance_valid(erba):
		erba = ErbaMondo.new()
		sk.vp.add_child(erba)
	erba.visible = not _senza("erba")
	var ce := Vector2(sk.gm.SEEDS[0]) + Vector2(3.5, 0.5)      # il falo' (vedi world_off)
	sk.mat_ground.set_shader_parameter("piazza", Vector3(ce.x, ce.y, PIAZZA))
	erba.segui(sk.mat_ground, sk.gm, sk.pos)
	var dt := sk.get_process_delta_time()      # il mondo che reagisce
	Tracce.giro(sk, dt)
	Rottami.giro(sk, dt)
	Incendio.giro(sk, dt)
	Corvi.giro(sk, dt)
	Vita.giro(sk, dt)
	Gesti.giro(sk, dt)
	var cq := Vector2i(sk.pos.floor())      # ghiacci, fonderie e palude lasciano il segno sulle cose
	var bq: int = sk.gm.biome_at(cq.x, cq.y)
	var vuole := Vector3(1, 0, 0) if bq == 5 else (Vector3(0, 1, 0) if bq == 6 else (Vector3(0, 0, 1.0) if bq == 3 else (Vector3(0, 0, 0.55) if bq == 2 else Vector3.ZERO)))
	patina = vuole if patina.x < -0.5 else patina.move_toward(vuole, dt * 0.35)
	for mt: ShaderMaterial in [sk.mat, sk.mat_prop]:
		mt.set_shader_parameter("patina", patina)


## nel villaggio la trama e' piena (cosi' e' piaciuto), poi si attenua lungo la strada senza stacchi
static func _trama(sk: W3DSkin) -> float:
	if not sk.world_on:
		return TRAMA_CASA
	return lerpf(1.0, TRAMA_MONDO, smoothstep(34.0, 70.0, sk.pos.distance_to(Vector2(sk.gm.SEEDS[0]))))


## dentro casa: niente sole ne' erba. La luce la fanno camino, lumi e finestre; quella finta sull'eroe si abbassa
static func _giro_casa(sk: W3DSkin, dt: float) -> void:
	if sk.luci_giu != 0.0 or erba != null:
		_spegni(sk)
	var e: Environment = sk.env
	e.glow_enabled = not _senza("alone")
	e.glow_intensity = 0.45
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.1
	e.glow_hdr_luminance_cap = 1.7
	sk.hero_light.light_energy *= 0.55 if str(sk.gm.area).begins_with("int|house") else 0.85      # nei sotterranei si combatte: attorno a Kilgore si deve vedere
	# LUCI MALATE (28 dic): il fuoco e' itterico, il freddo e' livido, l'aria ha un fondo di bile; e qualche fiamma sta morendo.
	# Quanto, lo dice look_luce_malata nella scena dell'area (0 = luci sane)
	var casa := str(sk.gm.area).begins_with("int|house")
	var mal := float(sk.gm.area_look.get("luce_malata", 0.42 if casa else 0.62))
	var t: float = sk.lamp_t
	for mt: ShaderMaterial in [sk.mat, sk.mat_prop]:
		mt.set_shader_parameter("malato", mal)
	for l: OmniLight3D in sk.pool:
		if l.visible:
			l.light_color = malata(l.light_color, mal)
			l.light_energy *= (1.32 if sk.gm.area_look.has("malora") else 1.05) * _morente(l.position, t, mal)
	sk.hero_light.light_color = sk.hero_light.light_color.lerp(Color(0.84, 0.92, 0.74), mal)
	e.ambient_light_color = e.ambient_light_color.lerp(Color(0.40, 0.47, 0.33), mal * 0.75)
	e.fog_light_color = e.fog_light_color.lerp(Color(0.052, 0.060, 0.034), mal * 0.75)
	StanzaViva.giro(sk, dt)
	if not "mantello" in prova_senza:
		_mantello(sk, dt)


static func malata(c: Color, quanto: float) -> Color:
	var caldo := clampf((c.r - c.b) * 1.8 + 0.25, 0.0, 1.0)
	var rosso := clampf((0.62 - c.g / maxf(c.r, 0.01)) * 3.0, 0.0, 1.0) * caldo      # braci e candele di sangue: livido, non giallo
	var m := Color(0.50, 0.70, 0.55).lerp(Color(0.84, 0.80, 0.42), caldo).lerp(Color(0.88, 0.52, 0.34), rosso)
	return c.lerp(m, quanto)


## il respiro lento di ogni fiamma, e i cedimenti: ognuna a tempi suoi, mai tutte insieme
static func _morente(p: Vector3, t: float, quanto: float) -> float:
	var s := InterniStile.h(roundf(p.x), roundf(p.z), 7.0)
	var k := 1.0 + 0.07 * sin(t * (0.9 + s) + s * 40.0)
	var cede := smoothstep(0.76, 0.88, InterniStile.nz(t * 0.55 + s * 90.0, s * 13.0, 8.0))
	k *= 1.0 - cede * (0.30 + 0.28 * InterniStile.nz(t * 9.0, s * 31.0, 9.0))
	return lerpf(1.0, k, clampf(quanto * 1.6, 0.0, 1.0))


static func _misura(sk: W3DSkin, r: Vector2i) -> void:
	sk.vp.size = r
	sk.post_mat.set_shader_parameter("px", Vector2(r))


static func _senza(x: String) -> bool:
	return x in prova_senza


static func _spegni(_sk: W3DSkin) -> void:
	for mt: ShaderMaterial in [_sk.mat, _sk.mat_prop]:
		mt.set_shader_parameter("malato", 0.0)
	_sk.env.glow_enabled = false
	_sk.luci_giu = 0.0
	if _sk.world_on:
		_sk.sun.rotation_degrees = Vector3(-36, -35, 0)
	_sk.world_real = 0 if OS.get_cmdline_user_args().has("--noreal") else 4
	for l: OmniLight3D in _sk.pool:
		l.omni_range = 12.0
		l.omni_attenuation = 1.35
		l.shadow_opacity = 1.0
		l.shadow_blur = 1.6
	if erba != null and is_instance_valid(erba):
		erba.queue_free()
	erba = null
	patina = Vector3(-1, 0, 0)
	for mt: ShaderMaterial in [_sk.mat, _sk.mat_prop]:
		mt.set_shader_parameter("patina", Vector3.ZERO)
	Rottami.via()
	Incendio.via(_sk)
	Vita.via(_sk)
	Gesti.via()
	Tracce.azzera()
	if mantello != null:
		mantello.via()
		mantello = null


static func _mantello(sk: W3DSkin, dt: float) -> void:
	var d: Dictionary = sk.dyn.get(sk.gm.player.get_instance_id(), {})
	var nodo := d.get("node") as Node3D
	if nodo == null or not is_instance_valid(nodo):
		return
	if mantello == null or mantello.figura != nodo:
		if mantello != null:
			mantello.via()
		mantello = MantelloVivo.new(nodo, sk.vp)
	mantello.muovi(dt, sk.lamp_t)
