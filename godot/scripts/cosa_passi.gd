class_name CosaPassi
extends SkeletonModifier3D
## Le zampe della Cosa nello scontro: una zampa a terra resta ferma nel punto del MONDO dove si e' posata, anche se il
## corpo gira, avanza o passa da una mossa all'altra. Quando il corpo se n'e' andato troppo lontano la zampa fa un passo
## suo (si stacca, fa un arco, si posa), una per volta. Quando e' la mossa a sollevarla, segue la mossa.
## Va per ultimo fra i modificatori. Le zampe della mossa si leggono con leggi(), prima che le braccia e l'agonia
## (CosaBraccia) muovano il corpo: cosi' il corpo si contorce e le zampe restano dove sono.

const ZAMPE := [["zampa_s", "stinco_s", "mano_zampa_s"], ["zampa_d", "stinco_d", "mano_zampa_d"],
	["coscia", "garretto", "piede"], ["gamba_morto", "stinco_morto", "piede_morto"]]
const LONTANA := 1.2            # m: di tanto puo' restare indietro prima di fare un passo
const TROPPO := 2.4             # m: qui il passo parte anche se un'altra zampa e' in aria
const SALTO := 6.0              # m: spostata di colpo (una scena, un caricamento): niente passo
const PASSO_T := 0.42           # quanto dura un passo suo
const PASSO_H := 0.8            # m
const STACCO := 0.05            # unita' del modello: oltre, e' la mossa che la tiene in aria

var sepolte: CosaSepolte
var _idx: Array = []
var _riposo: Array = []         # altezza del piede a riposo
var _letti: Array = []          # dove la mossa vuole ogni piede (spazio dello scheletro)
var _punto: Array = []          # dove sta davvero (mondo)
var _vel: Array = []            # quanto si sposta nel mondo il punto voluto
var _voluto: Array = []
var _passo: Array = []          # -1 a terra, altrimenti secondi dall'inizio del suo passo
var _da: Array = []
var _aria: Array = []


func leggi(sk: Skeleton3D) -> void:
	if _idx.is_empty():
		for z: Array in ZAMPE:
			_idx.append([sk.find_bone(z[0]), sk.find_bone(z[1]), sk.find_bone(z[2])])
			_riposo.append(sk.get_bone_global_rest(_idx[-1][2]).origin.y)
	_letti.clear()
	for z: Array in _idx:
		_letti.append(sk.get_bone_global_pose(z[2]))


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if sepolte != null and sepolte.sotto:
		_punto.clear()      # quando esce ricomincia da dove le mette la mossa
		return
	if _letti.is_empty():
		leggi(sk)
	var mondo := sk.global_transform
	if _punto.is_empty():
		for i in 4:
			_punto.append(mondo * (_letti[i] as Transform3D).origin)
		_voluto = _punto.duplicate()
		_da = _punto.duplicate()
		_vel = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		_passo = [-1.0, -1.0, -1.0, -1.0]
		_aria = [false, false, false, false]
	var in_aria := 0
	for i in 4:
		if _aria[i] or float(_passo[i]) >= 0.0:
			in_aria += 1
	var peggiore := -1      # la zampa rimasta piu' indietro: e' lei a fare il passo
	var quanto := LONTANA
	for i in 4:
		var l: Vector3 = (_letti[i] as Transform3D).origin
		var a := mondo * l
		if dt > 0.0:
			_vel[i] = (_vel[i] as Vector3).lerp((a - _voluto[i]) / dt, minf(dt * 10.0, 1.0))
		_voluto[i] = a
		var p: Vector3 = _punto[i]
		var via := Vector2(a.x - p.x, a.z - p.z).length()
		if via > SALTO:
			p = a
			_passo[i] = -1.0
			_vel[i] = Vector3.ZERO
		elif l.y - float(_riposo[i]) > STACCO:      # in aria con la mossa: riprende il suo posto prima di posarsi
			_aria[i] = true
			_passo[i] = -1.0
			var k := 1.0 - exp(-dt * 9.0)
			p = Vector3(lerpf(p.x, a.x, k), a.y, lerpf(p.z, a.z, k))
		elif float(_passo[i]) >= 0.0:
			_passo[i] = float(_passo[i]) + dt
			var u := clampf(float(_passo[i]) / PASSO_T, 0.0, 1.0)
			var arrivo: Vector3 = a + (_vel[i] as Vector3).limit_length(3.0) * 0.18      # un poco oltre, dove il corpo sta andando
			var da: Vector3 = _da[i]
			var s := smoothstep(0.0, 1.0, u)
			p = Vector3(lerpf(da.x, arrivo.x, s), a.y + PASSO_H * pow(sin(PI * pow(u, 0.82)), 1.2), lerpf(da.z, arrivo.z, s))
			if u >= 1.0:
				_passo[i] = -1.0
				p.y = a.y
		else:
			_aria[i] = false
			p.y = a.y
			if via > quanto:
				quanto = via
				peggiore = i
		_punto[i] = p
	if peggiore >= 0 and (in_aria == 0 or (quanto > TROPPO and in_aria < 2)):
		_passo[peggiore] = 0.0
		_da[peggiore] = _punto[peggiore]
	var inv := mondo.affine_inverse()
	for i in 4:
		_piega(sk, _idx[i], inv * (_punto[i] as Vector3), (_letti[i] as Transform3D).basis)
	_letti.clear()


func _telaio(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## porta il piede su meta tenendo il ginocchio dalla parte dove lo tiene la mossa
func _piega(sk: Skeleton3D, z: Array, meta: Vector3, piede: Basis) -> void:
	var g1 := sk.get_bone_global_pose(z[0])
	var g2 := sk.get_bone_global_pose(z[1])
	var g3 := sk.get_bone_global_pose(z[2])
	if g3.origin.distance_to(meta) < 0.002:
		return
	var u1 := g2.origin - g1.origin
	var u2 := g3.origin - g2.origin
	var l1 := u1.length()
	var l2 := u2.length()
	var ax0 := (g3.origin - g1.origin).normalized()
	var pd0 := u1 - ax0 * u1.dot(ax0)
	if pd0.length() < 0.001 or l1 < 0.01:
		return
	pd0 = pd0.normalized()
	var dv := meta - g1.origin
	var d := clampf(dv.length(), absf(l1 - l2) + 0.05, (l1 + l2) * 0.995)
	var ax := dv.normalized()
	var pd := Quaternion(ax0, ax) * pd0
	pd = (pd - ax * pd.dot(ax)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var e := ax * a + pd * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var no := ax.cross(pd)
	var no0 := ax0.cross(pd0)
	g1.basis = _telaio(e, no) * _telaio(u1, no0).inverse() * g1.basis
	g2.basis = _telaio(ax * d - e, no) * _telaio(u2, no0).inverse() * g2.basis
	var gp := sk.get_bone_global_pose(sk.get_bone_parent(z[0])).basis
	sk.set_bone_pose_rotation(z[0], (gp.inverse() * g1.basis).get_rotation_quaternion())
	sk.set_bone_pose_rotation(z[1], (g1.basis.inverse() * g2.basis).get_rotation_quaternion())
	sk.set_bone_pose_rotation(z[2], (g2.basis.inverse() * piede).get_rotation_quaternion())
