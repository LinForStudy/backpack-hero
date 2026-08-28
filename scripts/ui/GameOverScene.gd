extends Control


func _ready() -> void:
	UIHelper.apply_theme(self)
	_build()


func _build() -> void:
	var is_victory: bool = GameState.run_result == "victory"

	# --- Background ---
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_main_menu.png")

	# --- Heavy overlay for drama ---
	UIHelper.make_overlay(self, 0.55)

	# --- Title banner ---
	var title_text := "冒险胜利" if is_victory else "冒险失败"
	var title_color := Color("#f0c040") if is_victory else Color("#e05050")

	var banner = UIHelper.make_title_banner(self, title_text, 60, 48)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position = Vector2(-200, 60)
	banner.custom_minimum_size = Vector2(400, 0)
	# Tint the banner border to match victory/defeat
	var banner_style = banner.get_theme_stylebox("panel") as StyleBoxFlat
	if banner_style:
		banner_style.border_color = title_color

	# --- Summary parchment panel ---
	var floor_val: int = GameState.hero.get("floor", 1)
	var defeated_val: int = GameState.defeated_count
	var gold_val: int = GameState.hero.get("gold", 0)

	var panel = UIHelper.make_parchment_panel(self, Vector2(420, 220))
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-210, 175)

	# Build summary content inside the parchment panel
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Header inside panel
	var header = UIHelper.make_styled_label(vbox, "冒险总结", 22, Color("#5a3e28"))
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Divider line (simulated with a thin ColorRect)
	var divider = ColorRect.new()
	divider.custom_minimum_size = Vector2(360, 2)
	divider.color = Color("#c4a87a", 0.6)
	vbox.add_child(divider)

	# Stats rows
	var stats_data = [
		["抵达层数", str(floor_val)],
		["击败敌人", str(defeated_val)],
		["获得金币", str(gold_val)],
	]

	for row in stats_data:
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		vbox.add_child(hbox)

		var key_label = UIHelper.make_label(hbox, row[0], 20, Color("#6b5030"))
		key_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

		var val_label = UIHelper.make_label(hbox, row[1], 20, Color("#3a2a18"))
		val_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val_label.add_theme_color_override("font_color", Color("#3a2a18"))
		# Bold-like effect for values
		val_label.add_theme_font_size_override("font_size", 22)

	# --- Result flavor text ---
	var flavor := "勇者凯旋，传说仍在继续……" if is_victory else "勇者倒下，但冒险不会终结。"
	var flavor_label = UIHelper.make_styled_label(self, flavor, 18, Color("#c4b896"))
	flavor_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	flavor_label.position = Vector2(-200, 420)
	flavor_label.custom_minimum_size = Vector2(400, 30)

	# --- Buttons ---
	var btn_row = HBoxContainer.new()
	btn_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	btn_row.position = Vector2(-175, 475)
	btn_row.add_theme_constant_override("separation", 24)
	add_child(btn_row)

	var again_btn = UIHelper.make_wood_button(btn_row, "再来一局", Vector2(160, 52))
	again_btn.add_theme_font_size_override("font_size", 20)
	again_btn.pressed.connect(func():
		RunManager.change_scene("res://scenes/HeroSelect.tscn")
	)

	var menu_btn = UIHelper.make_wood_button(btn_row, "返回主菜单", Vector2(180, 52))
	menu_btn.add_theme_font_size_override("font_size", 20)
	menu_btn.pressed.connect(func():
		GameState.reset()
		RunManager.change_scene("res://scenes/MainMenu.tscn")
	)
