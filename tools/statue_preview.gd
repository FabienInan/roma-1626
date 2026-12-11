extends Node3D
## Aperçu d'une statue sculptée : face, trois-quarts et détail de la tête.
func _ready() -> void:
	var name: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "peter"
	var mesh: Mesh = load("res://assets/statues/%s_hd.obj" % name)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/travertine.gdshader")
	mat.set_shader_parameter("tint", Color(0.8, 0.78, 0.74))
	mat.set_shader_parameter("pit_amount", 0.15)
	mi.material_override = mat
	add_child(mi)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.68, 0.82)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.68)
	e.ambient_light_energy = 0.35
	e.ssao_enabled = true
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-32), deg_to_rad(62), 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	var views := [["face", Vector3(0, 1.1, 3.4), Vector3(0, 1.0, 0)], ["trois_quarts", Vector3(2.2, 1.4, 2.6), Vector3(0, 1.0, 0)],
		["tete", Vector3(0.12, 1.86, 0.62), Vector3(0.01, 1.82, 0.0)]]
	for v in views:
		cam.look_at_from_position(v[1], v[2], Vector3.UP)
		for i in range(12):
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/home/claude/shots19/%s_%s.png" % [name, v[0]])
		print("[SHOT] ", name, " ", v[0])
	get_tree().quit()
