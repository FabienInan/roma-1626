class_name Statues
extends RefCounted
## Statues sculptées hors du jeu (tools : ../sculpt/sculpt.py) : champ de distance → maillage → deux niveaux de détail.
## Fichiers : res://assets/statues/<nom>_hd.obj (120 000 triangles) et <nom>_ld.obj (9 000 triangles).
## Repère des maillages : pieds à y = 0, sommet de la tête vers y = 1,95, la figure regarde +Z.

const HEAD_TOP := 1.95
static var _cache: Dictionary = {}


static func mesh(name: String, lod: String) -> Mesh:
	var key := name + "_" + lod
	if not _cache.has(key):
		_cache[key] = load("res://assets/statues/%s.obj" % key)
	return _cache[key]


## Transformation d'une statue : pieds en `foot`, regard vers `facing`, hauteur de la figure (sommet de la tête) `height`.
static func xform(foot: Vector3, facing: Vector3, height: float, turn: float = 0.0) -> Transform3D:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis.looking_at(-f, Vector3.UP).rotated(Vector3.UP, turn)
	return Transform3D(b.scaled(Vector3.ONE * (height / HEAD_TOP)), foot)


## Ajoute des statues (même modèle) : détaillées jusqu'à `near`, version légère au-delà.
static func add(parent: Node3D, name: String, xforms: Array, mat: Material, near: float = 90.0) -> void:
	for lod in [["hd", 0.0, near], ["ld", near, 0.0]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(name, String(lod[0]))
		mm.instance_count = xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		if float(lod[1]) > 0.0:
			mmi.visibility_range_begin = float(lod[1])
			mmi.visibility_range_begin_margin = 6.0
		if float(lod[2]) > 0.0:
			mmi.visibility_range_end = float(lod[2])
			mmi.visibility_range_end_margin = 6.0
		parent.add_child(mmi)
