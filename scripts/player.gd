class_name Player
extends CharacterBody3D
## Le joueur : déplacement à la 3e personne, combat à l'épée, cheval, pickpocket.
##
## Commandes (par position physique des touches : ZQSD sur AZERTY) :
##   WASD déplacement (marche) | Maj courir/galoper | Ctrl sprint | Espace saut | Clic gauche coup d'épée
##   E interagir (cheval, contact de mission, faire les poches) | Échap libère la souris

const GRAVITY := 22.0
const WALK_SPEED := 1.9     # marche par défaut (cadence naturelle de l'animation de marche)
const RUN_SPEED := 5.6      # jog en maintenant Maj (animation de course)
const SPRINT_SPEED := 7.8   # sprint en maintenant Ctrl (animation de sprint) ; les gardes courent à 5,0
const JUMP_VELOCITY := 7.0
const MOUNT_SPEED := 10.0
const GALLOP_SPEED := 15.0
const MAX_HEALTH := 100.0
const SWORD_DAMAGE := 28.0
const SWORD_RANGE := 2.6

var health: float = MAX_HEALTH
var dead: bool = false
var mouse_sensitivity: float = 0.003
var model: AvatarModel
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var mounted: Horse = null

var _attack_cd: float = 0.0
var _attack_queued: bool = false
var _since_damage: float = 99.0
var _interact_kind: String = ""
var _interact_target: Node = null
var _interact_queued: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.5
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.875
	add_child(cs)

	# Personnage principal : la religieuse (modèle riggé et animé, scène res://characters/religieuse/)
	model = AvatarModel.new()
	add_child(model)
	model.rotation.y = -PI * 0.5

	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.6
	camera_pivot.rotation = Vector3(-0.25, -PI * 0.5, 0.0)
	add_child(camera_pivot)
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 4.5
	spring_arm.collision_mask = 1
	spring_arm.margin = 0.2
	camera_pivot.add_child(spring_arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 500.0
	# plan proche à 15 cm (le bras de caméra garde 20 cm de marge avec les murs) : la précision de profondeur est environ triplée,
	# donc deux surfaces presque au même niveau ne se disputent plus les pixels au loin
	camera.near = 0.15
	spring_arm.add_child(camera)
	camera.make_current()

	add_to_group("player")
	_setup_inputs()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.health_changed.emit(health, MAX_HEALTH)


func _setup_inputs() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "sprint_fast": KEY_CTRL,
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventKey.new()
			ev.physical_keycode = keys[action]
			InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.relative.x * mouse_sensitivity
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * mouse_sensitivity, -1.2, 0.35)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_attack_queued = true
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			spring_arm.spring_length = clampf(spring_arm.spring_length - 0.5, 2.5, 9.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			spring_arm.spring_length = clampf(spring_arm.spring_length + 0.5, 2.5, 9.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_E:
			_interact_queued = true
		elif event.keycode == KEY_F6 and mounted == null:
			_go_to_st_peters()


# ---------------------------------------------------------------- Physique

func _physics_process(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_since_damage += delta

	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	if _since_damage > 8.0 and health < MAX_HEALTH:
		_set_health(minf(MAX_HEALTH, health + 2.0 * delta))

	var was_on_floor := is_on_floor()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and mounted == null:
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw_basis := Basis(Vector3.UP, camera_pivot.global_rotation.y)
	var dir := yaw_basis * Vector3(input.x, 0.0, input.y)
	var has_input := dir.length() > 0.01
	var sprint := Input.is_action_pressed("sprint")
	var in_water := global_position.y < -0.3

	if mounted != null:
		var target_speed := GALLOP_SPEED if sprint else MOUNT_SPEED
		if in_water:
			target_speed *= 0.6
		var tv := dir.normalized() * target_speed if has_input else Vector3.ZERO
		var accel := clampf((3.0 if has_input else 4.0) * delta, 0.0, 1.0)
		velocity.x = lerpf(velocity.x, tv.x, accel)
		velocity.z = lerpf(velocity.z, tv.z, accel)
		var hv := Vector2(velocity.x, velocity.z)
		if hv.length() > 0.8:
			_face(Vector3(hv.x, 0.0, hv.y), delta, 5.0)
		_trample()
	else:
		var speed := RUN_SPEED if sprint else WALK_SPEED
		if Input.is_action_pressed("sprint_fast"):
			speed = SPRINT_SPEED
		if in_water:
			speed *= 0.5
		if _attack_cd > 0.3:
			speed *= 0.6
		if has_input:
			var nd := dir.normalized()
			velocity.x = nd.x * speed
			velocity.z = nd.z * speed
			_face(nd, delta, 12.0)
		else:
			velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 3.0 * delta * 10.0)
			velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED * 3.0 * delta * 10.0)

	var vy_before := velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor and vy_before < -14.0:
		take_damage((-vy_before - 14.0) * 3.0, null)

	model.update_anim(delta, 0.0 if mounted != null else Vector2(velocity.x, velocity.z).length())

	if _attack_queued:
		_attack_queued = false
		_attack()
	_update_interaction()
	if _interact_queued:
		_interact_queued = false
		_do_interact()


func _face(dir: Vector3, delta: float, rate: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), clampf(rate * delta, 0.0, 1.0))


# ---------------------------------------------------------------- Combat

func _attack() -> void:
	if _attack_cd > 0.0 or dead:
		return
	_attack_cd = 0.55
	model.play_attack()
	var fwd := -model.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var reach := SWORD_RANGE + (0.8 if mounted != null else 0.0)
	for n in get_tree().get_nodes_in_group("npc"):
		if n.dead:
			continue
		var to: Vector3 = n.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d > reach or absf(n.global_position.y - global_position.y) > 2.5:
			continue
		if d > 0.4 and fwd.dot(to / d) < 0.25:
			continue
		_hit_npc(n, SWORD_DAMAGE)


func _hit_npc(n: NPC, damage: float) -> void:
	var is_target := n.kind == NPC.Kind.TARGET
	var severity := 25.0 if n.is_guard else (8.0 if is_target else 20.0)
	n.take_damage(damage, self)
	if n.dead:
		severity += 15.0
		if n.money > 0 and not n.robbed:
			n.robbed = true
			Game.add_ducats(n.money)
			Game.notify("Tu fouilles le corps : +%d ducats" % n.money)
	Game.report_crime(n.global_position, severity, n, false)


func _trample() -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if hspeed < 6.0:
		return
	for n in get_tree().get_nodes_in_group("npc"):
		if n.dead or not n.can_be_trampled():
			continue
		var to: Vector3 = n.global_position - global_position
		to.y = 0.0
		if to.length() < 1.5:
			_hit_npc(n, 30.0)


func take_damage(amount: float, _from: Node) -> void:
	if dead:
		return
	_since_damage = 0.0
	_set_health(health - amount)
	if health <= 0.0:
		_die()


func _set_health(value: float) -> void:
	health = clampf(value, 0.0, MAX_HEALTH)
	Game.health_changed.emit(health, MAX_HEALTH)


func _die() -> void:
	dead = true
	if mounted != null:
		_dismount()
	model.fall_over()
	Game.player_died.emit()
	await get_tree().create_timer(3.0).timeout
	_respawn()


func _respawn() -> void:
	var fine := int(Game.ducats * 0.2)
	Game.add_ducats(-fine)
	Game.clear_heat()
	global_position = Game.respawn_point
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	model.stand_up()
	dead = false
	_set_health(MAX_HEALTH)
	Game.notify("Tu te réveilles devant le Castel Sant'Angelo. Amende : %d ducats." % fine)


# ---------------------------------------------------------------- Interactions

func _update_interaction() -> void:
	_interact_kind = ""
	_interact_target = null
	var prompt := ""
	if mounted != null:
		_interact_kind = "dismount"
		prompt = "[E] Descendre du cheval"
	else:
		var start: Dictionary = Game.missions.get_available_start() if Game.missions != null else {}
		if not start.is_empty() and _flat_dist(start["pos"]) < 3.5:
			_interact_kind = "mission"
			prompt = "[E] Parler : %s (%s)" % [start["contact"], start["title"]]
		else:
			var best := 3.0
			for h in get_tree().get_nodes_in_group("horse"):
				if h.rider != null:
					continue
				var d := _flat_dist(h.global_position)
				if d < best:
					best = d
					_interact_kind = "mount"
					_interact_target = h
					prompt = "[E] Monter à cheval"
			if _interact_kind == "":
				var best_npc := 1.9
				for n in get_tree().get_nodes_in_group("citizen"):
					if n.dead or n.robbed or n.state == NPC.State.FLEE or n.kind == NPC.Kind.TARGET:
						continue
					var d2 := _flat_dist(n.global_position)
					if d2 < best_npc:
						best_npc = d2
						_interact_kind = "pocket"
						_interact_target = n
						prompt = "[E] Faire les poches (%s)" % n.display_name
	Game.interact_prompt = prompt


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _do_interact() -> void:
	match _interact_kind:
		"mount":
			_mount(_interact_target)
		"dismount":
			_dismount()
		"mission":
			Game.missions.start_current()
		"pocket":
			_pickpocket(_interact_target)


func _mount(h: Horse) -> void:
	mounted = h
	h.rider = self
	model.set_seated(true)
	spring_arm.spring_length = 6.0
	camera_pivot.position.y = 2.2
	Game.notify("À cheval ! Maj pour galoper.")


func _dismount() -> void:
	if mounted == null:
		return
	var h := mounted
	mounted = null
	h.rider = null
	h.global_position = global_position
	h.rotation.y = model.rotation.y
	model.set_seated(false)
	global_position += model.global_transform.basis.x * 1.6
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	spring_arm.spring_length = 4.5
	camera_pivot.position.y = 1.6


func _pickpocket(n: NPC) -> void:
	var to_me := (global_position - n.global_position)
	to_me.y = 0.0
	var behind := n.get_forward().dot(to_me.normalized()) < -0.1
	var chance := 0.85 if behind else 0.35
	model.play_attack()
	if randf() < chance:
		var gain := n.take_purse()
		if gain > 0:
			Game.add_ducats(gain)
			Game.notify("Bourse subtilisée : +%d ducats" % gain)
		else:
			Game.notify("La bourse est vide.")
		Game.report_crime(n.global_position, 6.0, n, false)
	else:
		n.robbed = true
		n.panic(global_position)
		Game.notify("Repéré ! Il crie au voleur.")
		Game.report_crime(n.global_position, 14.0, n, true)


## F6 : se rendre sur le parvis de Saint-Pierre, face à la porte centrale (pour visiter l'intérieur sans traverser le Borgo).
func _go_to_st_peters() -> void:
	if Game.world == null:
		return
	var p: Vector3 = Game.world.point("st_peters_door")
	if p == Vector3.ZERO:
		return
	global_position = p
	velocity = Vector3.ZERO
	model.rotation.y = PI * 0.5
	camera_pivot.rotation.y = PI * 0.5
	reset_physics_interpolation()
	Game.notify("Parvis de Saint-Pierre : la porte de Filarete s'ouvre quand on approche.")
