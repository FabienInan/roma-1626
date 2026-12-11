class_name Horse
extends Node3D
## Cheval construit avec des primitives. Quand il est monté, il suit son cavalier.

var rider: Node = null

var _legs: Array[Node3D] = []
var _phase: float = 0.0
var _coat: Color = Color("7a4a2a")


func _ready() -> void:
	add_to_group("horse")
	var coats := [Color("7a4a2a"), Color("3a2a22"), Color("c9c2b4"), Color("9a6a3a")]
	_coat = coats[randi() % coats.size()]
	_build()
	rotation.y = randf() * TAU


func _mi(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = CharacterModel.mat_for(color)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _build() -> void:
	_mi(self, _box(Vector3(0.6, 0.7, 1.6)), _coat, Vector3(0, 1.15, 0))                       # corps
	_mi(self, _box(Vector3(0.26, 0.75, 0.32)), _coat, Vector3(0, 1.6, -0.85), Vector3(-0.6, 0, 0))   # cou
	_mi(self, _box(Vector3(0.22, 0.25, 0.55)), _coat, Vector3(0, 1.95, -1.2), Vector3(0.3, 0, 0))    # tête
	_mi(self, _box(Vector3(0.08, 0.5, 0.18)), _coat.darkened(0.45), Vector3(0, 1.75, -0.95), Vector3(-0.6, 0, 0))  # crinière
	_mi(self, _box(Vector3(0.1, 0.7, 0.12)), _coat.darkened(0.45), Vector3(0, 1.2, 0.95), Vector3(0.35, 0, 0))     # queue
	_mi(self, _box(Vector3(0.52, 0.08, 0.5)), Color("7d1f24"), Vector3(0, 1.54, 0.05))       # selle
	for sx in [-0.2, 0.2]:
		for sz in [-0.6, 0.6]:
			var pivot := Node3D.new()
			pivot.position = Vector3(sx, 0.85, sz)
			add_child(pivot)
			_mi(pivot, _box(Vector3(0.13, 0.85, 0.13)), _coat.darkened(0.15), Vector3(0, -0.425, 0))
			_legs.append(pivot)


func _process(delta: float) -> void:
	var speed := 0.0
	if rider != null:
		global_position = rider.global_position
		rotation.y = rider.model.rotation.y
		speed = Vector2(rider.velocity.x, rider.velocity.z).length()
	if speed > 0.3:
		_phase += delta * (5.0 + speed * 0.8)
		var amp := clampf(speed / 10.0, 0.0, 1.0) * 0.7
		for i in range(_legs.size()):
			# pattes diagonales synchronisées
			var sign_i := 1.0 if (i == 0 or i == 3) else -1.0
			_legs[i].rotation.x = sin(_phase) * amp * sign_i
	else:
		for leg in _legs:
			leg.rotation.x = lerpf(leg.rotation.x, 0.0, 8.0 * delta)
