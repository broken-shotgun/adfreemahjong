class_name BoardModel
extends RefCounted

var layout: LayoutData
var tiles: Array = []
var present: Array = []
var last_shuffle_order: Array = []


func setup(layout_: LayoutData, assignments: Dictionary, bonus_tiles: Dictionary = {}) -> bool:
	layout = layout_
	tiles.clear()
	present.clear()
	present.resize(layout.slots.size())
	present.fill(true)

	for i in range(layout.slots.size()):
		var slot: Dictionary = layout.slots[i]
		var face_id := str(assignments.get(i, ""))
		if face_id.is_empty():
			return false
		var tile := MahjongTile.new(i, face_id, MatchRules.group_for(face_id), float(slot["x"]), float(slot["y"]), int(slot["z"]))
		tile.bonus = str(bonus_tiles.get(i, ""))
		tile.covered_by = layout.covered_by[i]
		tile.left_blockers = layout.left_blockers[i]
		tile.right_blockers = layout.right_blockers[i]
		tiles.append(tile)
	return true


func get_tile(slot_id: int) -> MahjongTile:
	if slot_id < 0 or slot_id >= tiles.size():
		return null
	return tiles[slot_id]


func is_present(tile: MahjongTile) -> bool:
	if tile == null:
		return false
	return present[tile.slot_id]


func is_free(tile: MahjongTile) -> bool:
	if tile == null or not present[tile.slot_id]:
		return false
	for above_id in tile.covered_by:
		if present[above_id]:
			return false
	var left_blocked := false
	var right_blocked := false
	for blocker_id in tile.left_blockers:
		if present[blocker_id]:
			left_blocked = true
			break
	for blocker_id in tile.right_blockers:
		if present[blocker_id]:
			right_blocked = true
			break
	return not (left_blocked and right_blocked)


func free_tiles() -> Array:
	var result: Array = []
	for tile in tiles:
		if is_free(tile):
			result.append(tile)
	return result


func matching_tiles(tile: MahjongTile) -> Array:
	var result: Array = []
	if tile == null or not is_free(tile):
		return result
	for other in tiles:
		if other.slot_id != tile.slot_id and can_match(tile, other):
			result.append(other)
	return result


func available_pairs() -> Array:
	var free_by_group: Dictionary = {}
	for tile in tiles:
		if not is_free(tile):
			continue
		if not free_by_group.has(tile.group_id):
			free_by_group[tile.group_id] = []
		free_by_group[tile.group_id].append(tile)

	var pairs: Array = []
	for group_id in free_by_group.keys():
		var group: Array = free_by_group[group_id]
		for i in range(group.size()):
			for j in range(i + 1, group.size()):
				pairs.append([group[i], group[j]])
	return pairs


func count_available_pairs() -> int:
	return available_pairs().size()


func has_moves() -> bool:
	return not available_pairs().is_empty()


func hint_pair() -> Array:
	var pairs := available_pairs()
	if pairs.is_empty():
		return []
	var best: Array = []
	var best_free_count := -1
	for pair in pairs:
		var a: MahjongTile = pair[0]
		var b: MahjongTile = pair[1]
		present[a.slot_id] = false
		present[b.slot_id] = false
		var free_count := 0
		for tile in tiles:
			if is_free(tile):
				free_count += 1
		present[a.slot_id] = true
		present[b.slot_id] = true
		if free_count > best_free_count:
			best_free_count = free_count
			best = pair
	return best


func can_match(a: MahjongTile, b: MahjongTile) -> bool:
	if a == null or b == null or a.slot_id == b.slot_id:
		return false
	if not is_free(a) or not is_free(b):
		return false
	return MatchRules.is_match(a.face_id, b.face_id)


func remove_pair(a: MahjongTile, b: MahjongTile) -> bool:
	if not can_match(a, b):
		return false
	present[a.slot_id] = false
	present[b.slot_id] = false
	a.removed = true
	b.removed = true
	return true


func restore_pair(a: MahjongTile, b: MahjongTile) -> void:
	if a == null or b == null:
		return
	present[a.slot_id] = true
	present[b.slot_id] = true
	a.removed = false
	b.removed = false


func remaining_count() -> int:
	var count := 0
	for state in present:
		if state:
			count += 1
	return count


func is_clear() -> bool:
	return remaining_count() == 0


func shuffle(rng: RandomNumberGenerator) -> bool:
	last_shuffle_order.clear()
	var order := Solvability.find_order_from_present(layout, present, rng, 15000)
	if order.is_empty():
		return false

	var by_group: Dictionary = {}
	for tile in tiles:
		if not present[tile.slot_id]:
			continue
		if not by_group.has(tile.group_id):
			by_group[tile.group_id] = []
		by_group[tile.group_id].append(tile.face_id)

	var pair_list: Array = []
	for group_id in by_group.keys():
		var faces: Array = by_group[group_id]
		if faces.size() % 2 != 0:
			return false
		_shuffle(faces, rng)
		var index := 0
		while index < faces.size():
			pair_list.append({"a": faces[index], "b": faces[index + 1]})
			index += 2

	if pair_list.size() != order.size():
		return false
	_shuffle(pair_list, rng)

	for i in range(order.size()):
		var slot_pair: Array = order[i]
		var tile_pair: Dictionary = pair_list[i]
		var a: MahjongTile = tiles[int(slot_pair[0])]
		var b: MahjongTile = tiles[int(slot_pair[1])]
		a.face_id = str(tile_pair["a"])
		b.face_id = str(tile_pair["b"])
		a.group_id = MatchRules.group_for(a.face_id)
		b.group_id = MatchRules.group_for(b.face_id)
	last_shuffle_order = order
	return true


func to_dict() -> Dictionary:
	var faces: Dictionary = {}
	var removed: Array = []
	var bonus_tiles: Dictionary = {}
	for tile in tiles:
		faces[str(tile.slot_id)] = tile.face_id
		if not tile.bonus.is_empty():
			bonus_tiles[str(tile.slot_id)] = tile.bonus
		if tile.removed:
			removed.append(tile.slot_id)
	return {"faces": faces, "removed": removed, "bonus": bonus_tiles}


func apply_dict(state: Dictionary) -> bool:
	var faces: Variant = state.get("faces", {})
	if not (faces is Dictionary):
		return false
	for tile in tiles:
		var key := str(tile.slot_id)
		if not faces.has(key):
			return false
		tile.face_id = str(faces[key])
		tile.group_id = MatchRules.group_for(tile.face_id)
		tile.removed = false
	present.fill(true)

	var bonus_state: Variant = state.get("bonus", {})
	if bonus_state is Dictionary:
		for tile in tiles:
			tile.bonus = str(bonus_state.get(str(tile.slot_id), tile.bonus))

	var removed: Variant = state.get("removed", [])
	if removed is Array:
		for raw_id in removed:
			var slot_id := int(raw_id)
			if slot_id < 0 or slot_id >= tiles.size():
				return false
			present[slot_id] = false
			tiles[slot_id].removed = true
	return true


func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp
