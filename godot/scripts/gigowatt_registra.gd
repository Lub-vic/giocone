extends SceneTree
## REGISTRA le mosse di Gigowatt nella timeline di Godot (4 dic): costruisce la figura dal codice, fa giocare il duello
## al pilota e salva, per ogni stato del boss, i movimenti di TUTTO il modello come animazione (una per mossa, chiavi a
## 30 al secondo): corpo-campana, batacchio, gambe, braccia, occhi, cuore. Poi salva il modello come scena di Godot con
## le braccia a catena (campana > omero > avambraccio > mano) e il nodo "Mosse" (AnimationPlayer).
## Non scrive sopra file che ci sono gia'.
## Uso: Godot --headless --path godot --script res://scripts/gigowatt_registra.gd

const Figure := preload("res://scripts/climb_gigowatt.gd")
const DT := 1.0 / 60.0
const SEEDS := [7, 11, 23, 42, 5]
const IDLE_LONG := 10.0          # la prima attesa dura di piu': da li' viene il ciclo dell'attesa
const CYCLE_FROM := 2.0          # il ciclo dell'attesa parte da qui (prima c'e' il ritorno dalla mossa precedente)
const PHASE_FREE := ["fury", "collapse", "dead", "back"]

var best := {}                   # mossa -> {frames, phase, speed, dirty}
var specs: Array = []            # [percorso nella scena, tipo (xf, scale, value), da dove si legge]
var cur_b: ClimbBoss             # il duello in corso: la campana si registra rispetto al corpo delle regole
var fig_ref


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for path: String in [Figure.SCENE, Figure.MOSSE]:
		if ResourceLoader.exists(path):
			print("GIGOWATT REGISTRA: c'e' gia' ", path, ", non sovrascrivo")
			quit(1)
			return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Figure.SCENE.get_base_dir()))
	var holder := Node3D.new()
	root.add_child(holder)
	var fig = Figure.new()
	fig.use_scene = false
	var model: Node3D = fig.build(holder, ClimbSet.V)
	(fig.clapper.get_node("cuore").get_child(0) as Node).name = "nucleo"
	fig_ref = fig
	specs = _specs(fig)
	for seed_: int in SEEDS:      # piu' duelli: per ogni mossa si tiene la registrazione migliore
		var r := ClimbRules.new()
		r.rng.seed = seed_
		r.restart(r.top)
		var b: ClimbBoss = r.boss
		cur_b = b
		b.start()
		fig.pose(b, 0.0, 10.0)      # ogni duello riparte da fermo
		var seg := {}
		var long_idle_done := false
		var prev_state := ""
		var prev_t := -1.0
		for f in int(240.0 / DT):
			r.h["inv"] = 0.9
			r.step(DT, b.think())
			r.events.clear()
			if b.state == "idle" and not long_idle_done and prev_state == "rise":
				b.cool = IDLE_LONG
				long_idle_done = true
			var hurt := b.hurt_flash      # il sussulto quando e' colpito e' a caso: lo aggiunge il gioco, non la mossa
			b.hurt_flash = 0.0
			fig.pose(b, r.t, DT)
			b.hurt_flash = hurt
			var key: String = Figure.clip_for(b)
			if b.state != prev_state or b.state_t < prev_t:
				_close(seg)
				seg = {"key": key, "frames": [], "phase": b.phase, "speed": b._speed(), "dirty": false}
			elif key != seg["key"]:
				seg["dirty"] = true      # ha cambiato lato a meta' mossa: non e' una registrazione pulita
			prev_state = b.state
			prev_t = b.state_t
			(seg["frames"] as Array).append([b.state_t, _values()])
			if b.state == "dead" and b.dead_t > 3.0:
				break
		_close(seg)
		print("GIGOWATT REGISTRA: duello %d, %.1f s, mosse: %d" % [seed_, r.t, best.size()])
		r.boss.r = null
		r.puzzles.rules = null
	var lib := AnimationLibrary.new()
	for key: String in best:
		var rec: Dictionary = best[key]
		lib.add_animation(key, _clip(rec["frames"], 0.0, Animation.LOOP_NONE, float(rec["speed"])))
		print("  %s: %.2f s, fase %d%s" % [key, (rec["frames"] as Array).back()[0], rec["phase"], " (cambio di lato)" if rec["dirty"] else ""])
	if best.has("idle"):
		lib.add_animation("idle_ciclo", _clip(best["idle"]["frames"], CYCLE_FROM, Animation.LOOP_PINGPONG, 1.0))
	for want: String in ["rise", "idle", "slam_tel_sx", "slam_tel_dx", "slam_sx", "slam_dx", "stuck_sx", "stuck_dx", "sweep_tel", "sweep", "toll_tel", "toll", "open", "back", "fury", "collapse", "dead"]:
		if not best.has(want):
			print("GIGOWATT REGISTRA: MANCA la mossa ", want)
	var err := ResourceSaver.save(lib, Figure.MOSSE, ResourceSaver.FLAG_CHANGE_PATH)
	print("GIGOWATT REGISTRA: mosse ", "salvate" if err == OK else "errore %d" % err)
	_make_rig(fig, model, load(Figure.MOSSE) as AnimationLibrary)
	# si salva la figura stessa (non una copia): la libreria resta un file a parte, che la timeline modifica
	SceneBake._for_editor(model, model)
	var packed := PackedScene.new()
	err = packed.pack(model)
	if err == OK:
		err = ResourceSaver.save(packed, Figure.SCENE)
	print("GIGOWATT REGISTRA: scena ", "salvata" if err == OK else "errore %d" % err)
	quit(0)


## cosa si registra: ogni pezzo che si muove, rispetto a chi lo porta nella scena (le braccia: campana > omero >
## avambraccio > mano; nel modello costruito dal codice stanno tutte sotto la radice)
func _specs(fig) -> Array:
	var out: Array = []
	var bell: Node3D = fig.bell_node
	var B := Figure.BELL_PATH
	var clapper: Node3D = fig.clapper
	var heart_light: OmniLight3D = fig.heart_light
	var heart_mat: StandardMaterial3D = fig.heart_mat
	# la campana: solo cio' che la mossa aggiunge al corpo delle regole e allo sguardo (inclinazioni, respiro, caduta)
	out.append([B, "xf", func(): return _base().affine_inverse() * bell.transform])
	out.append([B + ":visible", "value", func(): return bell.visible])
	out.append([B + "/batacchio", "xf", func(): return clapper.transform])
	out.append([B + "/batacchio/luce_cuore:light_energy", "value", func(): return heart_light.light_energy])
	out.append([B + "/batacchio/cuore/nucleo:material_override:emission_energy_multiplier", "value", func(): return heart_mat.emission_energy_multiplier])
	for i in 2:
		# le gambe attaccate al corpo come le braccia: campana > coscia > stinco > piede
		var leg: Dictionary = fig.legs[i]
		var th: Node3D = leg["thigh"]
		var sh: Node3D = leg["shin"]
		var ft: Node3D = leg["foot"]
		out.append([leg_path(i, 0), "xf", func(): return bell.transform.affine_inverse() * th.transform])
		out.append([leg_path(i, 1), "xf", func(): return th.transform.affine_inverse() * sh.transform])
		out.append([leg_path(i, 2), "xf", func(): return sh.transform.affine_inverse() * ft.transform])
		# il bersaglio del piede, sul tetto: la gamba si piega per raggiungerlo (dove il movimento originale lo piantava)
		out.append([Figure.FOOT_TARGET % i, "xf", func(): return ft.transform])
		var made: Dictionary = fig.arms[i]
		var up: Node3D = made["upper"]
		var fo: Node3D = made["fore"]
		var ha: Node3D = made["hand"]
		out.append([bone_path(i, 0), "xf", func(): return bell.transform.affine_inverse() * up.transform])
		out.append([bone_path(i, 1), "xf", func(): return up.transform.affine_inverse() * fo.transform])
		out.append([bone_path(i, 2), "xf", func(): return fo.transform.affine_inverse() * ha.transform])
	for e: MeshInstance3D in fig.mask_eyes:
		out.append([B + "/" + str(e.name), "scale", func(): return e.scale])
		out.append([B + "/%s:visible" % e.name, "value", func(): return e.visible])
	return out


## corpo delle regole per sguardo, nello spazio della scena
func _base() -> Transform3D:
	return Figure.scaled(Figure.rules_xf(cur_b), ClimbSet.V) * Figure.scaled(fig_ref.aim_xf(), ClimbSet.V)


func _values() -> Array:
	var out: Array = []
	for spec: Array in specs:
		out.append((spec[2] as Callable).call())
	return out


func _close(seg: Dictionary) -> void:
	if seg.is_empty() or (seg["frames"] as Array).size() < 2:
		return
	var key: String = seg["key"]
	if not best.has(key):
		best[key] = seg
		return
	var old: Dictionary = best[key]
	var base := key.trim_suffix("_sx").trim_suffix("_dx")
	var score := func(s: Dictionary) -> int:      # pulita, poi in fase 1, poi la piu' lunga
		return (0 if s["dirty"] else 1) * 1000000 + (1 if (int(s["phase"]) == 1 or PHASE_FREE.has(base)) else 0) * 100000 + (s["frames"] as Array).size()
	if int(score.call(seg)) > int(score.call(old)):
		best[key] = seg


static func leg_path(i: int, k: int) -> String:
	var B := Figure.BELL_PATH
	return [B + "/coscia_%d" % i, B + "/coscia_%d/stinco_%d" % [i, i], B + "/coscia_%d/stinco_%d/piede_%d" % [i, i, i]][k]


static func bone_path(i: int, k: int) -> String:
	var B := Figure.BELL_PATH
	return [B + "/omero_%d" % i, B + "/omero_%d/avambraccio_%d" % [i, i], B + "/omero_%d/avambraccio_%d/mano_%d" % [i, i, i]][k]


## un'animazione dai fotogrammi registrati, una chiave ogni due fotogrammi (30 al secondo) piu' l'ultimo
func _clip(frames: Array, from_t: float, loop: int, speed: float) -> Animation:
	var anim := Animation.new()
	anim.set_meta("speed", speed)
	anim.loop_mode = loop
	var tracks: Array = []
	for spec: Array in specs:
		match str(spec[1]):
			"xf":
				var pos := anim.add_track(Animation.TYPE_POSITION_3D)
				anim.track_set_path(pos, spec[0])
				var rot := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(rot, spec[0])
				tracks.append([pos, rot])
			"scale":
				var sc := anim.add_track(Animation.TYPE_SCALE_3D)
				anim.track_set_path(sc, spec[0])
				tracks.append([sc])
			_:
				var val := anim.add_track(Animation.TYPE_VALUE)
				anim.track_set_path(val, spec[0])
				var discrete := str(spec[0]).ends_with(":visible")
				anim.value_track_set_update_mode(val, Animation.UPDATE_DISCRETE if discrete else Animation.UPDATE_CONTINUOUS)
				tracks.append([val])
	var start := -1.0
	var last := 0.0
	var prev: Array = []
	for n in frames.size():
		var t: float = frames[n][0]
		if t < from_t:
			continue
		if start < 0.0:
			start = t if from_t > 0.0 else 0.0
		var final := n == frames.size() - 1
		var values: Array = frames[n][1]
		var bool_changed := false
		if not prev.is_empty():
			for q in specs.size():
				if values[q] is bool and values[q] != prev[q]:
					bool_changed = true
		if n % 2 != 0 and not final and not bool_changed:
			continue
		last = t - start
		for q in specs.size():
			var row: Array = tracks[q]
			var value = values[q]
			match str(specs[q][1]):
				"xf":
					anim.position_track_insert_key(row[0], last, (value as Transform3D).origin)
					anim.rotation_track_insert_key(row[1], last, (value as Transform3D).basis.get_rotation_quaternion())
				"scale":
					anim.scale_track_insert_key(row[0], last, value)
				_:
					# accensioni: una chiave solo quando cambiano, cosi' la timeline resta leggibile
					if value is bool and not prev.is_empty() and prev[q] == value and not final:
						continue
					anim.track_insert_key(row[0], last, value)
		prev = values
	anim.length = maxf(last, 0.05)
	return anim


## le braccia diventano catene di nodi dentro la campana; via le parti che il gioco rifa' da se' (catene, archi,
## segno del punto debole); in piu' il nodo "Mosse" e la vetta di riferimento per l'editor
func _make_rig(fig, model: Node3D, lib: AnimationLibrary) -> void:
	for i in 2:
		var marker := Marker3D.new()
		marker.name = Figure.FOOT_TARGET % i
		marker.gizmo_extents = 2.0
		model.add_child(marker)
	var corpo := Node3D.new()
	corpo.name = "corpo"
	model.add_child(corpo)
	var rest := ClimbRules.new()
	corpo.transform = Figure.scaled(Figure.rules_xf(rest.boss), ClimbSet.V)      # appeso fermo, a riposo
	rest.boss.r = null
	rest.puzzles.rules = null
	var mira := Node3D.new()
	mira.name = "mira"
	corpo.add_child(mira)
	var bell: Node3D = fig.bell_node
	model.remove_child(bell)
	mira.add_child(bell)
	for i in 2:
		var made: Dictionary = fig.arms[i]
		var parents: Array = [fig.bell_node, made["upper"], made["fore"]]
		for k in 3:
			var bone: Node3D = made[["upper", "fore", "hand"][k]]
			bone.get_parent().remove_child(bone)
			(parents[k] as Node3D).add_child(bone)
			bone.visible = true      # l'ultima posa registrata e' la caduta, con il corpo nascosto
		var leg: Dictionary = fig.legs[i]
		var holders: Array = [fig.bell_node, leg["thigh"], leg["shin"]]
		for k2 in 3:
			var piece: Node3D = leg[["thigh", "shin", "foot"][k2]]
			piece.get_parent().remove_child(piece)
			(holders[k2] as Node3D).add_child(piece)
			piece.visible = true
	for ins: Dictionary in fig.insulators:      # nella scena gli isolatori sono interi (si rompono nel duello)
		(ins["whole"] as Node3D).visible = true
		(ins["stub"] as Node3D).visible = false
	# la posa di riposo della scena: il primo istante del ciclo dell'attesa
	if best.has("idle"):
		for frame: Array in best["idle"]["frames"]:
			if float(frame[0]) < CYCLE_FROM:
				continue
			for q in specs.size():
				var spec: Array = specs[q]
				var path := NodePath(str(spec[0]))
				var node: Node = model.get_node(NodePath(str(spec[0]).get_slice(":", 0)))
				match str(spec[1]):
					"xf":
						(node as Node3D).transform = frame[1][q]
					"scale":
						(node as Node3D).scale = frame[1][q]
					_:
						node.set_indexed(NodePath(path.get_concatenated_subnames()), frame[1][q])
			break
	var drop: Array = fig.arcs + fig.weak_ring + [fig.big_bell]
	if model.has_node("maglia"):
		drop.append(model.get_node("maglia"))
	for links: Array in fig.chains:
		drop.append_array(links)
	for n: Node in drop:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	# i pezzi che si accendono (vetri dell'asta, cuore, isolatori) hanno il loro materiale: resta quello, non il vivo
	var lives: Array = fig.materials.values()
	var queue: Array = [model]
	while not queue.is_empty():
		var n2: Node = queue.pop_back()
		queue.append_array(n2.get_children())
		if n2 is MeshInstance3D and n2.has_meta("mat") and not lives.has((n2 as MeshInstance3D).material_override):
			n2.remove_meta("mat")
	var player := AnimationPlayer.new()
	player.name = "Mosse"
	model.add_child(player)
	player.add_animation_library("", lib)
	var ref := Node3D.new()
	ref.name = "VettaSoloEditor"
	ref.set_script(load("res://scripts/solo_editor_vetta.gd"))
	model.add_child(ref)
