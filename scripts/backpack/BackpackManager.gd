extends RefCounted
class_name BackpackManager

const WIDTH := 6
const HEIGHT := 5
const ITEM_DB_SCRIPT := preload("res://scripts/backpack/ItemDatabase.gd")

var item_db: ItemDatabase


func _init() -> void:
	item_db = ITEM_DB_SCRIPT.new()
	item_db.load_items()


func create_empty() -> Dictionary:
	return {"width": WIDTH, "height": HEIGHT, "items": [], "next_instance": 1}


func add_item(backpack: Dictionary, item_id: String, x: int, y: int) -> bool:
	if not can_place(backpack, item_id, x, y):
		return false
	var instance_id = "i" + str(int(backpack.get("next_instance", 1)))
	backpack["next_instance"] = int(backpack.get("next_instance", 1)) + 1
	backpack["items"].append({"instance_id": instance_id, "item_id": item_id, "x": x, "y": y})
	return true


func can_place(backpack: Dictionary, item_id: String, x: int, y: int, ignore_instance: String = "") -> bool:
	for cell in get_occupied_cells_for_item(item_id, x, y):
		if not _is_in_bounds(cell):
			return false
		var blocking := get_item_at(backpack, cell.x, cell.y, ignore_instance)
		if not blocking.is_empty():
			return false
	return true


func move_item(backpack: Dictionary, instance_id: String, x: int, y: int) -> bool:
	var item := get_item(backpack, instance_id)
	if item.is_empty():
		return false
	var item_id := str(item.get("item_id", ""))
	if not can_place(backpack, item_id, x, y, instance_id):
		return false
	for i in range(backpack.get("items", []).size()):
		if str(backpack["items"][i].get("instance_id", "")) == instance_id:
			backpack["items"][i]["x"] = x
			backpack["items"][i]["y"] = y
			return true
	return false


func remove_item(backpack: Dictionary, instance_id: String) -> bool:
	for i in range(backpack.get("items", []).size()):
		if str(backpack["items"][i].get("instance_id", "")) == instance_id:
			backpack["items"].remove_at(i)
			return true
	return false


func get_item(backpack: Dictionary, instance_id: String) -> Dictionary:
	for item in backpack.get("items", []):
		if str(item.get("instance_id", "")) == instance_id:
			return item
	return {}


func get_item_at(backpack: Dictionary, x: int, y: int, ignore_instance: String = "") -> Dictionary:
	for item in backpack.get("items", []):
		if str(item.get("instance_id", "")) == ignore_instance:
			continue
		for cell in get_occupied_cells(item):
			if cell.x == x and cell.y == y:
				return item
	return {}


func find_first_empty(backpack: Dictionary, item_id: String = "") -> Vector2i:
	var target_item_id := item_id if item_id != "" else "iron_sword"
	for y in range(HEIGHT):
		for x in range(WIDTH):
			if can_place(backpack, target_item_id, x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func get_occupied_cells(item: Dictionary) -> Array[Vector2i]:
	return get_occupied_cells_for_item(str(item.get("item_id", "")), int(item.get("x", 0)), int(item.get("y", 0)))


func get_occupied_cells_for_item(item_id: String, x: int, y: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var shape := _shape_for_item(item_id)
	for row in range(shape.size()):
		var row_data: Array = shape[row]
		for col in range(row_data.size()):
			if int(row_data[col]) == 1:
				result.append(Vector2i(x + col, y + row))
	return result


func sorted_items(backpack: Dictionary) -> Array:
	var items = backpack.get("items", []).duplicate(true)
	items.sort_custom(func(a, b): return int(a.get("y", 0)) * WIDTH + int(a.get("x", 0)) < int(b.get("y", 0)) * WIDTH + int(b.get("x", 0)))
	return items


func _shape_for_item(item_id: String) -> Array:
	var item_def := item_db.get_item(item_id)
	var shape: Array = item_def.get("shape", [])
	if shape.is_empty():
		return [[1]]
	var sanitized: Array = []
	for row in shape:
		if typeof(row) != TYPE_ARRAY:
			continue
		var sanitized_row: Array = []
		for cell in row:
			sanitized_row.append(1 if int(cell) == 1 else 0)
		if not sanitized_row.is_empty():
			sanitized.append(sanitized_row)
	return sanitized if not sanitized.is_empty() else [[1]]


func _is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < WIDTH and pos.y < HEIGHT
