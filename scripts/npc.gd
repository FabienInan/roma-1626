class_name NPC
extends CharacterBody3D
## PNJ du Borgo : citoyen, garde du gouverneur ou cible de mission.
## Se déplace de nœud en nœud sur le graphe des rues (CityGraph).

enum Kind { CITIZEN, GUARD, TARGET }
enum State { WALK, IDLE, FLEE, ALERT, CHASE, DEAD }

const GRAVITY := 22.0

var kind: Kind = Kind.CITIZEN
var display_name: String = "Popolano"
var is_guard: bool = false
var dead: bool = false
var health: float = 40.0
var max_health: float = 40.0
var walk_speed: float = 1.6
var run_speed: float = 4.6
var money: int = 0
var robbed: bool = false
var reinforcement: bool = false
var state: State = State.WALK
## CharacterModel (primitives) ou AvatarModel (personnage AssetFurnace) : même interface.
var model
## Personnage AssetFurnace qui joue ce PNJ ("" : figurant en primitives).
var cast_id := ""

var _path: PackedVector3Array = PackedVector3Array()
var _path_i: int = 0
var _node_id: int = -1
var _prev_node: int = -1
var _idle_timer: float = 0.0
var _flee_from: Vector3 = Vector3.ZERO
var _flee_timer: float = 0.0
var _attack_cd: float = 0.0
var _repath_timer: float = 0.0
var _los_timer: float = 0.0
var _sees_player: bool = false
var _lost_timer: float = 0.0
var _hit_cd: float = 0.0
var _stuck_timer: float = 0.0
var _stuck_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.6
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.875
	add_child(cs)
	# une partie des artisans est jouée par le charpentier modélisé (au plus 6 à la fois)
	if kind == Kind.CITIZEN and CastRoster.take("carpentiere", 6, 0.2):
		cast_id = "carpentiere"
		model = CastRoster.avatar(cast_id)
	else:
		model = CharacterModel.new()
	add_child(model)
	is_guard = kind == Kind.GUARD
	_dress()
	add_to_group("npc")
	add_to_group("guard" if is_guard else "citizen")
	model.rotation.y = randf() * TAU
	_node_id = Game.city.nearest(global_position)
	_stuck_pos = global_position
	_pick_next_node()


func _exit_tree() -> void:
	if cast_id != "":
		CastRoster.release(cast_id)
		cast_id = ""


func _dress() -> void:
	if cast_id == "carpentiere":
		display_name = "Charpentier"
		money = randi_range(4, 30)
		health = max_health
		return
	match kind:
		Kind.GUARD:
			display_name = "Garde du gouverneur"
			max_health = 70.0
			walk_speed = 1.7
			run_speed = 5.0
			money = randi_range(8, 25)
			model.build(Color("c9a227"), Color("9e2a2b"), Color("6e7480"), Color("d6a77a"), true, "helmet")
		Kind.TARGET:
			display_name = "Paolo, coupe-jarret des Orsini"
			max_health = 60.0
			walk_speed = 1.9
			run_speed = 5.2
			money = 120
			model.build(Color("2e2e36"), Color("1b1b20"), Color("7a1f1f"), Color("c99a72"), true, "hood")
		_:
			var roll := randf()
			money = randi_range(4, 40)
			if roll < 0.2:
				display_name = "Frère"
				model.build(Color("5b4630"), Color("5b4630"), Color("5b4630"), Color("d8b088"), false, "hood")
			elif roll < 0.35:
				display_name = "Gentilhomme"
				money = randi_range(40, 120)
				model.build(Color("8c1c2b"), Color("20202a"), Color("1b1b22"), Color("e6c29c"), false, "cap")
			elif roll < 0.7:
				display_name = "Marchand"
				var tunics := [Color("2f5f4a"), Color("2e4a7a"), Color("7a5a2a")]
				model.build(tunics[randi() % tunics.size()], Color("4a3a2a"), Color("3a2a1a"), Color("dcae84"), false, "cap")
			else:
				display_name = "Artisan"
				var tunics2 := [Color("8a7a60"), Color("6a6a55"), Color("9a8a70")]
				model.build(tunics2[randi() % tunics2.size()], Color("5a4a3a"), Color("6a5a40"), Color("d4a77c"), false, "none")
	health = max_health


func get_forward() -> Vector3:
	return -model.global_transform.basis.z


func take_purse() -> int:
	if robbed:
		return 0
	robbed = true
	return money


# ---------------------------------------------------------------- Boucle principale

func _physics_process(delta: float) -> void:
	if dead:
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_hit_cd = maxf(0.0, _hit_cd - delta)
	match state:
		State.WALK: _state_walk(delta)
		State.IDLE: _state_idle(delta)
		State.FLEE: _state_flee(delta)
		State.ALERT: _state_alert(delta)
		State.CHASE: _state_chase(delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	model.update_anim(delta, Vector2(velocity.x, velocity.z).length())
	if global_position.y < -6.0:
		_teleport_to_graph()
	_check_stuck(delta)


func _check_stuck(delta: float) -> void:
	_stuck_timer += delta
	if _stuck_timer < 2.0:
		return
	_stuck_timer = 0.0
	var moved := global_position.distance_to(_stuck_pos)
	_stuck_pos = global_position
	if moved < 0.4 and (state == State.WALK or state == State.FLEE or state == State.ALERT):
		_node_id = Game.city.nearest(global_position)
		_prev_node = -1
		_pick_next_node()


func _teleport_to_graph() -> void:
	var id: int = Game.city.random_ground_id()
	global_position = Game.city.position_of(id) + Vector3(0, 0.3, 0)
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	_node_id = id
	_pick_next_node()


# ---------------------------------------------------------------- États

func _state_walk(delta: float) -> void:
	if is_guard:
		_check_sight(delta)
		if _sees_player and Game.heat_level() >= 1:
			start_chase()
			return
	elif kind == Kind.TARGET:
		_target_watch(delta)
		if state != State.WALK:
			return
	if _follow_path(delta, walk_speed):
		_pick_next_node()
		if randf() < 0.25:
			_start_idle(randf_range(1.5, 5.0))


func _state_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if is_guard:
		_check_sight(delta)
		if _sees_player and Game.heat_level() >= 1:
			start_chase()
			return
	elif kind == Kind.TARGET:
		_target_watch(delta)
		if state != State.IDLE:
			return
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		state = State.WALK


func _state_flee(delta: float) -> void:
	if kind == Kind.TARGET:
		var p: Node3D = Game.player
		var d := p.global_position.distance_to(global_position)
		if d < 40.0 and not p.dead:
			_flee_from = p.global_position
			_flee_timer = 4.0
	_flee_timer -= delta
	if _flee_timer <= 0.0:
		_resume_walk()
		return
	if _path_i >= _path.size():
		_pick_flee_node()
	if _follow_path(delta, run_speed):
		_path = PackedVector3Array()
		_path_i = 0


func _state_alert(delta: float) -> void:
	_check_sight(delta)
	if _sees_player and Game.heat_level() >= 1:
		start_chase()
		return
	if _follow_path(delta, run_speed * 0.75):
		_resume_walk()


func _state_chase(delta: float) -> void:
	_check_sight(delta)
	var p: Node3D = Game.player
	if p.dead or Game.heat_level() == 0:
		_resume_walk()
		return
	if _sees_player:
		_lost_timer = 0.0
		Game.mark_seen()
	else:
		_lost_timer += delta
		if _lost_timer > 12.0:
			_resume_walk()
			return
	var to := p.global_position - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var d := flat.length()
	if d < 1.9 and absf(to.y) < 2.2:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		_face(flat.normalized(), delta, 12.0)
		if _attack_cd <= 0.0:
			_attack_cd = 1.3
			model.play_attack()
			_strike_after_delay()
		return
	if _sees_player and d < 20.0 and absf(to.y) < 3.0:
		_move_dir(flat.normalized(), run_speed, delta)
		_path = PackedVector3Array()
		_path_i = 0
	else:
		_repath_timer -= delta
		if _repath_timer <= 0.0 or _path_i >= _path.size():
			_repath_timer = 0.8
			_path = Game.city.find_path(global_position, p.global_position)
			_path_i = 0
		_follow_path(delta, run_speed)


func _strike_after_delay() -> void:
	await get_tree().create_timer(0.3).timeout
	if dead or not is_inside_tree():
		return
	var p: Node3D = Game.player
	if p.dead:
		return
	var d := p.global_position - global_position
	d.y = 0.0
	if d.length() < 2.4:
		p.take_damage(9.0, self)


# ---------------------------------------------------------------- Réactions

func start_chase() -> void:
	if dead or not is_guard:
		return
	state = State.CHASE
	_lost_timer = 0.0
	_repath_timer = 0.0
	_path = PackedVector3Array()
	_path_i = 0


func alert_to(pos: Vector3) -> void:
	if dead or state == State.CHASE or not is_guard:
		return
	state = State.ALERT
	_path = Game.city.find_path(global_position, pos)
	_path_i = 0


func panic(from_pos: Vector3) -> void:
	if dead or is_guard:
		return
	state = State.FLEE
	_flee_from = from_pos
	_flee_timer = 9.0
	_path = PackedVector3Array()
	_path_i = 0


func take_damage(amount: float, from: Node) -> void:
	if dead:
		return
	health -= amount
	_hit_cd = 0.6
	if health <= 0.0:
		die()
		return
	if is_guard:
		start_chase()
	else:
		var src: Vector3 = global_position
		if from != null:
			src = from.global_position
		panic(src)


func can_be_trampled() -> bool:
	return not dead and _hit_cd <= 0.0


func die() -> void:
	dead = true
	state = State.DEAD
	collision_layer = 0
	velocity = Vector3.ZERO
	remove_from_group("npc")
	remove_from_group("guard")
	remove_from_group("citizen")
	model.fall_over()
	Game.npc_killed.emit(self)
	await get_tree().create_timer(45.0).timeout
	if is_inside_tree():
		queue_free()


func _target_watch(_delta: float) -> void:
	var p: Node3D = Game.player
	if p.dead:
		return
	if p.global_position.distance_to(global_position) < 28.0:
		panic(p.global_position)


func _start_idle(t: float) -> void:
	state = State.IDLE
	_idle_timer = t


func _resume_walk() -> void:
	state = State.WALK
	_node_id = Game.city.nearest(global_position)
	_prev_node = -1
	_pick_next_node()


# ---------------------------------------------------------------- Vue

func _check_sight(delta: float) -> void:
	_los_timer -= delta
	if _los_timer > 0.0:
		return
	_los_timer = 0.25
	_sees_player = false
	var p: Node3D = Game.player
	if p.dead:
		return
	var to := p.global_position - global_position
	var dist := to.length()
	var view := 14.0 if Game.is_night() else 26.0
	if dist > view:
		return
	var flat := Vector3(to.x, 0.0, to.z).normalized()
	if dist > 5.0 and get_forward().dot(flat) < 0.2:
		return
	if Game.has_line_of_sight(global_position + Vector3.UP * 1.6, p.global_position + Vector3.UP * 1.2):
		_sees_player = true


# ---------------------------------------------------------------- Déplacement

func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() < 0.01:
		return
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), clampf(rate * delta, 0.0, 1.0))


func _move_dir(dir: Vector3, speed: float, delta: float) -> void:
	var s := speed * (0.5 if global_position.y < -0.3 else 1.0)
	velocity.x = dir.x * s
	velocity.z = dir.z * s
	_face(dir, delta, 8.0)


func _follow_path(delta: float, speed: float) -> bool:
	if _path_i >= _path.size():
		return true
	var to := _path[_path_i] - global_position
	to.y = 0.0
	if to.length() < 1.1:
		_path_i += 1
		return _path_i >= _path.size()
	_move_dir(to.normalized(), speed, delta)
	return false


func _jitter(p: Vector3, elevated: bool) -> Vector3:
	if elevated:
		return p
	return p + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))


func _pick_next_node() -> void:
	var city: CityGraph = Game.city
	if _node_id < 0:
		return
	var options: Array[int] = []
	for n in city.neighbors(_node_id):
		if n == _prev_node:
			continue
		if not is_guard and city.is_elevated(n):
			continue
		options.append(n)
	if options.is_empty():
		for n in city.neighbors(_node_id):
			if is_guard or not city.is_elevated(n):
				options.append(n)
	if options.is_empty():
		_path = PackedVector3Array()
		_path_i = 0
		return
	var next: int = options[randi() % options.size()]
	_prev_node = _node_id
	_node_id = next
	_path = PackedVector3Array([_jitter(city.position_of(next), city.is_elevated(next))])
	_path_i = 0


func _pick_flee_node() -> void:
	var city: CityGraph = Game.city
	_node_id = city.nearest(global_position)
	var best := -1
	var best_score := -INF
	for n in city.neighbors(_node_id):
		if city.is_elevated(n) and not is_guard:
			continue
		var score := city.position_of(n).distance_to(_flee_from) + randf() * 6.0
		if score > best_score:
			best_score = score
			best = n
	if best < 0:
		return
	_prev_node = _node_id
	_node_id = best
	_path = PackedVector3Array([_jitter(city.position_of(best), city.is_elevated(best))])
	_path_i = 0
