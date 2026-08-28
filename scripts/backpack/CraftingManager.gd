extends RefCounted
class_name CraftingManager

## 合成执行器 —— 验证配方并消耗材料生成产物。


func analyze_craft(backpack: Dictionary, recipe: Dictionary, instance_ids: Array,
			item_db: ItemDatabase, backpack_manager: BackpackManager) -> Dictionary:
	var inputs: Array = recipe.get("inputs", [])
	if recipe.is_empty():
		return {"ok": false, "reason": "invalid_recipe", "message": "配方不存在。"}
	if instance_ids.is_empty():
		return {"ok": false, "reason": "empty", "message": "先放入材料。"}
	if instance_ids.size() != inputs.size():
		return {
			"ok": false,
			"reason": "wrong_count",
			"message": "还需要 %d 个材料槽。" % max(0, inputs.size() - instance_ids.size())
		}

	var provided_ids: Array = []
	for instance_id in instance_ids:
		var item := backpack_manager.get_item(backpack, str(instance_id))
		if item.is_empty():
			return {"ok": false, "reason": "missing_instance", "message": "有材料已经不在背包里了。"}
		provided_ids.append(str(item.get("item_id", "")))

	var expected_ids: Array = []
	for entry in inputs:
		expected_ids.append(str(entry.get("item_id", "")))
	if not _match_ids(expected_ids, provided_ids):
		return {"ok": false, "reason": "wrong_materials", "message": "材料组合不匹配当前配方。"}

	var output_id := str(recipe.get("output", ""))
	var output_def := item_db.get_item(output_id)
	if output_def.is_empty():
		return {"ok": false, "reason": "invalid_output", "message": "产物数据不存在。"}

	var preview_backpack := backpack.duplicate(true)
	for instance_id in instance_ids:
		backpack_manager.remove_item(preview_backpack, str(instance_id))
	var empty := backpack_manager.find_first_empty(preview_backpack, output_id)
	if empty.x < 0:
		return {"ok": false, "reason": "no_space", "message": "背包空间不足，无法放入产物。"}
	return {"ok": true, "reason": "ok", "message": "可以合成。", "output_pos": empty}


func can_craft(backpack: Dictionary, recipe: Dictionary, instance_ids: Array,
			item_db: ItemDatabase, backpack_manager: BackpackManager) -> bool:
	return bool(analyze_craft(backpack, recipe, instance_ids, item_db, backpack_manager).get("ok", false))


func craft(backpack: Dictionary, recipe: Dictionary, instance_ids: Array,
			backpack_manager: BackpackManager, item_db: ItemDatabase) -> Dictionary:
	var analysis := analyze_craft(backpack, recipe, instance_ids, item_db, backpack_manager)
	if not analysis.get("ok", false):
		return {"success": false, "output_pos": Vector2i(-1, -1), "reason": analysis.get("reason", "failed"), "message": analysis.get("message", "合成失败。")}

	for instance_id in instance_ids:
		backpack_manager.remove_item(backpack, str(instance_id))

	var output_id := str(recipe.get("output", ""))
	var output_pos: Vector2i = analysis.get("output_pos", Vector2i(-1, -1))
	var placed := backpack_manager.add_item(backpack, output_id, output_pos.x, output_pos.y)
	if not placed:
		return {"success": false, "output_pos": Vector2i(-1, -1), "reason": "no_space", "message": "背包空间不足，无法放入产物。"}

	return {"success": true, "output_pos": output_pos, "reason": "ok", "message": "合成成功。"}


func _match_ids(expected: Array, provided: Array) -> bool:
	if expected.size() != provided.size():
		return false
	var expected_count := {}
	var provided_count := {}
	for id in expected:
		expected_count[str(id)] = int(expected_count.get(str(id), 0)) + 1
	for id in provided:
		provided_count[str(id)] = int(provided_count.get(str(id), 0)) + 1
	return expected_count == provided_count
