extends Button

signal item_selected(instance_id: String)
signal item_dropped(instance_id: String, x: int, y: int)

var grid_pos = Vector2i.ZERO
var item: Dictionary = {}
var draggable = false
var display_name = ""


func setup(pos: Vector2i, item_data: Dictionary, label_text: String, can_drag: bool) -> void:
	grid_pos = pos
	item = item_data
	display_name = label_text
	draggable = can_drag
	text = label_text
	tooltip_text = label_text
	custom_minimum_size = Vector2(54, 54)
	focus_mode = Control.FOCUS_NONE


func _pressed() -> void:
	if not item.is_empty():
		item_selected.emit(str(item.get("instance_id", "")))


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not draggable or item.is_empty():
		return null
	var preview = Label.new()
	preview.text = display_name
	preview.add_theme_color_override("font_color", Color.WHITE)
	preview.add_theme_color_override("font_shadow_color", Color.BLACK)
	set_drag_preview(preview)
	modulate = Color(1, 1, 1, 0.45)
	return {"instance_id": str(item.get("instance_id", ""))}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or not data.has("instance_id"):
		return false
	return draggable or grid_pos.x == -1


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	modulate = Color.WHITE
	item_dropped.emit(str(data.get("instance_id", "")), grid_pos.x, grid_pos.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		modulate = Color.WHITE
