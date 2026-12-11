class_name SvoltaTest
extends RefCounted
## Prova (--svoltatest): Kurt in paese e la scena della svolta nel mondo. Scatti in user://svolta_*.png.
## Con --svoltamovie fa solo scorrere la scena intera (da registrare con --write-movie). Non salva la partita.

const SHOTS := [2.0, 6.8, 8.6, 10.6, 13.2, 15.6, 18.8, 22.4, 25.4]


static func frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func snap(m, name: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://svolta_%s.png" % name)


static func run(m) -> void:
	m.auto_doors = false
	await frames(m, 20)
	m.build_area("world")
	m.state = "play"
	m.persist["bosses"] = {"boss_jailer": true}
	Story.flags(m)[Story.INV] = true
	m.spawns.clear()
	m.enemies.clear()
	if OS.get_cmdline_user_args().has("--svoltamovie"):
		var scena := SvoltaCine.play(m)
		while is_instance_valid(scena):
			await m.get_tree().process_frame
		m.get_tree().quit()
		return
	var kurt: Prop = null
	for p in m.props:
		if p.kind == "npc" and p.npc_id == "kurt":
			kurt = p
	print("SVOLTA kurt=", kurt != null)
	if kurt != null:
		m.player.position = kurt.position + Vector2(-14, 20)
		await frames(m, 150)
		m.enemies.clear()
		await snap(m, "paese")
	var c := SvoltaCine.play(m)
	await frames(m, 60)
	var regia: AnimationPlayer = c.get_node("Regia")
	regia.speed_scale = 0.0
	for i in SHOTS.size():
		regia.seek(SHOTS[i], true)
		await frames(m, 8)
		await snap(m, "%02d" % i)
	print("SVOLTA FATTA ", ProjectSettings.globalize_path("user://"))
	m.get_tree().quit()
