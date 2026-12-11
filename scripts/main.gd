extends Node3D
## Scène principale : assemble le monde, le joueur, les PNJ, les chevaux, les missions et l'interface.

const TARGET_CITIZENS := 24
const START_GUARDS := 8

var world: WorldBuilder
var player: Player
var day_night: DayNight
var missions: MissionManager
var hud: HUD
var _pop_timer: float = 1.0


func _ready() -> void:
	randomize()
	world = WorldBuilder.new()
	add_child(world)
	world.build()
	Game.world = world
	Game.city = world.city
	Game.respawn_point = world.respawn_point

	player = Player.new()
	player.position = world.spawn_point
	add_child(player)
	player.model.rotation.y = world.spawn_yaw
	player.camera_pivot.rotation.y = world.spawn_yaw
	Game.player = player

	day_night = DayNight.new()
	add_child(day_night)
	add_child(WindSystem.new())
	Game.day_night = day_night
	add_child(PerfProbe.new())
	day_night.setup(world)

	for i in range(TARGET_CITIZENS):
		_spawn_npc(NPC.Kind.CITIZEN, _node_near(world.spawn_point, 170.0), false)
	for i in range(START_GUARDS):
		var id: int = Game.city.random_elevated_id() if i < 2 else _node_near(world.spawn_point, 220.0)
		_spawn_npc(NPC.Kind.GUARD, id, false)
	_spawn_horses()

	missions = MissionManager.new()
	missions.spawn_root = self
	add_child(missions)
	Game.missions = missions

	hud = HUD.new()
	add_child(hud)
	hud.setup(world)

	Game.dialogue.emit("Rome, 18 novembre 1626",
		"Ce matin, Urbain VIII consacre la nouvelle basilique Saint-Pierre, cent vingt ans après la pose de la première pierre. Tu arrives par le pont Saint-Ange, avec les pèlerins, les marchands et les coupe-bourses. Traverse le Borgo et va voir l'intendant du cardinal, près du palais apostolique : le faisceau doré sur la carte.")


func _spawn_npc(kind: NPC.Kind, node_id: int, reinforcement: bool) -> NPC:
	var npc := NPC.new()
	npc.kind = kind
	npc.reinforcement = reinforcement
	var p: Vector3 = Game.city.position_of(node_id)
	npc.position = p + Vector3(randf_range(-1.0, 1.0), 0.3, randf_range(-1.0, 1.0))
	add_child(npc)
	return npc


func _spawn_horses() -> void:
	for p in world.pack.points_list("horses"):
		var h := Horse.new()
		h.position = p
		add_child(h)


func _physics_process(delta: float) -> void:
	_pop_timer -= delta
	if _pop_timer > 0.0:
		return
	_pop_timer = 2.0
	_maintain_population()


## Remplace les citoyens disparus, fait venir des renforts quand le soupçon monte,
## et renvoie les renforts quand tout est calme.
func _maintain_population() -> void:
	var pp := player.global_position
	for cz in get_tree().get_nodes_in_group("citizen"):
		if cz.global_position.distance_to(pp) > 260.0 and cz.kind != NPC.Kind.TARGET:
			cz.queue_free()
	if get_tree().get_nodes_in_group("citizen").size() < TARGET_CITIZENS:
		var id := _far_node(pp, 45.0)
		if id >= 0:
			_spawn_npc(NPC.Kind.CITIZEN, id, false)
	var lvl := Game.heat_level()
	var guards := get_tree().get_nodes_in_group("guard")
	if lvl >= 2 and guards.size() < 6 + lvl * 2:
		var gid := _far_node(pp, 50.0)
		if gid >= 0:
			var g := _spawn_npc(NPC.Kind.GUARD, gid, true)
			g.start_chase()
	elif lvl == 0 and Game.seconds_since_seen > 25.0:
		for g in guards:
			if g.reinforcement and g.global_position.distance_to(pp) > 60.0:
				g.queue_free()


## Un nœud du graphe au sol à moins de `rmax` mètres d'un point.
func _node_near(center: Vector3, rmax: float) -> int:
	for k in range(200):
		var id: int = Game.city.random_ground_id()
		if Game.city.position_of(id).distance_to(center) < rmax:
			return id
	return Game.city.nearest(center)


## Un nœud du graphe éloigné du joueur et hors de sa vue (pour faire apparaître des PNJ).
func _far_node(pp: Vector3, min_dist: float) -> int:
	# La ville est à l'échelle réelle (près de 2 km) : on fait apparaître les PNJ dans un anneau autour du joueur
	for k in range(60):
		var id: int = Game.city.random_ground_id()
		var pos: Vector3 = Game.city.position_of(id)
		if pos.distance_to(pp) < min_dist or pos.distance_to(pp) > 170.0:
			continue
		if Game.has_line_of_sight(pos + Vector3.UP * 1.6, pp + Vector3.UP * 1.2) and pos.distance_to(pp) < 90.0:
			continue
		return id
	return -1
