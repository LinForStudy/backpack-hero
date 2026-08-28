extends Control

var _pulse_tween: Tween
var _current_node_glow: ColorRect

func _ready() -> void:
	UIHelper.apply_theme(self)
	if not GameState.run_active:
		RunManager.start_new_run("swordsman")
		return
	_build()

func _build() -> void:
	# --- Parchment map background ---
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_route_map.png")
	UIHelper.make_overlay(self, 0.15)

	# --- Title banner ---
	UIHelper.make_title_banner(self, "路线地图", 18, 40)

	# --- Floor node definitions ---
	var floor_data := [
		{"label": "普通敌人", "icon": "iron_sword", "type": "normal"},
		{"label": "普通敌人", "icon": "round_shield", "type": "normal"},
		{"label": "精英敌人", "icon": "enemy_elite", "type": "elite"},
		{"label": "普通敌人", "icon": "round_shield", "type": "normal"},
		{"label": "Boss",    "icon": "enemy_boss", "type": "boss"},
	]

	var current_floor: int = GameState.get_floor()
	var node_count := floor_data.size()
	var node_w := 120
	var node_h := 130
	var total_span := 1000
	var start_x := (1280 - total_span) / 2
	var base_y := 280

	# Compute positions with zigzag
	var positions: Array[Vector2] = []
	for i in range(node_count):
		var nx := start_x + i * (total_span / float(node_count - 1)) - node_w / 2.0
		var ny := base_y
		if i % 2 == 0:
			ny += 40
		else:
			ny -= 25
		positions.append(Vector2(nx, ny))

	# --- Draw connecting dotted lines between nodes ---
	for i in range(node_count - 1):
		var from := positions[i] + Vector2(node_w / 2.0, node_h / 2.0)
		var to := positions[i + 1] + Vector2(node_w / 2.0, node_h / 2.0)
		_draw_dotted_line(from, to)

	# --- Draw floor nodes ---
	for i in range(node_count):
		var data: Dictionary = floor_data[i]
		var pos: Vector2 = positions[i]
		var is_completed := (i + 1) < current_floor
		var is_current := (i + 1) == current_floor
		var is_locked := (i + 1) > current_floor

		_draw_node(i, pos, data, is_completed, is_current, is_locked, node_w, node_h)

	# --- Bottom status bar ---
	var gold: int = GameState.hero.get("gold", 0)
	var defeated: int = GameState.defeated_count
	var status_text := "第 %d 层  ·  金币 %d  ·  击败 %d" % [current_floor, gold, defeated]

	var status_bar := UIHelper.make_wood_panel(self, Vector2(600, 50), 0.85)
	status_bar.position = Vector2((1280 - 600) / 2.0, 580)

	var status_lbl := UIHelper.make_styled_label(self, status_text, 22, Color(1.0, 0.95, 0.8))
	status_lbl.position = Vector2((1280 - 600) / 2.0 + 10, 588)
	status_lbl.size = Vector2(580, 40)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- Bottom buttons ---
	var btn_y := 650

	var backpack_btn := UIHelper.make_wood_button(self, "整理背包", Vector2(200, 50))
	backpack_btn.position = Vector2(420, btn_y)
	backpack_btn.pressed.connect(func():
		RunManager.change_scene("res://scenes/BackpackManageScene.tscn")
	)

	var enter_btn := UIHelper.make_green_button(self, "进入当前节点", Vector2(220, 50))
	enter_btn.position = Vector2(660, btn_y)
	enter_btn.pressed.connect(func():
		RunManager.start_current_floor_battle()
	)


func _draw_node(index: int, pos: Vector2, data: Dictionary, is_completed: bool, is_current: bool, is_locked: bool, w: int, h: int) -> void:
	var node_container := Control.new()
	node_container.position = pos
	node_container.size = Vector2(w, h)
	add_child(node_container)

	# Determine colors based on node type
	var bg_color: Color
	var border_color: Color
	var icon_color: Color
	match data["type"]:
		"elite":
			bg_color = Color(0.35, 0.18, 0.5, 0.9) if not is_locked else Color(0.3, 0.3, 0.35, 0.6)
			border_color = Color(0.7, 0.4, 0.95) if is_current else Color(0.5, 0.3, 0.7, 0.7)
			icon_color = Color(0.9, 0.7, 1.0)
		"boss":
			bg_color = Color(0.55, 0.12, 0.1, 0.9) if not is_locked else Color(0.35, 0.25, 0.25, 0.6)
			border_color = Color(1.0, 0.3, 0.2) if is_current else Color(0.7, 0.2, 0.15, 0.7)
			icon_color = Color(1.0, 0.7, 0.65)
		_:  # normal
			bg_color = Color(0.22, 0.42, 0.18, 0.9) if not is_locked else Color(0.3, 0.32, 0.28, 0.6)
			border_color = Color(0.5, 0.85, 0.3) if is_current else Color(0.35, 0.6, 0.25, 0.7)
			icon_color = Color(0.8, 1.0, 0.75)

	# Node base texture
	var node_bg_path := UIHelper.get_node_base_path(data["type"])
	var node_bg := UIHelper.make_texture(node_container, node_bg_path, Vector2(w, h))
	node_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	node_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_locked:
		node_bg.modulate = Color(0.5, 0.5, 0.5, 0.5)
	if is_current:
		var glow := ColorRect.new()
		glow.color = Color(border_color.r, border_color.g, border_color.b, 0.3)
		glow.position = Vector2(-8, -8)
		glow.size = Vector2(w + 16, h + 16)
		node_container.add_child(glow)
		_current_node_glow = glow
		_start_pulse_animation(glow)

	# Border rect
	var border_rect := ColorRect.new()
	border_rect.color = border_color
	border_rect.position = Vector2(-3, -3)
	border_rect.size = Vector2(w + 6, h + 6)
	node_container.add_child(border_rect)

	# Background
	var bg_rect := ColorRect.new()
	bg_rect.color = bg_color
	bg_rect.position = Vector2.ZERO
	bg_rect.size = Vector2(w, h)
	node_container.add_child(bg_rect)

	# Floor number
	var floor_num_lbl := UIHelper.make_label(node_container, "第 %d 层" % (index + 1), 14, Color(1.0, 0.95, 0.8, 0.7))
	floor_num_lbl.position = Vector2(0, 4)
	floor_num_lbl.size = Vector2(w, 20)
	floor_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Icon
	var icon_path: String
	if data["type"] == "boss":
		icon_path = "res://assets/sprites/enemies/" + data["icon"] + ".png"
	elif data["type"] == "elite":
		icon_path = "res://assets/sprites/enemies/" + data["icon"] + ".png"
	else:
		icon_path = "res://assets/sprites/items/" + data["icon"] + ".png"
	
	var icon := UIHelper.make_texture(node_container, icon_path, Vector2(56, 56))
	icon.position = Vector2((w - 56) / 2.0, 24)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_locked:
		icon.modulate = Color(0.5, 0.5, 0.5, 0.5)

	# Label
	var name_lbl := UIHelper.make_label(node_container, data["label"], 16, Color(1.0, 0.95, 0.85))
	name_lbl.position = Vector2(0, 78)
	name_lbl.size = Vector2(w, 24)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if is_locked:
		name_lbl.modulate = Color(0.5, 0.5, 0.5, 0.5)

	# Completed checkmark overlay
	if is_completed:
		var check_overlay := ColorRect.new()
		check_overlay.color = Color(0.0, 0.0, 0.0, 0.45)
		check_overlay.position = Vector2.ZERO
		check_overlay.size = Vector2(w, h)
		node_container.add_child(check_overlay)

		var check_lbl := UIHelper.make_label(node_container, "✔", 42, Color(0.3, 1.0, 0.3, 0.9))
		check_lbl.position = Vector2(0, 30)
		check_lbl.size = Vector2(w, 50)
		check_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Current floor clickable button
	if is_current:
		var click_btn := Button.new()
		click_btn.flat = true
		click_btn.position = Vector2.ZERO
		click_btn.size = Vector2(w, h)
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# Make the button fully transparent
		var empty_style := StyleBoxFlat.new()
		empty_style.bg_color = Color(0, 0, 0, 0)
		empty_style.border_width_bottom = 0
		empty_style.border_width_top = 0
		empty_style.border_width_left = 0
		empty_style.border_width_right = 0
		click_btn.add_theme_stylebox_override("normal", empty_style)
		var hover_style := StyleBoxFlat.new()
		hover_style.bg_color = Color(1.0, 1.0, 1.0, 0.08)
		click_btn.add_theme_stylebox_override("hover", hover_style)
		var pressed_style := StyleBoxFlat.new()
		pressed_style.bg_color = Color(1.0, 1.0, 1.0, 0.15)
		click_btn.add_theme_stylebox_override("pressed", pressed_style)
		node_container.add_child(click_btn)
		click_btn.pressed.connect(func():
			RunManager.start_current_floor_battle()
		)


func _draw_dotted_line(from: Vector2, to: Vector2) -> void:
	var dot_count := 12
	var dot_size := 4.0
	var dot_spacing := 10.0

	for i in range(dot_count):
		var t := float(i) / float(dot_count - 1)
		var px := from.x + (to.x - from.x) * t
		var py := from.y + (to.y - from.y) * t

		# Only draw every other dot for dotted effect
		if i % 2 == 0:
			var dot := ColorRect.new()
			dot.color = Color(0.65, 0.55, 0.4, 0.6)
			dot.position = Vector2(px - dot_size / 2.0, py - dot_size / 2.0)
			dot.size = Vector2(dot_size, dot_size)
			add_child(dot)


func _start_pulse_animation(glow: ColorRect) -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.set_loops()
	_pulse_tween.tween_property(glow, "color:a", 0.55, 0.8).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(glow, "color:a", 0.15, 0.8).set_trans(Tween.TRANS_SINE)
