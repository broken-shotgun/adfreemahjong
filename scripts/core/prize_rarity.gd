class_name PrizeRarity
extends RefCounted

const ORDER := ["common", "uncommon", "rare", "epic", "legendary"]
const BOX_ORDER := ["common", "rare", "epic", "legendary"]

const BOX_LABELS := {
	"common": "COMMON BOX",
	"rare": "RARE BOX",
	"epic": "EPIC BOX",
	"legendary": "LEGENDARY BOX",
}

const LABELS := {
	"common": "Common",
	"uncommon": "Uncommon",
	"rare": "Rare",
	"epic": "Epic",
	"legendary": "Legendary",
}

const COLORS := {
	"common": Color(0.956, 0.886, 0.698),
	"uncommon": Color(0.204, 0.827, 0.600),
	"rare": Color(0.302, 0.678, 1.0),
	"epic": Color(0.659, 0.330, 0.969),
	"legendary": Color(1.0, 0.843, 0.369),
}

const WEIGHTS := {
	"common": 45.0,
	"uncommon": 30.0,
	"rare": 17.0,
	"epic": 7.0,
	"legendary": 1.0,
}

const GLOW := {
	"common": 0.15,
	"uncommon": 0.35,
	"rare": 0.65,
	"epic": 1.0,
	"legendary": 1.5,
}

const PARTICLES := {
	"common": 8,
	"uncommon": 16,
	"rare": 32,
	"epic": 64,
	"legendary": 120,
}

const DUPLICATE_REFUNDS := {
	"common": 150,
	"uncommon": 300,
	"rare": 600,
	"epic": 1200,
	"legendary": 3000,
}


static func normalize(rarity: String) -> String:
	var key := rarity.to_lower()
	return key if ORDER.has(key) else "common"


static func normalize_box(tier: String) -> String:
	var key := tier.to_lower()
	return key if BOX_ORDER.has(key) else "common"


static func box_label(tier: String) -> String:
	return str(BOX_LABELS.get(normalize_box(tier), "COMMON BOX"))


static func box_color(tier: String) -> Color:
	return color(normalize_box(tier))


static func box_glow(tier: String) -> float:
	var key := normalize_box(tier)
	return glow(key) + (0.35 if key == "legendary" else 0.12)


static func index(rarity: String) -> int:
	return maxi(0, ORDER.find(normalize(rarity)))


static func label(rarity: String) -> String:
	return str(LABELS.get(normalize(rarity), "Common")).to_upper()


static func color(rarity: String) -> Color:
	return COLORS.get(normalize(rarity), COLORS["common"])


static func weight(rarity: String) -> float:
	return float(WEIGHTS.get(normalize(rarity), 1.0))


static func glow(rarity: String) -> float:
	return float(GLOW.get(normalize(rarity), 0.15))


static func particles(rarity: String) -> int:
	return int(PARTICLES.get(normalize(rarity), 8))


static func duplicate_refund(rarity: String) -> int:
	return int(DUPLICATE_REFUNDS.get(normalize(rarity), 150))


static func is_at_least(rarity: String, minimum: String) -> bool:
	return index(rarity) >= index(minimum)


static func odds_text() -> String:
	var out := ""
	for rarity in ORDER:
		if not out.is_empty():
			out += "\n"
		out += "%s  %d%%  ·  duplicate refund %d J-coins" % [
			label(rarity), int(weight(rarity)), duplicate_refund(rarity),
		]
	return out
