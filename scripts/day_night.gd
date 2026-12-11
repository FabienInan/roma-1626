class_name DayNight
extends Node3D
## Éclairage et rendu : soleil/lune, ciel à nuages, ombres douces, SSAO, SDFGI,
## réflexions, brouillard volumétrique (rayons de soleil), étalonnage.
## F2 change la qualité graphique (Bas / Moyen / Élevé).

const QUALITY_NAMES := ["Bas", "Moyen", "Élevé"]

var world: WorldBuilder
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var quality: int = 1


func setup(w: WorldBuilder) -> void:
	world = w
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = 2.2
	sun.shadow_bias = 0.07
	sun.light_angular_distance = 0.6   # ombres plus douces au loin
	add_child(sun)

	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME      # la lumière ambiante suit le ciel à chaque image
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	apply_quality(quality)
	_update()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		quality = (quality + 1) % 3
		apply_quality(quality)
		Game.notify("Qualité graphique : %s" % QUALITY_NAMES[quality])


func apply_quality(q: int) -> void:
	var high := q >= 2
	var mid := q >= 1
	# Ombres
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if mid else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 220.0 if mid else 120.0
	# Occlusion ambiante et éclairage indirect
	env.ssao_enabled = mid
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.25
	env.ssil_enabled = high
	env.ssil_intensity = 0.8
	env.sdfgi_enabled = high
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.5
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_read_sky_light = true
	env.sdfgi_energy = 1.0
	# Réflexions
	env.ssr_enabled = mid
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	# Brouillard : volumétrique (rayons de soleil) en qualité haute, sinon brouillard d'atmosphère simple
	env.volumetric_fog_enabled = high
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_length = 140.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.4
	env.volumetric_fog_sky_affect = 0.0
	env.fog_enabled = true
	env.fog_density = 0.0009
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.3
	# Lueur
	env.glow_enabled = mid
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else (Viewport.MSAA_2X if mid else Viewport.MSAA_DISABLED)


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var t := (Game.hour - 6.0) / 12.0
	var s := sin(t * PI)
	var day_k := clampf(s * 3.0, 0.0, 1.0)
	var dusk_k := clampf(1.0 - absf(s) * 4.0, 0.0, 1.0)

	# --- Soleil / lune
	var sun_col := Color("fff1d6")
	if s > 0.0:
		sun.rotation_degrees = Vector3(-lerpf(6.0, 62.0, s), lerpf(100.0, -100.0, t), 0.0)
		sun_col = Color("fff1d6").lerp(Color("ff8a3d"), dusk_k)
		sun.light_energy = lerpf(0.25, 1.35, day_k)
	else:
		sun.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
		sun_col = Color("8fa8e0")
		sun.light_energy = 0.22
	sun.light_color = sun_col
	sun.light_volumetric_fog_energy = lerpf(0.4, 1.6, day_k) * (1.0 + dusk_k * 0.8)

	# --- Ciel
	var top := Color("04061a").lerp(Color("3f7fd0"), day_k)
	var horizon := Color("11172e").lerp(Color("b9d4ee"), day_k).lerp(Color("f2985a"), dusk_k * 0.75)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", horizon)
	sky_mat.set_shader_parameter("ground_color", horizon.darkened(0.55))
	sky_mat.set_shader_parameter("cloud_light", Color("ffffff").lerp(Color("ffc08a"), dusk_k).lerp(Color("2c3550"), 1.0 - day_k))
	sky_mat.set_shader_parameter("cloud_shadow", Color("8a97b0").lerp(Color("5a4660"), dusk_k).lerp(Color("0c1022"), 1.0 - day_k))
	sky_mat.set_shader_parameter("cloud_cover", 0.5)
	sky_mat.set_shader_parameter("star_amount", clampf(1.0 - day_k * 1.6, 0.0, 1.0) if s < 0.12 else 0.0)
	sky_mat.set_shader_parameter("sun_strength", 1.0 if s > 0.0 else 0.35)

	# --- Atmosphère
	env.fog_light_color = horizon
	env.volumetric_fog_albedo = Color("ffffff").lerp(horizon, 0.35)
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.ambient_light_energy = lerpf(0.55, 1.05, day_k)
	env.tonemap_exposure = lerpf(1.25, 1.0, day_k)

	# --- Fenêtres et lampes
	var night := 1.0 - day_k
	world.window_mat.emission_energy_multiplier = 1.1 * night
	for l in world.lamps:
		l.light_energy = 1.6 * night
