extends RefCounted
class_name StatusEffectManager


func reset_temporary_armor(hero: Dictionary) -> void:
	hero["armor"] = 0


func apply_armor_damage(target: Dictionary, amount: int) -> int:
	var armor = int(target.get("armor", 0))
	var blocked = mini(armor, amount)
	target["armor"] = maxi(0, armor - blocked)
	var final_damage = maxi(0, amount - blocked)
	target["hp"] = maxi(0, int(target.get("hp", 0)) - final_damage)
	return final_damage


func apply_enemy_status_start(enemy: Dictionary) -> int:
	var poison = int(enemy.get("poison_stacks", 0))
	if poison <= 0:
		return 0
	var damage = poison * 3
	enemy["hp"] = maxi(0, int(enemy.get("hp", 0)) - damage)
	return damage


func apply_enemy_status_end(enemy: Dictionary) -> int:
	var burn = int(enemy.get("burn_stacks", 0))
	if burn <= 0:
		return 0
	var damage = burn * 2
	enemy["hp"] = maxi(0, int(enemy.get("hp", 0)) - damage)
	enemy["burn_stacks"] = maxi(0, burn - 1)
	return damage


func roll_crit(base_damage: int, crit_rate: float, rng: RandomNumberGenerator) -> Dictionary:
	var crit = rng.randf() < crit_rate
	var damage = int(round(float(base_damage) * (1.5 if crit else 1.0)))
	return {"damage": damage, "crit": crit}


func roll_dodge(dodge_rate: float, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < dodge_rate

