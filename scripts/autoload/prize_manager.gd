extends Node

signal prize_opened(result: Dictionary)
signal keys_changed(count: int)
signal free_boxes_changed(count: int)
signal migration_completed(refund: Dictionary)

const KEY_COST := 1500
const BOX_COST := KEY_COST
const PITY_RARE := 5
const PITY_EPIC := 20
const PITY_LEGENDARY := 80

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_ensure_vault()
	migrate_boutique()


func _ensure_vault() -> void:
	var vault: Dictionary = SaveManager.data.get("prize_vault", {})
	if not vault.has("free_boxes"):
		vault["free_boxes"] = 0
	var legacy_free := maxi(0, int(vault.get("free_boxes", 0)))
	var key_count := maxi(legacy_free, int(vault.get("keys", legacy_free)))
	var complimentary := clampi(int(vault.get("free_keys", key_count)), 0, key_count)
	vault["keys"] = key_count
	vault["free_keys"] = complimentary
	vault["free_boxes"] = complimentary
	if not vault.has("opens"):
		vault["opens"] = 0
	if not vault.has("duplicates"):
		vault["duplicates"] = 0
	if not vault.has("migration_v2_done"):
		vault["migration_v2_done"] = false
	var pity: Dictionary = vault.get("pity", {})
	for key in ["rare", "epic", "legendary"]:
		if not pity.has(key):
			pity[key] = 0
	vault["pity"] = pity
	SaveManager.data["prize_vault"] = vault


func vault_data() -> Dictionary:
	_ensure_vault()
	return SaveManager.data.get("prize_vault", {})


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


func keys() -> int:
	return maxi(0, int(vault_data().get("keys", 0)))


func free_keys() -> int:
	var total := keys()
	return clampi(int(vault_data().get("free_keys", 0)), 0, total)


func free_boxes() -> int:
	return free_keys()


func buy_keys(count: int = 1) -> bool:
	if count <= 0:
		return false
	var cost := KEY_COST * count
	if not Economy.spend(cost):
		return false
	var vault := vault_data()
	vault["keys"] = keys() + count
	vault["free_keys"] = free_keys()
	vault["free_boxes"] = free_keys()
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	keys_changed.emit(keys())
	return true


func add_free_keys(amount: int) -> void:
	if amount <= 0:
		return
	var vault := vault_data()
	var added := free_keys() + amount
	vault["keys"] = keys() + amount
	vault["free_keys"] = added
	vault["free_boxes"] = added
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	keys_changed.emit(keys())
	free_boxes_changed.emit(free_keys())


func add_free_boxes(amount: int) -> void:
	add_free_keys(amount)


func consume_key() -> bool:
	if keys() <= 0:
		return false
	var used_free := free_keys() > 0
	var vault := vault_data()
	vault["keys"] = keys() - 1
	if used_free:
		vault["free_keys"] = free_keys() - 1
	vault["free_boxes"] = free_keys()
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	keys_changed.emit(keys())
	free_boxes_changed.emit(free_keys())
	return true


func open_box() -> Dictionary:
	_ensure_vault()
	var used_free := free_keys() > 0
	if not consume_key():
		return {}

	var result := roll()
	_apply_pity(str(result["rarity"]))
	result = _grant(result)
	result["used_free_key"] = used_free
	result["used_free_box"] = used_free
	result["keys_remaining"] = keys()

	var vault := vault_data()
	vault["opens"] = int(vault.get("opens", 0)) + 1
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	prize_opened.emit(result)
	return result


func open_boxes(count: int) -> Array:
	var results: Array = []
	for i in range(maxi(0, count)):
		var result := open_box()
		if result.is_empty():
			break
		results.append(result)
	return results


func roll() -> Dictionary:
	_ensure_vault()
	var pity: Dictionary = vault_data().get("pity", {})
	var allowed: Array = []

	if int(pity.get("legendary", 0)) >= PITY_LEGENDARY - 1:
		allowed = ["legendary"]
	elif int(pity.get("epic", 0)) >= PITY_EPIC - 1:
		allowed = ["epic", "legendary"]
	elif int(pity.get("rare", 0)) >= PITY_RARE - 1:
		allowed = ["rare", "epic", "legendary"]
	else:
		allowed = PrizeRarity.ORDER.duplicate()

	var rarity := _weighted_rarity(allowed)
	var candidates := _candidates_for_rarities([rarity])
	if candidates.is_empty():
		return {}

	var chosen: Dictionary = _weighted_pick(candidates)
	return {
		"id": str(chosen["id"]),
		"name": str(chosen["name"]),
		"description": str(chosen["description"]),
		"category": str(chosen["category"]),
		"rarity": PrizeRarity.normalize(str(chosen.get("rarity", "common"))),
		"asset_path": str(chosen.get("base", chosen.get("texture", ""))),
		"duplicate": false,
		"refund": 0,
	}


func owns(prize_id: String) -> bool:
	var item := PrizeCatalog.find(prize_id)
	if item.is_empty():
		return false
	if str(item["category"]) == "tileset":
		return Economy.owns_theme(prize_id)
	return Economy.owns_background(prize_id)


func collection_progress() -> Dictionary:
	var owned := 0
	for item in PrizeCatalog.all():
		if owns(str(item["id"])):
			owned += 1
	var total := PrizeCatalog.total_count()
	return {
		"owned": owned,
		"total": total,
		"remaining": maxi(0, total - owned),
	}


func odds() -> Dictionary:
	var pity: Dictionary = vault_data().get("pity", {})
	return {
		"weights": PrizeRarity.WEIGHTS.duplicate(),
		"pity": pity.duplicate(),
		"pity_rare": PITY_RARE,
		"pity_epic": PITY_EPIC,
		"pity_legendary": PITY_LEGENDARY,
		"key_cost": KEY_COST,
		"box_cost": BOX_COST,
	}


func migrate_boutique() -> void:
	_ensure_vault()
	var vault := vault_data()
	if bool(vault.get("migration_v2_done", false)):
		return

	var refund := 0
	var legacy_ids: Array = []
	for theme_id in Economy.owned_themes():
		var id := str(theme_id)
		if PrizeCatalog.is_starter(id):
			continue
		legacy_ids.append(id)
		refund += PrizeCatalog.legacy_refund_value(id)
	for background_id in Economy.owned_backgrounds():
		var id := str(background_id)
		if PrizeCatalog.is_starter(id):
			continue
		legacy_ids.append(id)
		refund += PrizeCatalog.legacy_refund_value(id)

	var key_count := int(refund / BOX_COST)
	if refund > 0 and key_count == 0:
		key_count = 1
	var remainder := refund - key_count * BOX_COST
	if key_count < 0:
		key_count = 0
	if remainder < 0:
		remainder = 0

	var existing_free := free_keys()
	SaveManager.data["unlocks"] = {
		"themes": ["ivory"],
		"backgrounds": ["warm"],
	}
	SaveManager.data["equipped"] = {
		"theme": "ivory",
		"background": "warm",
	}
	vault["keys"] = keys() + key_count
	vault["free_keys"] = existing_free + key_count
	vault["free_boxes"] = vault["free_keys"]
	vault["migration_v2_done"] = true
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()

	if remainder > 0:
		Economy.add_coins(remainder, "boutique_refund")
	if key_count > 0:
		SaveManager.load_warning = "The Boutique is closed. %d complimentary vault keys were deposited." % key_count
		keys_changed.emit(keys())
		free_boxes_changed.emit(free_keys())

	migration_completed.emit({
		"refund": refund,
		"keys": key_count,
		"boxes": key_count,
		"remainder": remainder,
		"legacy_ids": legacy_ids,
	})


func _apply_pity(rarity: String) -> void:
	var vault := vault_data()
	var pity: Dictionary = vault.get("pity", {})
	pity["rare"] = 0 if PrizeRarity.is_at_least(rarity, "rare") else int(pity.get("rare", 0)) + 1
	pity["epic"] = 0 if PrizeRarity.is_at_least(rarity, "epic") else int(pity.get("epic", 0)) + 1
	pity["legendary"] = 0 if PrizeRarity.is_at_least(rarity, "legendary") else int(pity.get("legendary", 0)) + 1
	vault["pity"] = pity
	SaveManager.data["prize_vault"] = vault


func _grant(result: Dictionary) -> Dictionary:
	var prize_id := str(result.get("id", ""))
	if PrizeCatalog.find(prize_id).is_empty():
		return result
	if owns(prize_id):
		var refund := PrizeRarity.duplicate_refund(str(result.get("rarity", "common")))
		Economy.add_coins(refund, "duplicate_prize")
		var vault := vault_data()
		vault["duplicates"] = int(vault.get("duplicates", 0)) + 1
		SaveManager.data["prize_vault"] = vault
		SaveManager.save_game()
		result["duplicate"] = true
		result["refund"] = refund
	else:
		Economy.unlock_prize(prize_id)
		result["duplicate"] = false
		result["refund"] = 0
	return result


func _weighted_rarity(allowed: Array) -> String:
	var total := 0.0
	for rarity in allowed:
		total += PrizeRarity.weight(str(rarity))
	if total <= 0.0:
		return "common"
	var roll_value := _rng.randf_range(0.0, total)
	for rarity in allowed:
		roll_value -= PrizeRarity.weight(str(rarity))
		if roll_value <= 0.0:
			return str(rarity)
	return str(allowed[allowed.size() - 1])


func _candidates_for_rarities(rarities: Array) -> Array:
	var out: Array = []
	for item in PrizeCatalog.all():
		var id := str(item["id"])
		if PrizeCatalog.is_starter(id):
			continue
		if not rarities.has(str(item.get("rarity", "common"))):
			continue
		if owns(id):
			continue
		out.append(item)
	if not out.is_empty():
		return out
	# Once everything in this tier is owned, allow duplicates so keys still pay out.
	for item in PrizeCatalog.all():
		var id := str(item["id"])
		if PrizeCatalog.is_starter(id):
			continue
		if rarities.has(str(item.get("rarity", "common"))):
			out.append(item)
	return out


func _weighted_pick(candidates: Array) -> Dictionary:
	if candidates.is_empty():
		return {}
	var total := 0.0
	for item in candidates:
		total += maxf(0.01, PrizeRarity.weight(str(item.get("rarity", "common"))))
	var roll_value := _rng.randf_range(0.0, total)
	for item in candidates:
		roll_value -= maxf(0.01, PrizeRarity.weight(str(item.get("rarity", "common"))))
		if roll_value <= 0.0:
			return item
	return candidates[candidates.size() - 1]
