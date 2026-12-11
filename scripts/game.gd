extends Node
## Autoload "Game" : état global partagé (argent, soupçon, heure, références).
## Les références (player, world...) sont volontairement non typées pour éviter
## les dépendances circulaires entre scripts.

signal ducats_changed(value: int)
signal heat_changed(level: int, value: float)
signal health_changed(value: float, max_value: float)
signal notification(text: String)
signal dialogue(speaker: String, text: String)
signal banner(text: String, color: Color)
signal player_died
signal npc_killed(npc: Node)

const HEAT_PER_LEVEL := 25.0
const MAX_HEAT := 100.0
const DAY_SECONDS := 720.0   # durée réelle d'une journée de jeu
const START_DAY := 18        # 18 novembre 1626 : consécration de la nouvelle basilique Saint-Pierre

var ducats: int = 50
var heat: float = 0.0
var hour: float = 9.0
var day_offset: int = 0
var seconds_since_seen: float = 99.0
var interact_prompt: String = ""
var respawn_point: Vector3 = Vector3.ZERO

var player = null
var day_night = null
var world = null
var city = null
var missions = null

var _last_heat_int: int = 0


func _process(delta: float) -> void:
	hour += delta * 24.0 / DAY_SECONDS
	if hour >= 24.0:
		hour -= 24.0
		day_offset += 1
	seconds_since_seen += delta
	if heat > 0.0 and seconds_since_seen > 7.0:
		heat = maxf(0.0, heat - 3.0 * delta)
		if int(heat) != _last_heat_int:
			_last_heat_int = int(heat)
			heat_changed.emit(heat_level(), heat)
			if heat <= 0.0:
				notify("Tu as semé les hommes du gouverneur.")


# ---------------------------------------------------------------- Argent / soupçon

func add_ducats(n: int) -> void:
	ducats = maxi(0, ducats + n)
	ducats_changed.emit(ducats)


func set_ducats(n: int) -> void:
	ducats = maxi(0, n)
	ducats_changed.emit(ducats)


func heat_level() -> int:
	if heat <= 0.0:
		return 0
	return int(ceil(heat / HEAT_PER_LEVEL))


func add_heat(amount: float) -> void:
	var old := heat_level()
	heat = clampf(heat + amount, 0.0, MAX_HEAT)
	seconds_since_seen = 0.0
	_last_heat_int = int(heat)
	heat_changed.emit(heat_level(), heat)
	if heat_level() > old:
		notify("Soupçon : niveau %d" % heat_level())


func clear_heat() -> void:
	heat = 0.0
	_last_heat_int = 0
	heat_changed.emit(0, 0.0)


func mark_seen() -> void:
	seconds_since_seen = 0.0


func notify(text: String) -> void:
	notification.emit(text)


# ---------------------------------------------------------------- Temps

func is_night() -> bool:
	return hour < 6.0 or hour >= 20.0


func clock_text() -> String:
	var h := int(hour)
	var m := int((hour - float(h)) * 60.0)
	return "%02d:%02d" % [h, m]


func date_text() -> String:
	var d := START_DAY + day_offset
	var month := "novembre"
	var year := 1626
	if d > 30:
		d -= 30
		month = "décembre"
		if d > 31:
			d -= 31
			month = "janvier"
			year = 1627
	return "%d %s %d" % [d, month, year]


# ---------------------------------------------------------------- Crimes & vision

func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var space := get_tree().root.world_3d.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return space.intersect_ray(query).is_empty()


## Déclare un crime. Seuls les témoins qui voient la scène font monter le soupçon.
## `victim` : le PNJ visé (ne compte pas comme témoin si `victim_is_witness` est faux).
func report_crime(pos: Vector3, severity: float, victim: Node = null, victim_is_witness: bool = true) -> void:
	var sight := 14.0 if is_night() else 24.0
	var seen_by_guard := false
	var seen_by_citizen := false
	for n in get_tree().get_nodes_in_group("npc"):
		if n.dead:
			continue
		var d: float = n.global_position.distance_to(pos)
		if n == victim and not victim_is_witness:
			continue
		if d <= sight and has_line_of_sight(n.global_position + Vector3.UP * 1.6, pos + Vector3.UP * 1.2):
			if n.is_guard:
				seen_by_guard = true
				n.start_chase()
			else:
				seen_by_citizen = true
				n.panic(pos)
		elif n.is_guard and d <= 60.0:
			n.alert_to(pos)   # les cris attirent les gardes
	if seen_by_guard:
		add_heat(severity)
	elif seen_by_citizen:
		add_heat(severity * 0.5)
