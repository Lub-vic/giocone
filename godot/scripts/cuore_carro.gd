class_name CuoreCarro
extends RefCounted
## IL CUORE DEL CARRO (STORIA.md, 26/12): il derby si porta via il Carro d'Argento, ma il cuore del motore resta a terra
## fra le monete, e batte ancora. Kilgore lo tiene perche' non riesce a lasciarlo, non perche' sappia a cosa serve. Lo
## scopre nell'Atto IV: dentro il relitto c'e' il SUO cuore, spento dal viaggio nel tempo. Per questo gia' nell'Atto I il relitto batte piano.
## La forma e' quella della fuga col carico (Cargo.SCENE). Prova: --siderun --sidecasellante.

const KEY := "cuore_carro"
const DAVANTI := 5.0            # celle oltre il Casellante caduto: per andare avanti ci si passa sopra
const VICINO := 34.0            # celle dal relitto a cui il battito comincia a sentirsi
const DETTO := "IL RESTO SE LO TENGA. QUESTO BATTE ANCORA"

static var _tocco := 0.0        # quando suona il prossimo battito

var play: SidePlay
var node: Node3D
var nucleo: Node3D
var x := 0.0
var preso := false
var _t := 0.0


## battuto il Casellante, il Carro e' perso e il cuore e' suo (anche nelle partite salvate prima che ci fosse da raccoglierlo)
static func suo(m) -> bool:
	return bool(m.persist.get(KEY, false)) or bool(m.persist.get("casellante", false))


## vicino al relitto da riparare il cuore si sveglia e si fa vedere sulle spalle di Kilgore (Cargo.place)
static func sveglio(m) -> bool:
	return suo(m) and str(Campaign.step(m).get("id", "")) == "a4_relitto" and _vicinanza(m) > 0.0


## 0 = lontano, 1 = accanto al relitto
static func _vicinanza(m) -> float:
	if m.area != "world" or m.side_scroll_active or m.player == null:
		return 0.0
	var tg: Variant = null
	if str(Campaign.step(m).get("id", "")) == "a4_relitto":
		tg = Campaign.site_pos(m, Campaign.step(m))
	elif m.journey_step() < m.JOURNEY_N and str(Missions.stage(m).get("id", "")) == "bell" and Gancio.passo(m) == 2:
		tg = Gancio.bersaglio(m)
	if tg == null:
		return 0.0
	return clampf(1.0 - m.player.position.distance_to(tg) / 16.0 / VICINO, 0.0, 1.0)


## nel mondo: il battito cresce e si fa piu' fitto avvicinandosi. Nell'Atto I e' il cuore dentro il relitto, piano e lento
static func update(m, dt: float) -> void:
	if m.state != "play":
		return
	var k := _vicinanza(m)
	if k <= 0.0:
		_tocco = 0.0
		return
	_tocco -= dt
	if _tocco > 0.0:
		return
	var atto4: bool = str(Campaign.step(m).get("id", "")) == "a4_relitto"
	if atto4 and not suo(m):
		return
	_tocco = lerpf(1.6, 0.62, k) if atto4 else 1.9
	m.sfx_node.play("battito_cuore", lerpf(-16.0, 0.0 if atto4 else -5.0, k))


# ------------------------------------------------------------------ a terra, sulla Via
func setup(p: SidePlay, at: float) -> void:
	play = p
	x = at + DAVANTI
	node = (load(Cargo.SCENE) as PackedScene).instantiate()
	var mat := play.sk.mat_prop.duplicate() as ShaderMaterial
	mat.set_shader_parameter("ground_follow", 0.0)
	mat.set_shader_parameter("side_cut_exempt", 1.0)
	SceneBake.live_materials(node, {"prop": mat})
	nucleo = node.get_node("Nucleo")
	play.sk.vp.add_child(node)
	play.nodes.append(node)
	node.position = play.node_pos(x, 0.45)


func step(dt: float) -> void:
	if preso:
		return
	_t += dt
	nucleo.scale = Vector3.ONE * (1.0 + 0.22 * exp(-fposmod(_t, 1.1) * 7.0))
	if fposmod(_t, 1.1) < dt:
		play.main.sfx_node.play("battito_cuore", -4.0)
	if absf(play.x - x) < 1.2 or play.x > x:
		preso = true
		play.main.persist[KEY] = true
		play._free(node)
		play.main.snd("soul")
		play.main.say(DETTO)
		Journal.note(play.main, "KILGORE", DETTO)
