extends Node

const ITEM_DB_SCRIPT := preload("res://scripts/backpack/ItemDatabase.gd")
const BACKPACK_SCRIPT := preload("res://scripts/backpack/BackpackManager.gd")
const RECIPE_DB_SCRIPT := preload("res://scripts/backpack/RecipeDatabase.gd")
const CRAFTING_SCRIPT := preload("res://scripts/backpack/CraftingManager.gd")

var item_db: ItemDatabase
var backpack_manager: BackpackManager
var recipe_db: RecipeDatabase
var crafting_manager: CraftingManager
var enemies: Array = []
var classes: Array = []
var rewards: Dictionary = {}
var rng = RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	item_db = ITEM_DB_SCRIPT.new()
	item_db.load_items()
	backpack_manager = BACKPACK_SCRIPT.new()
	recipe_db = RECIPE_DB_SCRIPT.new()
	crafting_manager = CRAFTING_SCRIPT.new()
	enemies = _load_json_array("res://data/enemies.json")
	classes = _load_json_array("res://data/classes.json")
	rewards = _load_json_dict("res://data/rewards.json")


func _load_json_array(path: String) -> Array:
	var raw = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_ARRAY:
		return parsed
	push_error("JSON array load failed: " + path)
	return []


func _load_json_dict(path: String) -> Dictionary:
	var raw = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_error("JSON dictionary load failed: " + path)
	return {}


func change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func start_new_run(class_id: String = "swordsman") -> void:
	var class_def = _find_by_id(classes, class_id)
	GameState.reset()
	GameState.hero = class_def.get("stats", {}).duplicate(true)
	GameState.hero["class_id"] = class_id
	GameState.hero["class_name"] = class_def.get("name", "剑士")
	GameState.backpack = backpack_manager.create_empty()
	for entry in class_def.get("initial_items", []):
		var item_id = str(entry.get("item_id", ""))
		backpack_manager.add_item(GameState.backpack, item_id, int(entry.get("x", 0)), int(entry.get("y", 0)))
	GameState.run_active = true
	GameState.set_message("剑士整装出发。")
	SaveManager.save_run()
	change_scene("res://scenes/RunMapScene.tscn")


func start_current_floor_battle() -> void:
	GameState.current_enemy_tier = _tier_for_floor(GameState.get_floor())
	GameState.current_enemy = _pick_enemy(GameState.current_enemy_tier)
	GameState.current_enemy["hp"] = int(GameState.current_enemy.get("max_hp", 1))
	GameState.current_enemy["burn_stacks"] = 0
	GameState.current_enemy["poison_stacks"] = 0
	GameState.current_enemy["intent_index"] = 0
	SaveManager.save_run()
	change_scene("res://scenes/BattleScene.tscn")


func complete_battle() -> void:
	GameState.defeated_count += 1
	var gold = int(GameState.current_enemy.get("reward_gold", 0)) + _bonus_gold_from_backpack()
	GameState.add_gold(gold)
	GameState.reward_choices = generate_rewards(GameState.current_enemy_tier)
	GameState.set_message("战斗胜利，金币 +" + str(gold) + "。")
	SaveManager.save_run()
	if GameState.current_enemy_tier == "boss":
		finish_run("victory")
	else:
		change_scene("res://scenes/RewardScene.tscn")


func lose_battle(reason: String = "defeat") -> void:
	finish_run(reason)


func finish_run(result: String) -> void:
	GameState.run_result = result
	GameState.run_active = false
	SaveManager.clear_run()
	change_scene("res://scenes/GameOverScene.tscn")


func continue_after_reward() -> void:
	change_scene("res://scenes/BackpackManageScene.tscn")


func go_to_next_floor() -> void:
	if GameState.get_floor() >= GameState.MAX_FLOOR:
		finish_run("victory")
		return
	GameState.advance_floor()
	SaveManager.save_run()
	change_scene("res://scenes/RunMapScene.tscn")


func generate_rewards(tier: String) -> Array:
	var pool: Array = rewards.get(tier, rewards.get("normal", []))
	var weighted_pool := _build_weighted_reward_pool(pool)
	var choices: Array = []
	while choices.size() < 3 and not weighted_pool.is_empty():
		var picked := str(weighted_pool[rng.randi_range(0, weighted_pool.size() - 1)])
		if not choices.has(picked):
			choices.append(picked)
		_remove_all_instances(weighted_pool, picked)
	var fallback := pool.duplicate()
	fallback.shuffle()
	for item_id in fallback:
		if choices.size() >= 3:
			break
		var id := str(item_id)
		if not choices.has(id):
			choices.append(id)
	while choices.size() < 3 and pool.size() > 0:
		choices.append(str(pool[rng.randi_range(0, pool.size() - 1)]))
	return choices


func add_reward_to_backpack(item_id: String) -> bool:
	var empty = backpack_manager.find_first_empty(GameState.backpack, item_id)
	if empty.x < 0:
		EventBus.announce("背包已满，无法放入。")
		return false
	var ok = backpack_manager.add_item(GameState.backpack, item_id, empty.x, empty.y)
	if ok:
		EventBus.backpack_changed.emit()
		SaveManager.save_run()
	return ok


func sell_item_instance(instance_id: String) -> void:
	var item = backpack_manager.get_item(GameState.backpack, instance_id)
	if item.is_empty():
		return
	var def = item_db.get_item(str(item.get("item_id", "")))
	var value = _sell_value(str(def.get("rarity", "common")))
	backpack_manager.remove_item(GameState.backpack, instance_id)
	GameState.add_gold(value)
	EventBus.backpack_changed.emit()
	SaveManager.save_run()


func sell_reward(item_id: String) -> void:
	var def = item_db.get_item(item_id)
	GameState.add_gold(_sell_value(str(def.get("rarity", "common"))))
	SaveManager.save_run()


func discard_item_instance(instance_id: String) -> void:
	backpack_manager.remove_item(GameState.backpack, instance_id)
	EventBus.backpack_changed.emit()
	SaveManager.save_run()


func move_backpack_item(instance_id: String, x: int, y: int) -> bool:
	var ok = backpack_manager.move_item(GameState.backpack, instance_id, x, y)
	if ok:
		EventBus.backpack_changed.emit()
		SaveManager.save_run()
	return ok


func get_craft_preview(instance_ids: Array) -> Dictionary:
	var result := {
		"ok": false,
		"recipe": {},
		"output_id": "",
		"message": "先放入材料。"
	}
	if instance_ids.is_empty():
		return result
	var item_ids: Array[String] = []
	for instance_id in instance_ids:
		if str(instance_id) == "":
			continue
		var item := backpack_manager.get_item(GameState.backpack, str(instance_id))
		if item.is_empty():
			result["message"] = "有材料已经不在背包里了。"
			return result
		item_ids.append(str(item.get("item_id", "")))
	var recipe := recipe_db.find_recipe(item_ids)
	if recipe.is_empty():
		result["message"] = "当前组合没有匹配配方。"
		return result
	var analysis := crafting_manager.analyze_craft(GameState.backpack, recipe, instance_ids, item_db, backpack_manager)
	result["ok"] = bool(analysis.get("ok", false))
	result["recipe"] = recipe
	result["output_id"] = str(recipe.get("output", ""))
	result["message"] = str(analysis.get("message", "可以合成。"))
	return result


func craft_items(recipe_id: String, instance_ids: Array) -> bool:
	return bool(craft_items_detailed(recipe_id, instance_ids).get("success", false))


func craft_items_detailed(recipe_id: String, instance_ids: Array) -> Dictionary:
	var recipe := recipe_db.find_recipe_by_id(recipe_id)
	if recipe.is_empty():
		var missing_recipe := {"success": false, "reason": "invalid_recipe", "message": "配方不存在。"}
		EventBus.announce(str(missing_recipe.get("message", "配方不存在。")))
		return missing_recipe
	var analysis := crafting_manager.analyze_craft(GameState.backpack, recipe, instance_ids, item_db, backpack_manager)
	if not analysis.get("ok", false):
		EventBus.announce(str(analysis.get("message", "合成失败。")))
		return {"success": false, "reason": analysis.get("reason", "failed"), "message": analysis.get("message", "合成失败。")}
	var result := crafting_manager.craft(GameState.backpack, recipe, instance_ids, backpack_manager, item_db)
	if not result.get("success", false):
		var failed_message := str(result.get("message", "合成失败。"))
		EventBus.announce(failed_message)
		return {"success": false, "reason": result.get("reason", "failed"), "message": failed_message}
	EventBus.item_crafted.emit(str(recipe.get("output", "")), instance_ids.duplicate())
	EventBus.backpack_changed.emit()
	SaveManager.save_run()
	var output_name := str(item_db.get_item(str(recipe.get("output", ""))).get("name", "未知物品"))
	var success_message := "合成成功：获得 %s！" % output_name
	EventBus.announce(success_message)
	return {
		"success": true,
		"reason": "ok",
		"message": success_message,
		"output_id": str(recipe.get("output", "")),
		"output_pos": result.get("output_pos", Vector2i(-1, -1))
	}


func get_build_summary() -> Dictionary:
	var scores := {
		"fire": 0,
		"poison": 0,
		"shield": 0
	}
	var inventory := _inventory_count_map()
	for entry in GameState.backpack.get("items", []):
		var item_id := str(entry.get("item_id", ""))
		var item_def := item_db.get_item(item_id)
		for route_key in scores.keys():
			scores[route_key] += _score_item_for_route(item_def, route_key)

	var ranked_routes := ["fire", "poison", "shield"]
	ranked_routes.sort_custom(func(a: String, b: String) -> bool:
		return int(scores[a]) > int(scores[b])
	)

	var primary_route := str(ranked_routes[0])
	var secondary_route := str(ranked_routes[1])
	var profile := _route_profile(primary_route)
	var recommendation := _next_route_recommendation(primary_route, inventory)
	var secondary_profile := _route_profile(secondary_route)

	return {
		"route_key": primary_route,
		"route_name": str(profile.get("name", "火焰爆发")),
		"route_blurb": str(profile.get("blurb", "先围绕核心件成型。")),
		"route_focus": str(profile.get("focus", "先补核心件，再补成品。")),
		"primary_score": int(scores[primary_route]),
		"secondary_route_key": secondary_route,
		"secondary_route_name": str(secondary_profile.get("name", "毒伤续航")),
		"secondary_score": int(scores[secondary_route]),
		"scores": scores,
		"recommended_item_id": str(recommendation.get("item_id", "")),
		"recommended_item_name": str(recommendation.get("item_name", "")),
		"recommended_reason": str(recommendation.get("reason", "先补核心材料。")),
		"recommended_route_name": str(recommendation.get("route_name", str(profile.get("name", "火焰爆发")))),
		"near_recipe_text": str(recommendation.get("near_recipe_text", ""))
	}


func get_reward_advice(item_id: String) -> Dictionary:
	var item_def := item_db.get_item(item_id)
	if item_def.is_empty():
		return {
			"label": "中立",
			"text": "这件奖励当前没有路线建议。",
			"tone": "neutral"
		}
	var summary := get_build_summary()
	var primary_route := str(summary.get("route_key", "fire"))
	var primary_profile := _route_profile(primary_route)
	var best_route := ""
	var best_score := -1
	for route_key in ["fire", "poison", "shield"]:
		var route_score := _score_item_for_route(item_def, route_key)
		if route_score > best_score:
			best_score = route_score
			best_route = route_key
	if best_score <= 0:
		return {
			"label": "通用补强",
			"text": "泛用收益，适合作为过渡件。",
			"tone": "neutral"
		}
	var best_profile := _route_profile(best_route)
	if best_route == primary_route:
		return {
			"label": "强推荐",
			"text": "贴合当前%s：%s" % [str(primary_profile.get("name", "火焰爆发")), _route_pick_reason(primary_route, item_id)],
			"tone": "primary"
		}
	if int(summary.get("primary_score", 0)) >= 4:
		return {
			"label": "可转向",
			"text": "这件更偏向%s，想转流派时很值。" % str(best_profile.get("name", "毒伤续航")),
			"tone": "pivot"
		}
	return {
		"label": "潜力件",
		"text": "这件会把你往%s推进。" % str(best_profile.get("name", "毒伤续航")),
		"tone": "setup"
	}


func _route_profile(route_key: String) -> Dictionary:
	match route_key:
		"poison":
			return {
				"name": "毒伤续航",
				"blurb": "多拿毒瓶和升级毒物，靠中毒叠层滚雪球。",
				"focus": "优先毒瓶、剧毒瓶、剧毒指环。",
				"reward_ids": ["poison_bottle", "toxic_vial", "venom_needle", "venom_ring", "plague_mask", "bone", "blue_potion"],
				"tag_weights": {"poison": 3, "poison_bottle": 3, "bone": 2, "armor": 1}
			}
		"shield":
			return {
				"name": "盾甲稳健",
				"blurb": "堆护甲和反击，先活下来再慢慢磨死敌人。",
				"focus": "优先圆盾、荆棘盾、大盾、卫戍短刃。",
				"reward_ids": ["round_shield", "kite_shield", "thorn_shield", "great_shield", "guard_blade", "leather_boots", "red_potion"],
				"tag_weights": {"shield": 3, "armor": 2, "boots": 1, "heal": 1}
			}
		_:
			return {
				"name": "火焰爆发",
				"blurb": "围绕火符文和武器排布，打一波爆发和燃烧。",
				"focus": "优先火符文、燃烧核心、火焰剑、日炎弯刀。",
				"reward_ids": ["fire_rune", "burning_core", "flame_sword", "inferno_blade", "sunfire_saber", "small_bell", "war_banner", "emerald", "iron_sword"],
				"tag_weights": {"fire": 3, "fire_rune": 3, "bell": 2, "sword": 1, "emerald": 1}
			}


func _score_item_for_route(item_def: Dictionary, route_key: String) -> int:
	var profile := _route_profile(route_key)
	var item_id := str(item_def.get("id", ""))
	var score := 0
	if profile.get("reward_ids", []).has(item_id):
		score += 2
	var tag_weights: Dictionary = profile.get("tag_weights", {})
	for tag in item_def.get("tags", []):
		var key := str(tag)
		score += int(tag_weights.get(key, 0))
	return score


func _next_route_recommendation(route_key: String, inventory: Dictionary) -> Dictionary:
	var profile := _route_profile(route_key)
	var reward_ids: Array = profile.get("reward_ids", [])
	for recipe in recipe_db.get_all_recipes():
		var output_id := str(recipe.get("output", ""))
		if not reward_ids.has(output_id):
			continue
		var missing_item_ids := _missing_item_ids_for_recipe(recipe, inventory)
		if missing_item_ids.size() == 1:
			var missing_id := str(missing_item_ids[0])
			return {
				"item_id": missing_id,
				"item_name": str(item_db.get_item(missing_id).get("name", missing_id)),
				"reason": "再补 1 件就能合成 %s。" % str(item_db.get_item(output_id).get("name", output_id)),
				"route_name": str(profile.get("name", "火焰爆发")),
				"near_recipe_text": str(item_db.get_item(output_id).get("name", output_id))
			}
	for item_id in reward_ids:
		var key := str(item_id)
		if int(inventory.get(key, 0)) <= 0:
			return {
				"item_id": key,
				"item_name": str(item_db.get_item(key).get("name", key)),
				"reason": "先把缺的核心件补齐。",
				"route_name": str(profile.get("name", "火焰爆发")),
				"near_recipe_text": ""
			}
	var fallback_id := ""
	if not reward_ids.is_empty():
		fallback_id = str(reward_ids[0])
	return {
		"item_id": fallback_id,
		"item_name": str(item_db.get_item(fallback_id).get("name", fallback_id)),
		"reason": str(profile.get("focus", "继续补核心件。")),
		"route_name": str(profile.get("name", "火焰爆发")),
		"near_recipe_text": ""
	}


func _missing_item_ids_for_recipe(recipe: Dictionary, inventory: Dictionary) -> Array[String]:
	var counts := inventory.duplicate(true)
	var missing: Array[String] = []
	for input in recipe.get("inputs", []):
		var item_id := str(input.get("item_id", ""))
		var have := int(counts.get(item_id, 0))
		if have > 0:
			counts[item_id] = have - 1
		else:
			missing.append(item_id)
	return missing


func _inventory_count_map() -> Dictionary:
	var counts := {}
	for entry in GameState.backpack.get("items", []):
		var item_id := str(entry.get("item_id", ""))
		counts[item_id] = int(counts.get(item_id, 0)) + 1
	return counts


func _build_weighted_reward_pool(pool: Array) -> Array:
	var weighted := pool.duplicate()
	var summary := get_build_summary()
	var primary_route := str(summary.get("route_key", "fire"))
	var secondary_route := str(summary.get("secondary_route_key", "poison"))
	var primary_score := int(summary.get("primary_score", 0))
	var secondary_score := int(summary.get("secondary_score", 0))
	for item_id in pool:
		var id := str(item_id)
		if _item_matches_route(id, primary_route):
			weighted.append(id)
			if primary_score >= 4:
				weighted.append(id)
		if secondary_score >= 3 and _item_matches_route(id, secondary_route):
			weighted.append(id)
	return weighted


func _item_matches_route(item_id: String, route_key: String) -> bool:
	var item_def := item_db.get_item(item_id)
	if item_def.is_empty():
		return false
	return _score_item_for_route(item_def, route_key) > 0


func _remove_all_instances(values: Array, item_id: String) -> void:
	for i in range(values.size() - 1, -1, -1):
		if str(values[i]) == item_id:
			values.remove_at(i)


func _route_pick_reason(route_key: String, item_id: String) -> String:
	match route_key:
		"poison":
			if item_id == "bone":
				return "它能把毒瓶推进到剧毒指环路线。"
			if item_id == "toxic_vial" or item_id == "venom_needle" or item_id == "venom_ring" or item_id == "plague_mask":
				return "它会直接抬高每回合中毒层数。"
			return "补毒物数量和升级链，续航会明显变强。"
		"shield":
			if item_id == "great_shield" or item_id == "thorn_shield":
				return "这是盾甲路线的大成品，稳得多。"
			if item_id == "leather_boots":
				return "它能把圆盾推进到大盾路线。"
			return "继续堆护甲和反击，让前排更稳。"
		_:
			if item_id == "small_bell" or item_id == "war_banner":
				return "同排武器会一起抬伤害，爆发更完整。"
			if item_id == "emerald" or item_id == "burning_core" or item_id == "sunfire_saber":
				return "它既能补相邻伤害，也能推进炼狱之刃。"
			return "补燃烧和核心武器，爆发链会更顺。"


func _sell_value(rarity: String) -> int:
	match rarity:
		"rare":
			return 18
		"epic":
			return 28
		_:
			return 8


func _bonus_gold_from_backpack() -> int:
	var bonus = 0
	for item in GameState.backpack.get("items", []):
		var def = item_db.get_item(str(item.get("item_id", "")))
		bonus += int(def.get("base_effect", {}).get("bonus_gold", 0))
	return bonus


func _tier_for_floor(floor: int) -> String:
	if floor >= GameState.MAX_FLOOR:
		return "boss"
	if floor == 3:
		return "elite"
	return "normal"


func _pick_enemy(tier: String) -> Dictionary:
	var candidates: Array = []
	for enemy in enemies:
		if str(enemy.get("tier", "")) == tier:
			candidates.append(enemy)
	if candidates.is_empty():
		return enemies[0].duplicate(true) if not enemies.is_empty() else {}
	return candidates[rng.randi_range(0, candidates.size() - 1)].duplicate(true)


func _find_by_id(list: Array, id: String) -> Dictionary:
	for item in list:
		if str(item.get("id", "")) == id:
			return item
	return list[0] if not list.is_empty() else {}
