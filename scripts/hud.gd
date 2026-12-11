class_name HUD
extends CanvasLayer
## Interface : santé, ducats, soupçon, mission, dialogues, notifications, minimap.

var _perf_detail := false


const HELP_TEXT := "WASD (ZQSD sur AZERTY) : se déplacer\nMaj : courir / galoper   Ctrl : sprint   Espace : saut\nClic gauche : coup d'épée\nE : interagir (cheval, contact, poches)\nMolette : zoom   Échap : libérer la souris\nF1 : masquer cette aide   F6 : aller à Saint-Pierre   F4 : détail des performances   F5 : diagnostic"

## Petit indicateur de soupçon : 4 losanges.
class HeatMeter extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(110, 22)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var lvl: int = Game.heat_level()
		for i in range(4):
			var c := Vector2(12 + i * 26, 11)
			var col := Color("d8312f") if i < lvl else Color(1, 1, 1, 0.18)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -10), c + Vector2(9, 0), c + Vector2(0, 10), c + Vector2(-9, 0)]), col)


var minimap: Minimap
var _root: Control
var _ducats_label: Label
var _health_bar: ProgressBar
var _notif_box: VBoxContainer
var _zone_label: Label
var _clock_label: Label
var _mission_panel: PanelContainer
var _m_title: Label
var _m_text: Label
var _m_timer: Label
var _prompt: Label
var _dialogue_panel: PanelContainer
var _d_speaker: Label
var _d_text: Label
var _banner: Label
var _help: Label
var _fade: ColorRect
var _death_label: Label
var _fps_label: Label
var _ev_label: Label
var _ev_timer := 0.0
var _dialogue_queue: Array = []
var _dialogue_running: bool = false
var _zone_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_ui()
	Game.ducats_changed.connect(func(v: int): _ducats_label.text = "%d ducats" % v)
	Game.health_changed.connect(_on_health)
	Game.notification.connect(_toast)
	Game.dialogue.connect(_on_dialogue)
	Game.banner.connect(_show_banner)
	Game.player_died.connect(_on_died)
	_ducats_label.text = "%d ducats" % Game.ducats
	await get_tree().create_timer(30.0).timeout
	if _help != null:
		_help.visible = false


func setup(world: WorldBuilder) -> void:
	minimap.world = world


func _label(text: String, size: int = 18, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.8)
	sb.border_color = Color(0.8, 0.68, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _build_ui() -> void:
	# --- Haut gauche : santé, ducats, soupçon, notifications
	var tl := VBoxContainer.new()
	tl.position = Vector2(20, 16)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tl)
	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(240, 18)
	_health_bar.show_percentage = false
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("b3262e")
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	_health_bar.add_theme_stylebox_override("fill", fill)
	_health_bar.add_theme_stylebox_override("background", bg)
	tl.add_child(_health_bar)
	_ducats_label = _label("50 ducats", 22, Color("f0d060"))
	tl.add_child(_ducats_label)
	var heat_row := HBoxContainer.new()
	heat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_row.add_child(_label("Soupçon ", 16))
	heat_row.add_child(HeatMeter.new())
	tl.add_child(heat_row)
	_notif_box = VBoxContainer.new()
	_notif_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(_notif_box)

	# --- Haut centre : lieu et heure
	var tc := VBoxContainer.new()
	tc.anchor_left = 0.3
	tc.anchor_right = 0.7
	tc.offset_top = 12
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tc)
	_zone_label = _label("", 24, Color("f5e6b8"))
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_zone_label)
	_clock_label = _label("", 16)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_clock_label)

	# --- Haut droite : mission
	_mission_panel = PanelContainer.new()
	_mission_panel.anchor_left = 1.0
	_mission_panel.anchor_right = 1.0
	_mission_panel.offset_left = -340
	_mission_panel.offset_right = -16
	_mission_panel.offset_top = 16
	_mission_panel.add_theme_stylebox_override("panel", _panel_style())
	_mission_panel.visible = false
	_mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_mission_panel)
	var mv := VBoxContainer.new()
	_mission_panel.add_child(mv)
	_m_title = _label("", 20, Color("f0d060"))
	mv.add_child(_m_title)
	_m_text = _label("", 16)
	_m_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_m_text.custom_minimum_size.x = 300
	mv.add_child(_m_text)
	_m_timer = _label("", 22, Color("ff9a7a"))
	mv.add_child(_m_timer)

	# --- Haut droite : FPS
	_fps_label = _label("FPS: 60", 18, Color("a8ff60"))
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.offset_left = -100
	_fps_label.offset_top = 16
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fps_label)

	# --- Haut droite : vue des preuves (F3)
	_ev_label = _label("", 14, Color("f2ead8"))
	_ev_label.anchor_left = 1.0
	_ev_label.anchor_right = 1.0
	_ev_label.offset_left = -430
	_ev_label.offset_right = -16
	_ev_label.offset_top = 46
	_ev_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ev_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ev_label.visible = false
	_root.add_child(_ev_label)

	# --- Bas centre : invite d'interaction et dialogues
	_prompt = _label("", 22, Color("ffffff"))
	_prompt.anchor_left = 0.2
	_prompt.anchor_right = 0.8
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_top = -150
	_prompt.offset_bottom = -115
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_prompt)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.22
	_dialogue_panel.anchor_right = 0.78
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_top = -108
	_dialogue_panel.offset_bottom = -16
	_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_panel.add_theme_stylebox_override("panel", _panel_style())
	_dialogue_panel.visible = false
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dialogue_panel)
	var dv := VBoxContainer.new()
	_dialogue_panel.add_child(dv)
	_d_speaker = _label("", 18, Color("f0d060"))
	dv.add_child(_d_speaker)
	_d_text = _label("", 17)
	_d_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_d_text)

	# --- Bas gauche : minimap
	minimap = Minimap.new()
	minimap.anchor_top = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = 16
	minimap.offset_right = 216
	minimap.offset_top = -216
	minimap.offset_bottom = -16
	_root.add_child(minimap)

	# --- Bandeau central
	_banner = _label("", 44, Color.WHITE)
	_banner.anchor_left = 0.0
	_banner.anchor_right = 1.0
	_banner.anchor_top = 0.28
	_banner.anchor_bottom = 0.28
	_banner.offset_bottom = 70
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_root.add_child(_banner)

	# --- Aide
	_help = _label(HELP_TEXT, 14, Color("e8e0c8"))
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = 16
	_help.offset_right = 330
	_help.offset_top = -330
	_help.offset_bottom = -224
	_help.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_root.add_child(_help)

	# --- Écran de mort / arrestation
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_death_label = _label("Tu es tombé...\nOn te ramène au Castel Sant'Angelo.", 34, Color("e8d8b0"))
	_death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.modulate.a = 0.0
	_root.add_child(_death_label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		_help.visible = not _help.visible
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		_perf_detail = not _perf_detail
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		var ov: Node3D = Game.world.evidence_overlay
		if ov != null:
			ov.visible = not ov.visible
			_ev_label.visible = ov.visible
			_ev_timer = 0.0


## Panneau F3 : légende des couleurs et provenance de l'élément le plus proche.
func _update_evidence_panel() -> void:
	var w: WorldBuilder = Game.world
	var txt := "PREUVES (F3) — vert : documenté · jaune : déduit des sources · orange : généré (typologie) · rouge : inventé\n"
	txt += "Année reconstituée : %s\n\n" % String(w.pack.meta().get("date_label", ""))
	var e := w.nearest_evidence(Game.player.global_position)
	if e.is_empty():
		txt += "Aucun édifice répertorié à proximité. Les maisons courantes sont générées selon la typologie."
	else:
		txt += "%s — %s\n" % [e["name"], WorldBuilder.EVIDENCE_LABELS.get(e["level"], e["level"])]
		if String(e["note"]) != "":
			txt += String(e["note"]) + "\n"
		var titles: Array = w.pack.source_titles(e["sources"])
		if not titles.is_empty():
			txt += "Sources : " + "; ".join(PackedStringArray(titles))
	_ev_label.text = txt


func _process(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if _perf_detail:
		# F4 : durée d'image, appels de rendu, triangles, mémoire vidéo (pour trouver ce qui coûte)
		var rid := get_viewport().get_viewport_rid()
		_fps_label.text = "FPS: %d (%.1f ms)\nGPU %.1f ms  CPU %.1f ms\nappels %d  tri %.1f M\nvidéo %d Mo" % [int(fps), 1000.0 / maxf(fps, 1.0),
			RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6,
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)]
	else:
		_fps_label.text = "FPS: %d" % int(fps)
	if _ev_label.visible:
		_ev_timer -= delta
		if _ev_timer <= 0.0:
			_ev_timer = 0.4
			_update_evidence_panel()
	_prompt.text = Game.interact_prompt
	_clock_label.text = "%s — %s" % [Game.clock_text(), Game.date_text()]
	_zone_timer -= delta
	if _zone_timer <= 0.0 and Game.player != null and Game.world != null:
		_zone_timer = 0.3
		_zone_label.text = Game.world.zone_at(Game.player.global_position)
	var mm = Game.missions
	if mm != null and mm.hud_title != "":
		_mission_panel.visible = true
		_m_title.text = mm.hud_title
		_m_text.text = mm.hud_text
		_m_timer.text = mm.hud_timer
		_m_timer.visible = mm.hud_timer != ""
	else:
		_mission_panel.visible = false


func _on_health(value: float, max_value: float) -> void:
	_health_bar.max_value = max_value
	_health_bar.value = value


func _toast(text: String) -> void:
	while _notif_box.get_child_count() >= 6:
		var old := _notif_box.get_child(0)
		if old.has_meta("tween"):
			(old.get_meta("tween") as Tween).kill()
		_notif_box.remove_child(old)
		old.queue_free()
	var l := _label(text, 16, Color("f5e6b8"))
	_notif_box.add_child(l)
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)
	l.set_meta("tween", tw)


func _show_banner(text: String, color: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.0)


func _on_dialogue(speaker: String, text: String) -> void:
	_dialogue_queue.append([speaker, text])
	if not _dialogue_running:
		_run_dialogues()


func _run_dialogues() -> void:
	_dialogue_running = true
	while not _dialogue_queue.is_empty():
		var d: Array = _dialogue_queue.pop_front()
		_d_speaker.text = d[0]
		_d_text.text = d[1]
		_dialogue_panel.visible = true
		await get_tree().create_timer(clampf(float(String(d[1]).length()) * 0.055 + 2.5, 4.5, 14.0)).timeout
	_dialogue_panel.visible = false
	_dialogue_running = false


func _on_died() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.75, 0.6)
	tw.parallel().tween_property(_death_label, "modulate:a", 1.0, 0.6)
	tw.tween_interval(2.0)
	tw.tween_property(_fade, "color:a", 0.0, 0.6)
	tw.parallel().tween_property(_death_label, "modulate:a", 0.0, 0.6)
