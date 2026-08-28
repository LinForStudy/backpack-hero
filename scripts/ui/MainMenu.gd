extends Control

var note_label: Label
var _start_btn: Button
var _pulse_time: float = 0.0


func _ready() -> void:
	UIHelper.apply_theme(self)
	_build()


func _exit_tree() -> void:
	if EventBus.toast.is_connected(_on_toast):
		EventBus.toast.disconnect(_on_toast)


func _process(delta: float) -> void:
	# Subtle pulse animation on the start button
	if is_instance_valid(_start_btn):
		_pulse_time += delta * 2.5
		var scale_val = 1.0 + 0.03 * sin(_pulse_time)
		_start_btn.scale = Vector2(scale_val, scale_val)


func _build() -> void:
	# --- Background: forest campsite image ---
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_main_menu.png")

	# --- Dark overlay for readability ---
	UIHelper.make_overlay(self, 0.30)

	# --- Title banner (wooden panel with golden text) ---
	var banner = UIHelper.make_title_banner(self, "背包勇者：一格也不能浪费", 50, 40)
	# Re-center: make_title_banner uses PRESET_CENTER_TOP with a 400-wide offset
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position = Vector2(-240, 50)
	banner.custom_minimum_size = Vector2(480, 0)

	# --- Subtitle on parchment strip ---
	var sub_panel = UIHelper.make_parchment_panel(self, Vector2(400, 44))
	sub_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub_panel.position = Vector2(-200, 135)
	# Remove the default child label inside parchment and add our own styled one
	for child in sub_panel.get_children():
		child.queue_free()
	var subtitle = UIHelper.make_styled_label(sub_panel, "♦  背包怎么摆，战斗就怎么打  ♦", 20, Color("#5a3e28"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- Button column (centered) ---
	var menu = VBoxContainer.new()
	menu.custom_minimum_size = Vector2(320, 310)
	menu.set_anchors_preset(Control.PRESET_CENTER_TOP)
	menu.position = Vector2(-160, 220)
	menu.add_theme_constant_override("separation", 18)
	add_child(menu)

	# 1. Start Adventure
	_start_btn = UIHelper.make_wood_button(menu, "⚔  开始冒险", Vector2(320, 54))
	_start_btn.add_theme_font_size_override("font_size", 22)
	_start_btn.pivot_offset = _start_btn.custom_minimum_size / 2.0
	_start_btn.pressed.connect(func():
		RunManager.change_scene("res://scenes/HeroSelect.tscn")
	)

	# 2. Continue Adventure
	var load_btn = UIHelper.make_wood_button(menu, "🎒  继续冒险", Vector2(320, 54))
	load_btn.add_theme_font_size_override("font_size", 22)
	load_btn.pressed.connect(func():
		if SaveManager.load_run():
			RunManager.change_scene("res://scenes/RunMapScene.tscn")
		else:
			EventBus.announce("没有可继续的本地存档。")
	)

	# 3. Gallery (disabled)
	var codex_btn = UIHelper.make_wood_button(menu, "📖  图鉴", Vector2(320, 54))
	codex_btn.add_theme_font_size_override("font_size", 22)
	codex_btn.disabled = true

	# 4. Settings (disabled)
	var settings_btn = UIHelper.make_wood_button(menu, "⚙  设置", Vector2(320, 54))
	settings_btn.add_theme_font_size_override("font_size", 22)
	settings_btn.disabled = true

	# --- Bottom status line ---
	note_label = UIHelper.make_styled_label(
		self,
		"♦  本地单机灰盒原型 · 无联网 · 无账号  ♦",
		14,
		Color("#c4b896", 0.85)
	)
	note_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	note_label.position = Vector2(-180, -52)

	# --- Toast listener ---
	if not EventBus.toast.is_connected(_on_toast):
		EventBus.toast.connect(_on_toast)


func _on_toast(text: String) -> void:
	if is_instance_valid(note_label):
		note_label.text = text
