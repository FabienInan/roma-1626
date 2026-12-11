class_name MissionManager
extends Node3D
## Missions séquentielles pilotées par des données. Types d'étapes :
##   goto    : atteindre un point (option "mounted": true -> être à cheval)
##   collect : ramasser plusieurs objets
##   kill    : éliminer une cible qui apparaît à "spawn"
## Chaque mission peut avoir une limite de temps ("time") et un soupçon maximal ("max_heat").

var spawn_root: Node
var missions: Array[Dictionary] = []
var index: int = 0
var active: bool = false
var step_i: int = 0
var time_left: float = 0.0

var hud_title: String = ""
var hud_text: String = ""
var hud_timer: String = ""

var _collected: Array[bool] = []
var _target_npc: NPC = null
var _markers: Array[Node3D] = []
var _contact_marker: Node3D
var _t: float = 0.0
var _hint_cd: float = 0.0


func _ready() -> void:
	_build_missions()
	_contact_marker = _make_beam(Color("f2d04b"), 24.0)
	add_child(_contact_marker)
	_update_contact()
	Game.npc_killed.connect(_on_npc_killed)
	Game.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	if active:
		fail("Tu es tombé.")


func _build_missions() -> void:
	# Toutes les positions viennent du paquet de ville (data/rome_1626/city.json, section "points")
	var W: WorldBuilder = Game.world
	var palais := W.point("contact")
	var contact := "Intendant du cardinal"
	missions = [
		{
			"title": "Un pli pour les Banchi",
			"contact": contact,
			"start": palais,
			"intro": "Les fêtes de la consécration coûtent une fortune, et ce sont les banquiers florentins et génois qui avancent l'argent. Monseigneur veut que ce pli parvienne à Lorenzo, rue des Banchi, de l'autre côté du pont. Ne l'ouvre pas, et ne traîne pas.",
			"outro_speaker": "Lorenzo, banquier florentin",
			"outro": "Un pli du cardinal... bien. Voici pour ta peine. Et un conseil : un jour de fête, les bourses se délient vite. Surveille la tienne.",
			"time": 300.0, "max_heat": 100.0, "reward": 60,
			"steps": [
				{"type": "goto", "text": "Porte le pli au banquier Lorenzo, via dei Banchi, sur l'autre rive du Tibre.",
					"pos": W.point("banker"), "radius": 3.5},
			],
		},
		{
			"title": "Ce que le Tibre rend",
			"contact": contact,
			"start": palais,
			"intro": "Cette nuit, on a volé dans la sacristie un calice préparé pour la messe de consécration. Le voleur a fui par la berge, près du Castel, et il a dû jeter ce qui l'encombrait. Va voir. Discrètement : si les gardes te voient fouiller, on t'accusera du vol.",
			"outro_speaker": "Intendant du cardinal",
			"outro": "Un fermoir aux armes d'une famille qu'on croyait au-dessus de tout soupçon... Même la fête du pape a ses voleurs bien nés. Bon travail.",
			"time": 0.0, "max_heat": 49.0, "reward": 100,
			"steps": [
				{"type": "collect", "text": "Cherche des indices le long de la berge du Tibre, entre le Castel et l'hôpital de Santo Spirito.",
					"positions": [W.point("bank_1"), W.point("bank_2"), W.point("bank_3")]},
				{"type": "goto", "text": "Rapporte tes trouvailles à l'intendant, près du palais.",
					"pos": palais, "radius": 4.0},
			],
		},
		{
			"title": "Le Passetto",
			"contact": contact,
			"start": palais,
			"intro": "Le Passetto relie toujours le palais au Castel. Un registre des comptes du chantier, ce que la basilique a vraiment coûté, dormirait au bout du couloir, côté Castel. Monseigneur veut le lire avant que d'autres ne le trouvent. Les gardes patrouillent sur le mur : ne te fais pas remarquer.",
			"outro_speaker": "Intendant du cardinal",
			"outro": "Ces comptes disent où sont passés les écus de la Fabrique de Saint-Pierre. Que Dieu protège ceux qui les ont lus.",
			"time": 480.0, "max_heat": 49.0, "reward": 150,
			"steps": [
				{"type": "goto", "text": "Rejoins le pied de la rampe du Passetto, près du palais.",
					"pos": W.point("passetto_ramp"), "radius": 3.0},
				{"type": "goto", "text": "Suis le Passetto jusqu'au Castel Sant'Angelo (environ 800 m).",
					"pos": W.point("passetto_castel"), "radius": 3.0},
				{"type": "goto", "text": "Reviens au palais avec le registre.",
					"pos": palais, "radius": 4.0},
			],
		},
		{
			"title": "Le faussaire",
			"contact": contact,
			"start": palais,
			"intro": "Un faussaire, Matteo, vend aux pèlerins de fausses reliques « de la vieille basilique » et il fait chanter ceux qui en ont acheté. On l'a vu sur le Borgo Santo Spirito. Trouve-le avant qu'il ne quitte la ville. Il court vite : un cheval pourrait t'aider.",
			"outro_speaker": "Intendant du cardinal",
			"outro": "Un escroc de moins. Les pèlerins prieront sur de vraies reliques.",
			"time": 300.0, "max_heat": 100.0, "reward": 200,
			"steps": [
				{"type": "kill", "text": "Élimine Matteo, qui rôde sur le Borgo Santo Spirito.",
					"spawn": W.point("target_spawn"), "name": "Matteo"},
			],
		},
		{
			"title": "Course du messager",
			"contact": "Maître d'écurie du Vatican",
			"start": W.point("stable"),
			"intro": "Un pli urgent doit traverser la ville. Prends un cheval devant Saint-Pierre : file jusqu'à la piazza Scossacavalli, franchis le pont, touche l'autre rive et reviens ici. Pas de cheval, pas de course.",
			"outro_speaker": "Maître d'écurie du Vatican",
			"outro": "Belle chevauchée ! Reviens quand tu veux, tu as du talent.",
			"time": 240.0, "max_heat": 100.0, "reward": 120,
			"steps": [
				{"type": "goto", "text": "Au galop jusqu'à la piazza Scossacavalli.",
					"pos": W.point("scossacavalli"), "radius": 8.0, "mounted": true},
				{"type": "goto", "text": "Franchis le Ponte Sant'Angelo.",
					"pos": W.point("bridge_mid"), "radius": 7.0, "mounted": true},
				{"type": "goto", "text": "Touche l'autre rive, puis fais demi-tour.",
					"pos": W.point("east_bank"), "radius": 7.0, "mounted": true},
				{"type": "goto", "text": "Reviens au maître d'écurie, au galop !",
					"pos": W.point("stable"), "radius": 7.0, "mounted": true},
			],
		},
	]


# ---------------------------------------------------------------- API

func get_available_start() -> Dictionary:
	if active or index >= missions.size():
		return {}
	var m := missions[index]
	return {"pos": m["start"], "title": m["title"], "contact": m["contact"]}


func objective_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not active:
		if index < missions.size():
			out.append(missions[index]["start"])
		return out
	var step: Dictionary = missions[index]["steps"][step_i]
	match step["type"]:
		"goto":
			out.append(step["pos"])
		"collect":
			for i in range(step["positions"].size()):
				if not _collected[i]:
					out.append(step["positions"][i])
		"kill":
			if _target_npc != null and is_instance_valid(_target_npc) and not _target_npc.dead:
				out.append(_target_npc.global_position)
	return out


func start_current() -> void:
	if active or index >= missions.size():
		return
	var m := missions[index]
	active = true
	step_i = 0
	time_left = float(m["time"])
	Game.dialogue.emit(m["contact"], m["intro"])
	Game.banner.emit("MISSION : " + str(m["title"]), Color("e6c35c"))
	_contact_marker.visible = false
	_begin_step()


func fail(reason: String) -> void:
	if not active:
		return
	active = false
	Game.banner.emit("MISSION ÉCHOUÉE", Color("d84b3a"))
	Game.notify(reason)
	if _target_npc != null and is_instance_valid(_target_npc) and not _target_npc.dead:
		_target_npc.queue_free()
	_target_npc = null
	_clear_markers()
	_update_contact()
	hud_title = ""


# ---------------------------------------------------------------- Déroulement

func _begin_step() -> void:
	var step: Dictionary = missions[index]["steps"][step_i]
	_collected.clear()
	if step["type"] == "collect":
		for _p in step["positions"]:
			_collected.append(false)
	elif step["type"] == "kill":
		_spawn_target(step)
	_rebuild_markers()
	_refresh_hud()


func _next_step() -> void:
	step_i += 1
	if step_i >= missions[index]["steps"].size():
		_complete()
	else:
		Game.notify("Objectif atteint.")
		_begin_step()


func _complete() -> void:
	var m := missions[index]
	active = false
	Game.add_ducats(int(m["reward"]))
	Game.dialogue.emit(m["outro_speaker"], m["outro"])
	Game.banner.emit("MISSION ACCOMPLIE  +%d ducats" % int(m["reward"]), Color("8fd16a"))
	index += 1
	_clear_markers()
	_update_contact()
	hud_title = ""
	if index >= missions.size():
		Game.notify("Fin des missions de la démo. Rome est à toi.")


func _process(delta: float) -> void:
	_t += delta
	_hint_cd = maxf(0.0, _hint_cd - delta)
	var pulse := 1.0 + 0.08 * sin(_t * 4.0)
	for m in _markers:
		m.scale = Vector3(pulse, 1.0, pulse)
	_contact_marker.scale = Vector3(pulse, 1.0, pulse)
	if not active:
		return

	var m := missions[index]
	if float(m["time"]) > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			fail("Temps écoulé.")
			return
	if Game.heat > float(m["max_heat"]):
		fail("Tu t'es fait remarquer : mission compromise.")
		return

	var p: Node3D = Game.player
	var step: Dictionary = m["steps"][step_i]
	match step["type"]:
		"goto":
			if _near(p.global_position, step["pos"], float(step.get("radius", 3.0))):
				if step.get("mounted", false) and p.mounted == null:
					if _hint_cd <= 0.0:
						Game.notify("Il te faut un cheval pour cette course !")
						_hint_cd = 4.0
				else:
					_next_step()
					return
		"collect":
			var changed := false
			for i in range(step["positions"].size()):
				if not _collected[i] and _near(p.global_position, step["positions"][i], 2.5):
					_collected[i] = true
					changed = true
					Game.notify("Indice trouvé (%d/%d)" % [_collected.count(true), _collected.size()])
			if changed:
				if not _collected.has(false):
					_next_step()
					return
				_rebuild_markers()
	_refresh_hud()


func _near(a: Vector3, b: Vector3, radius: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < radius and absf(a.y - b.y) < 3.5


func _on_npc_killed(npc: Node) -> void:
	if not active:
		return
	var step: Dictionary = missions[index]["steps"][step_i]
	if step["type"] == "kill" and npc == _target_npc:
		_next_step()


func _spawn_target(step: Dictionary) -> void:
	_target_npc = NPC.new()
	_target_npc.kind = NPC.Kind.TARGET
	_target_npc.position = step["spawn"]
	spawn_root.add_child(_target_npc)


# ---------------------------------------------------------------- HUD & marqueurs

func _refresh_hud() -> void:
	if not active:
		hud_title = ""
		return
	var m := missions[index]
	var step: Dictionary = m["steps"][step_i]
	hud_title = str(m["title"])
	hud_text = str(step["text"])
	if step["type"] == "collect":
		hud_text += "  (%d/%d)" % [_collected.count(true), _collected.size()]
	if float(m["time"]) > 0.0:
		hud_timer = "%d:%02d" % [int(time_left) / 60, int(time_left) % 60]
	else:
		hud_timer = ""


func _update_contact() -> void:
	var available := (not active) and index < missions.size()
	_contact_marker.visible = available
	if available:
		_contact_marker.position = missions[index]["start"]


func _clear_markers() -> void:
	for m in _markers:
		m.queue_free()
	_markers.clear()


func _rebuild_markers() -> void:
	_clear_markers()
	if not active:
		return
	var step: Dictionary = missions[index]["steps"][step_i]
	match step["type"]:
		"goto":
			_add_marker(step["pos"], Color("f2d04b"), 30.0)
		"collect":
			for i in range(step["positions"].size()):
				if not _collected[i]:
					_add_marker(step["positions"][i], Color("6fd0ff"), 14.0)


func _add_marker(pos: Vector3, color: Color, height: float) -> void:
	var m := _make_beam(color, height)
	m.position = pos
	add_child(m)
	_markers.append(m)


func _make_beam(color: Color, height: float) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.1
	cyl.height = height
	var beam := MeshInstance3D.new()
	beam.mesh = cyl
	beam.material_override = mat
	beam.position.y = height * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var disk_mat := StandardMaterial3D.new()
	disk_mat.albedo_color = Color(color, 0.55)
	disk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var disk := CylinderMesh.new()
	disk.top_radius = 1.7
	disk.bottom_radius = 1.7
	disk.height = 0.1
	var dm := MeshInstance3D.new()
	dm.mesh = disk
	dm.material_override = disk_mat
	dm.position.y = 0.08
	dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dm)
	return root
