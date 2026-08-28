extends Control

const COMBAT_SCRIPT := preload("res://scripts/battle/CombatResolver.gd")
const EFFECT_PLAYER_SCRIPT := preload("res://scripts/battle/BattleEffectPlayer.gd")

var resolver
var effect_player: BattleEffectPlayer
var turn_timer: Timer
var hero_hp_bar: Control
var hero_hp_label: Label
var hero_armor_label: Label
var hero_stats_label: Label
var enemy_hp_bar: Control
var enemy_hp_label: Label
var enemy_armor_label: Label
var enemy_burn_icon: TextureRect
var enemy_burn_label: Label
var enemy_poison_icon: TextureRect
var enemy_poison_label: Label
var enemy_intent_label: Label
var enemy_intent_bubble: PanelContainer
var turn_label: Label
var arena_status: Label
var log_box: VBoxContainer
var log_empty_label: Label
var summary_label: Label
var backpack_grid: HBoxContainer
var combo_tip_label: Label
var scan_panel: PanelContainer
var log_panel: PanelContainer
var summary_panel: PanelContainer
var finished = false
var speed = 1.0

var event_queue: Array = []
var is_playing: bool = false
var hero_hp_replay: int = 0
var enemy_hp_replay: int = 0
var hero_panel: Node2D
var enemy_panel: Node2D
var stage_panel: Control
var backpack_slots: Dictionary = {}
var _scan_items: Array = []


func _ready() -> void:
	UIHelper.apply_theme(self)
	resolver = COMBAT_SCRIPT.new()
	resolver.start_battle()
	_build()
	effect_player = EFFECT_PLAYER_SCRIPT.new()
	add_child(effect_player)
	effect_player.setup(hero_panel, enemy_panel, stage_panel,
			hero_hp_bar, enemy_hp_bar, enemy_burn_icon, enemy_poison_icon)
	_connect_events()
	_refresh_all()
	turn_timer = Timer.new()
	turn_timer.wait_time = 1.15
	turn_timer.timeout.connect(_resolve_turn)
	add_child(turn_timer)
	turn_timer.start()


func _exit_tree() -> void:
	_disconnect_events()
	if is_instance_valid(turn_timer):
		turn_timer.stop()
	if is_instance_valid(effect_player):
		effect_player.clear_synergy_lines()


func _build() -> void:
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_battle.png")
	UIHelper.make_overlay(self, 0.18)
	_make_vignette()

	stage_panel = Control.new()
	stage_panel.position = Vector2.ZERO
	stage_panel.size = Vector2(1280, 720)
	add_child(stage_panel)

	var ground := ColorRect.new()
	ground.color = Color(0.08, 0.06, 0.035, 0.35)
	ground.position = Vector2(0, 500)
	ground.size = Vector2(1280, 92)
	stage_panel.add_child(ground)

	hero_panel = _actor_panel("勇者", true)
	hero_panel.position = Vector2(330, 510)
	stage_panel.add_child(hero_panel)
	enemy_panel = _actor_panel(str(GameState.current_enemy.get("name", "敌人")), false, str(GameState.current_enemy.get("id", "")))
	enemy_panel.position = Vector2(900, 510)
	stage_panel.add_child(enemy_panel)

	_build_top_bar()
	_build_status_panels()
	_build_intent_bubble()
	_build_log_panel()
	_build_scan_bar()
	_build_bottom_bar()


func _make_vignette() -> void:
	var top_shadow := ColorRect.new()
	top_shadow.color = Color(0, 0, 0, 0.16)
	top_shadow.position = Vector2(0, 0)
	top_shadow.size = Vector2(1280, 96)
	add_child(top_shadow)
	var bottom_shadow := ColorRect.new()
	bottom_shadow.color = Color(0, 0, 0, 0.30)
	bottom_shadow.position = Vector2(0, 590)
	bottom_shadow.size = Vector2(1280, 130)
	add_child(bottom_shadow)


func _build_top_bar() -> void:
	var top_panel := UIHelper.make_panel(self, Vector2(460, 16), Vector2(360, 48), Color("#2B1D13", 0.54), Color("#B8874A", 0.72), 10)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	top_panel.add_child(box)
	turn_label = UIHelper.make_label(box, "回合 0/10", 20, Color("#f7e7bf"))
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIHelper.apply_label_shadow(turn_label)
	arena_status = UIHelper.make_label(box, "路线：火焰爆发", 14, Color("#d8cfb8"))
	arena_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena_status.clip_text = true
	UIHelper.apply_label_shadow(arena_status)


func _build_status_panels() -> void:
	var hero_stat_panel := UIHelper.make_panel(self, Vector2(24, 24), Vector2(260, 82), Color("#2B1D13", 0.58), Color("#B8874A", 0.78), 10)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 9)
	hero_stat_panel.add_child(hero_row)
	UIHelper.make_round_icon(hero_row, "勇")
	var hero_box := VBoxContainer.new()
	hero_box.custom_minimum_size = Vector2(180, 58)
	hero_box.add_theme_constant_override("separation", 1)
	hero_row.add_child(hero_box)
	var hero_name := UIHelper.make_label(hero_box, "勇者", 18, Color("#f7e7bf"))
	UIHelper.apply_label_shadow(hero_name)
	hero_hp_bar = UIHelper.make_hp_bar(hero_box, 90, 90, Color("#C9473D"), Vector2(174, 13))
	hero_hp_bar.size = Vector2(174, 13)
	hero_hp_label = UIHelper.make_label(hero_box, "HP 90/90", 12, Color("#f5e6c8"))
	UIHelper.apply_label_shadow(hero_hp_label)
	hero_armor_label = UIHelper.make_label(hero_box, "护甲 0", 12, Color("#9fb4ca"))
	UIHelper.apply_label_shadow(hero_armor_label)
	hero_stats_label = UIHelper.make_label(hero_box, "暴击 8%  闪避 3%", 11, Color("#cdbf9f"))
	UIHelper.apply_label_shadow(hero_stats_label)

	var enemy_stat_panel := UIHelper.make_panel(self, Vector2(996, 24), Vector2(260, 82), Color("#2B1D13", 0.58), Color("#B8874A", 0.78), 10)
	var enemy_row := HBoxContainer.new()
	enemy_row.add_theme_constant_override("separation", 9)
	enemy_stat_panel.add_child(enemy_row)
	var enemy_box := VBoxContainer.new()
	enemy_box.custom_minimum_size = Vector2(180, 58)
	enemy_box.add_theme_constant_override("separation", 1)
	enemy_row.add_child(enemy_box)
	var enemy_name := UIHelper.make_label(enemy_box, str(GameState.current_enemy.get("name", "敌人")), 18, Color("#f7e7bf"))
	UIHelper.apply_label_shadow(enemy_name)
	enemy_hp_bar = UIHelper.make_hp_bar(enemy_box, 70, 70, Color("#B94A42"), Vector2(174, 13))
	enemy_hp_bar.size = Vector2(174, 13)
	enemy_hp_label = UIHelper.make_label(enemy_box, "HP 70/70", 12, Color("#f5e6c8"))
	UIHelper.apply_label_shadow(enemy_hp_label)
	enemy_armor_label = UIHelper.make_label(enemy_box, "护甲 0", 12, Color("#9fb4ca"))
	UIHelper.apply_label_shadow(enemy_armor_label)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 6)
	enemy_box.add_child(status_row)
	enemy_burn_icon = UIHelper.make_texture(status_row, "res://assets/sprites/items/fire_rune.png", Vector2(18, 18))
	enemy_burn_icon.visible = false
	enemy_burn_label = UIHelper.make_label(status_row, "0", 12, Color("#ff8a3d"))
	UIHelper.apply_label_shadow(enemy_burn_label)
	enemy_burn_label.visible = false
	enemy_poison_icon = UIHelper.make_texture(status_row, "res://assets/sprites/items/poison_bottle.png", Vector2(18, 18))
	enemy_poison_icon.visible = false
	enemy_poison_label = UIHelper.make_label(status_row, "0", 12, Color("#8bdc5c"))
	UIHelper.apply_label_shadow(enemy_poison_label)
	enemy_poison_label.visible = false
	UIHelper.make_round_icon(enemy_row, "敌")


func _build_intent_bubble() -> void:
	var bubble := UIHelper.make_panel(self, Vector2(862, 178), Vector2(250, 58), Color("#2B1D13", 0.38), Color("#B8874A", 0.28), 12)
	enemy_intent_bubble = bubble
	_add_panel_texture(bubble, "res://art/ui/intent_bubble.png", Vector2(250, 58))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bubble.add_child(row)
	var icon := Label.new()
	icon.text = "!"
	icon.custom_minimum_size = Vector2(30, 34)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 22)
	icon.add_theme_color_override("font_color", Color("#ffb4a3"))
	UIHelper.apply_label_shadow(icon)
	row.add_child(icon)
	enemy_intent_label = UIHelper.make_label(row, "下回合：观察", 16, Color("#f7e7bf"))
	enemy_intent_label.custom_minimum_size = Vector2(190, 34)
	enemy_intent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	enemy_intent_label.clip_text = true
	UIHelper.apply_label_shadow(enemy_intent_label)


func _build_log_panel() -> void:
	log_panel = UIHelper.make_panel(self, Vector2(940, 455), Vector2(300, 90), Color("#2B1D13", 0.42), Color("#B8874A", 0.22), 8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	log_panel.add_child(box)
	log_box = VBoxContainer.new()
	log_box.custom_minimum_size = Vector2(276, 66)
	box.add_child(log_box)
	log_empty_label = Label.new()
	log_empty_label.text = "等待本回合物品触发..."
	log_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_empty_label.add_theme_font_size_override("font_size", 14)
	log_empty_label.add_theme_color_override("font_color", Color("#d8cfb8"))
	UIHelper.apply_label_shadow(log_empty_label)
	log_box.add_child(log_empty_label)


func _build_scan_bar() -> void:
	combo_tip_label = UIHelper.make_label(self, "本回合行动", 16, Color("#f5e6c8"))
	combo_tip_label.position = Vector2(250, 552)
	combo_tip_label.size = Vector2(780, 26)
	combo_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIHelper.apply_label_shadow(combo_tip_label)
	scan_panel = UIHelper.make_panel(self, Vector2(250, 585), Vector2(780, 64), Color("#2B1D13", 0.52), Color("#B8874A", 0.58), 10)
	backpack_grid = HBoxContainer.new()
	backpack_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	backpack_grid.add_theme_constant_override("separation", 3)
	scan_panel.add_child(backpack_grid)


func _build_bottom_bar() -> void:
	var bottom_bar := Control.new()
	bottom_bar.position = Vector2(342, 655)
	bottom_bar.size = Vector2(596, 55)
	add_child(bottom_bar)
	var bottom = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.position = Vector2(0, 6)
	bottom.size = Vector2(596, 44)
	bottom_bar.add_child(bottom)
	var pause = UIHelper.make_hud_button(bottom, "暂停", Vector2(104, 42), Color("#6B482D"), Color("#9A714A"))
	pause.pressed.connect(func():
		if is_instance_valid(turn_timer):
			turn_timer.paused = not turn_timer.paused
			_show_combo_tip("已暂停，点击下一回合可手动推进。" if turn_timer.paused else "自动战斗继续。", Color("#f5e6c8"))
	)
	var speed_button = UIHelper.make_hud_button(bottom, "2倍速", Vector2(96, 42), Color("#6B482D"), Color("#9A714A"))
	speed_button.pressed.connect(func():
		speed = 2.0 if speed == 1.0 else 1.0
		if is_instance_valid(turn_timer):
			turn_timer.wait_time = 1.15 / speed
		if is_instance_valid(speed_button):
			speed_button.text = "1倍速" if speed > 1.0 else "2倍速"
	)
	var next_turn = UIHelper.make_hud_button(bottom, "下一回合", Vector2(132, 42), Color("#3F7D35"), Color("#6AA35B"))
	next_turn.pressed.connect(func():
		if not finished and is_instance_valid(turn_timer):
			turn_timer.paused = true
			_resolve_turn()
	)
	summary_panel = UIHelper.make_panel(self, Vector2(1038, 588), Vector2(202, 38), Color("#2B1D13", 0.36), Color("#B8874A", 0.18), 8)
	summary_label = UIHelper.make_label(summary_panel, "本回合：伤害 0 / 护甲 0", 12, Color("#cfd7b3"))
	summary_label.size = Vector2(180, 18)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIHelper.apply_label_shadow(summary_label)
	var end = UIHelper.make_hud_button(bottom, "放弃", Vector2(96, 42), Color("#7A302D"), Color("#9B3A3A"))
	end.pressed.connect(func():
		if not finished:
			finished = true
			RunManager.lose_battle("forfeit")
	)


func _actor_panel(name: String, is_hero: bool, enemy_id: String = "") -> Node2D:
	var root := Node2D.new()
	root.name = "HeroCombatant" if is_hero else "EnemyCombatant"
	root.set_meta("combatant_size", Vector2(250, 300))

	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.color = Color(0, 0, 0, 0.34)
	shadow.polygon = PackedVector2Array([
		Vector2(-92, 0), Vector2(-66, -10), Vector2(0, -16), Vector2(66, -10),
		Vector2(92, 0), Vector2(66, 10), Vector2(0, 16), Vector2(-66, 10)
	])
	shadow.z_index = 0
	root.add_child(shadow)

	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	var sprite_path := _combatant_sprite_path(is_hero, enemy_id)
	sprite.texture = load(sprite_path)
	if sprite.texture:
		var target_height := 288.0 if is_hero else 270.0
		var scale_value := target_height / maxf(1.0, float(sprite.texture.get_height()))
		sprite.scale = Vector2(scale_value, scale_value)
		sprite.position = Vector2(0, -float(sprite.texture.get_height()) * scale_value * 0.5)
		if not is_hero:
			sprite.flip_h = true
	sprite.z_index = 2
	root.add_child(sprite)

	var label := Label.new()
	label.name = "NameLabel"
	label.text = name
	label.position = Vector2(-120, 12)
	label.size = Vector2(240, 32)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#f5e6c8"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.z_index = 3
	root.add_child(label)
	return root


func _combatant_sprite_path(is_hero: bool, enemy_id: String = "") -> String:
	if is_hero:
		var final_hero := UIHelper.get_character_sprite_path("swordsman", "battle")
		if ResourceLoader.exists(final_hero):
			return final_hero
		return "res://assets/sprites/generated_cutouts/hero_swordsman_battle_cutout_cropped.png"
	var base_path := UIHelper.get_enemy_sprite_path(enemy_id)
	if base_path.begins_with("res://art/enemies/"):
		return base_path
	var file_name := base_path.get_file().get_basename()
	var cutout_path := "res://assets/sprites/generated_cutouts/%s_cutout_cropped.png" % file_name
	return cutout_path if ResourceLoader.exists(cutout_path) else base_path


func _add_panel_texture(parent: Control, texture_path: String, size: Vector2) -> void:
	if not ResourceLoader.exists(texture_path):
		return
	var texture := TextureRect.new()
	texture.texture = load(texture_path)
	texture.size = size
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_SCALE
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(texture)
	parent.move_child(texture, 0)


func _connect_events() -> void:
	if not EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.connect(_on_damage_dealt)
	if not EventBus.damage_taken.is_connected(_on_damage_taken):
		EventBus.damage_taken.connect(_on_damage_taken)
	if not EventBus.armor_gained.is_connected(_on_armor_gained):
		EventBus.armor_gained.connect(_on_armor_gained)
	if not EventBus.burn_applied.is_connected(_on_burn_applied):
		EventBus.burn_applied.connect(_on_burn_applied)
	if not EventBus.poison_applied.is_connected(_on_poison_applied):
		EventBus.poison_applied.connect(_on_poison_applied)
	if not EventBus.item_triggered.is_connected(_on_item_triggered):
		EventBus.item_triggered.connect(_on_item_triggered)
	if not EventBus.synergy_triggered.is_connected(_on_synergy_triggered):
		EventBus.synergy_triggered.connect(_on_synergy_triggered)
	if not EventBus.turn_started.is_connected(_on_turn_started):
		EventBus.turn_started.connect(_on_turn_started)
	if not EventBus.turn_ended.is_connected(_on_turn_ended):
		EventBus.turn_ended.connect(_on_turn_ended)


func _disconnect_events() -> void:
	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	if EventBus.damage_taken.is_connected(_on_damage_taken):
		EventBus.damage_taken.disconnect(_on_damage_taken)
	if EventBus.armor_gained.is_connected(_on_armor_gained):
		EventBus.armor_gained.disconnect(_on_armor_gained)
	if EventBus.burn_applied.is_connected(_on_burn_applied):
		EventBus.burn_applied.disconnect(_on_burn_applied)
	if EventBus.poison_applied.is_connected(_on_poison_applied):
		EventBus.poison_applied.disconnect(_on_poison_applied)
	if EventBus.item_triggered.is_connected(_on_item_triggered):
		EventBus.item_triggered.disconnect(_on_item_triggered)
	if EventBus.synergy_triggered.is_connected(_on_synergy_triggered):
		EventBus.synergy_triggered.disconnect(_on_synergy_triggered)
	if EventBus.turn_started.is_connected(_on_turn_started):
		EventBus.turn_started.disconnect(_on_turn_started)
	if EventBus.turn_ended.is_connected(_on_turn_ended):
		EventBus.turn_ended.disconnect(_on_turn_ended)


func _on_damage_dealt(amount: int, target: String, source: String) -> void:
	if is_playing:
		event_queue.append({"type": "damage_dealt", "amount": amount, "target": target, "source": source})
		return
	_add_log(source + " 对" + ("敌人" if target == "enemy" else "目标") + "造成 " + str(amount))


func _on_damage_taken(amount: int, source: String) -> void:
	if is_playing:
		event_queue.append({"type": "damage_taken", "amount": amount, "source": source})
		return
	_add_log("受到 " + str(amount) + " 点伤害：" + source)


func _on_armor_gained(amount: int, owner: String, source: String) -> void:
	if is_playing:
		event_queue.append({"type": "armor_gained", "amount": amount, "owner": owner, "source": source})
		return
	_add_log(("勇者" if owner == "hero" else "敌人") + "护甲 +" + str(amount) + "：" + source)


func _on_burn_applied(amount: int, _target: String, source: String) -> void:
	if is_playing:
		event_queue.append({"type": "burn_applied", "amount": amount, "target": "enemy", "source": source})
		return
	_add_log(source + " 施加燃烧 +" + str(amount))


func _on_poison_applied(amount: int, _target: String, source: String) -> void:
	if is_playing:
		event_queue.append({"type": "poison_applied", "amount": amount, "target": "enemy", "source": source})
		return
	_add_log(source + " 施加中毒 +" + str(amount))


func _on_item_triggered(item_name: String, text: String, grid_pos: Vector2i) -> void:
	if is_playing:
		event_queue.append({"type": "item_triggered", "item_name": item_name, "text": text, "grid_pos": grid_pos})
		return
	_add_log(item_name + "：" + text)


func _on_synergy_triggered(text: String, from_pos: Vector2i, to_pos: Vector2i) -> void:
	if is_playing:
		event_queue.append({"type": "synergy_triggered", "text": text, "from_pos": from_pos, "to_pos": to_pos})
		return
	_add_log("连携：" + text)


func _on_turn_started(turn: int) -> void:
	if is_playing:
		event_queue.append({"type": "turn_started", "turn": turn})
		return
	_add_log("回合 " + str(turn) + " 开始")


func _on_turn_ended(turn: int) -> void:
	if is_playing:
		event_queue.append({"type": "turn_ended", "turn": turn})
		return
	_add_log("回合 " + str(turn) + " 结束")


func _resolve_turn() -> void:
	if finished or is_playing:
		return
	is_playing = true
	hero_hp_replay = int(GameState.hero.get("hp", 0))
	enemy_hp_replay = int(GameState.current_enemy.get("hp", 0))
	var result: Dictionary = resolver.resolve_next_turn()
	event_queue = result.get("events", []).duplicate(true)
	_refresh_all()
	if is_instance_valid(turn_timer):
		turn_timer.paused = true
	await _play_queued_events()
	_update_summary(result.get("summary", {}))
	_refresh_all()
	is_playing = false
	if is_instance_valid(turn_timer):
		turn_timer.paused = false
	match str(result.get("state", "running")):
		"won":
			finished = true
			if is_instance_valid(turn_timer):
				turn_timer.stop()
			_show_combo_tip("战斗胜利！正在结算奖励...", Color("#ffe6a3"))
			await get_tree().create_timer(0.7).timeout
			if is_inside_tree():
				RunManager.complete_battle()
		"lost":
			finished = true
			if is_instance_valid(turn_timer):
				turn_timer.stop()
			_show_combo_tip("勇者倒下了...", Color("#ff9a9a"))
			await get_tree().create_timer(0.7).timeout
			if is_inside_tree():
				RunManager.lose_battle("defeat")


func _play_queued_events() -> void:
	var events = event_queue.duplicate(true)
	event_queue.clear()
	for event in events:
		await _play_event(event)
		await get_tree().create_timer(0.28 / speed).timeout


func _play_event(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	match event_type:
		"turn_started":
			_add_log("回合 " + str(event.get("turn", 0)) + " 开始")
			_show_combo_tip("背包开始扫描", Color("#f5e6c8"))
		"turn_ended":
			_add_log("回合 " + str(event.get("turn", 0)) + " 结束")
		"item_triggered":
			var item_name := str(event.get("item_name", ""))
			var text := str(event.get("text", ""))
			var grid_pos: Vector2i = event.get("grid_pos", Vector2i.ZERO)
			_add_log(item_name + "：" + text)
			_highlight_scan_slot(grid_pos)
			_show_combo_tip(_short_trigger_text(item_name, text), _trigger_color(text))
			if is_instance_valid(effect_player):
				effect_player.play_item_trigger(grid_pos)
		"synergy_triggered":
			var syn_text := str(event.get("text", ""))
			var from_pos: Vector2i = event.get("from_pos", Vector2i.ZERO)
			var to_pos: Vector2i = event.get("to_pos", Vector2i.ZERO)
			_add_log("连携：" + syn_text)
			_show_combo_tip(_synergy_short_text(syn_text), _trigger_color(syn_text))
			if is_instance_valid(effect_player):
				effect_player.play_synergy_line(from_pos, to_pos, _trigger_color(syn_text))
		"enemy_attack":
			_show_combo_tip("敌人发动攻击", Color("#ffb4a3"))
		"armor_gained":
			var armor_amount := int(event.get("amount", 0))
			var owner := str(event.get("owner", ""))
			var source := str(event.get("source", ""))
			_add_log(("勇者" if owner == "hero" else "敌人") + " 护甲 +" + str(armor_amount) + "：" + source)
			if is_instance_valid(effect_player):
				effect_player.play_armor(owner, armor_amount)
				effect_player.play_shield(owner)
		"burn_applied":
			var burn_amount := int(event.get("amount", 0))
			var burn_source := str(event.get("source", ""))
			_add_log(burn_source + " 施加燃烧 +" + str(burn_amount))
			_show_combo_tip("火焰附魔！燃烧 +" + str(burn_amount), Color("#ff7a35"))
			if is_instance_valid(effect_player):
				effect_player.play_element_burst("fire")
				effect_player.play_status("enemy", "burn", burn_amount)
		"poison_applied":
			var poison_amount := int(event.get("amount", 0))
			var poison_source := str(event.get("source", ""))
			_add_log(poison_source + " 施加中毒 +" + str(poison_amount))
			_show_combo_tip("毒雾扩散！中毒 +" + str(poison_amount), Color("#8bdc5c"))
			if is_instance_valid(effect_player):
				effect_player.play_element_burst("poison")
				effect_player.play_status("enemy", "poison", poison_amount)
		"heal":
			var heal_amount := int(event.get("amount", 0))
			var heal_source := str(event.get("source", ""))
			var max_hp := int(GameState.hero.get("max_hp", 1))
			hero_hp_replay = mini(max_hp, hero_hp_replay + heal_amount)
			_add_log(heal_source + " 回复 " + str(heal_amount) + " 点生命")
			if is_instance_valid(effect_player):
				effect_player.play_heal("hero", heal_amount)
				effect_player.tween_hp_bar(hero_hp_bar, hero_hp_replay, max_hp)
		"damage_dealt":
			await _play_damage_dealt(event)
		"damage_taken":
			await _play_damage_taken(event)


func _play_damage_dealt(event: Dictionary) -> void:
	var amount := int(event.get("amount", 0))
	var target := str(event.get("target", ""))
	var source := str(event.get("source", ""))
	var is_crit := bool(event.get("crit", false))
	if target != "enemy":
		return
	var enemy_max := int(GameState.current_enemy.get("max_hp", 1))
	enemy_hp_replay = maxi(0, enemy_hp_replay - amount)
	if source == "中毒" or source == "燃烧":
		var status_type := "poison" if source == "中毒" else "burn"
		_add_log(source + " 结算 -" + str(amount))
		if is_instance_valid(effect_player):
			effect_player.play_status_tick(status_type, amount)
			effect_player.tween_hp_bar(enemy_hp_bar, enemy_hp_replay, enemy_max)
		return
	_add_log(source + " 对敌人造成 " + str(amount))
	if is_instance_valid(effect_player):
		if source == "剑士·横扫":
			var row_weapons := _best_row_weapon_count()
			effect_player.play_sweep(row_weapons)
			_show_combo_tip("剑士·横扫！同排武器 x" + str(row_weapons), Color("#ffe6a3"))
		elif source == "盾反":
			effect_player.play_counter()
			_show_combo_tip("反击！", Color("#9bd7ff"))
		else:
			effect_player.play_attack_lunge("hero")
			await get_tree().create_timer(0.22 / speed).timeout
			effect_player.play_weapon_arc(_element_for_source(source, is_crit))
		effect_player.play_hit("enemy", amount, is_crit)
		effect_player.tween_hp_bar(enemy_hp_bar, enemy_hp_replay, enemy_max)
		if is_crit or amount >= 10:
			effect_player.play_screen_shake(5.0 if is_crit else 3.5)


func _play_damage_taken(event: Dictionary) -> void:
	var amount := int(event.get("amount", 0))
	var source := str(event.get("source", ""))
	if amount == 0 and source == "闪避":
		_add_log("闪避了攻击！")
		_show_combo_tip("闪避！", Color("#d5f5ff"))
		if is_instance_valid(effect_player):
			effect_player.play_dodge("hero")
		return
	var hero_max := int(GameState.hero.get("max_hp", 1))
	hero_hp_replay = maxi(0, hero_hp_replay - amount)
	_add_log("受到 " + str(amount) + " 点伤害：" + source)
	if is_instance_valid(effect_player):
		effect_player.play_attack_lunge("enemy")
		await get_tree().create_timer(0.22 / speed).timeout
		if amount <= 0:
			effect_player.play_block("hero")
			_show_combo_tip("护甲吸收！", Color("#9bd7ff"))
		else:
			effect_player.play_hit("hero", amount, false)
		effect_player.tween_hp_bar(hero_hp_bar, hero_hp_replay, hero_max)
		if amount >= 10:
			effect_player.play_screen_shake(4.0)


func _refresh_all() -> void:
	if not is_instance_valid(turn_label) or not is_instance_valid(arena_status):
		return
	var summary := RunManager.get_build_summary()
	turn_label.text = "回合 %d/10 · %s" % [resolver.turn, str(summary.get("route_name", "火焰爆发"))]
	if not is_playing and (not turn_timer or not turn_timer.paused):
		arena_status.text = "敌人意图：" + resolver.get_enemy_intent_text()

	var hero_hp = int(GameState.hero.get("hp", 0))
	var hero_max_hp = int(GameState.hero.get("max_hp", 1))
	var hero_armor = int(GameState.hero.get("armor", 0))
	_refresh_hp_bar(hero_hp_bar, hero_hp, hero_max_hp)
	if is_instance_valid(hero_hp_label):
		hero_hp_label.text = "HP %d/%d" % [hero_hp, hero_max_hp]
	if is_instance_valid(hero_armor_label):
		hero_armor_label.text = "护甲 %d" % hero_armor
	if is_instance_valid(hero_stats_label):
		hero_stats_label.text = "暴击 %d%%  闪避 %d%%" % [
			int(float(GameState.hero.get("crit_rate", 0.0)) * 100),
			int(float(GameState.hero.get("dodge_rate", 0.0)) * 100)
		]

	var enemy_hp = int(GameState.current_enemy.get("hp", 0))
	var enemy_max_hp = int(GameState.current_enemy.get("max_hp", 1))
	var enemy_armor = int(GameState.current_enemy.get("armor", 0))
	_refresh_hp_bar(enemy_hp_bar, enemy_hp, enemy_max_hp)
	if is_instance_valid(enemy_hp_label):
		enemy_hp_label.text = "HP %d/%d" % [enemy_hp, enemy_max_hp]
	if is_instance_valid(enemy_armor_label):
		enemy_armor_label.text = "护甲 %d" % enemy_armor
	var burn_stacks = int(GameState.current_enemy.get("burn_stacks", 0))
	var poison_stacks = int(GameState.current_enemy.get("poison_stacks", 0))
	if is_instance_valid(enemy_burn_icon):
		enemy_burn_icon.visible = burn_stacks > 0
	if is_instance_valid(enemy_burn_label):
		enemy_burn_label.text = str(burn_stacks)
		enemy_burn_label.visible = burn_stacks > 0
	if is_instance_valid(enemy_poison_icon):
		enemy_poison_icon.visible = poison_stacks > 0
	if is_instance_valid(enemy_poison_label):
		enemy_poison_label.text = str(poison_stacks)
		enemy_poison_label.visible = poison_stacks > 0
	if is_instance_valid(enemy_intent_label):
		enemy_intent_label.text = "下一行动：" + resolver.get_enemy_intent_text()
	_refresh_backpack()


func _refresh_hp_bar(bar: Control, current: int, max_val: int) -> void:
	if not is_instance_valid(bar):
		return
	for child in bar.get_children():
		if child is ColorRect and child.name == "hp_fill":
			var ratio = clampf(float(current) / maxf(1.0, float(max_val)), 0.0, 1.0)
			child.size = Vector2(bar.size.x * ratio, bar.size.y)
		if child is Label:
			child.text = str(current) + "/" + str(max_val)


func _refresh_backpack() -> void:
	if not is_instance_valid(backpack_grid):
		return
	for child in backpack_grid.get_children():
		backpack_grid.remove_child(child)
		child.queue_free()
	backpack_slots.clear()
	_scan_items = RunManager.backpack_manager.sorted_items(GameState.backpack)
	var max_items := mini(12, _scan_items.size())
	for index in range(max_items):
		var item: Dictionary = _scan_items[index]
		var item_id := str(item.get("item_id", ""))
		var item_def := RunManager.item_db.get_item(item_id)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(46, 46)
		slot.pivot_offset = Vector2(23, 23)
		_apply_scan_slot_style(slot, false)
		var inner := Control.new()
		inner.custom_minimum_size = Vector2(42, 42)
		slot.add_child(inner)
		var icon := UIHelper.make_texture(inner, UIHelper.get_item_icon_path(item_id), Vector2(42, 42))
		icon.position = Vector2(0, 0)
		icon.tooltip_text = str(item_def.get("name", item_id))
		backpack_grid.add_child(slot)
		backpack_slots["%d_%d" % [int(item.get("x", 0)), int(item.get("y", 0))]] = slot
		if index < max_items - 1:
			var arrow := Label.new()
			arrow.text = "->"
			arrow.custom_minimum_size = Vector2(18, 42)
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arrow.add_theme_font_size_override("font_size", 14)
			arrow.add_theme_color_override("font_color", Color("#dbc790", 0.72))
			UIHelper.apply_label_shadow(arrow)
			backpack_grid.add_child(arrow)
	if is_instance_valid(effect_player):
		effect_player.set_backpack_slots(backpack_slots)


func _apply_scan_slot_style(slot: PanelContainer, active: bool) -> void:
	var texture_path := "res://art/ui/scan_slot_active.png" if active else "res://art/ui/scan_slot.png"
	if ResourceLoader.exists(texture_path):
		var style := StyleBoxTexture.new()
		style.texture = load(texture_path)
		style.set_texture_margin_all(8)
		style.set_content_margin_all(2)
		slot.add_theme_stylebox_override("panel", style)
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2B1D13", 0.74 if active else 0.54)
	style.border_color = Color("#f1c35d", 0.96) if active else Color("#B8874A", 0.54)
	style.set_border_width_all(2 if active else 1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(2)
	style.shadow_color = Color("#f1c35d", 0.42) if active else Color(0, 0, 0, 0)
	style.shadow_size = 8 if active else 0
	slot.add_theme_stylebox_override("panel", style)


func _short_log_text(text: String) -> String:
	if text.length() <= 16:
		return text
	return text.substr(0, 16) + "..."


func _log_color(text: String) -> Color:
	if text.find("燃烧") >= 0 or text.find("火") >= 0:
		return Color("#ff9b55")
	if text.find("中毒") >= 0 or text.find("毒") >= 0:
		return Color("#9be46a")
	if text.find("暴击") >= 0:
		return Color("#ffe16a")
	if text.find("格挡") >= 0 or text.find("护甲") >= 0:
		return Color("#9bd7ff")
	return Color("#d8cfb8")


func _highlight_scan_slot(grid_pos: Vector2i) -> void:
	var key := "%d_%d" % [grid_pos.x, grid_pos.y]
	var slot := backpack_slots.get(key, null) as PanelContainer
	if not is_instance_valid(slot):
		return
	_apply_scan_slot_style(slot, true)
	var tween := create_tween()
	tween.tween_property(slot, "scale", Vector2(1.18, 1.18), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(slot, "position:y", -8.0, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(slot, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(slot, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _apply_scan_slot_style(slot, false))


func _show_combo_tip(text: String, color: Color) -> void:
	if not is_instance_valid(combo_tip_label):
		return
	combo_tip_label.text = text
	combo_tip_label.add_theme_color_override("font_color", color)
	combo_tip_label.modulate.a = 0.0
	combo_tip_label.position.y = 558
	var tween := create_tween()
	tween.tween_property(combo_tip_label, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(combo_tip_label, "position:y", 548.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(combo_tip_label, "position:y", 540.0, 0.35).set_delay(0.7)
	tween.parallel().tween_property(combo_tip_label, "modulate:a", 0.0, 0.35)


func _short_trigger_text(item_name: String, text: String) -> String:
	if item_name == "剑士·横扫":
		return "剑士·横扫准备！"
	if text.find("燃烧") >= 0:
		return item_name + "：火焰附魔！"
	if text.find("中毒") >= 0:
		return item_name + "：毒雾扩散！"
	if text.find("护甲") >= 0:
		return item_name + "：护盾展开！"
	if text.find("暴击") >= 0:
		return item_name + "：暴击！"
	return item_name + " 触发"


func _synergy_short_text(text: String) -> String:
	if text.find("火") >= 0:
		return "连携：火焰附魔！"
	if text.find("绿宝石") >= 0:
		return "连携：宝石强化！"
	if text.find("铃") >= 0:
		return "连携：同排鼓舞！"
	if text.find("钥匙") >= 0:
		return "连携：钥匙强化下一击！"
	if text.find("毒") >= 0:
		return "连携：毒物共鸣！"
	return "连携触发！"


func _trigger_color(text: String) -> Color:
	if text.find("火") >= 0 or text.find("燃烧") >= 0:
		return Color("#ff8a3d")
	if text.find("毒") >= 0 or text.find("中毒") >= 0:
		return Color("#8bdc5c")
	if text.find("铃") >= 0 or text.find("钥匙") >= 0 or text.find("暴击") >= 0:
		return Color("#ffe16a")
	if text.find("护甲") >= 0 or text.find("盾") >= 0:
		return Color("#9bd7ff")
	return Color("#f5e6c8")


func _element_for_source(source: String, is_crit: bool) -> String:
	if source.find("火") >= 0 or source.find("炼狱") >= 0:
		return "fire"
	if source.find("毒") >= 0:
		return "poison"
	if is_crit:
		return "crit"
	return "slash"


func _best_row_weapon_count() -> int:
	var best := 0
	for row in range(5):
		var count := 0
		for item in GameState.backpack.get("items", []):
			if int(item.get("y", -1)) != row:
				continue
			var item_def := RunManager.item_db.get_item(str(item.get("item_id", "")))
			if item_def.get("tags", []).has("weapon"):
				count += 1
		best = maxi(best, count)
	return best


func _add_log(text: String) -> void:
	if not is_inside_tree() or not is_instance_valid(log_box):
		return
	if is_instance_valid(log_empty_label):
		log_box.remove_child(log_empty_label)
		log_empty_label.queue_free()
		log_empty_label = null
	var label = Label.new()
	label.text = _short_log_text(text)
	label.clip_text = true
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", _log_color(text))
	UIHelper.apply_label_shadow(label)
	label.modulate.a = 0.0
	log_box.add_child(label)
	_trim_log_box()
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.18)
	if is_instance_valid(log_panel):
		log_panel.modulate = Color(1.12, 1.08, 0.92, 0.72)
		var panel_tween := create_tween()
		panel_tween.tween_property(log_panel, "modulate", Color(1, 1, 1, 1), 0.4)


func _trim_log_box() -> void:
	if not is_instance_valid(log_box):
		return
	while log_box.get_child_count() > 3:
		var oldest = log_box.get_child(0)
		log_box.remove_child(oldest)
		oldest.queue_free()


func _update_summary(summary: Dictionary) -> void:
	if not is_instance_valid(summary_label):
		return
	if summary.is_empty():
		summary_label.text = "伤害 0  护甲 0  燃烧 0  中毒 0"
		return
	summary_label.text = "伤害 %d  护甲 %d  燃烧 %d  中毒 %d  触发 %d" % [
		int(summary.get("damage", 0)),
		int(summary.get("armor", 0)),
		int(summary.get("burn", 0)),
		int(summary.get("poison", 0)),
		int(summary.get("items", 0))
	]
