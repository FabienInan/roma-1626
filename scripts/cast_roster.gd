class_name CastRoster
extends RefCounted
## Personnages riggés et animés disponibles pour les figurants (AssetFurnace → res://characters/<id>/<id>.tscn).
## Un rôle (prete, canonico, pellegrino…) prend le personnage du même nom s'il existe, sinon le jeu retombe sur un
## figurant construit avec des primitives (CharacterModel). Ajouter un personnage du bon nom suffit donc à remplacer
## les figurants correspondants, sans toucher au code.

static var _live: Dictionary = {}


## Chemin de la scène du personnage `id`, ou "" s'il n'a pas été fabriqué.
static func scene(id: String) -> String:
	var p := "res://characters/%s/%s.tscn" % [id, id]
	return p if ResourceLoader.exists(p) else ""


## Réserve une place pour le personnage `id` (au plus `cap` à la fois dans la ville, tirage avec la probabilité
## `chance`). Rendre la place avec `release` quand le figurant disparaît.
static func take(id: String, cap: int, chance: float) -> bool:
	if scene(id) == "" or randf() > chance or int(_live.get(id, 0)) >= cap:
		return false
	_live[id] = int(_live.get(id, 0)) + 1
	return true


static func release(id: String) -> void:
	_live[id] = maxi(0, int(_live.get(id, 0)) - 1)


## Modèle animé du personnage `id` (même interface que CharacterModel : update_anim, set_seated…).
static func avatar(id: String) -> AvatarModel:
	var m := AvatarModel.new()
	m.scene_path = scene(id)
	return m
