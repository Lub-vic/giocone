class_name Materia
extends RefCounted
## LA GRAFICA NUOVA (materia vera, luci vere), prima tappa: il mondo aperto mentre si gioca.
## Si accende da Impostazioni > GRAFICA (settings["materia"]). Spenta non cambia nulla. Cutscene, interni, UFO, scontri di
## fianco, prima persona e VR restano com'erano. I materiali stanno in shaders/materia.gdshaderinc.

const RIS := Vector2i(960, 540)      # la stessa di sempre: a 640x360 sgranava tutto (28 dic)

const TRAMA_CASA := 0.4      # dentro casa la trama e' tenue (richiesta del 28 dic: era troppo marcata)
const TRAMA_MONDO := 0.5     # e fuori dal villaggio
const FUOCHI := 7            # fiamme con luce vera insieme (di sempre: 4); le ombre restano ai due fuochi piu' vicini
const CALDO := Color(1.0, 0.66, 0.40)       # fuoco vero, fra la tinta di sempre e quella della piazzetta
const PIAZZA := 8.5          # raggio dello spiazzo lastricato attorno al falo' del villaggio

static var accesa := false          # in questo fotogramma
static var mantello: MantelloVivo = null
static var erba: ErbaMondo = null
static var prova_senza: Array = []      # solo per la prova --profilo: pezzi da tenere spenti
static var crono: Array = []


## LE FIGURE RESTANO QUELLE DI SEMPRE (scelta del 28 dic): tinte piatte e sagoma netta le staccano dallo sfondo; con grana,
## pieghe e ombre morbide si confondevano col terreno.
static func voluta(sk: W3DSkin) -> bool:
	if not sk.fwd or sk.vr_tavolo or int(sk.gm.settings.get("materia", 0)) == 0:
		return false
	return (sk.world_on or CasaNuova.accesa) and sk.active and not sk.in_cine and not sk.fpv and sk.gm.ufo == null and sk.gm.side_road == null \
			and not sk.gm.side_scroll_active and not (sk.cine != null and sk.cine.active) and not (sk.ed != null and sk.ed.on) and not Stealth.on


## le case dentro: si costruiscono coi pezzi veri (casa_nuova.gd)
static func interno(sk: W3DSkin) -> bool:
	return sk.fwd and not sk.vr_tavolo and int(sk.gm.settings.get("materia", 0)) == 1 and CasaNuova.voluta(str(sk.gm.area), sk.gm.area_look)


## a fine giro, dopo meteo e luci di sempre: accende o spegne, e regola le luci
static func giro(sk: W3DSkin, dt: float) -> void:
	var on := voluta(sk)
	if on != accesa:
		accesa = on
		RenderingServer.global_shader_parameter_set("materia", 1.0 if on else 0.0)
		_misura(sk, RIS if on else Vector2i(960, 540))
		# ombre del sole a 2048: 34 punti per cella, gia' piu' fini di un pixel della vista. Vale circa 3 ms, che ripagano erba e trame
		RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true)
		if not on:
			_spegni(sk)
	if not on:
		return
	for mt: ShaderMaterial in [sk.mat, sk.mat_prop]:
		mt.set_shader_parameter("trama_k", _trama(sk))
	if sk.vp.size != RIS:
		_misura(sk, RIS)
	var wet: float = sk.weather3d.wet if sk.weather3d != null else 0.0
	RenderingServer.global_shader_parameter_set("materia_bagnato", clampf(wet, 0.0, 1.0))
	if not sk.world_on:
		_giro_casa(sk, dt)
		return
	# forme e ombre della piazzetta, tinte del gioco di sempre (richiesta del 28 dic: niente saturazione in piu'). Il chiarore finto attorno all'eroe lo spengono gli shader.
	sk.world_real = FUOCHI
	sk.luci_giu = 4.7      # il gioco le tiene alte sette celle: da li' schiacciano tutto, piu' basse scolpiscono
	var e: Environment = sk.env
	var buio: float = 1.0 - (sk.weather3d.daylight if sk.weather3d != null else 0.0)
	e.glow_enabled = not _senza("alone")
	e.glow_intensity = 0.45
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.1
	e.glow_hdr_luminance_cap = 1.7      # uno scoppio bianco resta uno scoppio: senza tetto diventava un faro
	e.ambient_light_color = e.ambient_light_color.lerp(Color(0.42, 0.45, 0.54), 0.6)
	e.ambient_light_energy = lerpf(e.ambient_light_energy * 1.3, 0.22, buio)
	sk.sun.light_color = sk.sun.light_color.lerp(Color(0.62, 0.70, 0.86), 0.6 * buio)
	sk.sun.light_energy = lerpf(sk.sun.light_energy * 1.3, 0.20, buio)
	var t: float = sk.lamp_t
	for l: OmniLight3D in sk.pool:
		if not l.visible:
			continue
		l.light_color = l.light_color.lerp(CALDO, 0.8)
		l.light_energy *= lerpf(0.34, 1.05, buio) * (0.92 + 0.05 * sin(t * 7.3 + l.position.x) + 0.03 * sin(t * 13.1 + l.position.z))
		if not is_equal_approx(l.omni_range, 17.0):      # riscriverlo uguale fa ridisegnare le ombre: solo quando cambia
			l.omni_range = 17.0
			l.omni_attenuation = 1.2
	if erba == null or not is_instance_valid(erba):
		erba = ErbaMondo.new()
		sk.vp.add_child(erba)
	erba.visible = not _senza("erba")
	var ce := Vector2(sk.gm.SEEDS[0]) + Vector2(3.5, 0.5)      # il falo' (vedi world_off)
	sk.mat_ground.set_shader_parameter("piazza", Vector3(ce.x, ce.y, PIAZZA))
	erba.segui(sk.mat_ground, sk.gm, sk.pos)
	# niente SSAO: nel mondo aperto costringe a ridisegnare tutta la geometria (quasi il doppio del tempo di scheda video)
	if not "mantello" in prova_senza:
		var t0 := Time.get_ticks_usec()
		_mantello(sk, dt)
		crono.append((Time.get_ticks_usec() - t0) / 1000.0)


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
	sk.hero_light.light_energy *= 0.55
	for l: OmniLight3D in sk.pool:
		if l.visible:
			l.light_energy *= 1.05
	if not "mantello" in prova_senza:
		_mantello(sk, dt)


static func _misura(sk: W3DSkin, r: Vector2i) -> void:
	sk.vp.size = r
	sk.post_mat.set_shader_parameter("px", Vector2(r))


static func _senza(x: String) -> bool:
	return x in prova_senza


static func _spegni(_sk: W3DSkin) -> void:
	_sk.env.glow_enabled = false
	_sk.luci_giu = 0.0
	_sk.world_real = 0 if OS.get_cmdline_user_args().has("--noreal") else 4
	for l: OmniLight3D in _sk.pool:
		l.omni_range = 12.0
		l.omni_attenuation = 1.35
	if erba != null and is_instance_valid(erba):
		erba.queue_free()
	erba = null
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
