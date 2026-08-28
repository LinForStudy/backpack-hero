extends Control

## 背包整理场景 —— 6×5 网格拖拽整理 + 物品详情 + 连携展示。

const SLOT_SCRIPT := preload("res://scripts/backpack/BackpackSlot.gd")
const SYNERGY_SCRIPT := preload("res://scripts/backpack/SynergyResolver.gd")
const ITEM_DB_SCRIPT := preload("res://scripts/backpack/ItemDatabase.gd")
const RECIPE_DB_SCRIPT := preload("res://scripts/backpack/RecipeDatabase.gd")

var backpack_grid: GridContainer
var info_label: Label
var synergy_label: Label
var class_plan_label: Label
var placement_plan_label: Label
var recipe_goal_label: Label
var build_tip_label: Label
var build_next_label: Label
var detail_icon: TextureRect
var detail_panel: VBoxContainer
var plan_panel: VBoxContainer
var item_panel: VBoxContainer
var craft_panel: VBoxContainer
var recipe_list: VBoxContainer
var recipe_filter_buttons: Dictionary = {}
var recipe_filter: String = "ready"
var sell_btn: Button
var discard_btn: Button
var add_to_craft_btn: Button
var craft_btn: Button
var recipe_btn: Button
var clear_craft_btn: Button
var craft_preview_icon: TextureRect
var craft_preview_label: Label
var craft_status_label: Label
var craft_hint_label: Label
var selected_instance: String = ""
var synergy_resolver: SynergyResolver
var item_db: ItemDatabase
var recipe_db: RecipeDatabase
var crafting_slots: Array = []
var crafting_inputs: Array = []


func _ready() -> void:
	UIHelper.apply_theme(self)
	synergy_resolver = SYNERGY_SCRIPT.new()
	item_db = ITEM_DB_SCRIPT.new()
	item_db.load_items()
	recipe_db = RECIPE_DB_SCRIPT.new()
	_build()
	_refresh()
	if not EventBus.backpack_changed.is_connected(_refresh):
		EventBus.backpack_changed.connect(_refresh)
	if not EventBus.toast.is_connected(_on_toast):
		EventBus.toast.connect(_on_toast)
	if not EventBus.item_crafted.is_connected(_on_item_crafted):
		EventBus.item_crafted.connect(_on_item_crafted)


func _exit_tree() -> void:
	if EventBus.backpack_changed.is_connected(_refresh):
		EventBus.backpack_changed.disconnect(_refresh)
	if EventBus.toast.is_connected(_on_toast):
		EventBus.toast.disconnect(_on_toast)
	if EventBus.item_crafted.is_connected(_on_item_crafted):
		EventBus.item_crafted.disconnect(_on_item_crafted)


func _build() -> void:
	UIHelper.make_bg(self, "res://assets/sprites/backgrounds/bg_main_menu.png")
	UIHelper.make_overlay(self, 0.50)
	UIHelper.make_title_banner(self, "背包整理", 14, 38)

	var sub := UIHelper.make_label(self, "一格也不能浪费", 18, Color(0.85, 0.80, 0.65))
	sub.position = Vector2(0, 68)
	sub.size = Vector2(1280, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var two_col := HBoxContainer.new()
	two_col.add_theme_constant_override("separation", 24)
	two_col.position = Vector2(40, 108)
	two_col.size = Vector2(1200, 520)
	add_child(two_col)

	var left_panel := UIHelper.make_wood_panel(two_col, Vector2(560, 470), 0.88)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vbox)

	var grid_title := UIHelper.make_label(left_vbox, "背包  6×5", 18, Color(0.95, 0.90, 0.72))
	grid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	backpack_grid = GridContainer.new()
	backpack_grid.columns = 6
	backpack_grid.add_theme_constant_override("h_separation", 7)
	backpack_grid.add_theme_constant_override("v_separation", 7)
	backpack_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	backpack_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(backpack_grid)

	var drag_hint := UIHelper.make_label(left_vbox, "拖拽物品到空格移动 · 点击查看详情 · 从右侧加入合成槽", 13, Color(0.70, 0.68, 0.58))
	drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var right_panel := UIHelper.make_parchment_panel(two_col, Vector2(420, 520))
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(tabs)

	var plan_scroll := _make_tab_scroll(tabs, "计划")
	plan_panel = _make_tab_vbox(plan_scroll)
	var detail_title := UIHelper.make_label(plan_panel, "本局作战计划", 22, Color(0.30, 0.22, 0.12))
	detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_separator(plan_panel)
	_build_strategy_notes()
	_add_separator(plan_panel)
	var synergy_title := UIHelper.make_label(plan_panel, "当前连携", 18, Color(0.30, 0.22, 0.12))
	synergy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	synergy_label = UIHelper.make_label(plan_panel, "尚无激活的连携效果", 14, Color(0.40, 0.35, 0.25))
	synergy_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	synergy_label.custom_minimum_size = Vector2(360, 96)

	var item_scroll := _make_tab_scroll(tabs, "物品")
	item_panel = _make_tab_vbox(item_scroll)
	detail_panel = item_panel
	var item_detail_title := UIHelper.make_label(item_panel, "物品详情", 22, Color(0.30, 0.22, 0.12))
	item_detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_separator(item_panel)
	var icon_center := CenterContainer.new()
	item_panel.add_child(icon_center)
	detail_icon = UIHelper.make_texture(icon_center, "", Vector2(82, 82))
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_icon.visible = false
	info_label = UIHelper.make_label(item_panel, "点击背包中的物品查看详情", 16, Color(0.35, 0.28, 0.18))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_label.custom_minimum_size = Vector2(360, 210)
	var quick_row := HBoxContainer.new()
	quick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_row.add_theme_constant_override("separation", 10)
	item_panel.add_child(quick_row)
	add_to_craft_btn = UIHelper.make_green_button(quick_row, "加入合成槽", Vector2(150, 36))
	add_to_craft_btn.disabled = true
	add_to_craft_btn.pressed.connect(_on_add_selected_to_craft)
	var action_box := HBoxContainer.new()
	action_box.add_theme_constant_override("separation", 12)
	action_box.alignment = BoxContainer.ALIGNMENT_CENTER
	item_panel.add_child(action_box)
	sell_btn = UIHelper.make_wood_button(action_box, "出售选中", Vector2(150, 40))
	sell_btn.disabled = true
	sell_btn.pressed.connect(_on_sell_pressed)
	discard_btn = UIHelper.make_red_button(action_box, "丢弃选中", Vector2(150, 40))
	discard_btn.disabled = true
	discard_btn.pressed.connect(_on_discard_pressed)

	var craft_scroll := _make_tab_scroll(tabs, "合成")
	craft_panel = _make_tab_vbox(craft_scroll)
	var craft_title := UIHelper.make_label(craft_panel, "合成工坊", 22, Color(0.30, 0.22, 0.12))
	craft_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	craft_hint_label = UIHelper.make_label(craft_panel, "拖拽材料进槽位，或先选中物品再点“加入合成槽”。", 13, Color(0.42, 0.34, 0.24))
	craft_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var craft_slots_row := HBoxContainer.new()
	craft_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_slots_row.add_theme_constant_override("separation", 10)
	craft_panel.add_child(craft_slots_row)
	for i in range(3):
		var slot := Button.new()
		slot.set_script(SLOT_SCRIPT)
		slot.custom_minimum_size = Vector2(64, 64)
		slot.setup(Vector2i(-1, i), {}, "", false)
		slot.item_dropped.connect(_on_craft_slot_dropped)
		slot.pressed.connect(_on_craft_slot_clicked.bind(i))
		craft_slots_row.add_child(slot)
		crafting_slots.append(slot)
		crafting_inputs.append("")
		_update_craft_slot_visual(i, "")
	var arrow_label := UIHelper.make_label(craft_slots_row, "→", 22, Color(0.45, 0.34, 0.18))
	arrow_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var craft_output := VBoxContainer.new()
	craft_output.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_output.custom_minimum_size = Vector2(94, 78)
	craft_slots_row.add_child(craft_output)
	var output_slot := CenterContainer.new()
	output_slot.custom_minimum_size = Vector2(64, 56)
	craft_output.add_child(output_slot)
	craft_preview_icon = UIHelper.make_texture(output_slot, "", Vector2(48, 48))
	craft_preview_icon.visible = false
	craft_preview_label = UIHelper.make_label(craft_output, "等待配方", 12, Color(0.30, 0.22, 0.12))
	craft_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var craft_action_row := HBoxContainer.new()
	craft_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_action_row.add_theme_constant_override("separation", 10)
	craft_panel.add_child(craft_action_row)
	craft_btn = UIHelper.make_green_button(craft_action_row, "合成", Vector2(112, 34))
	craft_btn.disabled = true
	craft_btn.pressed.connect(_on_craft_pressed)
	clear_craft_btn = UIHelper.make_wood_button(craft_action_row, "清空", Vector2(96, 34))
	clear_craft_btn.pressed.connect(_clear_crafting_slots)
	recipe_btn = UIHelper.make_wood_button(craft_action_row, "图鉴", Vector2(96, 34))
	recipe_btn.pressed.connect(_show_recipe_book)
	craft_status_label = UIHelper.make_label(craft_panel, "先放入材料。", 14, Color(0.45, 0.34, 0.18))
	craft_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	craft_status_label.custom_minimum_size = Vector2(360, 48)
	_build_recipe_filter_row(craft_panel)
	recipe_list = VBoxContainer.new()
	recipe_list.add_theme_constant_override("separation", 8)
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_panel.add_child(recipe_list)
	_update_recipe_list()
	var bottom_box := HBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 30)
	bottom_box.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_box.position = Vector2(0, 650)
	bottom_box.size = Vector2(1280, 60)
	add_child(bottom_box)
	var btn_next := UIHelper.make_green_button(bottom_box, "继续前进", Vector2(220, 50))
	btn_next.pressed.connect(func(): RunManager.go_to_next_floor())
	var btn_battle := UIHelper.make_wood_button(bottom_box, "直接开战", Vector2(220, 50))
	btn_battle.pressed.connect(func(): RunManager.start_current_floor_battle())

func _make_tab_scroll(parent: Control, title: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	return scroll


func _make_tab_vbox(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	return box


func _build_recipe_filter_row(parent: Control) -> void:
	var title := UIHelper.make_label(parent, "配方建议", 18, Color(0.30, 0.22, 0.12))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	for data in [
		{"key": "ready", "text": "可合成"},
		{"key": "near", "text": "临近"},
		{"key": "all", "text": "全部"}
	]:
		var key := str(data.get("key", "ready"))
		var btn := UIHelper.make_wood_button(row, str(data.get("text", "全部")), Vector2(100, 32))
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(_set_recipe_filter.bind(key))
		recipe_filter_buttons[key] = btn
	_update_recipe_filter_buttons()


func _set_recipe_filter(filter: String) -> void:
	recipe_filter = filter
	_update_recipe_filter_buttons()
	_update_recipe_list()


func _update_recipe_filter_buttons() -> void:
	for key in recipe_filter_buttons.keys():
		var btn := recipe_filter_buttons[key] as Button
		btn.disabled = str(key) == recipe_filter


func _update_recipe_list() -> void:
	if not is_instance_valid(recipe_list):
		return
	for child in recipe_list.get_children():
		recipe_list.remove_child(child)
		child.queue_free()
	var inventory := _inventory_count_map()
	var shown := 0
	for recipe in recipe_db.get_all_recipes():
		var missing := _missing_for_recipe(recipe, inventory)
		if recipe_filter == "ready" and not missing.is_empty():
			continue
		if recipe_filter == "near" and missing.size() != 1:
			continue
		_add_recipe_row(recipe_list, recipe, missing, false)
		shown += 1
	if shown == 0:
		var empty_text := "当前没有可合成配方。" if recipe_filter == "ready" else "当前没有临近成型配方。"
		if recipe_filter == "all":
			empty_text = "暂无配方。"
		var label := UIHelper.make_label(recipe_list, empty_text, 14, Color(0.42, 0.34, 0.24))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _add_recipe_row(parent: Control, recipe: Dictionary, missing: Array[String], compact: bool) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 68 if compact else 78)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.97, 0.91, 0.76, 0.80)
	style.border_color = Color(0.62, 0.48, 0.28, 0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	for entry in recipe.get("inputs", []):
		var id := str(entry.get("item_id", ""))
		_make_recipe_icon(row, id, compact)
	var arrow := UIHelper.make_label(row, "→", 16, Color(0.45, 0.34, 0.18))
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var output_id := str(recipe.get("output", ""))
	_make_recipe_icon(row, output_id, compact)
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	var output_name := str(RunManager.item_db.get_item(output_id).get("name", output_id))
	var title := UIHelper.make_label(text_box, output_name + "  ·  " + _recipe_route_label(output_id), 14, Color(0.24, 0.16, 0.08))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var state_text := "可合成" if missing.is_empty() else "缺：" + "、".join(missing)
	var state_color := Color("#2f6b2f") if missing.is_empty() else Color("#8a5c25")
	var state := UIHelper.make_label(text_box, state_text, 12, state_color)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not compact:
		var desc := UIHelper.make_label(text_box, str(recipe.get("description", "")), 12, Color(0.42, 0.34, 0.24))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _make_recipe_icon(parent: Control, item_id: String, compact: bool) -> void:
	var icon_size := Vector2(30, 30) if compact else Vector2(34, 34)
	var icon := UIHelper.make_texture(parent, UIHelper.get_item_icon_path(item_id), icon_size)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.tooltip_text = str(RunManager.item_db.get_item(item_id).get("name", item_id))


func _recipe_route_label(item_id: String) -> String:
	var def := RunManager.item_db.get_item(item_id)
	var tags: Array = def.get("tags", [])
	if tags.has("fire"):
		return "火焰"
	if tags.has("poison"):
		return "毒伤"
	if tags.has("shield") or tags.has("armor"):
		return "盾甲"
	if tags.has("bell") or tags.has("banner"):
		return "阵列"
	return "通用"

func _refresh() -> void:
	for child in backpack_grid.get_children():
		child.queue_free()

	var bp: Array = GameState.backpack.get("items", [])
	var occupied := {}
	var anchors := {}
	for entry in bp:
		var anchor := Vector2i(int(entry.get("x", -1)), int(entry.get("y", -1)))
		anchors[anchor] = true
		for cell in RunManager.backpack_manager.get_occupied_cells(entry):
			occupied[cell] = entry

	for row in range(5):
		for col in range(6):
			var pos := Vector2i(col, row)
			var item_entry = occupied.get(pos, null)
			var slot := Button.new()
			slot.set_script(SLOT_SCRIPT)
			backpack_grid.add_child(slot)

			# Slot texture background
			UIHelper.make_backpack_slot_bg(slot, Vector2(82, 82))

			if item_entry != null:
				var item_id: String = str(item_entry.get("item_id", ""))
				var item_name: String = str(RunManager.item_db.get_item(item_id).get("name", item_id))
				var is_anchor := Vector2i(int(item_entry.get("x", -1)), int(item_entry.get("y", -1))) == pos
				slot.setup(pos, item_entry, item_name if is_anchor else "", is_anchor)
				slot.item_selected.connect(_select_item)
				slot.item_dropped.connect(_drop_item)
				slot.custom_minimum_size = Vector2(82, 82)
				slot.tooltip_text = item_name
				var tint := ColorRect.new()
				tint.size = Vector2(82, 82)
				tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tint.color = Color(0.22, 0.30, 0.18, 0.22) if is_anchor else Color(0.36, 0.40, 0.25, 0.22)
				slot.add_child(tint)
				if is_anchor:
					var icon_path: String = UIHelper.get_item_icon_path(item_id)
					var icon := UIHelper.make_texture(slot, icon_path, Vector2(64, 64))
					icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					icon.position = Vector2(9, 9)
					icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				else:
					var fill := ColorRect.new()
					fill.position = Vector2(8, 8)
					fill.size = Vector2(66, 66)
					fill.color = Color(0.52, 0.58, 0.36, 0.24)
					fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
					slot.add_child(fill)
			else:
				slot.setup(pos, {}, "", false)
				slot.item_dropped.connect(_drop_item)
				slot.custom_minimum_size = Vector2(82, 82)
				var empty_tint := ColorRect.new()
				empty_tint.size = Vector2(82, 82)
				empty_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var can_place := _can_place_at(pos)
				empty_tint.color = Color(0.25, 0.55, 0.25, 0.18) if can_place else Color(0.35, 0.30, 0.25, 0.12)
				slot.add_child(empty_tint)

	_refresh_synergy()
	_refresh_crafting_state()
	_refresh_recipe_goals()

	if selected_instance != "":
		_select_item(selected_instance)
	else:
		_clear_detail()


func _select_item(instance_id: String) -> void:
	selected_instance = instance_id
	var entry: Dictionary = _find_backpack_entry(instance_id)
	if entry.is_empty():
		_clear_detail()
		return

	var item_id: String = str(entry.get("item_id", ""))
	var item_def: Dictionary = RunManager.item_db.get_item(item_id)
	if item_def.is_empty():
		_clear_detail()
		return

	var item_name: String = str(item_def.get("name", item_id))
	var item_type: String = str(item_def.get("type", "misc"))
	var item_desc: String = str(item_def.get("description", ""))
	var rarity: String = str(item_def.get("rarity", "common"))
	var icon_path: String = UIHelper.get_item_icon_path(item_id)
	detail_icon.texture = load(icon_path) if ResourceLoader.exists(icon_path) else null
	detail_icon.visible = detail_icon.texture != null

	var type_display := _type_display_name(item_type)
	var rarity_display := UIHelper.rarity_display_name(rarity)
	var occupied_cells := RunManager.backpack_manager.get_occupied_cells(entry)
	var info_text := "%s  [%s]\n类型：%s\n占格：%d\n\n%s" % [item_name, rarity_display, type_display, occupied_cells.size(), item_desc]
	var recipe_targets := _recipe_targets_for(item_id)
	if not recipe_targets.is_empty():
		info_text += "\n\n可合成去向：" + "、".join(recipe_targets)
	info_label.text = info_text
	info_label.add_theme_color_override("font_color", Color(0.25, 0.18, 0.10))
	sell_btn.disabled = false
	discard_btn.disabled = false
	add_to_craft_btn.disabled = _find_first_empty_craft_slot() < 0 or _is_instance_in_crafting(instance_id)


func _clear_detail() -> void:
	selected_instance = ""
	detail_icon.visible = false
	info_label.text = "点击背包中的物品查看详情"
	info_label.add_theme_color_override("font_color", Color(0.35, 0.28, 0.18))
	sell_btn.disabled = true
	discard_btn.disabled = true
	add_to_craft_btn.disabled = true


func _drop_item(instance_id: String, x: int, y: int) -> void:
	var target := Vector2i(x, y)
	var ok: bool = RunManager.move_backpack_item(instance_id, target.x, target.y)
	if not ok:
		info_label.text = "无法放置到该位置！"
		info_label.add_theme_color_override("font_color", Color(0.75, 0.15, 0.10))


func _on_sell_pressed() -> void:
	if selected_instance == "":
		return
	RunManager.sell_item_instance(selected_instance)
	selected_instance = ""


func _on_discard_pressed() -> void:
	if selected_instance == "":
		return
	RunManager.discard_item_instance(selected_instance)
	selected_instance = ""


func _on_add_selected_to_craft() -> void:
	if selected_instance == "":
		_set_craft_status("先选中一个材料。", Color("#8a3d2f"))
		return
	if _is_instance_in_crafting(selected_instance):
		_set_craft_status("这个材料已经在合成槽里了。", Color("#8a3d2f"))
		return
	var empty_index := _find_first_empty_craft_slot()
	if empty_index < 0:
		_set_craft_status("合成槽已满，先清空或合成。", Color("#8a3d2f"))
		return
	_set_craft_slot(empty_index, selected_instance)
	_set_craft_status("已把材料放入第 %d 个合成槽。" % [empty_index + 1], Color("#35612f"))
	_select_item(selected_instance)


func _on_craft_slot_dropped(instance_id: String, x: int, y: int) -> void:
	if x != -1 or y < 0 or y >= 3:
		return
	var index := int(y)
	var entry := _find_backpack_entry(instance_id)
	if entry.is_empty():
		_set_craft_status("这个材料已经不在背包里了。", Color("#8a3d2f"))
		return
	for i in range(3):
		if crafting_inputs[i] == instance_id and i != index:
			_set_craft_status("同一件材料不能放进多个槽位。", Color("#8a3d2f"))
			return
	_set_craft_slot(index, instance_id)


func _on_craft_slot_clicked(index: int) -> void:
	_set_craft_slot(index, "")


func _set_craft_slot(index: int, instance_id: String) -> void:
	crafting_inputs[index] = instance_id
	_update_craft_slot_visual(index, instance_id)
	_update_craft_preview()
	_update_recipe_list()


func _update_craft_slot_visual(index: int, instance_id: String) -> void:
	var slot: Button = crafting_slots[index]
	for child in slot.get_children():
		child.queue_free()

	var bg := ColorRect.new()
	bg.size = Vector2(56, 56)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(bg)

	if instance_id == "":
		bg.color = Color(0.3, 0.28, 0.25, 0.35)
		var hint := UIHelper.make_label(slot, "+", 24, Color(0.5, 0.45, 0.35))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.size = Vector2(56, 56)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.tooltip_text = "点击清空或拖入材料"
		return

	var entry := _find_backpack_entry(instance_id)
	if entry.is_empty():
		crafting_inputs[index] = ""
		_update_craft_slot_visual(index, "")
		return

	bg.color = Color(0.27, 0.38, 0.24, 0.28)
	var item_id: String = str(entry.get("item_id", ""))
	var icon_path := UIHelper.get_item_icon_path(item_id)
	var icon := UIHelper.make_texture(slot, icon_path, Vector2(48, 48))
	icon.position = Vector2(4, 4)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var item_name := str(RunManager.item_db.get_item(item_id).get("name", item_id))
	slot.tooltip_text = item_name + "\n点击移出这个槽位"


func _update_craft_preview() -> void:
	var active_ids := _active_craft_instance_ids()
	if active_ids.is_empty():
		craft_preview_icon.visible = false
		craft_preview_label.text = "等待配方"
		craft_btn.disabled = true
		_set_craft_status("先放入材料。", Color("#5a4e3e"))
		return

	var preview := RunManager.get_craft_preview(active_ids)
	var output_id := str(preview.get("output_id", ""))
	if output_id != "":
		var output_def: Dictionary = RunManager.item_db.get_item(output_id)
		var output_name: String = str(output_def.get("name", output_id))
		var icon_path: String = UIHelper.get_item_icon_path(output_id)
		craft_preview_icon.texture = load(icon_path) if ResourceLoader.exists(icon_path) else null
		craft_preview_icon.visible = craft_preview_icon.texture != null
		craft_preview_label.text = output_name
	else:
		craft_preview_icon.visible = false
		craft_preview_label.text = "等待配方"

	craft_btn.disabled = not bool(preview.get("ok", false))
	if bool(preview.get("ok", false)):
		_set_craft_status(str(preview.get("message", "可以合成。")), Color("#35612f"))
	else:
		var partial_hint := _find_partial_recipe_hint(_active_craft_item_ids())
		var message := partial_hint if partial_hint != "" else str(preview.get("message", "当前组合没有匹配配方。"))
		_set_craft_status(message, Color("#8a5c25"))


func _on_craft_pressed() -> void:
	var active_ids := _active_craft_instance_ids()
	var preview := RunManager.get_craft_preview(active_ids)
	if not bool(preview.get("ok", false)):
		_set_craft_status(str(preview.get("message", "当前不能合成。")), Color("#8a3d2f"))
		return
	var recipe: Dictionary = preview.get("recipe", {})
	var recipe_id: String = str(recipe.get("id", ""))
	var result := RunManager.craft_items_detailed(recipe_id, active_ids)
	if bool(result.get("success", false)):
		_clear_crafting_slots()
		selected_instance = ""
		_clear_detail()
		var output_pos: Vector2i = result.get("output_pos", Vector2i(-1, -1))
		_set_craft_status(str(result.get("message", "合成成功。")) + " 落点：第 %d 行，第 %d 列。" % [output_pos.y + 1, output_pos.x + 1], Color("#35612f"))
	else:
		_set_craft_status(str(result.get("message", "合成失败。")), Color("#8a3d2f"))


func _clear_crafting_slots() -> void:
	for i in range(3):
		crafting_inputs[i] = ""
		_update_craft_slot_visual(i, "")
	_update_craft_preview()


func _show_recipe_book() -> void:
	var popup := Window.new()
	popup.title = "配方图鉴"
	popup.size = Vector2(620, 500)
	popup.position = Vector2i(330, 110)
	popup.unresizable = true
	add_child(popup)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup.add_child(root)
	UIHelper.make_color_bg(root, Color("#f0e4c8"))

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(592, 420)
	root.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

	var title := UIHelper.make_label(vbox, "配方图鉴", 22, Color("#3d2b1a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var inventory := _inventory_count_map()
	for recipe in recipe_db.get_all_recipes():
		_add_recipe_row(vbox, recipe, _missing_for_recipe(recipe, inventory), true)

	var close_btn := UIHelper.make_wood_button(root, "关闭", Vector2(120, 36))
	close_btn.position = Vector2(250, 450)
	close_btn.pressed.connect(popup.hide)
	popup.popup_centered()

func _refresh_crafting_state() -> void:
	var changed := false
	for i in range(3):
		var id := str(crafting_inputs[i])
		if id != "" and _find_backpack_entry(id).is_empty():
			crafting_inputs[i] = ""
			changed = true
	if changed:
		for i in range(3):
			_update_craft_slot_visual(i, str(crafting_inputs[i]))
	_update_craft_preview()
	_update_recipe_list()


func _refresh_synergy() -> void:
	var synergies: Array = synergy_resolver.resolve(GameState.backpack, item_db)
	if synergies.is_empty():
		synergy_label.text = "尚无激活的连携效果"
		synergy_label.add_theme_color_override("font_color", Color(0.40, 0.35, 0.25))
		return

	var lines: PackedStringArray = []
	for syn in synergies:
		var syn_kind: String = str(syn.get("kind", "未知"))
		var syn_text: String = str(syn.get("text", ""))
		lines.append("✔ [%s] %s" % [syn_kind, syn_text])
	synergy_label.text = "\n".join(lines)
	synergy_label.add_theme_color_override("font_color", Color(0.20, 0.45, 0.15))


func _find_backpack_entry(instance_id: String) -> Dictionary:
	for entry in GameState.backpack.get("items", []):
		if entry.get("instance_id", "") == instance_id:
			return entry
	return {}


func _can_place_at(pos: Vector2i) -> bool:
	if pos.x < 0 or pos.x >= 6 or pos.y < 0 or pos.y >= 5:
		return false
	var selected_item_id := "iron_sword"
	if selected_instance != "":
		var selected_entry := _find_backpack_entry(selected_instance)
		if not selected_entry.is_empty():
			selected_item_id = str(selected_entry.get("item_id", "iron_sword"))
	return RunManager.backpack_manager.can_place(GameState.backpack, selected_item_id, pos.x, pos.y, selected_instance)


func _add_separator(parent: Control) -> void:
	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.55, 0.45, 0.30, 0.45)
	sep_style.set_content_margin_all(0)
	sep.add_theme_stylebox_override("separator", sep_style)
	parent.add_child(sep)


func _type_display_name(type_str: String) -> String:
	match type_str:
		"weapon": return "武器"
		"armor": return "护甲"
		"potion": return "药水"
		"food": return "食物"
		"magic": return "魔法"
		"rune": return "符文"
		"accessory": return "饰品"
		"gem": return "宝石"
		"poison": return "毒物"
		"special": return "特殊"
		"material": return "材料"
		"resource": return "资源"
		"consumable": return "消耗品"
		_: return type_str


func _refresh_recipe_goals() -> void:
	if (
		not is_instance_valid(recipe_goal_label)
		or not is_instance_valid(build_tip_label)
		or not is_instance_valid(build_next_label)
		or not is_instance_valid(class_plan_label)
		or not is_instance_valid(placement_plan_label)
	):
		return
	var inventory := _inventory_count_map()
	var near_goals: Array[String] = []
	for recipe in recipe_db.get_all_recipes():
		var missing := _missing_for_recipe(recipe, inventory)
		if missing.size() == 1:
			var output_id := str(recipe.get("output", ""))
			var output_name := str(RunManager.item_db.get_item(output_id).get("name", output_id))
			near_goals.append(output_name + "：缺 " + missing[0])
	if near_goals.is_empty():
		recipe_goal_label.text = "当前没有只差 1 件的配方，优先围绕火、毒、盾三路集中拿牌。"
	else:
		recipe_goal_label.text = "临近成型：\n" + "\n".join(near_goals.slice(0, min(5, near_goals.size())))
	var summary := RunManager.get_build_summary()
	class_plan_label.text = _class_battle_plan_text()
	placement_plan_label.text = _placement_plan_text(summary)
	build_tip_label.text = "路线目标：%s。%s" % [
		str(summary.get("route_name", "火焰爆发")),
		str(summary.get("route_blurb", "先围绕核心件成型。"))
	]
	var next_name := str(summary.get("recommended_item_name", ""))
	var next_reason := str(summary.get("recommended_reason", "先补核心材料。"))
	build_next_label.text = "下一件优先：%s。%s" % [next_name if next_name != "" else "看临场奖励", next_reason]
	if int(summary.get("secondary_score", 0)) >= 3:
		build_next_label.text += "\n备选路线：%s。" % str(summary.get("secondary_route_name", "毒伤续航"))


func _recipe_targets_for(item_id: String) -> Array[String]:
	var result: Array[String] = []
	for recipe in recipe_db.get_all_recipes():
		for input in recipe.get("inputs", []):
			if str(input.get("item_id", "")) == item_id:
				var output_id := str(recipe.get("output", ""))
				result.append(str(RunManager.item_db.get_item(output_id).get("name", output_id)))
				break
	return result


func _inventory_count_map() -> Dictionary:
	var counts := {}
	for entry in GameState.backpack.get("items", []):
		var item_id := str(entry.get("item_id", ""))
		counts[item_id] = int(counts.get(item_id, 0)) + 1
	return counts


func _missing_for_recipe(recipe: Dictionary, inventory: Dictionary) -> Array[String]:
	var counts := inventory.duplicate(true)
	var missing: Array[String] = []
	for input in recipe.get("inputs", []):
		var item_id := str(input.get("item_id", ""))
		var have := int(counts.get(item_id, 0))
		if have > 0:
			counts[item_id] = have - 1
		else:
			missing.append(str(RunManager.item_db.get_item(item_id).get("name", item_id)))
	return missing


func _build_strategy_notes() -> void:
	if not is_instance_valid(plan_panel):
		return
	class_plan_label = UIHelper.make_label(plan_panel, "剑士：把武器摆到强化件旁边，靠暴击和横扫打穿前排。", 14, Color(0.30, 0.22, 0.12))
	class_plan_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	class_plan_label.custom_minimum_size = Vector2(340, 48)
	placement_plan_label = UIHelper.make_label(plan_panel, "摆放价值会显示在这里。", 14, Color(0.36, 0.30, 0.20))
	placement_plan_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	placement_plan_label.custom_minimum_size = Vector2(340, 58)
	build_tip_label = UIHelper.make_label(plan_panel, "路线目标会显示在这里。", 14, Color(0.36, 0.30, 0.20))
	build_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	build_tip_label.custom_minimum_size = Vector2(340, 44)
	build_next_label = UIHelper.make_label(plan_panel, "下一件优先建议会显示在这里。", 14, Color(0.36, 0.30, 0.20))
	build_next_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	build_next_label.custom_minimum_size = Vector2(340, 54)
	recipe_goal_label = UIHelper.make_label(plan_panel, "合成目标会显示在这里。", 14, Color(0.36, 0.30, 0.20))
	recipe_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	recipe_goal_label.custom_minimum_size = Vector2(340, 64)


func _class_battle_plan_text() -> String:
	var hero_class_name := str(GameState.hero.get("class_name", "剑士"))
	if str(GameState.hero.get("class_id", "swordsman")) == "swordsman":
		return "%s：相邻火符文 / 绿宝石 / 铃铛的武器暴击更高；每 3 回合按同一行武器数量触发横扫。" % hero_class_name
	return "%s：围绕职业核心物品摆放，强化自动战斗节奏。" % hero_class_name


func _placement_plan_text(summary: Dictionary) -> String:
	var route_key := str(summary.get("route_key", "fire"))
	match route_key:
		"poison":
			return "摆放重点：把毒瓶彼此贴住，中毒会叠得更快；武器仍按从左到右、从上到下扫描触发。"
		"shield":
			return "摆放重点：盾甲负责活下来，武器尽量同一行，横扫会按同行武器数量结算。"
		_:
			return "摆放重点：武器贴火符文吃燃烧，贴绿宝石吃伤害；铃铛和武器放同一行，整行武器都会变强。"


func _on_toast(text: String) -> void:
	if is_instance_valid(craft_status_label):
		_set_craft_status(text, Color("#35612f") if text.find("成功") >= 0 else Color("#8a5c25"))


func _on_item_crafted(_output_item_id: String, _consumed_instance_ids: Array) -> void:
	if is_instance_valid(craft_status_label):
		craft_status_label.add_theme_font_size_override("font_size", 15)


func _set_craft_status(text: String, color: Color) -> void:
	if not is_instance_valid(craft_status_label):
		return
	craft_status_label.text = text
	craft_status_label.add_theme_color_override("font_color", color)


func _active_craft_instance_ids() -> Array:
	var result: Array = []
	for id in crafting_inputs:
		if str(id) != "":
			result.append(str(id))
	return result


func _active_craft_item_ids() -> Array[String]:
	var result: Array[String] = []
	for instance_id in _active_craft_instance_ids():
		var entry := _find_backpack_entry(instance_id)
		if not entry.is_empty():
			result.append(str(entry.get("item_id", "")))
	return result


func _find_first_empty_craft_slot() -> int:
	for i in range(crafting_inputs.size()):
		if str(crafting_inputs[i]) == "":
			return i
	return -1


func _is_instance_in_crafting(instance_id: String) -> bool:
	for id in crafting_inputs:
		if str(id) == instance_id:
			return true
	return false


func _find_partial_recipe_hint(item_ids: Array[String]) -> String:
	if item_ids.is_empty():
		return ""
	var input_count := _count_map(item_ids)
	for recipe in recipe_db.get_all_recipes():
		var recipe_inputs: Array = recipe.get("inputs", [])
		if item_ids.size() >= recipe_inputs.size():
			continue
		var recipe_count := {}
		for entry in recipe_inputs:
			var key := str(entry.get("item_id", ""))
			recipe_count[key] = int(recipe_count.get(key, 0)) + 1
		var is_subset := true
		for key in input_count.keys():
			if int(input_count[key]) > int(recipe_count.get(key, 0)):
				is_subset = false
				break
		if is_subset:
			var missing: Array[String] = []
			var working := recipe_count.duplicate(true)
			for key in input_count.keys():
				working[key] = int(working.get(key, 0)) - int(input_count[key])
			for key in working.keys():
				for _i in range(int(working[key])):
					missing.append(str(RunManager.item_db.get_item(str(key)).get("name", str(key))))
			var output_id := str(recipe.get("output", ""))
			var output_name := str(RunManager.item_db.get_item(output_id).get("name", output_id))
			return "还差：%s，可合成 %s。" % ["、".join(missing), output_name]
	return ""


func _count_map(ids: Array) -> Dictionary:
	var count := {}
	for id in ids:
		var key := str(id)
		count[key] = int(count.get(key, 0)) + 1
	return count
