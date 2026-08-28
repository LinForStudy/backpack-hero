extends Node
class_name BattleEffectPlayer

## 战斗视觉特效播放器 —— 封装所有 Tween 动画逻辑。
## 由 BattleScene 持有，在事件回放时逐个调用。

var hero_panel: Node2D
var enemy_panel: Node2D
var arena_container: Control          # 战斗舞台区域（用于震屏）
var backpack_slots: Dictionary = {}   # {"x_y": Control} 背包格子引用
var hero_hp_bar: Control
var enemy_hp_bar: Control
var enemy_burn_icon: TextureRect
var enemy_poison_icon: TextureRect

var _synergy_lines: Array[Line2D] = []  # 存活的连携线引用


# ─── 初始化 ───────────────────────────────────────────
func setup(h_panel: Node2D, e_panel: Node2D, arena: Control,
		hp_bar: Control, ep_bar: Control,
		burn_icon: TextureRect, poison_icon: TextureRect) -> void:
	hero_panel = h_panel
	enemy_panel = e_panel
	arena_container = arena
	hero_hp_bar = hp_bar
	enemy_hp_bar = ep_bar
	enemy_burn_icon = burn_icon
	enemy_poison_icon = poison_icon


func set_backpack_slots(slots: Dictionary) -> void:
	backpack_slots = slots


# ─── 飘字 ─────────────────────────────────────────────
func _combatant_size(target_node: Node2D) -> Vector2:
	if target_node != null and target_node.has_meta("combatant_size"):
		return target_node.get_meta("combatant_size")
	return Vector2(250, 300)


func _spawn_float_label(target_node: Node2D, text: String, color: Color, size: int = 26) -> void:
	if not is_instance_valid(target_node) or not is_instance_valid(arena_container):
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.78))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.z_index = 100
	var combatant_size := _combatant_size(target_node)
	label.position = target_node.position + Vector2(-70, -combatant_size.y + 18)
	label.size = Vector2(140, 46)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena_container.add_child(label)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 62, 0.85).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2(1.22, 1.22), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.12)
	tween.tween_callback(label.queue_free)


func _spawn_hit_flash(target_node: Node2D, color: Color, strength: float = 0.8) -> void:
	if not is_instance_valid(target_node) or not is_instance_valid(arena_container):
		return
	var combatant_size := _combatant_size(target_node)
	var flash := ColorRect.new()
	flash.color = Color(color.r, color.g, color.b, 0.28 * strength)
	flash.position = target_node.position + Vector2(-combatant_size.x * 0.5, -combatant_size.y + 18)
	flash.size = combatant_size
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 80
	arena_container.add_child(flash)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "scale", Vector2(1.18, 1.18), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(flash.queue_free)


func play_attack_lunge(attacker: String) -> void:
	var actor := hero_panel if attacker == "hero" else enemy_panel
	var target := enemy_panel if attacker == "hero" else hero_panel
	if not is_instance_valid(actor) or not is_instance_valid(target):
		return
	var home := actor.position
	var windup_dir := -15.0 if attacker == "hero" else 15.0
	var strike_x := target.position.x + (-130.0 if attacker == "hero" else 130.0)
	var strike_pos := Vector2(strike_x, home.y)
	var original_scale := actor.scale
	var tween := create_tween()
	tween.tween_property(actor, "position:x", home.x + windup_dir, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(actor, "scale", original_scale * Vector2(1.06, 0.94), 0.10)
	tween.tween_property(actor, "position", strike_pos, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(actor, "scale", original_scale * Vector2(1.08, 1.02), 0.16)
	tween.tween_interval(0.05)
	tween.tween_property(actor, "position", home, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(actor, "scale", original_scale, 0.18)


func play_hit(target: String, amount: int, is_crit: bool = false) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	if not is_instance_valid(panel):
		return
	var txt := ("暴击 " if is_crit else "-") + str(amount)
	var color := Color("#ff4444") if not is_crit else Color("#ffd700")
	var font_size := 30 if not is_crit else 40
	_spawn_float_label(panel, txt, color, font_size)
	_spawn_hit_flash(panel, color, 1.25 if is_crit else 0.8)

	var original_mod := panel.modulate
	var original_pos := panel.position
	var shake_intensity := 6.0 if not is_crit else 10.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate", Color(1.5, 0.4, 0.4), 0.08)
	tween.tween_property(panel, "position:x", original_pos.x + shake_intensity, 0.04)
	tween.chain().tween_property(panel, "position:x", original_pos.x - shake_intensity, 0.04)
	tween.chain().tween_property(panel, "position:x", original_pos.x + shake_intensity * 0.5, 0.03)
	tween.chain().tween_property(panel, "position:x", original_pos.x, 0.03)
	tween.chain().tween_property(panel, "modulate", original_mod, 0.15)


# ─── 治疗：绿色飘字 + 绿光脉冲 ─────────────────────────
func play_heal(target: String, amount: int) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	if not is_instance_valid(panel):
		return
	_spawn_float_label(panel, "+" + str(amount), Color("#44dd55"), 24)

	var original_mod := panel.modulate
	var tween := create_tween()
	tween.tween_property(panel, "modulate", Color(0.5, 1.4, 0.5), 0.1)
	tween.tween_property(panel, "modulate", original_mod, 0.3)


# ─── 护甲：蓝色飘字 + 蓝色光环 ─────────────────────────
func play_armor(target: String, amount: int) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	if not is_instance_valid(panel):
		return
	_spawn_float_label(panel, "+" + str(amount), Color("#55aaff"), 22)

	var original_mod := panel.modulate
	var tween := create_tween()
	tween.tween_property(panel, "modulate", Color(0.6, 0.7, 1.3), 0.1)
	tween.tween_property(panel, "modulate", original_mod, 0.25)


# ─── 状态施加：图标弹跳 ───────────────────────────────
func play_status(target: String, status_type: String, amount: int) -> void:
	var icon: TextureRect = null
	if status_type == "burn":
		icon = enemy_burn_icon
	elif status_type == "poison":
		icon = enemy_poison_icon
	if not is_instance_valid(icon):
		return
	_spawn_float_label(enemy_panel, "+" + str(amount), Color("#e65c30") if status_type == "burn" else Color("#84cc16"), 20)

	var original_scale := icon.scale
	var tween := create_tween()
	tween.tween_property(icon, "scale", original_scale * 1.6, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "scale", original_scale, 0.15)


# ─── 背包格子高亮 ─────────────────────────────────────
func play_item_trigger(grid_pos: Vector2i) -> void:
	var key := "%d_%d" % [grid_pos.x, grid_pos.y]
	var slot: Control = backpack_slots.get(key, null)
	if not is_instance_valid(slot):
		return
	var original_mod := slot.modulate
	var tween := create_tween()
	tween.tween_property(slot, "modulate", Color(1.6, 1.4, 0.8), 0.1)
	tween.tween_property(slot, "modulate", original_mod, 0.3)


# ─── 连携线发光 ───────────────────────────────────────
func play_synergy_line(from: Vector2i, to: Vector2i, color: Color = Color("#ffdd66")) -> void:
	var key1 := "%d_%d" % [from.x, from.y]
	var key2 := "%d_%d" % [to.x, to.y]
	var slot1: Control = backpack_slots.get(key1, null)
	var slot2: Control = backpack_slots.get(key2, null)
	if not is_instance_valid(slot1) or not is_instance_valid(slot2):
		return
	var pos1 := slot1.get_global_position() + slot1.size * 0.5
	var pos2 := slot2.get_global_position() + slot2.size * 0.5

	var glow := Line2D.new()
	glow.width = 10.0
	glow.default_color = Color(color.r, color.g, color.b, 0.4)
	glow.antialiased = true
	glow.points = PackedVector2Array([pos1, pos2])

	var line := Line2D.new()
	line.width = 3.0
	line.default_color = color
	line.antialiased = true
	line.points = PackedVector2Array([pos1, pos2])

	get_tree().root.add_child(glow)
	get_tree().root.add_child(line)
	_synergy_lines.append(glow)
	_synergy_lines.append(line)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(glow, "modulate:a", 0.0, 0.6).set_delay(0.1)
	tween.tween_property(line, "modulate:a", 0.0, 0.6).set_delay(0.1)
	tween.chain().tween_callback(func():
		if is_instance_valid(glow): glow.queue_free()
		if is_instance_valid(line): line.queue_free()
		_synergy_lines.erase(glow)
		_synergy_lines.erase(line)
	)



func play_weapon_arc(element: String = "slash") -> void:
	if not is_instance_valid(arena_container):
		return
	var color := Color("#f5e6c8")
	if element == "fire":
		color = Color("#ff7a35")
	elif element == "poison":
		color = Color("#8bdc5c")
	elif element == "crit":
		color = Color("#ffd84f")
	var arc := Line2D.new()
	arc.width = 10.0 if element == "crit" else 7.0
	arc.default_color = color
	arc.antialiased = true
	arc.z_index = 70
	arc.points = PackedVector2Array([Vector2(505, 360), Vector2(650, 300), Vector2(790, 360)])
	arena_container.add_child(arc)
	var glow := Line2D.new()
	glow.width = arc.width + 12.0
	glow.default_color = Color(color.r, color.g, color.b, 0.28)
	glow.antialiased = true
	glow.z_index = 69
	glow.points = arc.points
	arena_container.add_child(glow)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(arc, "modulate:a", 0.0, 0.28)
	tween.tween_property(glow, "modulate:a", 0.0, 0.32)
	tween.tween_property(arc, "position:x", 28.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func():
		if is_instance_valid(arc): arc.queue_free()
		if is_instance_valid(glow): glow.queue_free()
	)


func play_element_burst(element: String) -> void:
	if not is_instance_valid(arena_container):
		return
	var color := Color("#ff7a35") if element == "fire" else Color("#8bdc5c")
	var center := enemy_panel.position + Vector2(0, -145)
	for i in range(7):
		var puff := ColorRect.new()
		puff.color = Color(color.r, color.g, color.b, 0.24)
		puff.size = Vector2(26, 26)
		puff.position = center + Vector2(randf_range(-36, 36), randf_range(-28, 34))
		puff.rotation = randf_range(-0.8, 0.8)
		puff.z_index = 75
		arena_container.add_child(puff)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(puff, "position:y", puff.position.y - randf_range(28, 58), 0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "modulate:a", 0.0, 0.55)
		tween.tween_property(puff, "scale", Vector2(1.7, 1.7), 0.55)
		tween.chain().tween_callback(puff.queue_free)


func play_status_tick(status_type: String, amount: int) -> void:
	var label := "中毒 -%d" % amount
	var color := Color("#8bdc5c")
	var burst_type := "poison"
	if status_type == "burn":
		label = "燃烧 -%d" % amount
		color = Color("#ff7a35")
		burst_type = "fire"
	_spawn_float_label(enemy_panel, label, color, 28)
	play_element_burst(burst_type)


func play_shield(target: String) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	if not is_instance_valid(panel) or not is_instance_valid(panel.get_parent()):
		return
	var shield := ColorRect.new()
	shield.color = Color(0.43, 0.80, 1.0, 0.22)
	var combatant_size := _combatant_size(panel)
	shield.position = panel.position + Vector2(-combatant_size.x * 0.5 - 8, -combatant_size.y + 54)
	shield.size = Vector2(combatant_size.x + 16, combatant_size.y * 0.62)
	shield.z_index = 78
	panel.get_parent().add_child(shield)
	_spawn_float_label(panel, "护盾", Color("#9bd7ff"), 24)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(shield, "modulate:a", 0.0, 0.45)
	tween.tween_property(shield, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(shield.queue_free)


func play_block(target: String) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	_spawn_float_label(panel, "格挡！", Color("#9bd7ff"), 28)
	play_shield(target)


func play_dodge(target: String) -> void:
	var panel := hero_panel if target == "hero" else enemy_panel
	if not is_instance_valid(panel):
		return
	_spawn_float_label(panel, "闪避！", Color("#d5f5ff"), 30)
	var original_pos := panel.position
	var original_mod := panel.modulate
	var dir := -38.0 if target == "hero" else 38.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "position:x", original_pos.x + dir, 0.10).set_trans(Tween.TRANS_SINE)
	tween.tween_property(panel, "modulate:a", 0.45, 0.10)
	tween.chain().tween_property(panel, "position:x", original_pos.x, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(panel, "modulate", original_mod, 0.18)


func play_counter() -> void:
	_spawn_float_label(hero_panel, "反击！", Color("#9bd7ff"), 30)
	play_attack_lunge("hero")
	play_weapon_arc("crit")


func play_sweep(row_weapon_count: int) -> void:
	if not is_instance_valid(arena_container):
		return
	_spawn_float_label(hero_panel, "剑士·横扫", Color("#ffe6a3"), 32)
	var charge := ColorRect.new()
	charge.color = Color(1.0, 0.90, 0.64, 0.30)
	charge.position = hero_panel.position + Vector2(92, -166)
	charge.size = Vector2(48, 48)
	charge.z_index = 72
	arena_container.add_child(charge)
	var wave := Line2D.new()
	wave.width = 16.0 + float(row_weapon_count) * 2.0
	wave.default_color = Color(1.0, 0.90, 0.64, 0.92)
	wave.antialiased = true
	wave.z_index = 74
	wave.points = PackedVector2Array([Vector2(430, 365), Vector2(620, 342), Vector2(842, 365)])
	arena_container.add_child(wave)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(charge, "scale", Vector2(2.0, 2.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(charge, "modulate:a", 0.0, 0.24)
	tween.tween_property(wave, "position:x", 80.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(wave, "modulate:a", 0.0, 0.36).set_delay(0.08)
	tween.chain().tween_callback(func():
		if is_instance_valid(charge): charge.queue_free()
		if is_instance_valid(wave): wave.queue_free()
	)
# ─── 清理所有存活的连携线 ──────────────────────────────
func clear_synergy_lines() -> void:
	for line in _synergy_lines:
		if is_instance_valid(line):
			line.queue_free()
	_synergy_lines.clear()


# ─── 震屏 ─────────────────────────────────────────────
func play_screen_shake(intensity: float = 4.0) -> void:
	if not is_instance_valid(arena_container):
		return
	var original_pos := arena_container.position
	var tween := create_tween()
	tween.tween_property(arena_container, "position:x", original_pos.x + intensity, 0.03)
	tween.tween_property(arena_container, "position:x", original_pos.x - intensity * 0.7, 0.03)
	tween.tween_property(arena_container, "position:x", original_pos.x + intensity * 0.4, 0.02)
	tween.tween_property(arena_container, "position:x", original_pos.x, 0.02)


# ─── HP 条平滑过渡 ────────────────────────────────────
func tween_hp_bar(bar: Control, to_val: int, max_val: int) -> void:
	if not is_instance_valid(bar):
		return
	for child in bar.get_children():
		if child is ColorRect and child.name == "hp_fill":
			var ratio := clampf(float(to_val) / maxf(1.0, float(max_val)), 0.0, 1.0)
			var target_w := bar.size.x * ratio
			var base_color: Color = child.color
			var tween := create_tween()
			# 闪白
			tween.tween_property(child, "color", Color(2.0, 2.0, 2.0), 0.05)
			# 缩放
			tween.parallel().tween_property(child, "size:x", target_w, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			# 恢复颜色
			tween.chain().tween_property(child, "color", base_color, 0.2)
		if child is Label:
			child.text = str(to_val) + "/" + str(max_val)






