class_name PerfProbe
extends CanvasLayer
## Diagnostic automatique des performances (touche F5).
##
## Ne bouge pas pendant la mesure (environ 40 secondes) : l'outil coupe une fonction à la fois (ombres, occlusion ambiante,
## réflexions, lueur, anti-crénelage, végétation, fenêtres et détails, moulures et monuments, sol, résolution) et mesure le
## temps GPU et CPU de chaque image, puis classe ce qui coûte le plus. Le rapport s'affiche à l'écran, s'écrit dans la console
## et dans user://perf_report.txt (menu Projet > Ouvrir le dossier de données du projet).
## Le temps GPU vient du moteur (RenderingServer.viewport_get_measured_render_time_gpu).

var warm := 14         # images d'attente après chaque changement
var sample := 40       # images mesurées
var only_shaders := false   # (essais automatiques) ne tester que les familles de shaders

var label: Label
var running := false
var _ref_gpu := 0.0
var _ref_cpu := 0.0


func _ready() -> void:
	layer = 100
	label = Label.new()
	label.position = Vector2(24, 80)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("e8ffd0"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.visible = false
	add_child(label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		if running:
			return
		if label.visible:
			label.visible = false
		else:
			run()


## Matériaux à shader de la scène, regroupés par fichier de shader : { "wall.gdshader": { matériau: shader, ... }, ... }
func _scan_shaders(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		var mats: Array = []
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.material_override != null:
				mats.append(mi.material_override)
			elif mi.mesh != null:
				for i in range(mi.mesh.get_surface_count()):
					mats.append(mi.mesh.surface_get_material(i))
		elif c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				for i in range(mm.mesh.get_surface_count()):
					mats.append(mm.mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				var f: String = (m as ShaderMaterial).shader.resource_path.get_file()
				if not out.has(f):
					out[f] = {}
				out[f][m] = (m as ShaderMaterial).shader
		_scan_shaders(c, out)


func _shader_test(label_text: String, files: Array, fam: Dictionary, trivial: Shader) -> Array:
	var mats: Dictionary = {}
	for f in files:
		if fam.has(f):
			mats.merge(fam[f])
	return [label_text, func() -> void:
		for m in mats:
			(m as ShaderMaterial).shader = trivial, func() -> void:
		for m in mats:
			(m as ShaderMaterial).shader = mats[m]]


func _set_group_visible(group: String, v: bool) -> void:
	for n in get_tree().get_nodes_in_group(group):
		(n as Node3D).visible = v


func _measure() -> Vector2:
	var rid := get_viewport().get_viewport_rid()
	for i in range(warm):
		await get_tree().process_frame
	var g := 0.0
	var c := 0.0
	for i in range(sample):
		await get_tree().process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		c += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	return Vector2(g / float(sample), c / float(sample))


func run() -> void:
	running = true
	label.visible = true
	var dn: DayNight = Game.day_night
	var vp := get_viewport()
	var world = Game.world
	var trivial := Shader.new()
	trivial.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { ALBEDO = vec3(0.4, 0.35, 0.3); }"
	var msaa := vp.msaa_3d
	var scale := vp.scaling_3d_scale
	var mode := vp.scaling_3d_mode
	var tests := [
		["ombres du soleil", func() -> void: dn.sun.shadow_enabled = false, func() -> void: dn.sun.shadow_enabled = true],
		["occlusion ambiante (SSAO)", func() -> void: dn.env.ssao_enabled = false, func() -> void: dn.env.ssao_enabled = true],
		["réflexions (SSR)", func() -> void: dn.env.ssr_enabled = false, func() -> void: dn.env.ssr_enabled = true],
		["lueur (glow)", func() -> void: dn.env.glow_enabled = false, func() -> void: dn.env.glow_enabled = true],
		["anti-crénelage (MSAA)", func() -> void: vp.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: vp.msaa_3d = msaa],
		["végétation", func() -> void: _set_group_visible("perf_veg", false), func() -> void: _set_group_visible("perf_veg", true)],
		["fenêtres, portes, détails", func() -> void: _set_group_visible("perf_details", false), func() -> void: _set_group_visible("perf_details", true)],
		["moulures et monuments", func() -> void: _set_group_visible("perf_archkit", false), func() -> void: _set_group_visible("perf_archkit", true)],
		["résolution 3D à 70 %", func() -> void:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.7, func() -> void:
			vp.scaling_3d_mode = mode
			vp.scaling_3d_scale = scale],
	]
	var fam: Dictionary = {}
	_scan_shaders(world, fam)
	for t in [["shader du feuillage (arbres, herbe, roseaux)", ["foliage.gdshader", "bark.gdshader"]], ["shader des façades", ["wall.gdshader"]],
			["shader des toits", ["roof.gdshader"]], ["shader du sol (pavés, terre)", ["cobble.gdshader", "earth.gdshader"]],
			["shader de la pierre des monuments", ["masonry.gdshader"]], ["shader du travertin", ["travertine.gdshader"]], ["shader de l'eau", ["water.gdshader"]]]:
		tests.append(_shader_test(t[0], t[1], fam, trivial))
	if only_shaders:
		tests = tests.slice(tests.size() - 7)
	label.text = "DIAGNOSTIC DES PERFORMANCES — ne bouge pas (environ 40 s)…"
	var ref := await _measure()
	_ref_gpu = ref.x
	_ref_cpu = ref.y
	var res: Array = []
	var total := tests.size()
	for i in range(total):
		var t: Array = tests[i]
		label.text = "DIAGNOSTIC DES PERFORMANCES — ne bouge pas… (%d/%d : %s)" % [i + 1, total, t[0]]
		(t[1] as Callable).call()
		var m := await _measure()
		(t[2] as Callable).call()
		res.append([t[0], m.x, m.y])
	# rapport trié par gain GPU
	var lines: Array = []
	if _ref_gpu < 0.05:
		lines.append("DIAGNOSTIC (F5 pour fermer)   Le moteur ne fournit pas de temps GPU sur cette machine : seuls les temps CPU sont fiables.")
		res.sort_custom(func(a, b): return float(a[2]) < float(b[2]))
		lines.append("Temps CPU par image, fonction coupée (référence : %.1f ms) :" % _ref_cpu)
		for r in res:
			lines.append("   %-46s CPU %6.1f ms  (%+5.1f ms)" % [r[0], r[2], float(r[2]) - _ref_cpu])
	else:
		res.sort_custom(func(a, b): return (float(a[1]) - _ref_gpu) < (float(b[1]) - _ref_gpu))
		lines.append("DIAGNOSTIC (F5 pour fermer)   Image de référence : GPU %.1f ms · CPU %.1f ms  (%.0f FPS si le GPU limite)" % [_ref_gpu, _ref_cpu, 1000.0 / maxf(_ref_gpu, 0.1)])
		lines.append("Ce qu'on gagne en coupant chaque fonction (GPU, plus c'est négatif plus ça coûte) :")
		for r in res:
			var d: float = float(r[1]) - _ref_gpu
			lines.append("   %-46s GPU %5.1f ms  (%+5.1f ms, %+3.0f %%)   CPU %5.1f ms" % [r[0], r[1], d, 100.0 * d / maxf(_ref_gpu, 0.1), r[2]])
	lines.append("Si le CPU dépasse le GPU, le jeu est limité par le processeur (scripts, physique, nombre d'objets).")
	label.text = "\n".join(lines)
	print(label.text)
	var f := FileAccess.open("user://perf_report.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(label.text + "\n")
	running = false
