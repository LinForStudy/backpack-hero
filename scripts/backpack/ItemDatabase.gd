extends RefCounted
class_name ItemDatabase

const ITEMS_PATH := "res://data/items.json"

var items_by_id: Dictionary = {}


func load_items() -> void:
	items_by_id.clear()
	var raw = FileAccess.get_file_as_string(ITEMS_PATH)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Unable to parse items.json")
		return
	for item in parsed:
		items_by_id[str(item.get("id", ""))] = item


func get_item(id: String) -> Dictionary:
	if items_by_id.is_empty():
		load_items()
	return items_by_id.get(id, {})


func get_all_items() -> Array:
	if items_by_id.is_empty():
		load_items()
	return items_by_id.values()

