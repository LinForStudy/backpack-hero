extends RefCounted
class_name SynergyResolver

const GRID_WIDTH := 6


func resolve(backpack: Dictionary, item_db: ItemDatabase) -> Array:
	var result: Array = []
	for item in backpack.get("items", []):
		var def = item_db.get_item(str(item.get("item_id", "")))
		var tags: Array = def.get("tags", [])
		if tags.has("fire_rune"):
			_add_for_adjacent_weapon(result, backpack, item_db, item, "火符文让相邻武器附加燃烧。", "fire_rune")
		if tags.has("emerald"):
			_add_for_adjacent_weapon(result, backpack, item_db, item, "绿宝石强化相邻武器伤害。", "emerald")
		if tags.has("poison_bottle"):
			_add_for_adjacent_tag(result, backpack, item_db, item, "poison_bottle", "毒物共鸣：额外施加 1 层中毒。", "poison_pair")
		if tags.has("bell"):
			_add_for_same_row_weapon(result, backpack, item_db, item, "铃音阵列：同一行武器伤害提高。", "bell_row")
		if tags.has("key"):
			_add_for_next_weapon(result, backpack, item_db, item, "排在前面的金钥匙强化下一件武器。", "key_order")
	return result


func has_adjacent_tag(backpack: Dictionary, item: Dictionary, item_db: ItemDatabase, tag: String) -> bool:
	for other in _adjacent_items(backpack, item):
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has(tag):
			return true
	return false


func count_adjacent_tag(backpack: Dictionary, item: Dictionary, item_db: ItemDatabase, tag: String) -> int:
	var count = 0
	for other in _adjacent_items(backpack, item):
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has(tag):
			count += 1
	return count


func count_adjacent_tags(backpack: Dictionary, item: Dictionary, item_db: ItemDatabase, tags: Array[String]) -> int:
	var count = 0
	for other in _adjacent_items(backpack, item):
		var def = item_db.get_item(str(other.get("item_id", "")))
		var other_tags: Array = def.get("tags", [])
		for tag in tags:
			if other_tags.has(tag):
				count += 1
				break
	return count


func count_same_row_tag(backpack: Dictionary, item: Dictionary, item_db: ItemDatabase, tag: String) -> int:
	var row = int(item.get("y", -1))
	var count = 0
	for other in backpack.get("items", []):
		if other == item:
			continue
		if int(other.get("y", -2)) != row:
			continue
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has(tag):
			count += 1
	return count


func count_row_weapons(backpack: Dictionary, row: int, item_db: ItemDatabase) -> int:
	var count = 0
	for other in backpack.get("items", []):
		if int(other.get("y", -1)) != row:
			continue
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has("weapon"):
			count += 1
	return count


func previous_scanned_item(backpack: Dictionary, item: Dictionary) -> Dictionary:
	var items := _sorted_items(backpack)
	for index in range(items.size()):
		if str(items[index].get("instance_id", "")) == str(item.get("instance_id", "")):
			return items[index - 1] if index > 0 else {}
	return {}


func next_scanned_weapon(backpack: Dictionary, item: Dictionary, item_db: ItemDatabase) -> Dictionary:
	var items := _sorted_items(backpack)
	var seen = false
	for other in items:
		if seen:
			var def = item_db.get_item(str(other.get("item_id", "")))
			if def.get("tags", []).has("weapon"):
				return other
		if str(other.get("instance_id", "")) == str(item.get("instance_id", "")):
			seen = true
	return {}


func _add_for_adjacent_weapon(result: Array, backpack: Dictionary, item_db: ItemDatabase, item: Dictionary, text: String, kind: String) -> void:
	for other in _adjacent_items(backpack, item):
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has("weapon"):
			result.append({
				"kind": kind,
				"text": text,
				"from": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
				"to": Vector2i(int(other.get("x", 0)), int(other.get("y", 0))),
				"target_instance": str(other.get("instance_id", ""))
			})


func _add_for_adjacent_tag(result: Array, backpack: Dictionary, item_db: ItemDatabase, item: Dictionary, tag: String, text: String, kind: String) -> void:
	for other in _adjacent_items(backpack, item):
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has(tag):
			result.append({
				"kind": kind,
				"text": text,
				"from": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
				"to": Vector2i(int(other.get("x", 0)), int(other.get("y", 0))),
				"target_instance": str(item.get("instance_id", ""))
			})


func _add_for_same_row_weapon(result: Array, backpack: Dictionary, item_db: ItemDatabase, item: Dictionary, text: String, kind: String) -> void:
	var row = int(item.get("y", -1))
	for other in backpack.get("items", []):
		if other == item or int(other.get("y", -2)) != row:
			continue
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has("weapon"):
			result.append({
				"kind": kind,
				"text": text,
				"from": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
				"to": Vector2i(int(other.get("x", 0)), int(other.get("y", 0))),
				"target_instance": str(other.get("instance_id", ""))
			})


func _add_for_next_weapon(result: Array, backpack: Dictionary, item_db: ItemDatabase, item: Dictionary, text: String, kind: String) -> void:
	var next_weapon := next_scanned_weapon(backpack, item, item_db)
	if next_weapon.is_empty():
		return
	result.append({
		"kind": kind,
		"text": text,
		"from": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
		"to": Vector2i(int(next_weapon.get("x", 0)), int(next_weapon.get("y", 0))),
		"target_instance": str(next_weapon.get("instance_id", ""))
	})


func _adjacent_items(backpack: Dictionary, item: Dictionary) -> Array:
	var result: Array = []
	var x = int(item.get("x", 0))
	var y = int(item.get("y", 0))
	for other in backpack.get("items", []):
		if other == item:
			continue
		var ox = int(other.get("x", -99))
		var oy = int(other.get("y", -99))
		if abs(ox - x) + abs(oy - y) == 1:
			result.append(other)
	return result


func _sorted_items(backpack: Dictionary) -> Array:
	var items = backpack.get("items", []).duplicate(true)
	items.sort_custom(func(a, b): return int(a.get("y", 0)) * GRID_WIDTH + int(a.get("x", 0)) < int(b.get("y", 0)) * GRID_WIDTH + int(b.get("x", 0)) )
	return items
