class_name Fountain
extends Node3D
## Fontaine animée (particules GPU) : jet central, arcs, cascade de vasque, éclaboussures.
## Le noeud est placé au centre du bassin, à hauteur de la surface de l'eau.

enum Kind { TIERED, CANTHARUS }

var kind: Kind = Kind.TIERED
var _drop_mat: StandardMaterial3D
var _mist_mat: StandardMaterial3D
var _drop_ramp: GradientTexture1D
var _mist_ramp: GradientTexture1D
var _scale_curve: CurveTexture


func _ready() -> void:
	_make_resources()
	match kind:
		Kind.TIERED:
			_build_tiered()
		Kind.CANTHARUS:
			_build_cantharus()


func _process(_delta: float) -> void:
	# Les gouttes ne sont pas éclairées : on les assombrit la nuit
	var day := clampf(sin((Game.hour - 6.0) / 12.0 * PI), 0.0, 1.0)
	var b := 0.2 + 0.8 * day
	_drop_mat.albedo_color = Color(b, b, minf(1.0, b * 1.05), 1.0)
	_mist_mat.albedo_color = Color(b, b, minf(1.0, b * 1.05), 1.0)


# ---------------------------------------------------------------- ressources

func _make_resources() -> void:
	var dot := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	dot.gradient = g
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 64
	dot.height = 64

	_drop_mat = _particle_mat(dot)
	_mist_mat = _particle_mat(dot)

	_drop_ramp = _ramp(0.8)
	_mist_ramp = _ramp(0.32)

	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.6))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1.0, 0.55))
	_scale_curve = CurveTexture.new()
	_scale_curve.curve = curve


func _particle_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.particles_anim_loop = false
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.disable_receive_shadows = true
	return m


func _ramp(peak_alpha: float) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.8, 1.0])
	g.colors = PackedColorArray([
		Color(0.82, 0.93, 1.0, 0.0), Color(0.86, 0.95, 1.0, peak_alpha),
		Color(0.86, 0.95, 1.0, peak_alpha * 0.8), Color(0.86, 0.95, 1.0, 0.0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


# ---------------------------------------------------------------- émetteurs

func _pm(dir: Vector3, spread: float, v_min: float, v_max: float, s_min: float, s_max: float,
		ramp: GradientTexture1D) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.direction = dir
	m.spread = spread
	m.initial_velocity_min = v_min
	m.initial_velocity_max = v_max
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.scale_min = s_min
	m.scale_max = s_max
	m.scale_curve = _scale_curve
	m.color_ramp = ramp
	m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	return m


func _ring(m: ParticleProcessMaterial, radius: float, inner: float) -> void:
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = radius
	m.emission_ring_inner_radius = inner
	m.emission_ring_height = 0.02


func _emit(pos: Vector3, amount: int, life: float, m: ParticleProcessMaterial, size: float, mist: bool = false) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.explosiveness = 0.0
	p.randomness = 0.3
	p.visibility_aabb = AABB(Vector3(-5.0, -2.0, -5.0), Vector3(10.0, 10.0, 10.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 110.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _mist_mat if mist else _drop_mat
	p.draw_pass_1 = q
	add_child(p)


func _collider(center: Vector3, size: Vector3) -> void:
	var c := GPUParticlesCollisionBox3D.new()
	c.position = center
	c.size = size
	add_child(c)


# ---------------------------------------------------------------- fontaine de la place

func _build_tiered() -> void:
	# Repères (relatifs à la surface du bassin) : vasque haute à y=2.08, sommet du fleuron à y=2.74
	_collider(Vector3(0, 0.0, 0), Vector3(6.4, 0.1, 6.4))       # surface du bassin
	_collider(Vector3(0, 1.98, 0), Vector3(3.6, 0.1, 3.6))      # vasque haute

	# Jet central : monte haut puis retombe dans la vasque
	_emit(Vector3(0, 2.74, 0), 520, 1.7,
		_pm(Vector3.UP, 7.0, 6.2, 7.2, 0.9, 1.4, _drop_ramp), 0.14)

	# Débordement de la vasque : rideau d'eau qui tombe dans le bassin
	var curtain := _pm(Vector3.DOWN, 12.0, 0.2, 0.5, 0.8, 1.3, _drop_ramp)
	_ring(curtain, 1.4, 1.3)
	curtain.radial_velocity_min = 0.5
	curtain.radial_velocity_max = 0.9
	_emit(Vector3(0, 2.14, 0), 300, 0.95, curtain, 0.12)

	# Huit jets en arc depuis le bord du bassin, retombant vers la colonne
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var dir := (-out * 0.75 + Vector3.UP).normalized()
		_emit(out * 2.45 + Vector3(0, 0.12, 0), 120, 1.1,
			_pm(dir, 2.5, 3.9, 4.2, 0.8, 1.2, _drop_ramp), 0.1)

	# Brume et éclaboussures aux points de chute
	var splash_outer := _pm(Vector3.UP, 40.0, 0.5, 1.4, 0.9, 1.6, _mist_ramp)
	_ring(splash_outer, 1.95, 1.7)
	_emit(Vector3(0, 0.04, 0), 140, 0.55, splash_outer, 0.2, true)
	var splash_inner := _pm(Vector3.UP, 45.0, 0.5, 1.2, 0.9, 1.5, _mist_ramp)
	_ring(splash_inner, 0.95, 0.7)
	_emit(Vector3(0, 0.04, 0), 100, 0.5, splash_inner, 0.18, true)
	var splash_dish := _pm(Vector3.UP, 50.0, 0.4, 1.0, 0.9, 1.5, _mist_ramp)
	splash_dish.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	splash_dish.emission_sphere_radius = 0.55
	_emit(Vector3(0, 2.1, 0), 90, 0.5, splash_dish, 0.18, true)


# ---------------------------------------------------------------- cantharus de l'atrium

func _build_cantharus() -> void:
	# Surface du bassin ; la vasque du fleuron est à y=1.63 au-dessus
	_collider(Vector3(0, 0.0, 0), Vector3(5.0, 0.1, 5.0))

	# Jet central
	_emit(Vector3(0, 1.66, 0), 460, 1.5,
		_pm(Vector3.UP, 6.0, 5.0, 5.8, 0.9, 1.3, _drop_ramp), 0.13)

	# Couronne d'arcs autour du fleuron
	var crown := _pm(Vector3.UP, 4.0, 2.4, 2.9, 0.8, 1.2, _drop_ramp)
	_ring(crown, 0.45, 0.4)
	crown.radial_velocity_min = 1.3
	crown.radial_velocity_max = 1.7
	_emit(Vector3(0, 1.62, 0), 280, 1.0, crown, 0.11)

	# Brume au point de chute
	var splash := _pm(Vector3.UP, 40.0, 0.5, 1.3, 0.9, 1.5, _mist_ramp)
	_ring(splash, 1.65, 1.35)
	_emit(Vector3(0, 0.04, 0), 130, 0.55, splash, 0.2, true)
	var splash_c := _pm(Vector3.UP, 45.0, 0.5, 1.2, 0.9, 1.5, _mist_ramp)
	splash_c.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	splash_c.emission_sphere_radius = 0.5
	_emit(Vector3(0, 0.04, 0), 80, 0.5, splash_c, 0.18, true)
