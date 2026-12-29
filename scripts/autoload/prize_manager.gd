extends Node

signal prize_opened(result: Dictionary)
signal keys_changed(count: int)
signal boxes_changed
signal free_boxes_changed(count: int)
signal box_earned(tier: String, level_id: int)
signal migration_completed(refund: Dictionary)

const KEY_COST := 1500
const BOX_COST := KEY_COST
const PITY_RARE := 5
const PITY_EPIC := 20
const PITY_LEGENDARY := 80
const BOX_PITY_RARE := 4
const BOX_PITY_EPIC := 10
const BOX_PITY_LEGENDARY := 24

# Box tier odds by level difficulty ( interpolated across four anchors ).
const BOX_TIER_ANCHORS := [
	[0.0, {"common": 76.0, "rare": 20.0, "epic": 4.0, "legendary": 0.0}],
	[0.33, {"common": 45.0, "rare": 38.0, "epic": 15.0, "legendary": 2.0}],
	[0.66, {"common": 20.0, "rare": 36.0, "epic": 32.0, "legendary": 12.0}],
	[1.0, {"common": 5.0, "rare": 20.0, "epic": 45.0, "legendary": 30.0}],
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_ensure_vault()
	migrate_boutique()


func _ensure_vault() -> void:
	var vault: Dictionary = SaveManager.data.get("prize_vault", {})
	var legacy_free := maxi(0, int(vault.get("free_boxes", 0)))
	var legacy_keys := maxi(0, int(vault.get("keys", legacy_free)))
	var boxes: Array = []
	if vault.has("boxes") and vault["boxes"] is Array:
		for item in vault["boxes"]:
			boxes.append(PrizeRarity.normalize_box(str(item)))
	else:
		for i in range(legacy_keys):
			boxes.append("common")
	vault["boxes"] = boxes
	vault["keys"] = boxes.size()
	var complimentary := clampi(int(vault.get("free_keys", legacy_free)), 0, boxes.size())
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
	var box_pity: Dictionary = vault.get("box_pity", {})
	for key in ["rare", "epic", "legendary"]:
		if not box_pity.has(key):
			box_pity[key] = 0
	vault["box_pity"] = box_pity
	SaveManager.data["prize_vault"] = vault


func vault_data() -> Dictionary:
	_ensure_vault()
	return SaveManager.data.get("prize_vault", {})


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


func keys() -> int:
	return box_tiers().size()


func box_tiers() -> Array:
	var raw: Variant = vault_data().get("boxes", [])
	if not (raw is Array):
		return []
	var out: Array = []
	for item in raw:
		out.append(PrizeRarity.normalize_box(str(item)))
	return out


func next_box_tier() -> String:
	var tiers := box_tiers()
	return str(tiers[0]) if not tiers.is_empty() else "common"


func free_keys() -> int:
	var total := keys()
	return clampi(int(vault_data().get("free_keys", 0)), 0, total)


func free_boxes() -> int:
	return free_keys()


func highest_cleared_level() -> int:
	var levels: Dictionary = SaveManager.data.get("progress", {}).get("levels", {})
	var best := 1
	for key in levels.keys():
		var entry: Variant = levels[key]
		if entry is Dictionary and bool(entry.get("cleared", false)):
			best = maxi(best, int(key))
	return best


func box_tier_weights(level_id: int) -> Dictionary:
	var total_levels := maxi(1, LevelCatalog.level_count())
	var d := clampf(float(clampi(level_id, 1, total_levels) - 1) / maxf(1.0, float(total_levels - 1)), 0.0, 1.0)
	var lower: Array = BOX_TIER_ANCHORS[0]
	var upper: Array = BOX_TIER_ANCHORS[BOX_TIER_ANCHORS.size() - 1]
	for i in range(BOX_TIER_ANCHORS.size() - 1):
		if d <= float(BOX_TIER_ANCHORS[i + 1][0]):
			lower = BOX_TIER_ANCHORS[i]
			upper = BOX_TIER_ANCHORS[i + 1]
			break
	var span := maxf(0.0001, float(upper[0]) - float(lower[0]))
	var t := clampf((d - float(lower[0])) / span, 0.0, 1.0)
	var weights: Dictionary = {}
	var sum := 0.0
	for tier in PrizeRarity.BOX_ORDER:
		var value := lerpf(float(lower[1][tier]), float(upper[1][tier]), t)
		weights[tier] = value
		sum += value
	if sum <= 0.0:
		return {"common": 100.0, "rare": 0.0, "epic": 0.0, "legendary": 0.0}
	for tier in weights.keys():
		weights[tier] = float(weights[tier]) / sum * 100.0
	return weights


func roll_box_tier(level_id: int) -> String:
	_ensure_vault()
	var box_pity: Dictionary = vault_data().get("box_pity", {})
	var allowed: Array = []
	if int(box_pity.get("legendary", 0)) >= BOX_PITY_LEGENDARY - 1:
		allowed = ["legendary"]
	elif int(box_pity.get("epic", 0)) >= BOX_PITY_EPIC - 1:
		allowed = ["epic", "legendary"]
	elif int(box_pity.get("rare", 0)) >= BOX_PITY_RARE - 1:
		allowed = ["rare", "epic", "legendary"]
	else:
		allowed = PrizeRarity.BOX_ORDER.duplicate()
	var tier := _weighted_box(allowed, box_tier_weights(level_id))
	_apply_box_pity(tier)
	return tier


func _apply_pity(rarity: String) -> void:
	var vault := vault_data()
	var pity: Dictionary = vault.get("pity", {})
	pity["rare"] = 0 if PrizeRarity.is_at_least(rarity, "rare") else int(pity.get("rare", 0)) + 1
	pity["epic"] = 0 if PrizeRarity.is_at_least(rarity, "epic") else int(pity.get("epic", 0)) + 1
	pity["legendary"] = 0 if PrizeRarity.is_at_least(rarity, "legendary") else int(pity.get("legendary", 0)) + 1
	vault["pity"] = pity
	SaveManager.data["prize_vault"] = vault


func _apply_box_pity(tier: String) -> void:
	var vault := vault_data()
	var box_pity: Dictionary = vault.get("box_pity", {})
	box_pity["rare"] = 0 if PrizeRarity.is_at_least(tier, "rare") else int(box_pity.get("rare", 0)) + 1
	box_pity["epic"] = 0 if PrizeRarity.is_at_least(tier, "epic") else int(box_pity.get("epic", 0)) + 1
	box_pity["legendary"] = 0 if tier == "legendary" else int(box_pity.get("legendary", 0)) + 1
	vault["box_pity"] = box_pity
	SaveManager.data["prize_vault"] = vault


func _weighted_box(allowed: Array, weights: Dictionary) -> String:
	var total := 0.0
	for tier in allowed:
		total += maxf(0.0, float(weights.get(tier, 0.0)))
	if total <= 0.0:
		return "rare" if allowed.has("rare") else str(allowed[0])
	var pick := _rng.randf_range(0.0, total)
	for tier in allowed:
		pick -= maxf(0.0, float(weights.get(tier, 0.0)))
		if pick <= 0.0:
			return str(tier)
	return str(allowed[allowed.size() - 1])


func award_level_box(level_id: int, first_clear: bool = true) -> Dictionary:
	var tier := roll_box_tier(level_id)
	_append_boxes([tier], false)
	box_earned.emit(tier, level_id)
	return {
		"tier": tier,
		"level_id": level_id,
		"first_clear": first_clear,
		"keys_remaining": keys(),
	}


func _append_boxes(tiers: Array, free: bool) -> void:
	if tiers.is_empty():
		return
	var vault := vault_data()
	var boxes: Array = vault.get("boxes", [])
	for tier in tiers:
		boxes.append(PrizeRarity.normalize_box(str(tier)))
	vault["boxes"] = boxes
	vault["keys"] = boxes.size()
	if free:
		vault["free_keys"] = mini(int(vault.get("free_keys", 0)) + tiers.size(), boxes.size())
		vault["free_boxes"] = vault["free_keys"]
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	keys_changed.emit(keys())
	boxes_changed.emit()
	if free:
		free_boxes_changed.emit(free_keys())


func buy_keys(count: int = 1) -> bool:
	if count != 1:
		return false
	if not Economy.spend(KEY_COST):
		return false
	var tier := roll_box_tier(highest_cleared_level())
	_append_boxes([tier], false)
	return true


func add_free_keys(amount: int) -> void:
	if amount <= 0:
		return
	var tiers: Array = []
	for i in range(amount):
		tiers.append("common")
	_append_boxes(tiers, true)


func add_free_boxes(amount: int) -> void:
	add_free_keys(amount)


func consume_key() -> bool:
	return not consume_box().is_empty()


func consume_box() -> String:
	_ensure_vault()
	var vault := vault_data()
	var boxes: Array = vault.get("boxes", [])
	if boxes.is_empty():
		return ""
	var used_free := free_keys() > 0
	var tier := PrizeRarity.normalize_box(str(boxes.pop_front()))
	vault["boxes"] = boxes
	vault["keys"] = boxes.size()
	if used_free:
		vault["free_keys"] = maxi(0, free_keys() - 1)
	vault["free_boxes"] = vault["free_keys"]
	SaveManager.data["prize_vault"] = vault
	SaveManager.save_game()
	keys_changed.emit(keys())
	boxes_changed.emit()
	if used_free:
		free_boxes_changed.emit(free_keys())
	return tier


func open_box(forced_box_tier: String = "") -> Dictionary:
	_ensure_vault()
	var used_free := free_keys() > 0
	var tier := PrizeRarity.normalize_box(forced_box_tier) if not forced_box_tier.is_empty() else next_box_tier()
	if consume_box().is_empty():
		return {}

	var result := roll(tier)
	if result.is_empty():
		return {}
	_apply_pity(str(result["rarity"]))
	result = _grant(result)
	result["box_tier"] = tier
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


func roll(box_tier: String = "common") -> Dictionary:
	_ensure_vault()
	var pity: Dictionary = vault_data().get("pity", {})
	var minimum := PrizeRarity.normalize_box(box_tier)
	var allowed: Array = []

	if minimum == "legendary" or int(pity.get("legendary", 0)) >= PITY_LEGENDARY - 1:
		allowed = ["legendary"]
	elif int(pity.get("epic", 0)) >= PITY_EPIC - 1:
		allowed = ["epic", "legendary"]
	elif int(pity.get("rare", 0)) >= PITY_RARE - 1:
		allowed = ["rare", "epic", "legendary"]
	else:
		allowed = PrizeRarity.ORDER.duplicate()

	var filtered: Array = []
	for rarity in allowed:
		if PrizeRarity.is_at_least(rarity, minimum):
			filtered.append(rarity)
	if filtered.is_empty():
		filtered = [minimum]

	var rarity := _weighted_rarity(filtered)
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
		"asset_path": str(chosen.get("base", chosen.get("texture", chosen.get("icon", "")))),
		"box_tier": minimum,
		"duplicate": false,
		"refund": 0,
		"kind": str(chosen.get("kind", "")),
		"amount": int(chosen.get("amount", 0)),
	}


func owns(prize_id: String) -> bool:
	var item := PrizeCatalog.find(prize_id)
	if item.is_empty():
		return false
	if str(item["category"]) == "helper":
		# Helper upgrades are repeatable/stackable prize rewards.
		return false
	if str(item["category"]) == "tileset":
		return Economy.owns_theme(prize_id)
	return Economy.owns_background(prize_id)


func collection_progress() -> Dictionary:
	var owned := 0
	var total := 0
	for item in PrizeCatalog.all():
		if str(item.get("category", "")) == "helper":
			continue
		total += 1
		if owns(str(item["id"])):
			owned += 1
	return {
		"owned": owned,
		"total": total,
		"remaining": maxi(0, total - owned),
	}


func odds() -> Dictionary:
	var pity: Dictionary = vault_data().get("pity", {})
	var box_pity: Dictionary = vault_data().get("box_pity", {})
	return {
		"weights": PrizeRarity.WEIGHTS.duplicate(),
		"pity": pity.duplicate(),
		"pity_rare": PITY_RARE,
		"pity_epic": PITY_EPIC,
		"pity_legendary": PITY_LEGENDARY,
		"box_tiers": PrizeRarity.BOX_ORDER.duplicate(),
		"box_weights": box_tier_weights(highest_cleared_level()),
		"box_pity": box_pity.duplicate(),
		"box_pity_rare": BOX_PITY_RARE,
		"box_pity_epic": BOX_PITY_EPIC,
		"box_pity_legendary": BOX_PITY_LEGENDARY,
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
	var boxes: Array = vault.get("boxes", [])
	for i in range(key_count):
		boxes.append("common")
	vault["boxes"] = boxes
	vault["keys"] = boxes.size()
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


func _grant(result: Dictionary) -> Dictionary:
	var prize_id := str(result.get("id", ""))
	var item := PrizeCatalog.find(prize_id)
	if item.is_empty():
		return result

	if str(item.get("category", "")) == "helper":
		var kind := str(item.get("kind", ""))
		var amount := maxi(1, int(item.get("amount", 1)))
		var new_value := SaveManager.add_helper_upgrade(kind, amount)
		result["duplicate"] = false
		result["refund"] = 0
		result["upgrade_kind"] = kind
		result["upgrade_amount"] = amount
		result["upgrade_total"] = new_value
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
