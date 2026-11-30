class_name BoardGenerator
extends RefCounted

const GENERATOR_VERSION := 1


static func seed_for(layout_id: String, level_id: int) -> int:
	var text := "jade-mahjong:%s:%d:v%d" % [layout_id, level_id, GENERATOR_VERSION]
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

	return {
		"assignments": assignments,
		"order": order,
		"seed": seed_value,
	}


static func generate_for_level(layout: LayoutData, level_id: int) -> Dictionary:
	return generate(layout, seed_for(layout.id, level_id))


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp
