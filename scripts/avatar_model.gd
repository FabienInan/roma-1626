class_name AvatarModel
extends Node3D
## Personnage principal à partir d'un modèle riggé et animé (AssetFurnace → res://characters/<id>/<id>.tscn).
## Même interface que CharacterModel (update_anim, play_attack, set_seated, fall_over, stand_up), pour que le
## joueur n'ait pas à changer. La racine regarde vers −Z comme le reste du jeu (la scène du personnage tourne déjà
## le modèle glTF de 180°).
##
## Quatre mouvements sur place : attente (7 s, en boucle), marche (cycle de 1 s, environ 1,84 m/s à cadence normale),
## course (cycle de 1,17 s ;
## avec la phase de suspension, sa vitesse naturelle est estimée à 4,4 m/s : la foulée ne se mesure pas aux pieds seuls).
##  - course au-dessus de 3,4 m/s (retour à la marche sous 2,8), sprint au-dessus de 6,8 m/s (retour sous 6,2),
##    écarts contre les bascules, fondu de 0,25 s ;
##    vitesse lissée, cadence proportionnelle à la vitesse ;
##  - à l'arrêt : fondu de 0,4 s vers l'attente (respiration, transfert de poids) ; sans fichier d'attente, repli sur la
##    pose « pieds joints » de la marche (t = 0,15 ou 0,65) ;
##  - à cheval : l'attente (le fichier ne contient pas de pose assise) ;
##  - l'attaque est faite par code : élan du buste et bras droit lancé vers l'avant.

const NATURAL_SPEED := 1.84
const RUN_NATURAL_SPEED := 4.4
const SPRINT_NATURAL_SPEED := 9.2   # cycle de 0,63 s, foulée un peu plus ample que la course
const SPRINT_ON := 6.8
const SPRINT_OFF := 6.2
const RUN_ON := 3.4      # passe à la course au-dessus
const RUN_OFF := 2.8     # revient à la marche en dessous (écart : pas de bascule continuelle)
const SPEED_SMOOTH := 8.0
const REST_TIMES := [0.15, 0.65]
const RIGHT_UPPER_ARM := "bone_26"
const RIGHT_FOREARM := "bone_27"

var scene_path := "res://characters/religieuse/religieuse.tscn"
var body: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var _clip := ""
var _speed := 0.0
var _running := false
var _run_clip := ""
var _sprint_clip := ""
var _sprinting := false
var _walk_clip := ""
var _idle_clip := ""
var _seated := false
var _fallen := false
var _stopping := false
var _attack_t := -1.0
var _arm_bone := -1
var _forearm_bone := -1


func _ready() -> void:
	body = (load(scene_path) as PackedScene).instantiate()
	add_child(body)
	skeleton = body.find_child("Skeleton3D", true, false) as Skeleton3D
	anim = body.get("anim_player") as AnimationPlayer
	if anim == null:
		anim = body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		for n in anim.get_animation_list():
			var low := String(n).to_lower()
			if low.begins_with("moves/") and low.contains("sprint"):
				_sprint_clip = String(n)
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR   # « sprint » n'est pas un mot-clé de boucle
			elif low.begins_with("moves/") and low.contains("run"):
				_run_clip = String(n)
			elif low.begins_with("moves/") and low.contains("walk"):
				_walk_clip = String(n)
			elif low.begins_with("moves/") and low.contains("idle"):
				_idle_clip = String(n)
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	if body.has_method("play_by_hint"):
		_clip = body.play_by_hint("walk", 0.0)
		_walk_clip = _clip if _walk_clip == "" else _walk_clip
	if anim != null:
		if _idle_clip != "":
			anim.play(_idle_clip, 0.0)
			anim.speed_scale = 1.0
		elif _clip != "":
			anim.seek(REST_TIMES[1], true)
			anim.speed_scale = 0.0
	if skeleton != null:
		_arm_bone = skeleton.find_bone(RIGHT_UPPER_ARM)
		_forearm_bone = skeleton.find_bone(RIGHT_FOREARM)
		skeleton.skeleton_updated.connect(_after_pose)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func update_anim(delta: float, speed: float) -> void:
	if anim == null or (_clip == "" and _idle_clip == ""):
		return
	if _fallen:
		anim.speed_scale = 0.0
		return
	if _seated:
		if _idle_clip != "":
			_switch(_idle_clip, 0.3)
			anim.speed_scale = 1.0
		else:
			anim.speed_scale = 0.0
		return
	# vitesse lissée : la cadence ne tremble plus avec les petites variations de vitesse
	_speed = lerpf(_speed, speed, clampf(SPEED_SMOOTH * delta, 0.0, 1.0))
	if speed <= 0.25 and _speed < 0.6:
		_speed = speed
	speed = _speed
	if _running and speed < RUN_OFF:
		_running = false
	elif not _running and speed > RUN_ON:
		_running = true
	if _sprinting and speed < SPRINT_OFF:
		_sprinting = false
	elif not _sprinting and speed > SPRINT_ON:
		_sprinting = true
	if speed > 0.25:
		_stopping = false
		if _sprint_clip != "" and _sprinting:
			_switch(_sprint_clip)
			anim.speed_scale = clampf(speed / SPRINT_NATURAL_SPEED, 0.75, 1.3)
		elif _run_clip != "" and _running:
			_switch(_run_clip)
			anim.speed_scale = clampf(speed / RUN_NATURAL_SPEED, 0.75, 1.9)
		else:
			_switch(_walk_clip)
			# cadence proportionnelle à la vitesse ; au-delà, les pieds glissent un peu plutôt que de pédaler
			anim.speed_scale = clampf(speed / NATURAL_SPEED, 0.6, 2.4)
	elif _idle_clip != "":
		# à l'arrêt : fondu vers l'attente
		_switch(_idle_clip, 0.4)
		anim.speed_scale = 1.0
	else:
		# sans attente : revenir à la marche, finir le pas en cours puis se figer pieds joints
		if anim.speed_scale > 0.0:
			_switch(_walk_clip)
			_stopping = true
			anim.speed_scale = maxf(anim.speed_scale, 1.0)
			var t := fposmod(anim.current_animation_position, 1.0)
			for rt in REST_TIMES:
				if absf(t - float(rt)) < 0.035:
					anim.seek(float(rt), true)
					anim.speed_scale = 0.0
					_stopping = false
	if _attack_t >= 0.0:
		_attack_t += delta
		var k := sin(clampf(_attack_t / 0.35, 0.0, 1.0) * PI)
		rotation.x = -0.18 * k
		if _attack_t > 0.35:
			_attack_t = -1.0
			rotation.x = 0.0


## Appelé après chaque mise à jour du squelette : le bras droit se lève pendant l'attaque.
func _after_pose() -> void:
	if _attack_t < 0.0 or _arm_bone < 0:
		return
	var k := sin(clampf(_attack_t / 0.35, 0.0, 1.0) * PI)
	var q := skeleton.get_bone_pose_rotation(_arm_bone)
	skeleton.set_bone_pose_rotation(_arm_bone, q * Quaternion(Vector3.RIGHT, -1.4 * k))
	if _forearm_bone >= 0:
		var q2 := skeleton.get_bone_pose_rotation(_forearm_bone)
		skeleton.set_bone_pose_rotation(_forearm_bone, q2 * Quaternion(Vector3.RIGHT, -0.5 * k))


func play_attack() -> void:
	_attack_t = 0.0


func set_seated(value: bool) -> void:
	_seated = value
	position.y = 0.62 if value else 0.0
	if anim != null and _idle_clip != "":
		anim.play(_idle_clip, 0.3)
		anim.speed_scale = 1.0
	elif anim != null and _walk_clip != "":
		anim.play(_walk_clip, 0.0)
		anim.seek(REST_TIMES[1], true)
		anim.speed_scale = 0.0


func fall_over() -> void:
	_fallen = true
	var tw := create_tween()
	tw.tween_property(self, "rotation:x", -PI * 0.5, 0.35)
	tw.parallel().tween_property(self, "position:y", 0.15, 0.35)


func stand_up() -> void:
	_fallen = false
	if anim != null and _idle_clip != "":
		anim.speed_scale = 1.0
	rotation.x = 0.0
	position.y = 0.62 if _seated else 0.0


## Change de mouvement en fondu (0,25 s par défaut), sans relancer celui qui joue déjà.
func _switch(clip: String, fade: float = 0.25) -> void:
	if clip == "" or anim.current_animation == clip:
		return
	anim.play(clip, fade)
