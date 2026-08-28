extends RefCounted
class_name CombatResolver
const ITEM_DB_SCRIPT := preload("res://scripts/backpack/ItemDatabase.gd")
const BACKPACK_SCRIPT := preload("res://scripts/backpack/BackpackManager.gd")
const SYNERGY_SCRIPT := preload("res://scripts/backpack/SynergyResolver.gd")
const STATUS_SCRIPT := preload("res://scripts/battle/StatusEffectManager.gd")
const ENEMY_AI_SCRIPT := preload("res://scripts/battle/EnemyAI.gd")

var item_db: ItemDatabase
var backpack_manager: BackpackManager
var synergy_resolver: SynergyResolver
var status_manager: StatusEffectManager
var enemy_ai: EnemyAI
var rng = RandomNumberGenerator.new()
var turn = 0
var max_turns = 10
var context: Dictionary = {}


func _init() -> void:
	rng.randomize()
	item_db = ITEM_DB_SCRIPT.new()
	item_db.load_items()
	backpack_manager = BACKPACK_SCRIPT.new()
	synergy_resolver = SYNERGY_SCRIPT.new()
	status_manager = STATUS_SCRIPT.new()
	enemy_ai = ENEMY_AI_SCRIPT.new()


func start_battle() -> void:
	turn = 0
	context = {"used_once": {}, "battle_started": false}
	_apply_battle_start_items()


var _turn_events: Array = []


func resolve_next_turn() -> Dictionary:
	if GameState.hero.is_empty() or GameState.current_enemy.is_empty():
		return {"state": "invalid", "events": [], "summary": {}}
	turn += 1
	_turn_events.clear()
	_turn_events.append({"type": "turn_started", "turn": turn})
	EventBus.turn_started.emit(turn)
	status_manager.reset_temporary_armor(GameState.hero)
	GameState.hero["retaliate_damage"] = 0
	var poison_damage = status_manager.apply_enemy_status_start(GameState.current_enemy)
	if poison_damage > 0:
		_track({"type": "damage_dealt", "amount": poison_damage, "target": "enemy", "source": "中毒", "crit": false})
		EventBus.damage_dealt.emit(poison_damage, "enemy", "中毒")
	if _check_enemy_dead():
		return _build_result("won")

	var total_player_damage = 0
	var scan_items = backpack_manager.sorted_items(GameState.backpack)
	for item in scan_items:
		total_player_damage += _resolve_item(item)
		if _check_enemy_dead():
			return _build_result("won")

	if _is_swordsman() and turn % 3 == 0:
		total_player_damage += _resolve_swordsman_sweep()
		if _check_enemy_dead():
			return _build_result("won")

	var synergies = synergy_resolver.resolve(GameState.backpack, item_db)
	for synergy in synergies:
		var syn_from: Vector2i = synergy.get("from", Vector2i.ZERO)
		var syn_to: Vector2i = synergy.get("to", Vector2i.ZERO)
		_track({"type": "synergy_triggered", "text": str(synergy.get("text", "")), "from_pos": syn_from, "to_pos": syn_to, "kind": str(synergy.get("kind", ""))})
		EventBus.synergy_triggered.emit(str(synergy.get("text", "")), syn_from, syn_to)

	if _check_enemy_dead():
		return _build_result("won")
	_resolve_enemy_intent()
	if _check_hero_dead():
		return _build_result("lost")

	var burn_damage = status_manager.apply_enemy_status_end(GameState.current_enemy)
	if burn_damage > 0:
		_track({"type": "damage_dealt", "amount": burn_damage, "target": "enemy", "source": "燃烧", "crit": false})
		EventBus.damage_dealt.emit(burn_damage, "enemy", "燃烧")
	if _check_enemy_dead():
		return _build_result("won")

	EventBus.turn_ended.emit(turn)
	_turn_events.append({"type": "turn_ended", "turn": turn})
	if turn >= max_turns:
		if int(GameState.current_enemy.get("hp", 0)) <= int(GameState.hero.get("hp", 0)):
			return _win()
		return _lose()
	return _build_result("running", {"damage": total_player_damage})


func _track(event: Dictionary) -> void:
	_turn_events.append(event)


func _build_result(state: String, extra: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {"state": state, "events": _turn_events.duplicate(true), "summary": _summarize_turn_events()}
	result.merge(extra, true)
	return result


func _summarize_turn_events() -> Dictionary:
	var summary := {
		"damage": 0,
		"armor": 0,
		"burn": 0,
		"poison": 0,
		"healing": 0,
		"items": 0,
		"synergies": 0
	}
	for event in _turn_events:
		match str(event.get("type", "")):
			"damage_dealt":
				if str(event.get("target", "")) == "enemy":
					summary["damage"] = int(summary["damage"]) + int(event.get("amount", 0))
			"armor_gained":
				if str(event.get("owner", "")) == "hero":
					summary["armor"] = int(summary["armor"]) + int(event.get("amount", 0))
			"burn_applied":
				summary["burn"] = int(summary["burn"]) + int(event.get("amount", 0))
			"poison_applied":
				summary["poison"] = int(summary["poison"]) + int(event.get("amount", 0))
			"heal":
				summary["healing"] = int(summary["healing"]) + int(event.get("amount", 0))
			"item_triggered":
				summary["items"] = int(summary["items"]) + 1
			"synergy_triggered":
				summary["synergies"] = int(summary["synergies"]) + 1
	return summary


func get_enemy_intent_text() -> String:
	return str(enemy_ai.get_current_intent(GameState.current_enemy).get("text", "观察"))


func _apply_battle_start_items() -> void:
	if context.get("battle_started", false):
		return
	context["battle_started"] = true
	for item in GameState.backpack.get("items", []):
		var def = item_db.get_item(str(item.get("item_id", "")))
		var effect: Dictionary = def.get("base_effect", {})
		if effect.get("random_start_effect", false):
			if rng.randi_range(0, 1) == 0:
				GameState.heal_hero(6)
				_track({"type": "heal", "amount": 6, "target": "hero", "source": str(def.get("name", ""))})
				EventBus.item_triggered.emit(str(def.get("name", "")), "蘑菇让勇者回复 6 点生命。", _item_pos(item))
			else:
				GameState.hero["hp"] = maxi(1, int(GameState.hero.get("hp", 1)) - 3)
				_track({"type": "damage_taken", "amount": 3, "source": "蘑菇", "dodged": false})
				EventBus.item_triggered.emit(str(def.get("name", "")), "蘑菇味道古怪，勇者损失 3 点生命。", _item_pos(item))


func _resolve_item(item: Dictionary) -> int:
	var def = item_db.get_item(str(item.get("item_id", "")))
	var effect: Dictionary = def.get("base_effect", {})
	var type = str(def.get("type", ""))
	var name = str(def.get("name", "物品"))
	var pos = _item_pos(item)
	match type:
		"weapon":
			var every = int(effect.get("every_turns", 1))
			if every > 1 and turn % every != 0:
				return 0
			var damage = int(effect.get("damage", 0)) + _weapon_bonus(item, def)
			var crit_rate = float(GameState.hero.get("crit_rate", 0.0)) + _swordsman_crit_bonus(item, def)
			var crit_result = status_manager.roll_crit(damage, crit_rate, rng)
			damage = int(crit_result.get("damage", damage))
			damage = status_manager.apply_armor_damage(GameState.current_enemy, damage)
			var is_crit: bool = crit_result.get("crit", false)
			_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
			_track({"type": "damage_dealt", "amount": damage, "target": "enemy", "source": name, "crit": is_crit})
			EventBus.item_triggered.emit(name, ("暴击！" if is_crit else "") + "造成 " + str(damage) + " 点伤害。", pos)
			EventBus.damage_dealt.emit(damage, "enemy", name)
			var burn = _weapon_burn_bonus(item, def)
			if burn > 0:
				GameState.current_enemy["burn_stacks"] = int(GameState.current_enemy.get("burn_stacks", 0)) + burn
				_track({"type": "burn_applied", "amount": burn, "target": "enemy", "source": name})
				EventBus.burn_applied.emit(burn, "enemy", name)
			return damage
		"armor":
			var armor = int(effect.get("armor", 0))
			if armor > 0:
				GameState.hero["armor"] = int(GameState.hero.get("armor", 0)) + armor
				_track({"type": "armor_gained", "amount": armor, "owner": "hero", "source": name})
				_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
				EventBus.armor_gained.emit(armor, "hero", name)
				EventBus.item_triggered.emit(name, "获得 " + str(armor) + " 点护甲。", pos)
			var retaliate = int(effect.get("retaliate", 0))
			if retaliate > 0:
				GameState.hero["retaliate_damage"] = int(GameState.hero.get("retaliate_damage", 0)) + retaliate
			var dodge = float(effect.get("dodge_rate", 0.0))
			if dodge > 0.0:
				GameState.hero["dodge_rate"] = maxf(float(GameState.hero.get("dodge_rate", 0.0)), dodge + 0.03)
				_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
				EventBus.item_triggered.emit(name, "本局闪避提高。", pos)
			return 0
		"potion":
			if effect.has("heal"):
				var key = str(item.get("instance_id", ""))
				var used_once: Dictionary = context.get("used_once", {})
				var threshold = float(effect.get("hp_below", 0.0))
				var ratio = float(GameState.hero.get("hp", 0)) / maxf(1.0, float(GameState.hero.get("max_hp", 1)))
				if ratio <= threshold and not used_once.get(key, false):
					var heal_amount = int(effect.get("heal", 0))
					GameState.heal_hero(heal_amount)
					used_once[key] = true
					context["used_once"] = used_once
					_track({"type": "heal", "amount": heal_amount, "target": "hero", "source": name})
					_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
					EventBus.item_triggered.emit(name, "回复 " + str(heal_amount) + " 点生命。", pos)
			elif effect.has("energy"):
				_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
				EventBus.item_triggered.emit(name, "能量涌动，MVP 中作为提示。", pos)
			return 0
		"poison":
			var poison = int(effect.get("poison", 0))
			var extra = synergy_resolver.count_adjacent_tag(GameState.backpack, item, item_db, "poison_bottle")
			extra += int(effect.get("adjacent_poison_bonus", 0)) * synergy_resolver.count_adjacent_tag(GameState.backpack, item, item_db, "poison_bottle")
			if poison + extra > 0:
				GameState.current_enemy["poison_stacks"] = int(GameState.current_enemy.get("poison_stacks", 0)) + poison + extra
				_track({"type": "poison_applied", "amount": poison + extra, "target": "enemy", "source": name})
				_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
				EventBus.poison_applied.emit(poison + extra, "enemy", name)
				EventBus.item_triggered.emit(name, "施加 " + str(poison + extra) + " 层中毒。", pos)
			var armor_bonus = int(effect.get("armor", 0))
			if armor_bonus > 0:
				GameState.hero["armor"] = int(GameState.hero.get("armor", 0)) + armor_bonus
				_track({"type": "armor_gained", "amount": armor_bonus, "owner": "hero", "source": name})
				EventBus.armor_gained.emit(armor_bonus, "hero", name)
			return 0
		"special":
			var note_parts: Array[String] = []
			var row_bonus = int(effect.get("same_row_weapon_damage", 0))
			if row_bonus > 0:
				var row_weapons = synergy_resolver.count_row_weapons(GameState.backpack, int(item.get("y", 0)), item_db)
				if row_weapons > 0:
					note_parts.append("同一行武器伤害 +" + str(row_bonus))
			if int(effect.get("next_weapon_bonus", 0)) > 0:
				var next_weapon = synergy_resolver.next_scanned_weapon(GameState.backpack, item, item_db)
				if not next_weapon.is_empty():
					note_parts.append("下一件武器蓄势 +" + str(int(effect.get("next_weapon_bonus", 0))))
			if int(effect.get("buff_every_turns", 0)) > 0 and turn % int(effect.get("buff_every_turns", 1)) == 0:
				GameState.hero["armor"] = int(GameState.hero.get("armor", 0)) + 4
				_track({"type": "armor_gained", "amount": 4, "owner": "hero", "source": name})
				EventBus.armor_gained.emit(4, "hero", name)
				note_parts.append("铃声为勇者提供 4 点护甲")
			if not note_parts.is_empty():
				_track({"type": "item_triggered", "item_name": name, "grid_pos": pos})
				EventBus.item_triggered.emit(name, "，".join(note_parts) + "。", pos)
			return 0
		_:
			return 0


func _weapon_bonus(item: Dictionary, def: Dictionary) -> int:
	var bonus = 0
	if synergy_resolver.has_adjacent_tag(GameState.backpack, item, item_db, "emerald"):
		bonus += 3 if def.get("tags", []).has("bow") else 2
	bonus += _same_row_bell_bonus(item)
	bonus += _scan_order_key_bonus(item)
	return bonus


func _same_row_bell_bonus(item: Dictionary) -> int:
	var total = 0
	var row = int(item.get("y", -1))
	for other in GameState.backpack.get("items", []):
		if int(other.get("y", -2)) != row:
			continue
		var def = item_db.get_item(str(other.get("item_id", "")))
		if def.get("tags", []).has("bell"):
			total += int(def.get("base_effect", {}).get("same_row_weapon_damage", 0))
	return total


func _scan_order_key_bonus(item: Dictionary) -> int:
	var previous = synergy_resolver.previous_scanned_item(GameState.backpack, item)
	if previous.is_empty():
		return 0
	var previous_def = item_db.get_item(str(previous.get("item_id", "")))
	if not previous_def.get("tags", []).has("key"):
		return 0
	return int(previous_def.get("base_effect", {}).get("next_weapon_bonus", 0))


func _weapon_burn_bonus(item: Dictionary, def: Dictionary) -> int:
	var burn = int(def.get("base_effect", {}).get("add_burn", 0))
	if synergy_resolver.has_adjacent_tag(GameState.backpack, item, item_db, "fire_rune"):
		burn += 2
	if def.get("id", "") == "flame_sword" and synergy_resolver.has_adjacent_tag(GameState.backpack, item, item_db, "fire_rune"):
		burn += 2
	return burn


func _swordsman_crit_bonus(item: Dictionary, def: Dictionary) -> float:
	if not _is_swordsman() or not def.get("tags", []).has("weapon"):
		return 0.0
	var adjacent = synergy_resolver.count_adjacent_tags(GameState.backpack, item, item_db, ["fire_rune", "emerald", "bell"])
	return float(adjacent) * 0.03


func _resolve_swordsman_sweep() -> int:
	var best_row = -1
	var best_count = 0
	for row in range(5):
		var count = synergy_resolver.count_row_weapons(GameState.backpack, row, item_db)
		if count > best_count:
			best_count = count
			best_row = row
	if best_count <= 0:
		return 0
	var raw_damage = 4 * best_count
	var dealt = status_manager.apply_armor_damage(GameState.current_enemy, raw_damage)
	_track({"type": "item_triggered", "item_name": "剑士·横扫", "grid_pos": Vector2i(0, best_row)})
	_track({"type": "damage_dealt", "amount": dealt, "target": "enemy", "source": "剑士·横扫", "crit": false})
	EventBus.item_triggered.emit("剑士·横扫", "同一行武器形成阵列，造成 " + str(dealt) + " 点伤害。", Vector2i(0, best_row))
	EventBus.damage_dealt.emit(dealt, "enemy", "剑士·横扫")
	return dealt


func _resolve_enemy_intent() -> void:
	var intent = enemy_ai.get_current_intent(GameState.current_enemy)
	match str(intent.get("type", "")):
		"attack":
			_track({"type": "enemy_attack", "amount": int(intent.get("value", GameState.current_enemy.get("attack", 1)))})
			_enemy_attack(int(intent.get("value", GameState.current_enemy.get("attack", 1))))
		"attack_burn":
			var damage = int(intent.get("value", GameState.current_enemy.get("attack", 1)))
			_track({"type": "enemy_attack", "amount": damage})
			_enemy_attack(damage)
			var burn = int(intent.get("burn", 0))
			if burn > 0 and int(GameState.hero.get("hp", 0)) > 0:
				GameState.damage_hero(burn * 2)
				_track({"type": "damage_taken", "amount": burn * 2, "source": str(GameState.current_enemy.get("name", "敌人")) + "·灼烧", "dodged": false})
				EventBus.damage_taken.emit(burn * 2, str(GameState.current_enemy.get("name", "敌人")) + "·灼烧")
		"block":
			var block = int(intent.get("value", 0))
			GameState.current_enemy["armor"] = int(GameState.current_enemy.get("armor", 0)) + block
			_track({"type": "armor_gained", "amount": block, "owner": "enemy", "source": str(GameState.current_enemy.get("name", "敌人"))})
			EventBus.armor_gained.emit(block, "enemy", str(GameState.current_enemy.get("name", "敌人")))
		"attack_and_block":
			_track({"type": "enemy_attack", "amount": int(intent.get("damage", GameState.current_enemy.get("attack", 1)))})
			_enemy_attack(int(intent.get("damage", GameState.current_enemy.get("attack", 1))))
			var block2 = int(intent.get("block", 0))
			GameState.current_enemy["armor"] = int(GameState.current_enemy.get("armor", 0)) + block2
			_track({"type": "armor_gained", "amount": block2, "owner": "enemy", "source": str(GameState.current_enemy.get("name", "敌人"))})
			EventBus.armor_gained.emit(block2, "enemy", str(GameState.current_enemy.get("name", "敌人")))
	enemy_ai.advance_intent(GameState.current_enemy)


func _enemy_attack(amount: int) -> void:
	if status_manager.roll_dodge(float(GameState.hero.get("dodge_rate", 0.0)), rng):
		_track({"type": "damage_taken", "amount": 0, "source": "闪避", "dodged": true})
		EventBus.damage_taken.emit(0, "闪避")
		return
	var final_damage = status_manager.apply_armor_damage(GameState.hero, amount)
	_track({"type": "damage_taken", "amount": final_damage, "source": str(GameState.current_enemy.get("name", "敌人")), "dodged": false})
	EventBus.damage_taken.emit(final_damage, str(GameState.current_enemy.get("name", "敌人")))
	var retaliate = int(GameState.hero.get("retaliate_damage", 0))
	if final_damage > 0 and retaliate > 0 and int(GameState.current_enemy.get("hp", 0)) > 0:
		var dealt = status_manager.apply_armor_damage(GameState.current_enemy, retaliate)
		_track({"type": "damage_dealt", "amount": dealt, "target": "enemy", "source": "盾反", "crit": false})
		EventBus.damage_dealt.emit(dealt, "enemy", "盾反")


func _check_enemy_dead() -> bool:
	if int(GameState.current_enemy.get("hp", 0)) <= 0:
		_win()
		return true
	return false


func _check_hero_dead() -> bool:
	if int(GameState.hero.get("hp", 0)) <= 0:
		_lose()
		return true
	return false


func _win() -> Dictionary:
	EventBus.battle_won.emit(str(GameState.current_enemy.get("name", "敌人")))
	return _build_result("won")


func _lose() -> Dictionary:
	EventBus.battle_lost.emit(str(GameState.current_enemy.get("name", "敌人")))
	return _build_result("lost")


func _item_pos(item: Dictionary) -> Vector2i:
	return Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))


func _is_swordsman() -> bool:
	return str(GameState.hero.get("class_id", "")) == "swordsman"

