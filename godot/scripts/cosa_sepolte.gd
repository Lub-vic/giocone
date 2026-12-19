class_name CosaSepolte
extends SkeletonModifier3D
## Nella prima e nella seconda fase la Cosa sta a mezzo busto nel fango: le zampe restano sotto, dopo le mosse
## (che le muovono come se camminasse) le si toglie del tutto. Nella terza fase esce intera e le zampe tornano: il
## corpo e' ancora sotto terra quando ricompaiono (cosa_boss.gd, AFFONDO), quindi non si vedono spuntare.

const OSSA := ["zampa_s", "zampa_d", "coscia", "gamba_morto"]

var sotto := true
var _idx: Array[int] = []


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not sotto:
		return
	if _idx.is_empty():
		for n in OSSA:
			var i := sk.find_bone(n)
			if i >= 0:
				_idx.append(i)
	for i in _idx:
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
