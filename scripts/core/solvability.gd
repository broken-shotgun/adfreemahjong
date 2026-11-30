class_name Solvability
extends RefCounted

static var _order_cache: Dictionary = {}


static func find_cached_order(layout: LayoutData) -> Array:
	if _order_cache.has(layout.id):
		return _order_cache[layout.id]
	for attempt in range(12):
		var order := find_order(layout, 1000 + attempt * 7919, 25000)
		if not order.is_empty():
			_order_cache[layout.id] = order
			return order
	return []


static func find_order(layout: LayoutData, seed_value: int = 1, max_nodes: int = 25000) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value & 0x7fffffff
	var present: Array = []
	present.resize(layout.slots.size())
	present.fill(true)
	return find_order_from_present(layout, present, rng, max_nodes)


static func find_order_from_present(layout: LayoutData, present_in: Array, rng: RandomNumberGenerator, max_nodes: int = 12000) -> Array:
	if present_in.size() != layout.slots.size():
		return []
	var present := present_in.duplicate()
	var remaining := 0
	for state in present:
		if state:
			remaining += 1
	if remaining % 2 != 0:
		return []
	var order: Array = []
	var budget: Array = [max_nodes]
	if _search(layout, present, remaining, order, rng, budget):
		return order
	return []


static func _search(layout: LayoutData, present: Array, remaining: int, order: Array, rng: RandomNumberGenerator, budget: Array) -> bool:
	if remaining == 0:
		return true
	if remaining < 2:
		return false
	budget[0] -= 1
	if budget[0] <= 0:
		return false

	var free := _free_indices(layout, present)
	if free.size() < 2:
		return false

	var pairs: Array = []
	for i in range(free.size()):
		for j in range(i + 1, free.size()):
			pairs.append([free[i], free[j]])
	_shuffle(pairs, rng)
	var limit: int = mini(pairs.size(), 160)

	for k in range(limit):
		var pair: Array = pairs[k]
		var a: int = pair[0]
		var b: int = pair[1]
		present[a] = false
		present[b] = false
		order.append([a, b])
		if _search(layout, present, remaining - 2, order, rng, budget):
			return true
		order.pop_back()
		present[a] = true
		present[b] = true
	return false


static func _free_indices(layout: LayoutData, present: Array) -> Array:
	var free: Array = []
	for i in range(present.size()):
		if not present[i]:
			continue
		var covered := false
		for above_id in layout.covered_by[i]:
			if present[above_id]:
				covered = true
				break
		if covered:
			continue
		var left_blocked := false
		var right_blocked := false
		for blocker_id in layout.left_blockers[i]:
			if present[blocker_id]:
				left_blocked = true
				break
		for blocker_id in layout.right_blockers[i]:
			if present[blocker_id]:
				right_blocked = true
				break
		if not (left_blocked and right_blocked):
			free.append(i)
	return free


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp
