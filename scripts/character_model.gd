class_name CharacterModel
extends Node3D
## Personnage humanoïde construit avec des primitives (aucun asset externe).
## Convention Godot : l'avant du personnage est -Z.

static var _mat_cache: Dictionary = {}

var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var sword_pivot: Node3D

var _phase: float = 0.0
var _swing: float = -1.0
var _seated: bool = false
var _fallen: bool = false
var _right_arm_base: float = 0.0
## Pose fixe (figurants) : "", "stand", "pray", "kneel", "kneel_pray", "bench", "floor". Vide : pose animée normale.
var pose: String = ""
var _robe_color: Color = Color.BLACK
var _has_robe := false
var _pose_parts: Node3D
var _legs_color: Color = Color.BLACK
## Hauteur du siège pour la pose "bench" (banc 0,47 m, stalle haute 0,75 m).
var seat_height := 0.47


static func mat_for(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _mat_cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		_mat_cache[key] = m
	return _mat_cache[key]


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat_for(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _limb(pivot_pos: Vector3, size: Vector3, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	add_child(pivot)
	_part(pivot, _box(size), color, Vector3(0, -size.y * 0.5, 0))
	return pivot


func build(tunic: Color, legs: Color, hat: Color, skin: Color = Color("e0b48a"),
		carries_sword: bool = false, hat_kind: String = "cap") -> void:
	_legs_color = legs
	# Torse et pans de la tunique
	_part(self, _box(Vector3(0.5, 0.65, 0.3)), tunic, Vector3(0, 1.12, 0))
	_part(self, _box(Vector3(0.54, 0.28, 0.34)), tunic.darkened(0.12), Vector3(0, 0.84, 0))
	# Tête + nez (indique l'avant)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.3
	var head := _part(self, head_mesh, skin, Vector3(0, 1.62, 0))
	_part(head, _box(Vector3(0.05, 0.06, 0.08)), skin.darkened(0.1), Vector3(0, -0.01, -0.15))
	# Membres
	left_leg = _limb(Vector3(-0.12, 0.8, 0), Vector3(0.16, 0.8, 0.18), legs)
	right_leg = _limb(Vector3(0.12, 0.8, 0), Vector3(0.16, 0.8, 0.18), legs)
	left_arm = _limb(Vector3(-0.32, 1.42, 0), Vector3(0.12, 0.6, 0.12), tunic.darkened(0.1))
	right_arm = _limb(Vector3(0.32, 1.42, 0), Vector3(0.12, 0.6, 0.12), tunic.darkened(0.1))
	# Chapeau
	match hat_kind:
		"cap":
			var c := CylinderMesh.new()
			c.top_radius = 0.2
			c.bottom_radius = 0.17
			c.height = 0.1
			_part(self, c, hat, Vector3(0.02, 1.78, 0))
		"helmet":
			var c := CylinderMesh.new()
			c.top_radius = 0.1
			c.bottom_radius = 0.19
			c.height = 0.2
			_part(self, c, hat, Vector3(0, 1.8, 0))
			_part(self, _box(Vector3(0.03, 0.1, 0.34)), hat.darkened(0.15), Vector3(0, 1.93, 0))
		"hood":
			var c := CylinderMesh.new()
			c.top_radius = 0.02
			c.bottom_radius = 0.21
			c.height = 0.34
			_part(self, c, hat, Vector3(0, 1.82, 0.02))
	# Épée
	if carries_sword:
		_right_arm_base = 0.3
		sword_pivot = Node3D.new()
		sword_pivot.position = Vector3(0, -0.62, 0)
		sword_pivot.rotation.x = -PI * 0.5
		right_arm.add_child(sword_pivot)
		_part(sword_pivot, _box(Vector3(0.05, 0.85, 0.02)), Color("c8ccd4"), Vector3(0, 0.45, 0))
		_part(sword_pivot, _box(Vector3(0.28, 0.04, 0.05)), Color("8a6a2a"), Vector3(0, 0.02, 0))
		_part(sword_pivot, _box(Vector3(0.05, 0.16, 0.05)), Color("4a3320"), Vector3(0, -0.08, 0))


## Habits longs (soutane, robe de femme, aube) : les jambes disparaissent sous une jupe qui suit la pose.
func add_robe(color: Color) -> void:
	_has_robe = true
	_robe_color = color
	_apply_pose()


## Pièces de costume posées sur le torse : surplis (cotta), mozette, chasuble, pèlerine. `kind` : "cotta", "mozzetta",
## "chasuble", "pellegrina", "veil". `color2` : couleur secondaire (galon de la chasuble, coquille du pèlerin).
func add_garment(kind: String, color: Color, color2: Color = Color("c9a227")) -> void:
	match kind:
		"cotta":
			_part(self, _box(Vector3(0.58, 0.5, 0.38)), color, Vector3(0, 0.95, 0))
			_part(left_arm, _box(Vector3(0.2, 0.32, 0.2)), color, Vector3(0, -0.36, 0))
			_part(right_arm, _box(Vector3(0.2, 0.32, 0.2)), color, Vector3(0, -0.36, 0))
		"mozzetta":
			_part(self, _box(Vector3(0.6, 0.22, 0.36)), color, Vector3(0, 1.38, 0))
		"chasuble":
			_part(self, _box(Vector3(0.56, 0.92, 0.05)), color, Vector3(0, 1.0, -0.17))
			_part(self, _box(Vector3(0.56, 0.98, 0.05)), color, Vector3(0, 0.98, 0.17))
			_part(self, _box(Vector3(0.1, 0.9, 0.02)), color2, Vector3(0, 1.0, -0.2))
			_part(self, _box(Vector3(0.1, 0.96, 0.02)), color2, Vector3(0, 0.98, 0.2))
			_part(self, _box(Vector3(0.5, 0.08, 0.02)), color2, Vector3(0, 1.3, 0.2))
		"pellegrina":
			_part(self, _box(Vector3(0.66, 0.3, 0.42)), color, Vector3(0, 1.32, 0))
			_part(self, _box(Vector3(0.08, 0.07, 0.02)), color2, Vector3(-0.12, 1.36, -0.22))
		"veil":
			_part(self, _box(Vector3(0.36, 0.42, 0.36)), color, Vector3(0, 1.62, 0.02))
			_part(self, _box(Vector3(0.52, 0.3, 0.36)), color, Vector3(0, 1.36, 0.02))
		"biretta":
			_part(self, _box(Vector3(0.27, 0.13, 0.27)), color, Vector3(0, 1.79, 0))
			_part(self, _box(Vector3(0.05, 0.05, 0.05)), color, Vector3(0, 1.88, 0))
		"pilgrim_hat":
			var c := CylinderMesh.new()
			c.top_radius = 0.3
			c.bottom_radius = 0.32
			c.height = 0.04
			_part(self, c, color, Vector3(0, 1.75, 0))
			var c2 := CylinderMesh.new()
			c2.top_radius = 0.14
			c2.bottom_radius = 0.16
			c2.height = 0.12
			_part(self, c2, color, Vector3(0, 1.81, 0))
		"staff":
			_part(right_arm, _box(Vector3(0.04, 1.75, 0.04)), color, Vector3(0, -0.45, -0.06))


## Pose fixe d'un figurant (voir `pose`). Le corps est décalé verticalement pour que les genoux, le siège ou le
## bassin touchent le sol.
func set_pose(p: String) -> void:
	pose = p
	_apply_pose()


func _apply_pose() -> void:
	if left_leg == null:
		return
	if _pose_parts != null:
		_pose_parts.queue_free()
	_pose_parts = Node3D.new()
	add_child(_pose_parts)
	var kneel := pose.begins_with("kneel")
	var pray := pose == "pray" or pose == "kneel_pray"
	position.y = 0.0
	var leg_rot := 0.0
	match pose:
		"kneel", "kneel_pray":
			position.y = -0.4
		"bench":
			position.y = seat_height - 0.8
			leg_rot = 1.45
		"floor":
			position.y = -0.62
			leg_rot = 1.5
	left_leg.rotation.x = leg_rot
	right_leg.rotation.x = leg_rot
	if pray:
		left_arm.rotation = Vector3(0.95, 0.0, 0.42)
		right_arm.rotation = Vector3(0.95, 0.0, -0.42)
	elif pose == "bench" or pose == "floor":
		left_arm.rotation = Vector3(0.55, 0.0, 0.12)
		right_arm.rotation = Vector3(0.55, 0.0, -0.12)
	elif pose != "":
		left_arm.rotation = Vector3(0.05, 0.0, 0.03)
		right_arm.rotation = Vector3(0.05 + _right_arm_base, 0.0, -0.03)
	if kneel:
		# jambes repliées sous le corps : cuisses verticales, tibias posés au sol derrière les genoux
		for sx in [-0.12, 0.12]:
			_part(_pose_parts, _box(Vector3(0.16, 0.13, 0.46)), _robe_color if _has_robe else _legs_color,
				Vector3(sx, 0.465, 0.2))
	left_leg.visible = not _has_robe or pose == "bench" or pose == "floor"
	right_leg.visible = left_leg.visible
	if not _has_robe:
		return
	match pose:
		"kneel", "kneel_pray":
			_part(_pose_parts, _box(Vector3(0.52, 0.46, 0.36)), _robe_color, Vector3(0, 0.63, 0))
			_part(_pose_parts, _box(Vector3(0.54, 0.14, 0.62)), _robe_color, Vector3(0, 0.47, 0.18))
		"bench":
			# robe sur les cuisses puis tombant jusqu'au sol devant le banc
			_part(_pose_parts, _box(Vector3(0.52, 0.2, 0.58)), _robe_color, Vector3(0, 0.8, -0.24))
			_part(_pose_parts, _box(Vector3(0.54, 0.62, 0.16)), _robe_color, Vector3(0, 0.6, -0.55))
			left_leg.visible = false
			right_leg.visible = false
		"floor":
			_part(_pose_parts, _box(Vector3(0.6, 0.18, 0.95)), _robe_color, Vector3(0, 0.72, -0.3))
			left_leg.visible = false
			right_leg.visible = false
		_:
			_part(_pose_parts, _box(Vector3(0.5, 0.82, 0.34)), _robe_color, Vector3(0, 0.45, 0))
			_part(_pose_parts, _box(Vector3(0.56, 0.1, 0.4)), _robe_color.darkened(0.1), Vector3(0, 0.06, 0))


func play_attack() -> void:
	_swing = 0.0


func set_seated(value: bool) -> void:
	_seated = value
	position.y = 0.72 if value else 0.0


func fall_over() -> void:
	_fallen = true
	var tw := create_tween()
	tw.tween_property(self, "rotation:x", -PI * 0.5, 0.35)
	tw.parallel().tween_property(self, "position:y", 0.12, 0.35)


func stand_up() -> void:
	_fallen = false
	rotation.x = 0.0
	position.y = 0.72 if _seated else 0.0


func update_anim(delta: float, speed: float) -> void:
	if _fallen or left_leg == null:
		return
	if pose != "" and speed < 0.05:
		return
	if pose != "" and _has_robe and _pose_parts != null and pose != "stand":
		return
	if _seated:
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 1.3, 10.0 * delta)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 1.3, 10.0 * delta)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.6, 10.0 * delta)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.6 + _right_arm_base, 10.0 * delta)
	else:
		var amp := clampf(speed / 5.0, 0.0, 1.3)
		_phase += delta * (4.0 + speed * 1.4)
		var s := sin(_phase)
		var leg_amp := 0.9 * amp
		left_leg.rotation.x = s * leg_amp
		right_leg.rotation.x = -s * leg_amp
		left_arm.rotation.x = -s * leg_amp * 0.8
		right_arm.rotation.x = s * leg_amp * 0.8 + _right_arm_base
	if _swing >= 0.0:
		_swing += delta
		var t := _swing / 0.38
		if t >= 1.0:
			_swing = -1.0
		else:
			right_arm.rotation.x = lerpf(-2.2, 1.0, t * t * (3.0 - 2.0 * t))
