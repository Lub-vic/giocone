class_name W3DWeather
extends RefCounted
## IL CIELO E IL METEO DEL MONDO 3D. Che tempo fa lo decide main.gd (weather: "", "rain", "storm", "snow", "fog");
## qui lo si vede e lo si sente: pioggia con schizzi, neve a cubetti, nebbia, fulmini e tuoni, cielo coperto.
## Il vecchio meteo 2D stava sotto la vista 3D e non si vedeva.

const SKY_FOG := 0.22          # quanto la foschia copre il cielo
const FOG_TOP := 0.0035        # foschia di base del mondo, dall'alto e in prima persona
const FOG_FPV := 0.011

# LE ORE. Il mondo resta cupo anche a mezzogiorno: un giorno coperto, non sereno. Ogni riga e' il valore di NOTTE,
# di GIORNO e di ALBA/TRAMONTO; si ritoccano qui.
const SUN_E := [0.085, 0.36, 0.22]                 # forza del sole (o della luna)
const AMB_E := [0.052, 0.18, 0.11]                 # luce diffusa
const EXPOSURE := [0.9, 1.1, 1.0]
const HERO_GLOW := [0.34, 0.2, 0.28]               # l'alone dell'eroe serve di piu' al buio
const SUN_C := [Color(0.52, 0.62, 1.0), Color(0.84, 0.85, 0.9), Color(1.0, 0.6, 0.45)]
const AMB_C := [Color(0.33, 0.39, 0.68), Color(0.58, 0.6, 0.68), Color(0.62, 0.44, 0.52)]
const HAZE_TOP := [Color(0.075, 0.085, 0.12), Color(0.17, 0.19, 0.22), Color(0.16, 0.11, 0.13)]      # foschia dall'alto
const HAZE_FPV := [Color(0.05, 0.062, 0.105), Color(0.16, 0.18, 0.23), Color(0.15, 0.1, 0.13)]       # e in prima persona

# LA FOSCHIA DEI BIOMI (le densita' sono quelle di sempre, main.FOG_BIO): colore dei banchi, bioma per bioma
const BIO_HAZE := [Color(0.55, 0.57, 0.66), Color(0.46, 0.56, 0.78), Color(0.47, 0.59, 0.52), Color(0.5, 0.66, 0.45),
	Color(0.62, 0.52, 0.72), Color(0.72, 0.82, 0.95), Color(0.75, 0.48, 0.36)]
# MONDO "CUPO": piu' scuro e a chiaroscuro (meno luce diffusa, sole piu' forte che fa ombre nette, curva di
# contrasto sull'immagine). Livelli: 0 com'era prima, 1 medio (scelto dall'utente il 5 dic: e' il normale), 2 forte; si cambia con ALT+F8 o dal menu debug,
# e per gli scatti con -- --cupo N. La luce del mondo viene soprattutto dall'alone dell'eroe (finto, senza ombre):
# abbassandolo comandano il sole con le sue ombre e le pozze di luce di fuochi e lanterne.
# Ogni riga: sole, luce diffusa, contrasto, esposizione, alone dell'eroe
const CUPO := [[1.0, 1.0, 1.0, 1.0, 1.0], [2.4, 0.4, 1.3, 1.0, 0.45], [3.4, 0.18, 1.55, 0.95, 0.22]]
const CUPO_NOMI := ["COM'ERA PRIMA", "MEDIO (NORMALE)", "FORTE"]
# il livello vale per tutto il gioco (mondo, scorrimento, boss, torre, dungeon, prigione): statico, letto dagli argomenti una volta
static var cupo := 2                  # 17 dic: il gioco parte sul livello FORTE
static var _cupo_args := false


static func livello() -> int:
	if not _cupo_args:
		_cupo_args = true
		var args := OS.get_cmdline_user_args()
		var ic := args.find("--cupo")
		if ic >= 0 and ic + 1 < args.size():
			cupo = clampi(int(args[ic + 1]), 0, CUPO.size() - 1)
	return cupo
const WISPS := 46
const WISP_AREA := Vector2(52.0, 40.0)             # riquadro attorno a cio' che si guarda; chi esce rientra dall'altra parte

var sk                         # W3DSkin
var gm                         # Main
var sky_mat: ShaderMaterial
var sky: Sky
var rain: CPUParticles3D
var splash: CPUParticles3D
var snow: CPUParticles3D
# la pioggia, ovunque, si deve appena vedere (11 dic: "molto piu' trasparente")
const RAIN_ALPHA := 0.08
const SPLASH_ALPHA := 0.11

var rain_mat: StandardMaterial3D
var splash_mat: StandardMaterial3D
var wet := 0.0                 # quantita' attuali: cambiano con calma
var white := 0.0
var mist := 0.0
var storm := 0.0
var cover := 0.0               # neve posata a terra: cresce mentre nevica, poi si scioglie
var flash := 0.0
var next_bolt := 6.0
var thunder_t := -1.0
var hush := 0.0                # la palude del duello porta la sua pioggia: quella del mondo sfuma
var rain_snd: AudioStreamPlayer
var thunder_snd: AudioStreamPlayer
var thunders: Array = []      # i campioni audio/meteo/tuono_1, tuono_2...: a ogni fulmine uno a caso
var using_sky := false
var daylight := 0.0            # 0 notte fonda, 1 mezzogiorno
var twilight := 0.0            # quanto si e' all'alba o al tramonto
var haze := 0.0                # foschia del bioma in cui ci si trova (come main.fog_d)
var haze_col := Color(0.55, 0.57, 0.66)
var wisps: Array = []          # [nodo, posizione sul piano, quota, velocita', forza]
var wisp_mats: Array = []
var drift := 0.0
var rng := RandomNumberGenerator.new()


func setup(skin) -> void:
	livello()
	sk = skin
	gm = skin.gm
	rng.randomize()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/w3d_sky.gdshader")
	sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sk.env.sky = sky
	sk.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED      # il cielo non illumina: le luci restano quelle
	rain_mat = _flat(Color(0.66, 0.77, 1.0, RAIN_ALPHA))
	var drop := BoxMesh.new()
	drop.size = Vector3(0.03, 0.75, 0.03)
	rain = _particles(drop, rain_mat, 1100, 0.75, Vector3(22.0, 1.5, 18.0), Vector3(0.2, -1.0, 0.36), 2.0, 21.0, 26.0)
	rain.particle_flag_align_y = true
	splash_mat = _flat(Color(0.72, 0.82, 1.0, SPLASH_ALPHA))
	var ring := BoxMesh.new()
	ring.size = Vector3(0.13, 0.025, 0.13)
	splash = _particles(ring, splash_mat, 220, 0.22, Vector3(18.0, 0.02, 14.0), Vector3.UP, 40.0, 0.2, 1.0)
	var flake := BoxMesh.new()
	flake.size = Vector3(0.085, 0.085, 0.085)
	snow = _particles(flake, _flat(Color(0.93, 0.96, 1.0, 0.9)), 900, 6.0, Vector3(22.0, 3.0, 18.0), Vector3(0.28, -1.0, 0.14), 28.0, 1.5, 2.8)
	_make_wisps()
	rain_snd = _sound(_meteo_file("pioggia"), -60.0)
	if rain_snd.stream is AudioStreamMP3 or rain_snd.stream is AudioStreamOggVorbis:
		rain_snd.stream.loop = true
	thunder_snd = _sound(_meteo_file("tuono_1"), -6.0 + _db_meteo("tuono"))
	thunder_snd.max_polyphony = 3      # un tuono lungo non viene troncato dal successivo
	for i in range(1, 10):
		var p := _meteo_file("tuono_%d" % i)
		if p != "":
			thunders.append(load(p))


func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.disable_fog = true
	return m


func _particles(mesh: Mesh, mat: Material, amount: int, life: float, box: Vector3, dir: Vector3, spread: float, v0: float, v1: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var surf := mesh as PrimitiveMesh
	surf.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = dir.normalized()
	p.spread = spread
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.custom_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	p.emitting = false
	p.visible = false
	sk.vp.add_child(p)
	return p


static var _volumi_meteo: Dictionary = {}
static var _volumi_meteo_letti := false


## data/volumi.json: {"meteo": {"pioggia": -4.0, "tuono": 0.0}}
static func _db_meteo(nome: String) -> float:
	if not _volumi_meteo_letti:
		_volumi_meteo_letti = true
		var f := FileAccess.open("res://data/volumi.json", FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary and (j as Dictionary).get("meteo") is Dictionary:
				_volumi_meteo = (j as Dictionary)["meteo"]
	return float(_volumi_meteo.get(nome, 0.0))


## audio/meteo/<nome>.(ogg|mp3|wav): il primo che c'e', oppure ""
static func _meteo_file(nome: String) -> String:
	for e in ["ogg", "mp3", "wav"]:
		var p := "res://audio/meteo/%s.%s" % [nome, e]
		if ResourceLoader.exists(p):
			return p
	return ""


func _sound(path: String, vol: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		a.stream = load(path)
	a.volume_db = vol
	gm.add_child(a)
	return a


## il cielo si disegna solo all'aperto: nella radura temporale e nel sogno comandano i loro fondali
func _sky_wanted() -> bool:
	if not sk.world_on or gm.area != "world":
		return false
	if gm.side_scroll_active and str(gm.side_scroll_mode) == "temporal_clearing":
		return false
	if sk.ufo_show_active():
		return false
	return not (sk.cine != null and sk.cine.active and sk.cine.dream != null)


# LE CUTSCENE HANNO UN'ORA E UN TEMPO LORO. Senza, la stessa scena cambiava faccia secondo quando partiva: quasi nera con
# un temporale di notte, chiara e azzurra a mezzogiorno. ORA_SCENE e' l'ora in cui sono state girate e approvate.
const ORA_SCENE := 0.3
var _scena := {}               # l'ora e il meteo della partita, da rimettere alla fine


## da chiamare in play(), PRIMA che la scena legga le luci del mondo
static func gira(m, meteo := "", ora := ORA_SCENE) -> void:
	var w: W3DWeather = (m.skin as W3DSkin).weather3d if m.skin is W3DSkin else null
	if w == null:
		return
	if w._scena.is_empty():
		w._scena = {"ora": m.day_t, "meteo": m.weather, "meteo_t": m.weather_t, "forzato": m.weather_forced, "da": Engine.get_process_frames()}
	m.day_t = ora
	m.set_weather(meteo)
	m.weather_t = 9999.0
	m.weather_forced = true
	w.subito()


## a scena chiusa: torna l'ora della partita. Prima di salvare e prima di chi viene dopo (il risveglio, la scalata)
static func gira_fine(m) -> void:
	var w: W3DWeather = (m.skin as W3DSkin).weather3d if m.skin is W3DSkin else null
	if w == null or w._scena.is_empty():
		return
	m.day_t = float(w._scena["ora"])
	m.set_weather(str(w._scena["meteo"]))
	m.weather_t = float(w._scena["meteo_t"])
	m.weather_forced = bool(w._scena["forzato"])
	w._scena = {}
	w.subito()


## pioggia, neve, nebbia e luci al loro valore adesso, senza sfumare
func subito() -> void:
	var w: String = gm.weather if _sky_wanted() else ""
	wet = 1.0 if w in ["rain", "storm"] else 0.0
	white = 1.0 if w == "snow" else 0.0
	mist = 1.0 if w == "fog" else 0.0
	storm = 1.0 if w == "storm" else 0.0
	flash = 0.0
	if sk.world_on:
		update(0.0)


func update(dt: float) -> void:
	# una scena interrotta (menu debug, cambio di zona) non lascia la sua ora alla partita
	if dt > 0.0 and not _scena.is_empty() and Engine.get_process_frames() > int(_scena["da"]) + 5 and not DebugFasi.scena_in_corso(gm):
		gira_fine(gm)
	var open_air := _sky_wanted()
	if open_air != using_sky:
		using_sky = open_air
		sk.env.background_mode = Environment.BG_SKY if open_air else Environment.BG_COLOR
		sk.env.fog_sky_affect = SKY_FOG if open_air else 1.0
	var w: String = gm.weather if open_air else ""
	if Time.get_ticks_msec() < int(gm.dry_until):
		w = ""
		wet = 0.0
		storm = 0.0
		white = 0.0
	var ease := 1.0 - exp(-dt * 0.9)
	wet = lerpf(wet, 1.0 if w in ["rain", "storm"] else 0.0, ease)
	white = lerpf(white, 1.0 if w == "snow" else 0.0, ease)
	mist = lerpf(mist, 1.0 if w == "fog" else 0.0, ease * 0.6)
	storm = lerpf(storm, 1.0 if w == "storm" else 0.0, ease)
	if not open_air:
		wet = 0.0
		white = 0.0
		mist = 0.0
		storm = 0.0
	if open_air:
		cover = clampf(cover + (dt / 45.0 if w == "snow" else -dt / 60.0), 0.0, 1.0)
	if sk.mat_ground != null:
		sk.mat_ground.set_shader_parameter("neve", cover)
	daylight = gm.day_light()
	twilight = clampf(1.0 - absf(daylight - 0.45) / 0.42, 0.0, 1.0)
	var bio: int = clampi(gm.cur_bio, 0, BIO_HAZE.size() - 1)
	haze = lerpf(haze, float(gm.FOG_BIO[bio]) if open_air else 0.0, 1.0 - exp(-dt * 0.8))
	haze_col = haze_col.lerp(BIO_HAZE[bio], 1.0 - exp(-dt * 0.8))
	_drift_wisps(dt, open_air)
	_fall(open_air, w)
	_lightning(dt, w)
	_audio()
	_cupo_foto()
	if not open_air:
		return
	var clouds := maxf(0.34, maxf(wet * 0.9 + storm * 0.1, maxf(white * 0.8, mist * 0.85)))
	sky_mat.set_shader_parameter("nuvole", clouds)
	sky_mat.set_shader_parameter("lampo", flash)
	sky_mat.set_shader_parameter("giorno", daylight)
	sky_mat.set_shader_parameter("luna_vis", 1.0 - Stealth.fade)
	sky_mat.set_shader_parameter("crepuscolo", twilight)
	var era: Color = Chrono.world_tint()
	sky_mat.set_shader_parameter("tinta", Vector3(era.r, era.g, era.b))
	if sk.cine != null and sk.cine.active:
		return      # la luce delle cutscene la decide la loro regia
	var d := daylight
	var tw := twilight
	var bad := wet + white * 0.5 + mist * 0.5      # il maltempo spegne il sole
	var dark := 1.0 - 0.16 * wet - 0.1 * storm
	sk.sun.light_color = _mix3c(SUN_C, d, tw)
	var cu: Array = CUPO[cupo]
	sk.sun.light_energy = (_mix3(SUN_E, d, tw) * (1.0 - 0.45 * clampf(bad, 0.0, 1.0))) * float(cu[0]) + flash * 0.5
	sk.sun.light_energy *= 1.0 - 0.75 * Stealth.fade       # senza luna: resta solo quel poco che filtra dalle nuvole
	sk.env.ambient_light_color = _mix3c(AMB_C, d, tw) * era
	sk.env.ambient_light_energy = (_mix3(AMB_E, d, tw) * dark * float(cu[1]) + flash * 0.25) * (1.0 - 0.7 * Stealth.fade)
	sk._mp("hero_glow", _mix3(HERO_GLOW, d, tw) * float(cu[4]))
	var fpv: bool = sk.fpv
	var base := FOG_FPV if fpv else FOG_TOP
	sk.env.fog_density = base + haze * (0.009 if fpv else 0.0045) + mist * (0.026 if fpv else 0.013) \
			+ wet * (0.006 if fpv else 0.0016) + white * (0.008 if fpv else 0.002)
	var tone := _mix3c(HAZE_FPV if fpv else HAZE_TOP, d, tw)
	var tinted := tone.lerp(Color(haze_col.r, haze_col.g, haze_col.b) * (tone.get_luminance() * 1.7), haze * 0.7)
	if gm.ufo is ClimbTower:      # sulla torre la foschia del bioma velerebbe pietre e figure
		sk.env.fog_density = 0.0024 + mist * 0.006
	sk.env.fog_light_color = tinted.lerp(Color(0.17, 0.19, 0.23) * lerpf(0.65, 1.1, d), mist).lerp(Color(0.2, 0.23, 0.31), white * 0.5)
	sk.env.tonemap_exposure = (1.25 if gm.side_road != null else 1.0) * _mix3(EXPOSURE, d, tw) * dark * (1.0 + flash * 1.6)


func cycle_cupo() -> void:
	cupo = (cupo + 1) % CUPO.size()
	gm.say("MONDO CUPO: " + str(CUPO_NOMI[cupo]))


## la curva di contrasto del mondo cupo vale ovunque; chi ha una fotografia sua (scalata, Tuono) tiene la piu' forte
func _cupo_foto() -> void:
	sk.foto_mostra()


## i banchi di foschia: macchie morbide, larghe e basse, che scorrono piano
func _make_wisps() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 41
	noise.frequency = 0.045
	var shapes: Array = []
	for k in 3:
		var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var d := Vector2(x - 47.5, y - 47.5).length() / 47.5
				var n := noise.get_noise_2d(x + k * 131.0, y * 1.7) * 0.5 + 0.5
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * clampf(n * 1.9 - 0.45, 0.0, 1.0)))
		shapes.append(ImageTexture.create_from_image(img))
	for i in WISPS:
		var m := _flat(Color(1, 1, 1, 0.0))
		m.albedo_texture = shapes[i % 3]
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.proximity_fade_enabled = true      # niente taglio netto dove tocca terra e muri
		m.proximity_fade_distance = 1.4
		m.render_priority = 1
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(9.0, 17.0), rng.randf_range(3.6, 6.5))
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		sk.vp.add_child(mi)
		wisp_mats.append(m)
		wisps.append([mi, Vector2(rng.randf() * WISP_AREA.x, rng.randf() * WISP_AREA.y), rng.randf_range(0.5, 1.7),
				rng.randf_range(0.5, 1.25), rng.randf_range(0.55, 1.0), Vector2.ZERO])


var _era := Vector2.ZERO


func _drift_wisps(dt: float, open_air: bool) -> void:
	drift += dt * (0.45 + 0.6 * Vento.forza)
	if sk.vp.has_node("Arrivo"):      # arrivo al campanile: camera a terra, i banchi affetterebbero la porta
		open_air = false
	var amount := clampf(haze + mist * 0.55, 0.0, 1.0) if open_air else 0.0
	if gm.ufo != null:
		amount *= 0.35      # dall'alto del volo coprirebbero tutto
	var at: Vector2 = sk.pos
	if open_air and gm.ufo != null:
		at = gm.ufo.at
	var light := lerpf(0.4, 1.0, daylight) * (1.0 + flash)
	if at.distance_to(_era) > 3.0:
		_era = at
	var col := haze_col.lerp(Color(0.7, 0.74, 0.8), mist * 0.6)
	for i in wisps.size():
		var row: Array = wisps[i]
		var mi: MeshInstance3D = row[0]
		mi.visible = amount > 0.03
		if not mi.visible:
			continue
		# ogni banco sta fermo nel mondo e scorre col vento: camminando lo si attraversa
		var p: Vector2 = (row[1] as Vector2) + Vento.DIR * 1.04 * float(row[3]) * drift
		var x := at.x + fposmod(p.x - at.x, WISP_AREA.x) - WISP_AREA.x * 0.5
		var z := at.y + fposmod(p.y - at.y, WISP_AREA.y) - WISP_AREA.y * 0.5
		var via: Vector2 = row[5]      # la foschia si apre davanti a chi cammina e si richiude piano
		var da := Vector2(x, z) + via - at
		var lon := da.length()
		if not sk.fpv and lon < 5.5:
			via += (da / maxf(lon, 0.3)) * (5.5 - lon) * minf(at.distance_to(_era) * 0.30, 0.25)
		via = via.limit_length(6.0) * exp(-dt * 0.22)
		row[5] = via
		x += via.x
		z += via.y
		mi.position = Vector3(x, sk.elev_at(x, z) + float(row[2]) + (0.5 if sk.fpv else 0.0), z)
		# sfumano ai bordi del riquadro, cosi' non compaiono di colpo; in prima persona non coprono la faccia
		var edge := clampf((1.0 - maxf(absf(x - at.x) / (WISP_AREA.x * 0.5), absf(z - at.y) / (WISP_AREA.y * 0.5))) * 4.0, 0.0, 1.0)
		var near := clampf((Vector2(x - at.x, z - at.y).length() - 3.0) / 6.0, 0.0, 1.0) if sk.fpv else 1.0
		var breathe := 0.82 + 0.18 * sin(drift * 0.35 + i * 2.1)
		(wisp_mats[i] as StandardMaterial3D).albedo_color = Color(col.r * light, col.g * light, col.b * light,
				amount * float(row[4]) * breathe * edge * near * 0.38 * (1.0 if sk.fpv else clampf(0.35 + lon * 0.13, 0.35, 1.0)))
	_era = at


func _mix3(row: Array, d: float, tw: float) -> float:
	return lerpf(lerpf(float(row[0]), float(row[1]), d), float(row[2]), tw)


func _mix3c(row: Array, d: float, tw: float) -> Color:
	return (row[0] as Color).lerp(row[1], d).lerp(row[2], tw)


## le gocce nascono attorno a cio' che si guarda
func _fall(open_air: bool, w: String) -> void:
	var at: Vector2 = sk.pos
	if open_air and gm.ufo != null:
		at = gm.ufo.at
	var ground: float = sk.elev_at(at.x, at.y)
	for row: Array in [[rain, w in ["rain", "storm"], 13.0], [splash, w in ["rain", "storm"], 0.14], [snow, w == "snow", 10.0]]:
		var p: CPUParticles3D = row[0]
		var on: bool = row[1] and open_air
		if p.emitting != on:
			p.emitting = on
		p.visible = open_air and (on or (p == rain and wet > 0.05) or (p == snow and white > 0.05))
		if hush > 0.99 and p != snow:
			p.visible = false
		p.position = Vector3(at.x - 2.0, ground + float(row[2]), at.y - 1.0)
	rain.direction = Vector3(Vento.DIR.x * 0.24 * Vento.forza, -1.0, Vento.DIR.y * 0.24 * Vento.forza).normalized()      # di traverso secondo il vento
	snow.direction = Vector3(Vento.DIR.x * 0.42 * Vento.forza, -1.0, Vento.DIR.y * 0.42 * Vento.forza).normalized()
	rain_mat.albedo_color.a = RAIN_ALPHA * wet * (1.15 if storm > 0.5 else 1.0) * (1.0 - hush)
	splash_mat.albedo_color.a = SPLASH_ALPHA * wet * (1.0 - hush)


func _lightning(dt: float, w: String) -> void:
	flash = maxf(0.0, flash - dt * 3.0)
	if thunder_t >= 0.0:
		thunder_t -= dt
		if thunder_t < 0.0:
			if str(gm.state) == "play" and thunder_snd.stream != null:
				# sulla torre solo i tuoni brevi: quelli da mezzo minuto si accavallano e diventano un ruggito continuo
				var scelti: Array = thunders.filter(func(s): return s.get_length() < 8.0) if gm.ufo is ClimbTower else thunders
				thunder_snd.stream = (scelti if not scelti.is_empty() else thunders).pick_random()
				thunder_snd.pitch_scale = rng.randf_range(0.92, 1.08)
				thunder_snd.play()
			sk.shake = maxf(sk.shake, 0.5)
	if w != "storm" or str(gm.state) != "play":
		return
	next_bolt -= dt
	if next_bolt <= 0.0:
		strike()


## un lampo subito, il tuono poco dopo
func strike() -> void:
	next_bolt = rng.randf_range(7.0, 19.0)
	flash = rng.randf_range(0.7, 1.0)
	thunder_t = rng.randf_range(0.35, 1.8)


func _audio() -> void:
	if rain_snd.stream == null:
		return
	var loud := wet * (1.0 if str(gm.state) in ["play", "dialog", "inv"] else 0.25)
	if loud < 0.03:
		if rain_snd.playing:
			rain_snd.stop()
		return
	if not rain_snd.playing:
		rain_snd.play()
	# di base -6 dB rispetto a prima; si regola in data/volumi.json, sezione "meteo" (dB in piu' o in meno)
	rain_snd.volume_db = linear_to_db(loud * (0.17 if storm > 0.5 else 0.12)) + _db_meteo("pioggia")
