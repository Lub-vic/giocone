class_name RitrattoStudio
## Il ritratto di un personaggio disegnato: la figura di tre quarti su fondo trasparente, inquadrata per intero
## (senza l'ombra a terra), con gli oggetti di prima delle anomalie. Lo usano ritratti_costruisci.gd e il laboratorio.

const S := 160
const OUT := "res://assets/ritratti/"


## fotografa fig (fuori da ogni scena: la prende in prestito e la restituisce staccata). arma: "" o il nome di un Arma_*
static func scatta(host: Node, fig: Node3D, arma := "", giro := 0.45, zoom := 1.0, alza := 0.0, lume := false) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(S, S)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(vp)
	for c in fig.find_children("Moderno*", "Node3D", true, false):
		(c as Node3D).visible = false
	for c in fig.find_children("Antico*", "Node3D", true, false):
		(c as Node3D).visible = true
	if arma != "":
		for c in fig.find_children("Arma_*", "Node3D", true, false):
			(c as Node3D).visible = c.name == "Arma_" + arma
	vp.add_child(fig)
	fig.rotation.y = giro
	if lume:      # i colossi hanno materiali veri: senza luce sarebbero neri
		var a := DirectionalLight3D.new()
		a.light_energy = 1.7
		a.light_color = Color(1.0, 0.92, 0.8)
		a.rotation = Vector3(-0.9, 0.7, 0.0)
		vp.add_child(a)
		var b2 := DirectionalLight3D.new()
		b2.light_energy = 0.8
		b2.light_color = Color(0.55, 0.62, 1.0)
		b2.rotation = Vector3(-0.3, -1.9, 0.0)
		vp.add_child(b2)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.62, 0.6, 0.72)
		we.environment.ambient_light_energy = 0.8
		vp.add_child(we)
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		ap.set_process(false)
	await host.get_tree().process_frame
	var box := AABB()
	var first := true
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree() or m.get_parent().name == "Ombra":
			continue
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var ctr := box.get_center()
	ctr.y += box.size.y * alza
	var rad := maxf(box.size.y * 0.5, maxf(box.size.x, box.size.z) * 0.5) / zoom
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	cam.position = ctr + Vector3(0, sin(0.32), cos(0.32)) * (rad * 1.12 / tan(deg_to_rad(14.0)))
	cam.look_at(ctr)
	cam.current = true
	for k in 4:
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	vp.remove_child(fig)
	vp.queue_free()
	return im


## tutti i ritratti di una scena di scenes/personaggi: <nome>.png e, se ha le armi del giocatore, <nome>__<arma>.png
static func salva_tutti(host: Node, nm: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# le figure che si vedono in gioco: quelle inquietanti, dove ci sono
	var ps := ResourceLoader.load(Disegni.file(nm), "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var fig: Node3D = ps.instantiate()
	var armi: Array = []
	for c in fig.find_children("Arma_*", "Node3D", true, false):
		armi.append(str(c.name).substr(5))
	var im := await scatta(host, fig)
	im.save_png(ProjectSettings.globalize_path(OUT + nm + ".png"))
	for a: String in armi:
		im = await scatta(host, fig, a)
		im.save_png(ProjectSettings.globalize_path(OUT + "%s__%s.png" % [nm, a]))
	fig.free()


## i colossi: scene o modelli propri, fuori da scenes/personaggi. nome: [file, giro, ingrandimento, quanto alzare lo sguardo]
const COLOSSI := {
	"gigowatt": ["res://scenes/gigowatt/gigowatt.tscn", 0.35, 1.25, 0.0],
	"aracron": ["res://assets/boss/gargoyle_lowpoly.glb", 0.5, 1.2, 0.0],
	"casellante": ["res://scenes/casellante/casellante.tscn", 0.5, 1.1, 0.0],
	"cosa": ["res://scenes/cosa/cosa.tscn", 0.4, 1.3, 0.1],
	"debito": ["res://scenes/forge/debito.tscn", 0.4, 1.2, 0.0],
}


static func salva_colosso(host: Node, nm: String) -> void:
	var c: Array = COLOSSI[nm]
	var fig: Node3D = (load(c[0]) as PackedScene).instantiate()
	fig.set_script(null)      # solo la figura: niente mosse ne' regole dello scontro
	if nm == "gigowatt":      # nella scena la campana e' spenta: l'accende la sua entrata
		(fig.get_node("corpo/mira/campana") as Node3D).visible = true
	var im := await scatta(host, fig, "", c[1], c[2], c[3], true)
	im.save_png(ProjectSettings.globalize_path(OUT + nm + ".png"))
	fig.free()
