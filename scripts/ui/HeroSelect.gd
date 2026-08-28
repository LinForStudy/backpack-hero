extends Control

func _ready() -> void:
	UIHelper.apply_theme(self)
	_build()

func _build() -> void:
	# --- Full-screen forest background ---
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_hero_select.png")
	UIHelper.make_overlay(self, 0.25)

	# --- Title banner ---
	UIHelper.make_title_banner(self, "选择职业", 18, 42)

	# --- Three hero cards centered horizontally ---
	var card_width := 340
	var card_height := 520
	var gap := 40
	var total_width := card_width * 3 + gap * 2
	var start_x := (1280 - total_width) / 2
	var card_y := 100

	_hero_card(
		start_x, card_y, card_width, card_height,
		"剑士", UIHelper.get_character_sprite_path("swordsman", "portrait"),
		"剑士玩法：武器贴火符文/绿宝石/铃铛吃加成；\n同一行放更多武器，每 3 回合横扫更痛。\n推荐先学火焰爆发，再看奖励转毒或盾。",
		["iron_sword", "round_shield", "fire_rune", "emerald", "red_potion"],
		true
	)
	_hero_card(
		start_x + card_width + gap, card_y, card_width, card_height,
		"炼金师", UIHelper.get_character_sprite_path("alchemist", "portrait"),
		"后续开放",
		[],
		false
	)
	_hero_card(
		start_x + (card_width + gap) * 2, card_y, card_width, card_height,
		"召唤师", UIHelper.get_character_sprite_path("summoner", "portrait"),
		"后续开放",
		[],
		false
	)

	# --- Back button bottom-left ---
	var back_btn := UIHelper.make_wood_button(self, "← 返回主菜单", Vector2(200, 48))
	back_btn.position = Vector2(32, 650)
	back_btn.pressed.connect(func():
		RunManager.change_scene("res://scenes/MainMenu.tscn")
	)


func _hero_card(x: int, y: int, w: int, h: int, title: String, portrait_path: String, desc: String, item_ids: Array, enabled: bool) -> void:
	var card := Control.new()
	card.position = Vector2(x, y)
	card.size = Vector2(w, h)
	add_child(card)

	if enabled:
		# Golden glow behind the panel (slightly larger)
		var glow := ColorRect.new()
		glow.color = Color(1.0, 0.85, 0.3, 0.35)
		glow.position = Vector2(-6, -6)
		glow.size = Vector2(w + 12, h + 12)
		card.add_child(glow)

		# Parchment panel
		var panel := UIHelper.make_parchment_panel(card, Vector2(w, h))
		panel.position = Vector2.ZERO
	else:
		# Dimmed panel for locked cards
		var panel := UIHelper.make_wood_panel(card, Vector2(w, h), 0.6)
		panel.position = Vector2.ZERO

	# --- Title banner on card ---
	var banner_color: Color
	var banner_text: String
	if enabled:
		banner_color = Color(0.72, 0.18, 0.12, 0.92)
		banner_text = title
	else:
		banner_color = Color(0.45, 0.45, 0.45, 0.85)
		banner_text = title + "  🔒"

	var banner := ColorRect.new()
	banner.color = banner_color
	banner.position = Vector2(12, 10)
	banner.size = Vector2(w - 24, 44)
	card.add_child(banner)

	var title_lbl := UIHelper.make_label(card, banner_text, 26, Color.WHITE)
	title_lbl.position = Vector2(w / 2.0 - 50, 16)
	title_lbl.size = Vector2(100, 36)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- Character portrait ---
	var portrait := UIHelper.make_texture(card, portrait_path, Vector2(250, 180))
	portrait.position = Vector2((w - 250) / 2.0, 64)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not enabled:
		portrait.modulate = Color(0.5, 0.5, 0.5, 0.7)

	# --- Description text ---
	var desc_lbl := UIHelper.make_label(card, desc, 18, Color(0.25, 0.18, 0.1))
	desc_lbl.position = Vector2(20, 252)
	desc_lbl.size = Vector2(w - 40, 98)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not enabled:
		desc_lbl.modulate = Color(0.55, 0.55, 0.55, 0.8)

	# --- Item icons row ---
	if enabled and item_ids.size() > 0:
		var icon_size := 64
		var icon_gap := 8
		var icons_total := icon_size * item_ids.size() + icon_gap * (item_ids.size() - 1)
		var icon_start_x := (w - icons_total) / 2.0
		var icon_y := 350

		for i in range(item_ids.size()):
			var icon_path := UIHelper.get_item_icon_path(item_ids[i])
			var icon := UIHelper.make_texture(card, icon_path, Vector2(icon_size, icon_size))
			icon.position = Vector2(icon_start_x + i * (icon_size + icon_gap), icon_y)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	elif not enabled:
		# Show placeholder text for locked cards
		var lock_lbl := UIHelper.make_label(card, "— 未开放 —", 16, Color(0.5, 0.5, 0.5, 0.6))
		lock_lbl.position = Vector2(20, 360)
		lock_lbl.size = Vector2(w - 40, 30)
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- Action button ---
	if enabled:
		var select_btn := UIHelper.make_green_button(card, "选择", Vector2(w - 60, 50))
		select_btn.position = Vector2(30, h - 72)
		select_btn.pressed.connect(func():
			RunManager.start_new_run("swordsman")
		)
	else:
		var locked_btn := UIHelper.make_wood_button(card, "🔒 未开放", Vector2(w - 60, 50))
		locked_btn.position = Vector2(30, h - 72)
		locked_btn.disabled = true


