class_name WindSystem
extends Node
## Vent : force de base, rafales irrégulières, direction qui tourne lentement autour du vent dominant (ouest-sud-ouest).
## Règle les paramètres globaux des shaders (wind_dir, wind_strength, wind_gust) : arbres, herbe, roseaux.

var base_strength := 0.42
var t := 0.0
var _gust := 0.0
var _gust_target := 0.0
var _gust_timer := 3.0
var noise := FastNoiseLite.new()


func _ready() -> void:
	noise.seed = 1626
	noise.frequency = 0.05


func _process(delta: float) -> void:
	t += delta
	_gust_timer -= delta
	if _gust_timer <= 0.0:
		_gust_target = randf_range(0.25, 0.75) if randf() < 0.55 else 0.0
		_gust_timer = randf_range(2.5, 7.0)
	_gust = lerpf(_gust, _gust_target, clampf(delta * (1.6 if _gust_target > _gust else 0.6), 0.0, 1.0))
	var s := base_strength * (0.75 + 0.5 * (noise.get_noise_1d(t) * 0.5 + 0.5))
	var ang := 0.52 + 0.35 * noise.get_noise_1d(t * 0.15 + 100.0)
	RenderingServer.global_shader_parameter_set("wind_strength", s)
	RenderingServer.global_shader_parameter_set("wind_gust", _gust)
	RenderingServer.global_shader_parameter_set("wind_dir", Vector2(cos(ang), sin(ang)))
