extends Node3D
## Base commune des personnages générés par le pipeline.
##
## Les mouvements viennent d'AssetFurnace, un fichier par mouvement. Le script d'assemblage les réunit
## dans une AnimationLibrary (`moves_library`) où chaque clip porte le nom choisi dans la config :
## idle, walk, run… On joue ensuite par mot-clé, sans connaître les noms internes des fichiers.

@export var default_animation: String = "idle"
## Les clips dont le nom contient un de ces mots tournent en boucle.
@export var loop_keywords: PackedStringArray = ["idle", "walk", "run", "jog", "sneak", "loop"]
## Fabriquée par build_character_scene.gd ; ajoutée au lecteur d'animations sous le nom "moves".
@export var moves_library: AnimationLibrary

var anim_player: AnimationPlayer


func _ready() -> void:
	anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null:
		push_warning("%s : aucun AnimationPlayer trouvé (modèle statique ?)" % name)
		return
	if moves_library != null and not anim_player.has_animation_library("moves"):
		anim_player.add_animation_library("moves", moves_library)
	_configure_loops()
	play_by_hint(default_animation)


func _configure_loops() -> void:
	for clip_name in anim_player.get_animation_list():
		var low := String(clip_name).to_lower()
		for kw in loop_keywords:
			if low.contains(kw):
				anim_player.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
				break


## Joue le premier clip dont le nom contient `hint` (ex. "walk"), en préférant la bibliothèque
## "moves". Renvoie le nom joué, ou "" si rien ne correspond.
func play_by_hint(hint: String, blend: float = 0.2) -> String:
	if anim_player == null:
		return ""
	var h := hint.to_lower()
	var names := anim_player.get_animation_list()
	for pass_index in 2:
		for clip_name in names:
			var s := String(clip_name)
			if pass_index == 0 and not s.begins_with("moves/"):
				continue
			if s.to_lower().contains(h):
				anim_player.play(clip_name, blend)
				return s
	return ""
