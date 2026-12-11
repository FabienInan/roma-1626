class_name BasilicaDoor
extends Node3D
## Porte à deux vantaux qui s'ouvre d'elle-même quand le joueur approche et se referme quand il s'éloigne
## (porte de bronze de Filarete, 1433-1445, remontée au portail central de la nouvelle basilique en 1619).
## Repère local : x le long de la baie, y vers le haut, z = sens d'ouverture des vantaux. Origine : milieu du seuil.

var hinges: Array[Node3D] = []
var amount := 0.0
var radius := 7.5
var max_angle := deg_to_rad(95.0)
var speed := 0.55
var _player: Node3D


## Construit les deux vantaux (largeur totale `width`, hauteur `height`, épaisseur `thick`).
## `panel_mat` : reliefs des panneaux (six grands registres de Filarete, frises), `layers` : couches de rendu.
func setup(width: float, height: float, thick: float, mat: Material, panel_mat: Material, layers: int = 1) -> void:
	var half := width * 0.5
	for side in [-1.0, 1.0]:
		var s := float(side)
		# le vantail tourne lui-même autour de sa charnière : un corps animé doit être déplacé directement
		# (s'il suit un parent qui tourne, sa collision reste en place)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = true
		body.position = Vector3(s * half, 0, 0)
		add_child(body)
		hinges.append(body)
		# vantail : de la charnière vers le milieu de la baie
		var cx := -s * half * 0.5
		var k := ArchKit.new()
		k.box(mat, Vector3(cx, height * 0.5, 0), Vector3(half - 0.02, height, thick))
		# cadre et panneaux en relief, sur les deux faces
		for face in [-1.0, 1.0]:
			var fz := float(face) * (thick * 0.5 + 0.015)
			var pw := half - 0.36
			# trois grands registres (Christ et la Vierge, saints Pierre et Paul, leurs martyres) et deux frises
			var rows := [[0.42, 0.20], [0.66, 0.34], [0.34, 0.60], [0.12, 0.84], [0.10, 0.06]]
			for r in rows:
				var hh: float = float(r[0]) * height * 0.42
				var yy: float = float(r[1]) * height
				k.box(panel_mat, Vector3(cx, yy, fz), Vector3(pw, hh, 0.03))
				k.box(mat, Vector3(cx, yy, fz * 1.05), Vector3(pw * 0.55, hh * 0.55, 0.02))
			# heurtoir
			k.box(panel_mat, Vector3(cx - s * pw * 0.32, height * 0.47, fz * 1.4), Vector3(0.12, 0.3, 0.06))
		var mi := MeshInstance3D.new()
		mi.mesh = k.commit_mesh()
		mi.layers = layers
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(half - 0.02, height, thick)
		cs.shape = sh
		cs.position = Vector3(cx, height * 0.5, 0)
		body.add_child(cs)


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var target := 0.0
	if _player != null:
		var d := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()
		if d < radius and absf(_player.global_position.y - global_position.y) < 4.0:
			target = 1.0
	if is_equal_approx(amount, target):
		return
	amount = move_toward(amount, target, delta * speed)
	var e := amount * amount * (3.0 - 2.0 * amount)
	for i in range(hinges.size()):
		var s := -1.0 if i == 0 else 1.0
		hinges[i].rotation.y = s * e * max_angle
