extends RefCounted
class_name RecipeDatabase

## 配方数据库 —— 加载 data/recipes.json 并提供配方匹配。

const RECIPES_PATH := "res://data/recipes.json"

var _recipes: Array = []


func _init() -> void:
	load_recipes()


func load_recipes() -> void:
	var raw := FileAccess.get_file_as_string(RECIPES_PATH)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_ARRAY:
		_recipes = parsed
	else:
		push_error("recipes.json load failed")
		_recipes = []


func get_all_recipes() -> Array:
	return _recipes.duplicate(true)


func find_recipe(item_ids: Array) -> Dictionary:
	# 空数组直接返回空
	if item_ids.is_empty():
		return {}
	# 构建输入物品 ID 的频率表
	var input_count := _count_map(item_ids)
	for recipe: Dictionary in _recipes:
		var inputs: Array = recipe.get("inputs", [])
		# 长度不匹配则跳过
		if inputs.size() != item_ids.size():
			continue
		# 构建配方的频率表
		var recipe_ids: Array = []
		for entry: Dictionary in inputs:
			recipe_ids.append(str(entry.get("item_id", "")))
		if _count_map(recipe_ids) == input_count:
			return recipe
	return {}


func find_recipe_by_id(recipe_id: String) -> Dictionary:
	for recipe: Dictionary in _recipes:
		if str(recipe.get("id", "")) == recipe_id:
			return recipe
	return {}


func _count_map(ids: Array) -> Dictionary:
	var count := {}
	for id: String in ids:
		var key := str(id)
		count[key] = int(count.get(key, 0)) + 1
	return count
