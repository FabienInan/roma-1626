class_name BasilicaLight
extends Node
## Lumière de l'intérieur de Saint-Pierre, réglée sur l'heure (même courbe que DayNight) :
##  - sondes de réflexion « intérieures » : elles remplacent la lumière ambiante du ciel par une ambiance plus sombre et
##    chaude dans les volumes couverts (sinon l'intérieur serait éclairé comme en plein air) ;
##  - lumières d'appoint sans ombres (couche de rendu 2, seulement l'intérieur) : lumière du jour qui tombe des fenêtres ;
##  - vitres émissives (fenêtres des absides, lunettes, lanternons) ;
##  - cierges de l'autel (lumière constante, visible la nuit).

var probes: Array[ReflectionProbe] = []
var day_lights: Array = []          # [OmniLight3D, énergie de jour]
var candle_lights: Array = []       # [OmniLight3D, énergie]
var glow_mats: Array = []           # [StandardMaterial3D, énergie de jour]
var ambient_day := 0.55
var ambient_night := 0.05


func _process(_delta: float) -> void:
	var t := (Game.hour - 6.0) / 12.0
	var s := sin(t * PI)
	var day_k := clampf(s * 3.0, 0.0, 1.0)
	var dusk_k := clampf(1.0 - absf(s) * 4.0, 0.0, 1.0)
	var tint := Color("fff1dc").lerp(Color("ffb070"), dusk_k)
	for p in probes:
		p.ambient_color_energy = lerpf(ambient_night, ambient_day, day_k)
	for e in day_lights:
		var l: OmniLight3D = e[0]
		l.light_energy = float(e[1]) * day_k
		l.light_color = tint
		l.visible = day_k > 0.01
	for e in glow_mats:
		var m: StandardMaterial3D = e[0]
		m.emission_energy_multiplier = lerpf(0.03, float(e[1]), day_k)
		m.emission = tint
	for e in candle_lights:
		var c: OmniLight3D = e[0]
		c.light_energy = float(e[1]) * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.011 + c.position.x))
