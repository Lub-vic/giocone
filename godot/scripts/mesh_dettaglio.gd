class_name MeshDettaglio
extends RefCounted
## Piu' poligoni su una mesh a facce piatte: una suddivisione (ogni triangolo in quattro) con le posizioni arrotondate alla
## Loop, ma solo dove la forma e' morbida. Gli spigoli piu' vivi di `angolo` gradi (zanne, artigli, bordi della campana)
## restano taglienti; le normali si mediano solo fra facce vicine d'angolo, cosi' le parti tonde non sembrano a spicchi.
## Colori e UV di ogni angolo si interpolano, le sagome restano quelle (stessi perni: le mosse non cambiano).


static func raffina(mesh: ArrayMesh, angolo := 50.0, passate := 1) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		for _p in passate:
			arr = _passata(arr, angolo)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


static func _passata(arr: Array, angolo: float) -> Array:
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array
	if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
		idx = arr[Mesh.ARRAY_INDEX]
	else:
		idx = PackedInt32Array()
		idx.resize(pos.size())
		for i in pos.size():
			idx[i] = i
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var nt := idx.size() / 3
	# vertici saldati per posizione
	var chiave := {}
	var wp := PackedVector3Array()
	var wid := PackedInt32Array()      # per angolo (indice di idx): vertice saldato
	wid.resize(idx.size())
	for i in idx.size():
		var p := pos[idx[i]]
		var k := Vector3i(roundi(p.x * 2000.0), roundi(p.y * 2000.0), roundi(p.z * 2000.0))
		if not chiave.has(k):
			chiave[k] = wp.size()
			wp.append(p)
		wid[i] = chiave[k]
	# normali di faccia, spigoli e adiacenze
	var fn := PackedVector3Array()
	fn.resize(nt)
	var bordi := {}      # chiave spigolo -> [tri, tri, ...]
	var attorno: Array = []
	attorno.resize(wp.size())
	for i in wp.size():
		attorno[i] = []
	for t in nt:
		var a := wid[t * 3]
		var b := wid[t * 3 + 1]
		var c := wid[t * 3 + 2]
		fn[t] = -(wp[b] - wp[a]).cross(wp[c] - wp[a]).normalized()      # Godot: faccia davanti = senso orario
		for pr in [[a, b], [b, c], [c, a]]:
			var ek: int = mini(pr[0], pr[1]) * 1000003 + maxi(pr[0], pr[1])
			if not bordi.has(ek):
				bordi[ek] = []
			(bordi[ek] as Array).append(t)
		for v in [a, b, c]:
			if not (attorno[v] as Array).has(t):
				(attorno[v] as Array).append(t)
	var soglia := cos(deg_to_rad(angolo))
	var vivi_a := {}      # vertice -> i vertici collegati da spigoli vivi
	var vivo := {}      # spigolo vivo o di bordo: non si arrotonda
	var vicini: Array = []
	vicini.resize(wp.size())
	for i in wp.size():
		vicini[i] = []
	for ek in bordi:
		var ts: Array = bordi[ek]
		var a: int = ek / 1000003
		var b: int = ek % 1000003
		(vicini[a] as Array).append(b)
		(vicini[b] as Array).append(a)
		if ts.size() != 2 or fn[ts[0]].dot(fn[ts[1]]) < soglia:
			vivo[ek] = true
			vivi_a[a] = (vivi_a.get(a, []) as Array) + [b]
			vivi_a[b] = (vivi_a.get(b, []) as Array) + [a]
	# nuove posizioni dei vertici vecchi
	var np := PackedVector3Array()
	np.resize(wp.size())
	for i in wp.size():
		var nb: Array = vicini[i]
		var n := nb.size()
		if vivi_a.has(i):
			var lati: Array = vivi_a[i]
			if lati.size() == 2:      # lungo uno spigolo vivo il vertice scorre ma non si stacca: 3/4 se stesso, 1/8 per ogni capo
				np[i] = wp[i] * 0.75 + (wp[lati[0]] + wp[lati[1]]) * 0.125
			else:
				np[i] = wp[i]
			continue
		if n < 3:
			np[i] = wp[i]
			continue
		var beta := (1.0 / n) * (0.625 - pow(0.375 + 0.25 * cos(TAU / n), 2.0))
		var somma := Vector3.ZERO
		for j in nb:
			somma += wp[j]
		np[i] = wp[i] * (1.0 - n * beta) + somma * beta
	# punti sugli spigoli
	var mid := {}
	for ek in bordi:
		var ts: Array = bordi[ek]
		var a: int = ek / 1000003
		var b: int = ek % 1000003
		var m := (wp[a] + wp[b]) * 0.5
		if ts.size() == 2 and not vivo.has(ek):
			var opp := Vector3.ZERO
			for t in ts:
				for q in 3:
					var w := wid[t * 3 + q]
					if w != a and w != b:
						opp += wp[w]
			m = (wp[a] + wp[b]) * 0.375 + opp * 0.125
		mid[ek] = m
	# nuovi triangoli (angoli propri: colore e UV interpolati), posizioni finali per angolo
	var v_out := PackedVector3Array()
	var c_out := PackedColorArray()
	var u_out := PackedVector2Array()
	var tri_v: Array = []      # per ogni nuovo triangolo: 3 posizioni
	var tri_c: Array = []
	var tri_u: Array = []
	var tri_f: Array = []      # faccia di origine
	for t in nt:
		var w3 := [wid[t * 3], wid[t * 3 + 1], wid[t * 3 + 2]]
		var p3 := [np[w3[0]], np[w3[1]], np[w3[2]]]
		var m3: Array = []
		var cm: Array = []
		var um: Array = []
		for q in 3:
			var a: int = w3[q]
			var b: int = w3[(q + 1) % 3]
			m3.append(mid[mini(a, b) * 1000003 + maxi(a, b)])
			if col.size() > 0:
				cm.append(col[idx[t * 3 + q]].lerp(col[idx[t * 3 + (q + 1) % 3]], 0.5))
			if uv.size() > 0:
				um.append(uv[idx[t * 3 + q]].lerp(uv[idx[t * 3 + (q + 1) % 3]], 0.5))
		var pc: Array = []
		var pu: Array = []
		for q in 3:
			pc.append(col[idx[t * 3 + q]] if col.size() > 0 else Color.WHITE)
			pu.append(uv[idx[t * 3 + q]] if uv.size() > 0 else Vector2.ZERO)
		# i quattro triangoli: tre agli angoli e quello al centro (ordine di giro invariato)
		for q in 3:
			var q2 := (q + 2) % 3
			tri_v.append([p3[q], m3[q], m3[q2]])
			tri_c.append([pc[q], cm[q] if cm.size() > 0 else Color.WHITE, cm[q2] if cm.size() > 0 else Color.WHITE])
			tri_u.append([pu[q], um[q] if um.size() > 0 else Vector2.ZERO, um[q2] if um.size() > 0 else Vector2.ZERO])
			tri_f.append(t)
		tri_v.append([m3[0], m3[1], m3[2]])
		tri_c.append([cm[0] if cm.size() > 0 else Color.WHITE, cm[1] if cm.size() > 0 else Color.WHITE, cm[2] if cm.size() > 0 else Color.WHITE])
		tri_u.append([um[0] if um.size() > 0 else Vector2.ZERO, um[1] if um.size() > 0 else Vector2.ZERO, um[2] if um.size() > 0 else Vector2.ZERO])
		tri_f.append(t)
	# normali: per angolo, la media delle facce d'origine attorno al vertice che non si discostano oltre l'angolo
	var n_out := PackedVector3Array()
	for ti in tri_v.size():
		var f: int = tri_f[ti]
		var base_t := fn[f]
		var w3 := [wid[f * 3], wid[f * 3 + 1], wid[f * 3 + 2]]
		for q in 3:
			var p: Vector3 = tri_v[ti][q]
			# le normali si calcolano dal vertice saldato a cui il punto appartiene (angolo) o dai due estremi dello spigolo
			var somma := base_t
			var cand: Array = []
			for w in w3:
				if np[w].is_equal_approx(p):
					cand.append(w)
			if cand.is_empty():
				for k2 in 3:
					var a: int = w3[k2]
					var b: int = w3[(k2 + 1) % 3]
					if mid[mini(a, b) * 1000003 + maxi(a, b)].is_equal_approx(p):
						cand.append(a)
						cand.append(b)
						break
			for w in cand:
				for t2 in attorno[w]:
					if fn[t2].dot(base_t) >= soglia:
						somma += fn[t2]
			n_out.append(somma.normalized())
	for ti in tri_v.size():
		for q in 3:
			v_out.append(tri_v[ti][q])
			c_out.append(tri_c[ti][q])
			u_out.append(tri_u[ti][q])
	var res := []
	res.resize(Mesh.ARRAY_MAX)
	res[Mesh.ARRAY_VERTEX] = v_out
	res[Mesh.ARRAY_NORMAL] = n_out
	if col.size() > 0:
		res[Mesh.ARRAY_COLOR] = c_out
	if uv.size() > 0:
		res[Mesh.ARRAY_TEX_UV] = u_out
	return res
