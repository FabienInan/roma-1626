class_name BasilicaFigure
extends AnimatableBody3D
## Figurant de l'intérieur de Saint-Pierre : immobile dans une pose (à genoux, assis, debout) ou qui va et vient sur un
## parcours en boucle, avec des pauses. Le modèle est un personnage AssetFurnace (AvatarModel) s'il existe pour ce rôle,
## sinon un CharacterModel costumé. L'avant du modèle est −Z, comme dans le reste du jeu.

var model: Node3D
var route: PackedVector3Array = PackedVector3Array()
var speed := 1.1
var pause_min := 1.5
var pause_max := 6.0
var _i := 0
var _wait := 0.0


## `shape` : "stand", "kneel", "floor" ou "" (aucune collision : le meuble sur lequel il est assis en a déjà une).
func setup(m: Node3D, facing: Vector3, shape: String) -> void:
	model = m
	add_child(model)
	model.rotation.y = atan2(-facing.x, -facing.z)
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	if shape == "":
		return
	var cs := CollisionShape3D.new()
	if shape == "stand":
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
	else:
		var b := BoxShape3D.new()
		b.size = Vector3(0.55, 1.15 if shape == "kneel" else 0.8, 0.9)
		cs.shape = b
		cs.position = Vector3(0, b.size.y * 0.5, 0)
		cs.rotation.y = model.rotation.y
	add_child(cs)


func _ready() -> void:
	set_physics_process(route.size() >= 2)
	_wait = randf_range(0.0, pause_max)
	if route.size() >= 2:
		_i = randi() % route.size()
	_set_layers.call_deferred(self)


## Couche 2 en plus de la 1 : les lumières d'appoint de l'intérieur n'éclairent que la couche 2.
func _set_layers(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = 3
		_set_layers(c)


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		model.update_anim(delta, 0.0)
		return
	var to := route[_i] - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.2:
		_i = (_i + 1) % route.size()
		_wait = randf_range(pause_min, pause_max)
		model.update_anim(delta, 0.0)
		return
	var step := minf(d, speed * delta)
	global_position += to / d * step
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-to.x, -to.z), clampf(5.0 * delta, 0.0, 1.0))
	model.update_anim(delta, speed)
