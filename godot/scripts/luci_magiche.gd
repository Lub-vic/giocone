class_name LuciMagiche
extends RefCounted
## LA MAGIA FA LUCE (2 gen): dardi, zone incantate, nova, fulmini e scoppi, di Kilgore e dei nemici, illuminano davvero suolo, case e
## figure attorno, ognuno del suo colore. Posti propri, separati da quelli dei fuochi (pool): una raffica non spegne le torce.
## Ogni fotogramma w3d_skin chiama tieni() per cio' che dura e lampo() per cio' che scoppia, poi giro() assegna i posti.

const POSTI := 6               # luci insieme; oltre, restano le piu' forti e vicine
const FUOCHI_CON_OMBRA := 3    # se gia' tanti fuochi attorno fanno ombra, la magia non la fa: costa 1,6 ms (misurato il 2 gen su Intel)
static var forza := 3.2        # nelle prove 0 = spente

var sk: W3DSkin
var luci: Array = []
var chi: Array = []            # chiave di ogni posto
var voci := {}                 # chiave -> [posizione, colore, energia, raggio]
var lampi: Array = []          # [posizione, colore, energia, raggio, durata, eta', chiave]
var conta := 0


func _init(s: W3DSkin) -> void:
	sk = s
	for i in POSTI:
		var l := OmniLight3D.new()
		l.omni_attenuation = 1.3
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.shadow_enabled = false
		l.shadow_bias = 0.1
		l.shadow_normal_bias = 1.2
		l.visible = false
		sk.vp.add_child(l)
		luci.append(l)
		chi.append("")


## una fonte che dura: da richiamare a ogni fotogramma finche' c'e'. "p" e' in celle, "alto" sopra il terreno
func tieni(chiave: String, p: Vector2, alto: float, col: Color, energia: float, raggio: float) -> void:
	voci[chiave] = [Vector3(p.x, alto + sk.elev_at(p.x, p.y), p.y), _viva(col), energia, raggio]


## un bagliore che si spegne da solo
func lampo(p: Vector2, alto: float, col: Color, energia: float, raggio: float, durata: float) -> void:
	if lampi.size() > 12:
		lampi.pop_front()
	conta += 1
	lampi.append([Vector3(p.x, alto + sk.elev_at(p.x, p.y), p.y), _viva(col), energia, raggio, durata, 0.0, "l%d" % conta])


## i colori scuri (ombra, sangue) fanno luce della loro tinta a piena forza, non un'ombra di luce
static func _viva(c: Color) -> Color:
	var m := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / m, c.g / m, c.b / m).lerp(Color.WHITE, 0.08) if m > 0.01 else Color.WHITE


func giro(dt: float) -> void:
	for l: Array in lampi.duplicate():
		l[5] = float(l[5]) + dt
		var k := 1.0 - float(l[5]) / float(l[4])
		if k <= 0.0:
			lampi.erase(l)
			continue
		voci[l[6]] = [l[0], l[1], float(l[2]) * k * k, l[3]]
	if voci.is_empty() or forza <= 0.0:
		for i in POSTI:
			(luci[i] as OmniLight3D).visible = false
			chi[i] = ""
		voci.clear()
		return
	var classe: Array = []
	for k: String in voci:
		var v: Array = voci[k]
		var d := Vector2((v[0] as Vector3).x, (v[0] as Vector3).z).distance_to(sk.pos)
		if d < 24.0 + float(v[3]):
			classe.append([float(v[2]) / (1.0 + d * 0.12) * (1.25 if k in chi else 1.0), k])
	classe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var vuole: Array = []
	for i in mini(POSTI, classe.size()):
		vuole.append(classe[i][1])
	for i in POSTI:
		if not chi[i] in vuole:
			chi[i] = ""
		vuole.erase(chi[i])
	for i in POSTI:
		if chi[i] == "" and not vuole.is_empty():
			chi[i] = vuole.pop_front()
			if i == 0:      # solo la prima puo' fare ombra, e si decide quando si accende: a meta' volo non cambia
				(luci[0] as OmniLight3D).shadow_enabled = _posto_per_ombra()
		var l: OmniLight3D = luci[i]
		l.visible = chi[i] != ""
		if not l.visible:
			continue
		var v: Array = voci[chi[i]]
		l.position = v[0]
		l.light_color = v[1]
		if not is_equal_approx(l.omni_range, float(v[3])):
			l.omni_range = float(v[3])
		l.light_energy = float(v[2]) * forza * (0.94 + 0.06 * sin(sk.lamp_t * 31.0 + i * 2.1))
	voci.clear()


func _posto_per_ombra() -> bool:
	if OS.get_cmdline_user_args().has("--noshadow"):
		return false
	var n := 0
	for l: OmniLight3D in sk.pool:
		if l.visible and l.shadow_enabled:
			n += 1
	return n < FUOCHI_CON_OMBRA
