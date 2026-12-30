class_name BoardGenerator
extends RefCounted

const GENERATOR_VERSION := 1


static func seed_for(layout_id: String, level_id: int) -> int:
	var text := "jade-mahjong:%s:%d:v%d" % [layout_id, level_id, GENERATOR_VERSION]
	return text.hash() & 0x7fffffff


static func daily_seed_for(date_key: String) -> int:
	var text := "jade-mahjong:daily:%s:v%d" % [date_key, GENERATOR_VERSION]
	return text.hash() & 0x7fffffff


static func generate(layout: LayoutData, seed_value: int) -> Dictionary:
	var slot_count := layout.slots.size()
	if slot_count < 2 or slot_count % 2 != 0 or slot_count > 144:
		return {}
	var pair_count := slot_count / 2
	var order := Solvability.find_cached_order(layout)
	if order.is_empty():
		return {}

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value & 0x7fffffff
	var pool := MatchRules.build_pair_pool()
	_shuffle(pool, rng)
	if pair_count > pool.size():
		return {}

	var chosen: Array = pool.slice(0, pair_count)
	var assignments: Dictionary = {}
	for i in range(order.size()):
		var slot_pair: Array = order[i]
		var tile_pair: Dictionary = chosen[i]
		assignments[int(slot_pair[0])] = str(tile_pair["a"])
		assignments[int(slot_pair[1])] = str(tile_pair["b"])

	var bonus_rng := RandomNumberGenerator.new()
	bonus_rng.seed = (seed_value ^ 0x5bd1e995) & 0x7fffffff
	var bonus_tiles := assign_bonuses(layout, assignments, bonus_rng)

	return {
		"assignments": assignments,
		"bonus_tiles": bonus_tiles,
		"order": order,
		"seed": seed_value,
	}


static func assign_bonuses(layout: LayoutData, assignments: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var slots := layout.slots.size()
	var bonus: Dictionary = {}
	if slots < 8:
		return bonus

	var order: Array = []
	for i in range(slots):
		order.append(i)
	_shuffle(order, rng)

	var scatter_target := mini(3, slots / 4)
	var used_groups: Dictionary = {}
	var placed := 0
	for index in order:
		if placed >= scatter_target:
			break
		var group := MatchRules.group_for(str(assignments.get(index, "")))
		if used_groups.has(group):
			continue
		used_groups[group] = true
		bonus[index] = "scatter"
		placed += 1
	if placed < scatter_target:
		for index in order:
			if placed >= scatter_target:
				break
			if bonus.has(index):
				continue
			bonus[index] = "scatter"
			placed += 1

	var gold_target := maxi(2, int(round(float(slots) * 0.08)))
	var total_target := scatter_target + gold_target
	for index in order:
		if bonus.size() >= total_target:
			break
		if bonus.has(index):
			continue
		bonus[index] = "gold"

	# Special rack-power tiles (senior-friendly bonuses, introduced gradually).
	# They replace some gold tiles so board density stays readable.
	var specials := ["rack_x2", "rack_time", "rack_wild"]
	var special_target := clampi(int(round(float(slots) * 0.03)), 1, 4)
	var special_placed := 0
	for index in order:
		if special_placed >= special_target:
			break
		if not bonus.has(index):
			continue
		if str(bonus[index]) != "gold":
			continue
		# Leave some normal gold tiles.
		if rng.randf() < 0.45:
			continue
		bonus[index] = specials[rng.randi_range(0, specials.size() - 1)]
		special_placed += 1
	# If none placed (small boards / RNG), force one.
	if special_placed == 0:
		for index in order:
			if bonus.has(index) and str(bonus[index]) == "gold":
				bonus[index] = "rack_x2"
				break
	return bonus


static func generate_for_level(layout: LayoutData, level_id: int) -> Dictionary:
	return generate(layout, seed_for(layout.id, level_id))


static func generate_for_daily(layout: LayoutData, date_key: String) -> Dictionary:
	return generate(layout, daily_seed_for(date_key))


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp
