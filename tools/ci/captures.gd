extends Node
## Captures depuis des points de vue fixes (tools/ci/points_de_vue.json), à 11 h, sans HUD.
## Sortie : un PNG par point de vue dans le dossier donné par la variable d'environnement CI_OUT (défaut user://ci).
## CI_SEULEMENT="nom1,nom2" limite la liste.

func _ready() -> void:
	var out_dir := OS.get_environment("CI_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://ci")
	out_dir = out_dir.path_join("captures")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var world = main.world
	Game.hour = 11.0
	if main.get("hud") != null:
		main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	add_child(cam)
	cam.make_current()
	var data = CiCommon.read_json("res://tools/ci/points_de_vue.json")
	var only := OS.get_environment("CI_SEULEMENT").split(",", false)
	for i in range(90):
		await get_tree().process_frame
	var n := 0
	for v in data:
		if only.size() > 0 and not only.has(v["nom"]):
			continue
		var o := CiCommon.origin(world, v.get("repere", ""), v.get("point", "altar_ll"))
		cam.global_position = o + CiCommon.v3(v["camera"])
		var target := o + CiCommon.v3(v["cible"])
		var up := Vector3.UP if absf((target - cam.global_position).normalized().y) < 0.98 else Vector3.RIGHT
		cam.look_at(target, up)
		for f in range(6):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img == null:
			print("[CAPTURE] %s : ÉCHEC (pas d'image : rendu sans écran ?)" % v["nom"])
			continue
		img.save_png(out_dir.path_join(String(v["nom"]) + ".png"))
		n += 1
		print("[CAPTURE] %s : OK" % v["nom"])
	print("[CAPTURE] %d captures dans %s" % [n, out_dir])
	get_tree().quit()
