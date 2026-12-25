class_name CosaBraccia
extends SkeletonModifier3D
## Le braccia sulla schiena della Cosa non stanno ferme: si muovono piano, in modo sbagliato, come arti che non
## sanno cosa fare. Ogni articolazione ha onde lente di frequenza incommensurabile (il ritmo non si ripete mai),
## una piega storta fissa che cambia con calma e un ritardo rispetto all'articolazione prima: la torsione scorre
## lungo il braccio come in una cosa viva. Niente scatti: tutto continuo. Si somma alla posa delle mosse
## (gira dopo l'AnimationPlayer), senza toccare le chiavi.

const AMPIEZZA := [Vector3(0.45, 0.35, 0.55), Vector3(0.3, 0.45, 1.0), Vector3(0.55, 0.4, 0.7)]      # spalla, gomito, mano (radianti)
const STORTA := [Vector3(0.25, 0.2, 0.3), Vector3(0.1, 0.35, 0.7), Vector3(0.3, 0.3, 0.5)]      # piega fissa che deriva lenta
const RITARDO := 0.45      # secondi di ritardo fra un'articolazione e la successiva

var forza := 1.0
var quiete := 1.0      # quanto di questo moto resta durante una mossa: 0 mentre le mani colpiscono o reggono il peso (cosa_boss.gd)
var passi: CosaPassi      # le zampe si leggono prima di muovere il corpo
var agonia := 0.0      # 0..1: muore; tutto il corpo si contorce (schiena, collo, mandibola, coda, tentacoli, braccia)
var capo := 0.0      # 0..1: collo e testa alzati (seconda fase, in guardia: mezza sepolta la testa finirebbe nel fango)
const CAPO := {"collo": Vector3(-34, 0, 0), "collo2": Vector3(-16, 0, 0), "testa": Vector3(16, 0, -10)}
var _ta := 0.0
var _corpo: Array = []      # [indice osso, ampiezza, rapidita, fase, e' un braccio della corona]
var _t := 0.0
var _arti: Array = []      # [indice osso, livello 0 spalla 1 gomito 2 mano, braccio]


func _carica() -> void:
	var sk := get_skeleton()
	for b in sk.get_bone_count():
		var nome := sk.get_bone_name(b)
		if nome.begins_with("tent_"):      # l'onda corre lungo il tentacolo: fase dal numero del segmento
			var p := nome.split("_")
			_corpo.append([b, Vector3(0.75, 0.55, 0.75), 6.5, int(p[1]) * 2.3 - int(p[2]) * 1.1, false])
		elif nome.begins_with("coda_"):
			_corpo.append([b, Vector3(0.5, 0.7, 0.4), 5.0, -int(nome.substr(5)) * 1.0, false])
		elif nome.begins_with("braccio_") or nome.begins_with("avambraccio_") or (nome.begins_with("mano_") and nome.substr(5).is_valid_int()):
			_corpo.append([b, Vector3(0.55, 0.5, 0.75), 5.5, float(int(nome.get_slice("_", 1))) * 1.7 - (0.0 if nome.begins_with("braccio") else 1.2), true])
		elif nome in ["corpo", "collo", "collo2", "testa", "mandibola", "testa2", "testa2_mascella"]:
			var amp: Vector3 = {"corpo": Vector3(0.1, 0.22, 0.24), "collo": Vector3(0.28, 0.4, 0.3), "collo2": Vector3(0.3, 0.45, 0.35),
					"testa": Vector3(0.35, 0.4, 0.6), "mandibola": Vector3(0.4, 0.05, 0.1), "testa2": Vector3(0.3, 0.45, 0.45), "testa2_mascella": Vector3(0.35, 0.1, 0.1)}[nome]
			_corpo.append([b, amp, 4.2, float(b) * 1.9, false])
	for i in 6:
		for liv in 3:
			var n: String = ["braccio_%d", "avambraccio_%d", "mano_%d"][liv] % i
			var b := sk.find_bone(n)
			if b >= 0:
				_arti.append([b, liv, i])


func _h(x: float) -> float:
	return fposmod(sin(x * 127.1 + 311.7) * 43758.5453, 1.0)


## una curva lenta e mai uguale: tre onde con frequenze che non stanno in rapporto
func _onda(t: float, s: float) -> float:
	var f1 := 0.17 + _h(s) * 0.25
	var f2 := 0.41 + _h(s + 1.0) * 0.35
	var f3 := 0.83 + _h(s + 2.0) * 0.5
	return sin(t * f1 + _h(s + 3.0) * TAU) * 0.55 + sin(t * f2 + _h(s + 4.0) * TAU) * 0.3 + sin(t * f3 + _h(s + 5.0) * TAU) * 0.15


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _arti.is_empty():
		_carica()
	if passi != null:
		passi.leggi(sk)
	_t += delta
	if capo > 0.01:
		for n: String in CAPO:
			var b := sk.find_bone(n)
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.from_euler((CAPO[n] as Vector3) * PI / 180.0 * capo))
	if agonia > 0.0:
		_ta += delta * (0.5 + 0.5 * agonia)
		for c in _corpo:
			var am: Vector3 = c[1]
			var w: float = c[2]
			var f: float = c[3]
			var q := Vector3(sin(_ta * w + f) * am.x, sin(_ta * w * 0.73 + f * 1.7 + 1.0) * am.y, sin(_ta * w * 1.31 + f * 0.6 + 2.0) * am.z)
			var br := quiete if c[4] else 1.0
			sk.set_bone_pose_rotation(c[0], sk.get_bone_pose_rotation(c[0]) * Quaternion.from_euler(q * agonia * br))
	for a in _arti:
		var b: int = a[0]
		var liv: int = a[1]
		var k: int = a[2]
		var amp: Vector3 = AMPIEZZA[liv]
		var storta: Vector3 = STORTA[liv]
		var t := _t - liv * RITARDO
		var v := Vector3.ZERO
		for ax in 3:
			var s := float(k) * 11.7 + liv * 3.3 + ax * 1.9
			var segno := 1.0 if _h(s + 7.0) > 0.5 else -1.0
			v[ax] = _onda(t, s) * amp[ax] + segno * storta[ax] * (0.6 + 0.4 * _onda(t * 0.3, s + 20.0))
		v *= forza * quiete
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.from_euler(v))
