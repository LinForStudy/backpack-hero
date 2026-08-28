extends Control

## 战斗胜利奖励场景 —— 展示奖励卡牌，并给出当前构筑建议。

var build_summary: Dictionary = {}


func _ready() -> void:
	UIHelper.apply_theme(self)
	build_summary = RunManager.get_build_summary()
	_build()


func _build() -> void:
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_reward.png")
	UIHelper.make_overlay(self, 0.45)
	UIHelper.make_title_banner(self, "战斗胜利", 30, 42)

	var enemy_name: String = GameState.current_enemy.get("name", "敌人")
	var sub_container := HBoxContainer.new()
	sub_container.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_container.position = Vector2(0, 96)
	sub_container.size = Vector2(1280, 34)
	add_child(sub_container)

	var skull_icon := UIHelper.make_label(sub_container, "☠", 26, Color(0.95, 0.85, 0.65))
	skull_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sub_label := UIHelper.make_label(sub_container, "击败：%s" % enemy_name, 22, Color(0.95, 0.9, 0.75))
	sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_build_strategy_panel()

	var cards_container := HBoxContainer.new()
	cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_container.add_theme_constant_override("separation", 24)
	cards_container.position = Vector2(0, 224)
	cards_container.size = Vector2(1280, 382)
	add_child(cards_container)

	for item_id in GameState.reward_choices:
		_reward_card(cards_container, str(item_id))

	var skip_btn := UIHelper.make_wood_button(self, "跳过奖励，进入整理", Vector2(280, 52))
	skip_btn.position = Vector2(500, 640)
	skip_btn.pressed.connect(func(): RunManager.continue_after_reward())


func _build_strategy_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(250, 136)
	panel.size = Vector2(780, 72)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.15, 0.10, 0.86)
	style.border_color = Color(0.72, 0.58, 0.36, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var route_name := str(build_summary.get("route_name", "火焰爆发"))
	var route_score := int(build_summary.get("primary_score", 0))
	var route_line := UIHelper.make_label(box, "当前路线：%s（%d）" % [route_name, route_score], 20, Color(0.97, 0.92, 0.80))
	route_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var next_name := str(build_summary.get("recommended_item_name", ""))
	var reason := str(build_summary.get("recommended_reason", "先补核心件。"))
	var secondary_name := str(build_summary.get("secondary_route_name", "毒伤续航"))
	var secondary_score := int(build_summary.get("secondary_score", 0))
	var detail_text := "下一件优先：%s。%s" % [next_name if next_name != "" else "看临场奖励", reason]
	if secondary_score >= 3:
		detail_text += "  备选路线：%s。" % secondary_name
	var detail := UIHelper.make_label(box, detail_text, 14, Color(0.83, 0.76, 0.62))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _reward_card(parent: Control, item_id: String) -> void:
	var item_def: Dictionary = RunManager.item_db.get_item(item_id)
	if item_def.is_empty():
		return

	var advice := RunManager.get_reward_advice(item_id)
	var rarity: String = item_def.get("rarity", "common")
	var r_color: Color = UIHelper.rarity_color(rarity)
	var r_glow: Color = UIHelper.rarity_glow(rarity)

	var card_outer := UIHelper.make_card_with_frame(parent, rarity, Vector2(292, 382))

	var card_inner := VBoxContainer.new()
	card_inner.add_theme_constant_override("separation", 6)
	card_inner.alignment = BoxContainer.ALIGNMENT_CENTER
	card_outer.add_child(card_inner)

	var icon_container := CenterContainer.new()
	card_inner.add_child(icon_container)
	var icon_path: String = UIHelper.get_item_icon_path(item_id)
	var icon := UIHelper.make_texture(icon_container, icon_path, Vector2(70, 70))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	var name_text: String = item_def.get("name", item_id)
	var rarity_text: String = UIHelper.rarity_display_name(rarity)
	var name_label := UIHelper.make_label(card_inner, "%s  [%s]" % [name_text, rarity_text], 19, Color("#3d2b1a"))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD

	var advice_label := UIHelper.make_label(card_inner, str(advice.get("label", "通用补强")), 13, _advice_color(str(advice.get("tone", "neutral"))))
	advice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.6, 0.5, 0.35, 0.5)
	sep_style.set_content_margin_all(0)
	sep.add_theme_stylebox_override("separator", sep_style)
	card_inner.add_child(sep)

	var desc: String = item_def.get("description", "")
	var desc_label := UIHelper.make_label(card_inner, desc, 14, Color("#4a3520"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_label.custom_minimum_size = Vector2(252, 52)

	var advice_text := UIHelper.make_label(card_inner, "路线建议：%s" % str(advice.get("text", "泛用收益，适合作为过渡件。")), 13, Color("#5b4428"))
	advice_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	advice_text.custom_minimum_size = Vector2(252, 42)

	var hint: String = _synergy_hint(item_def)
	if hint != "":
		var hint_label := UIHelper.make_label(card_inner, "连携：%s" % hint, 13, Color("#2f6f36"))
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		hint_label.custom_minimum_size = Vector2(252, 32)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_inner.add_child(spacer)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 6)
	card_inner.add_child(btn_box)

	var btn_add := UIHelper.make_green_button(btn_box, "放入背包", Vector2(232, 36))
	btn_add.pressed.connect(func():
		RunManager.add_reward_to_backpack(item_id)
		RunManager.continue_after_reward()
	)

	var btn_sell := UIHelper.make_wood_button(btn_box, "出售换金币", Vector2(232, 36))
	btn_sell.pressed.connect(func():
		RunManager.sell_reward(item_id)
		RunManager.continue_after_reward()
	)

	var btn_discard := UIHelper.make_red_button(btn_box, "跳过", Vector2(232, 36))
	btn_discard.pressed.connect(func():
		RunManager.continue_after_reward()
	)

	if rarity == "epic":
		var tween := create_tween()
		tween.set_loops()
		tween.tween_property(card_outer, "modulate", Color(1.2, 1.1, 1.3), 0.8).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card_outer, "modulate", Color(1.0, 1.0, 1.0), 0.8).set_trans(Tween.TRANS_SINE)


func _synergy_hint(item_def: Dictionary) -> String:
	var tags: Array = item_def.get("tags", [])
	if tags.is_empty():
		return ""
	var hints := {
		"weapon": "和护甲搭配时，攻防更均衡。",
		"armor": "让武器有更多回合打输出。",
		"potion": "适合作为续航与保底。",
		"rune": "贴着武器摆放，收益更高。",
		"poison_bottle": "同类相邻时，中毒叠得更快。",
		"bell": "同一行武器会一起吃到加成。",
		"emerald": "相邻增伤让它成为很强的支援宝石。"
	}
	for tag in tags:
		if hints.has(tag):
			return str(hints[tag])
	return "相邻摆放通常能解锁额外收益。"


func _advice_color(tone: String) -> Color:
	match tone:
		"primary":
			return Color("#2f6f36")
		"pivot":
			return Color("#8a5a13")
		"setup":
			return Color("#2f5f85")
		_:
			return Color("#5a4a32")





