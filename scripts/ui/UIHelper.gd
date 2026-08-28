class_name UIHelper
extends RefCounted

## Shared UI building utilities for all scenes.
## Provides wooden-style buttons, title banners, panel styles, and texture helpers.

const FONT_PATH := "res://assets/fonts/NotoSansSC-VF.ttf"

static var _font_cache: Font = null

static func get_font() -> Font:
	if _font_cache == null:
		_font_cache = load(FONT_PATH)
	return _font_cache


## Apply global theme to a root Control node.
static func apply_theme(root: Control) -> void:
	var font = get_font()
	if font:
		var theme = Theme.new()
		theme.default_font = font
		theme.default_font_size = 18
		root.theme = theme


## Create a full-rect background with an image texture.
static func make_bg(parent: Control, texture_path: String) -> TextureRect:
	var bg = TextureRect.new()
	bg.texture = load(texture_path)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(bg)
	return bg


## Create a full-rect solid color background.
static func make_color_bg(parent: Control, color: Color) -> ColorRect:
	var bg = ColorRect.new()
	bg.color = color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	return bg


## Create a dark overlay for contrast.
static func make_overlay(parent: Control, alpha: float = 0.35) -> ColorRect:
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, alpha)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(overlay)
	return overlay


## Create a wooden-style button matching the game's aesthetic.
static func make_wood_button(parent: Control, text: String, min_size: Vector2 = Vector2(280, 52)) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color("#f5e6c8"))
	btn.add_theme_color_override("font_hover_color", Color("#fff4d6"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffd98a"))
	btn.add_theme_color_override("font_disabled_color", Color("#8a7e6a"))

	# Normal style
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#5a3e28")
	normal.border_color = Color("#8b6b4a")
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)

	# Hover style
	var hover = normal.duplicate()
	hover.bg_color = Color("#6b4e35")
	hover.border_color = Color("#a88560")
	btn.add_theme_stylebox_override("hover", hover)

	# Pressed style
	var pressed = normal.duplicate()
	pressed.bg_color = Color("#4a2e18")
	pressed.border_color = Color("#c9a066")
	btn.add_theme_stylebox_override("pressed", pressed)

	# Disabled style
	var disabled = normal.duplicate()
	disabled.bg_color = Color("#3a3028")
	disabled.border_color = Color("#5a5040")
	btn.add_theme_stylebox_override("disabled", disabled)

	if parent:
		parent.add_child(btn)
	return btn


## Create a green-tinted action button (for positive actions like "select", "take").
static func make_green_button(parent: Control, text: String, min_size: Vector2 = Vector2(200, 44)) -> Button:
	var btn = make_wood_button(null, text, min_size)
	btn.add_theme_color_override("font_color", Color("#f0ffe0"))
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#3a6b2e")
	normal.border_color = Color("#5a8b4a")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color("#4a7b3e")
	btn.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = Color("#2a5b1e")
	btn.add_theme_stylebox_override("pressed", pressed)
	if parent:
		parent.add_child(btn)
	return btn


## Create a red-tinted button (for dangerous actions like "discard", "forfeit").
static func make_red_button(parent: Control, text: String, min_size: Vector2 = Vector2(150, 44)) -> Button:
	var btn = make_wood_button(null, text, min_size)
	btn.add_theme_color_override("font_color", Color("#ffe0e0"))
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#6b2e2e")
	normal.border_color = Color("#8b4a4a")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color("#7b3e3e")
	btn.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = Color("#5b1e1e")
	btn.add_theme_stylebox_override("pressed", pressed)
	if parent:
		parent.add_child(btn)
	return btn


## Create a title banner with dark wooden background.
static func make_title_banner(parent: Control, text: String, y: float = 20, font_size: int = 36) -> PanelContainer:
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#3d2b1a", 0.85)
	style.border_color = Color("#8b6b4a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-200, y)
	panel.custom_minimum_size = Vector2(400, 0)

	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#f5e6c8"))
	panel.add_child(label)

	parent.add_child(panel)
	return panel


## Create a styled panel with wooden border.
static func make_wood_panel(parent: Control, min_size: Vector2 = Vector2(300, 200), bg_alpha: float = 0.9) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = min_size
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#2a1f14", bg_alpha)
	style.border_color = Color("#8b6b4a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	if parent:
		parent.add_child(panel)
	return panel


## Create a parchment-style panel (lighter).
static func make_parchment_panel(parent: Control, min_size: Vector2 = Vector2(300, 200)) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = min_size
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#f0e4c8", 0.92)
	style.border_color = Color("#c4a87a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	if parent:
		parent.add_child(panel)
	return panel


## Create a styled label with optional color and size.
static func make_label(parent: Control, text: String, font_size: int = 18, color: Color = Color.WHITE) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if parent:
		parent.add_child(label)
	return label


## Create a centered label with shadow.
static func make_styled_label(parent: Control, text: String, font_size: int = 22, color: Color = Color("#f5e6c8")) -> Label:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if parent:
		parent.add_child(label)
	return label


## Create a TextureRect with a given path and size.
static func make_texture(parent: Control, path: String, size: Vector2 = Vector2(128, 128)) -> TextureRect:
	var tex = TextureRect.new()
	tex.texture = load(path)
	tex.custom_minimum_size = size
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if parent:
		parent.add_child(tex)
	return tex


## Create a horizontal progress bar (HP bar style).
static func make_hp_bar(parent: Control, current: int, max_val: int, bar_color: Color = Color("#c44040"), size: Vector2 = Vector2(200, 18)) -> Control:
	var container = Control.new()
	container.custom_minimum_size = size

	var bg = ColorRect.new()
	bg.color = Color("#1a1a1a", 0.76)
	bg.position = Vector2(4, 4)
	bg.size = Vector2(maxf(1.0, size.x - 8.0), maxf(1.0, size.y - 8.0))
	container.add_child(bg)

	var fill = ColorRect.new()
	fill.name = "hp_fill"
	fill.color = bar_color
	fill.position = bg.position
	var ratio = clampf(float(current) / maxf(1.0, float(max_val)), 0.0, 1.0)
	fill.size = Vector2(bg.size.x * ratio, bg.size.y)
	container.add_child(fill)

	var frame_path := "res://art/ui/battle_hp_frame.png"
	if ResourceLoader.exists(frame_path):
		var frame := TextureRect.new()
		frame.texture = load(frame_path)
		frame.size = size
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(frame)

	var label = Label.new()
	label.text = str(current) + "/" + str(max_val)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.size = size
	container.add_child(label)

	if parent:
		parent.add_child(container)
	return container


## Get character sprite path. Prefer final art drops, then legacy prototype sprites.
static func get_character_sprite_path(character_id: String, variant: String = "portrait") -> String:
	var final_name: String = character_id + ("_" + variant if variant != "" else "")
	var final_path: String = "res://art/characters/" + final_name + ".png"
	if ResourceLoader.exists(final_path):
		return final_path
	var legacy_name: String = "hero_" + character_id
	if variant == "battle":
		legacy_name += "_battle"
	return "res://assets/sprites/characters/" + legacy_name + ".png"

## Get item icon path from item_id. Prefer final art drops, then legacy prototype sprites.
static func get_item_icon_path(item_id: String) -> String:
	var final_path: String = "res://art/items/" + item_id + ".png"
	if ResourceLoader.exists(final_path):
		return final_path
	var icon_aliases: Dictionary = {
		"burning_core": "fire_rune",
		"sunfire_saber": "inferno_blade",
		"venom_needle": "poison_bottle",
		"plague_mask": "venom_ring",
		"thorn_shield": "kite_shield",
		"guard_blade": "steel_sword",
		"war_banner": "small_bell"
	}
	var icon_id: String = str(icon_aliases.get(item_id, item_id))
	return "res://assets/sprites/items/" + icon_id + ".png"


## Get enemy sprite path from enemy id (with fallback). Prefer final art drops.
static func get_enemy_sprite_path(enemy_id: String) -> String:
	var final_path: String = "res://art/enemies/" + enemy_id + ".png"
	if ResourceLoader.exists(final_path):
		return final_path
	var map: Dictionary = {
		"slime": "enemy_slime",
		"rat_thief": "enemy_rat",
		"moss_guard": "enemy_moss_guard",
		"candle_imp": "enemy_candle_imp",
		"thorn_bug": "enemy_moss_guard",
		"lost_squire": "enemy_goblin",
		"jar_mimic": "enemy_goblin",
		"goblin_scout": "enemy_goblin",
		"goblin_captain": "enemy_elite",
		"crystal_ogre": "enemy_elite",
		"boss_pack_drake": "enemy_boss"
	}
	var sprite_name: String = str(map.get(enemy_id, "enemy_goblin"))
	var mapped_final_path: String = "res://art/enemies/" + sprite_name + ".png"
	if ResourceLoader.exists(mapped_final_path):
		return mapped_final_path
	return "res://assets/sprites/enemies/" + sprite_name + ".png"


## Rarity color mapping.
static func rarity_color(rarity: String) -> Color:
	match rarity:
		"rare":
			return Color("#6ab4f7")
		"epic":
			return Color("#c48af0")
		"legendary":
			return Color("#f0c040")
		_:
			return Color("#d4c4a0")


## Rarity glow intensity for card borders.
static func rarity_glow(rarity: String) -> Color:
	match rarity:
		"rare":
			return Color("#4a90d9", 0.8)
		"epic":
			return Color("#9b59b6", 0.8)
		"legendary":
			return Color("#f39c12", 0.9)
		_:
			return Color("#8b7355", 0.5)


## Get the UI card frame texture path for a given rarity.
static func get_card_frame_texture(rarity: String) -> Texture2D:
	var path := "res://assets/sprites/ui/card_frame_common.png"
	match rarity:
		"rare":
			path = "res://assets/sprites/ui/card_frame_rare.png"
		"epic":
			path = "res://assets/sprites/ui/card_frame_epic.png"
		"legendary":
			path = "res://assets/sprites/ui/card_frame_legendary.png"
	var tex = load(path)
	if tex is Texture2D:
		return tex
	return null


## Create a stable reward card panel. Avoid texture frames here because some imported
## frame assets contain checkerboard transparency baked into the image.
static func make_card_with_frame(parent: Control, rarity: String, min_size: Vector2 = Vector2(300, 400)) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.size = min_size
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.92, 0.85, 0.71, 0.97)
	style.border_color = rarity_glow(rarity)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)


	if parent:
		parent.add_child(panel)
	return panel

## Create a panel with a UI texture as background (generic).
static func make_textured_panel(parent: Control, texture_path: String, min_size: Vector2 = Vector2(200, 200), margin: int = 12) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = min_size

	var tex = load(texture_path)
	if tex is Texture2D:
		var tex_rect = TextureRect.new()
		tex_rect.texture = tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tex_rect)

	var inner_style = StyleBoxFlat.new()
	inner_style.bg_color = Color(0, 0, 0, 0)
	inner_style.set_content_margin_all(margin)
	panel.add_theme_stylebox_override("panel", inner_style)

	if parent:
		parent.add_child(panel)
	return panel


## Get map node base texture path by type.
static func get_node_base_path(node_type: String) -> String:
	match node_type:
		"elite":
			return "res://assets/sprites/ui/node_base_elite.png"
		"boss":
			return "res://assets/sprites/ui/node_base_boss.png"
		_:
			return "res://assets/sprites/ui/node_base_normal.png"


## Create a backpack slot with texture background.
static func make_backpack_slot_bg(parent: Control, size: Vector2 = Vector2(82, 82)) -> TextureRect:
	var tex = load("res://assets/sprites/ui/slot_backpack.png")
	if tex is Texture2D:
		var tex_rect = TextureRect.new()
		tex_rect.texture = tex
		tex_rect.custom_minimum_size = size
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if parent:
			parent.add_child(tex_rect)
		return tex_rect
	return null


## ==================== 通用 UI 组件 ====================

# 颜色常量
const PANEL_BG_DARK = Color("#2a1f14")
const PANEL_BORDER = Color("#8b6b4a")
const PANEL_BG_LIGHT = Color("#f0e4c8")
const TEXT_PRIMARY = Color("#f5e6c8")
const TEXT_SECONDARY = Color("#d8cfb8")
const ELEMENT_FIRE = Color("#ff8a3d")
const ELEMENT_POISON = Color("#8bdc5c")
const ELEMENT_ARMOR = Color("#9bd7ff")
const COLOR_SUCCESS = Color("#3a6b2e")
const COLOR_DANGER = Color("#6b2e2e")


## Create a generic panel with customizable position, size, and colors.
static func make_panel(parent: Control, pos: Vector2, size: Vector2, bg: Color, border: Color, radius: int, border_width: int = 2, content_margin: int = 10) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.custom_minimum_size = size
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(content_margin)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


## Create a round icon panel with text inside.
static func make_round_icon(parent: Control, text: String, size: int = 40, bg_color: Color = Color("#E8D8B0", 0.88), border_color: Color = Color("#B8874A", 0.86), font_size: int = 20, font_color: Color = Color("#4a2e18")) -> PanelContainer:
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(size, size)
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(size / 2)
	style.set_content_margin_all(2)
	icon.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	icon.add_child(label)
	parent.add_child(icon)
	return icon


## Create a HUD button with customizable colors (supports disabled state).
static func make_hud_button(parent: Control, text: String, min_size: Vector2, bg: Color, border: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color("#f7e7bf"))
	btn.add_theme_color_override("font_hover_color", Color("#fff4d6"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffd98a"))
	btn.add_theme_color_override("font_disabled_color", Color("#8a7e6a"))

	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		match state:
			"normal":
				style.bg_color = bg
			"hover":
				style.bg_color = bg.lightened(0.08)
			"pressed":
				style.bg_color = bg.darkened(0.10)
			"disabled":
				style.bg_color = bg.darkened(0.25)
		style.border_color = border if state != "disabled" else border.darkened(0.3)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		btn.add_theme_stylebox_override(state, style)

	parent.add_child(btn)
	return btn


## Apply shadow to a label with consistent style.
static func apply_label_shadow(label: Label, alpha: float = 0.6, offset: int = 2) -> void:
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, alpha))
	label.add_theme_constant_override("shadow_offset_x", offset)
	label.add_theme_constant_override("shadow_offset_y", offset)


## Create a horizontal separator line.
static func make_separator(parent: Control, color: Color = Color(0.55, 0.45, 0.30, 0.45)) -> HSeparator:
	var sep := HSeparator.new()
	sep.custom_minimum_size = Vector2(0, 2)
	var style := StyleBoxLine.new()
	style.color = color
	style.thickness = 1
	sep.add_theme_stylebox_override("separator", style)
	parent.add_child(sep)
	return sep


## Get display name for rarity.
static func rarity_display_name(rarity: String) -> String:
	match rarity:
		"common":
			return "普通"
		"rare":
			return "稀有"
		"epic":
			return "史诗"
		"legendary":
			return "传说"
		_:
			return "未知"
