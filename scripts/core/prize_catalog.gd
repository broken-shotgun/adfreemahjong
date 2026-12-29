class_name PrizeCatalog
extends RefCounted

const KEY_PRICE := 1500
const BOX_PRICE := KEY_PRICE

const THEMES := [
	{
		"id": "ivory", "name": "House Ivory", "description": "Warm ivory faces with antique gold trim.",
		"price": 0, "legacy_price": 0, "rarity": "common", "category": "tileset",
		"base": "res://assets/tiles/tile_base_ivory.svg", "face_tint": "fff8e7", "accent": "c69c3a",
	},
	{
		"id": "jade", "name": "Jade Felt", "description": "Deep emerald felt with brushed gold edges.",
		"price": BOX_PRICE, "legacy_price": 1200, "rarity": "uncommon", "category": "tileset",
		"base": "res://assets/tiles/tile_base_jade.svg", "face_tint": "eafff6", "accent": "0d5c43",
	},
	{
		"id": "slate", "name": "Midnight Slate", "description": "Cool onyx and blue steel under lobby lights.",
		"price": BOX_PRICE, "legacy_price": 3000, "rarity": "rare", "category": "tileset",
		"base": "res://assets/tiles/tile_base_slate.svg", "face_tint": "e8f0ff", "accent": "3d7bff",
	},
	{
		"id": "porcelain", "name": "Blue Porcelain", "description": "Pale porcelain with a sapphire rim.",
		"price": BOX_PRICE, "legacy_price": 5000, "rarity": "epic", "category": "tileset",
		"base": "res://assets/tiles/tile_base_porcelain.svg", "face_tint": "fff6e6", "accent": "4b78b8",
	},
	{
		"id": "bronze", "name": "Bronze Chip", "description": "Burnished bronze with a warm champagne face.",
		"price": BOX_PRICE, "rarity": "common", "category": "tileset",
		"base": "res://assets/tiles/tile_base_bronze.svg", "face_tint": "fff3d6", "accent": "a9682e",
	},
	{
		"id": "walnut", "name": "Walnut Table", "description": "Dark walnut grain and soft gold inlay.",
		"price": BOX_PRICE, "rarity": "common", "category": "tileset",
		"base": "res://assets/tiles/tile_base_walnut.svg", "face_tint": "fff1dc", "accent": "7a4a2b",
	},
	{
		"id": "chalk", "name": "Chalk Ivory", "description": "Matte ivory with clean, high-contrast faces.",
		"price": BOX_PRICE, "rarity": "common", "category": "tileset",
		"base": "res://assets/tiles/tile_base_chalk.svg", "face_tint": "fffdf5", "accent": "d8c7a5",
	},
	{
		"id": "steel", "name": "Brushed Steel", "description": "Cool brushed steel with a bright bevel.",
		"price": BOX_PRICE, "rarity": "common", "category": "tileset",
		"base": "res://assets/tiles/tile_base_steel.svg", "face_tint": "f4f8ff", "accent": "8b96a8",
	},
	{
		"id": "emerald", "name": "Emerald Felt", "description": "Rich emerald felt under a gold rail.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "tileset",
		"base": "res://assets/tiles/tile_base_emerald.svg", "face_tint": "eafff7", "accent": "0d5c43",
	},
	{
		"id": "ruby", "name": "Ruby Chip", "description": "Roulette-red lacquer with a champagne edge.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "tileset",
		"base": "res://assets/tiles/tile_base_ruby.svg", "face_tint": "fff0ea", "accent": "a30f27",
	},
	{
		"id": "sapphire", "name": "Sapphire Chip", "description": "Deep sapphire with a mirror-bright rim.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "tileset",
		"base": "res://assets/tiles/tile_base_sapphire.svg", "face_tint": "eef4ff", "accent": "3d7bff",
	},
	{
		"id": "diamond", "name": "Diamond Edge", "description": "Crystal highlights over a dark table.",
		"price": BOX_PRICE, "rarity": "rare", "category": "tileset",
		"base": "res://assets/tiles/tile_base_diamond.svg", "face_tint": "f5fbff", "accent": "bfe9ff",
	},
	{
		"id": "champagne", "name": "Champagne Gold", "description": "Pale liquid-gold faces with a soft glow.",
		"price": BOX_PRICE, "rarity": "rare", "category": "tileset",
		"base": "res://assets/tiles/tile_base_champagne.svg", "face_tint": "fff8dc", "accent": "f4e3b2",
	},
	{
		"id": "midnight", "name": "Midnight Onyx", "description": "Polished onyx with electric blue pinstripes.",
		"price": BOX_PRICE, "rarity": "rare", "category": "tileset",
		"base": "res://assets/tiles/tile_base_midnight.svg", "face_tint": "eef1ff", "accent": "223a8a",
	},
	{
		"id": "platinum", "name": "Platinum Reserve", "description": "Cool platinum and champagne, reserved for the best tables.",
		"price": BOX_PRICE, "rarity": "epic", "category": "tileset",
		"base": "res://assets/tiles/tile_base_platinum.svg", "face_tint": "fbfdff", "accent": "d9e4ee",
	},
	{
		"id": "neon", "name": "Neon Jackpot", "description": "Hot-pink neon over midnight black.",
		"price": BOX_PRICE, "rarity": "epic", "category": "tileset",
		"base": "res://assets/tiles/tile_base_neon.svg", "face_tint": "fff2fa", "accent": "ff61ad",
	},
	{
		"id": "royalflush", "name": "Royal Flush", "description": "A legendary gold-and-violet exhibition set.",
		"price": BOX_PRICE, "rarity": "legendary", "category": "tileset",
		"base": "res://assets/tiles/tile_base_royalflush.svg", "face_tint": "fff6e9", "accent": "a855f7",
	},
]

const HELPER_UPGRADES := [
	{
		"id": "upgrade_undo",
		"name": "+1 Undo / Level",
		"description": "Start every level with one extra Undo.",
		"price": BOX_PRICE,
		"rarity": "rare",
		"category": "helper",
		"kind": "undo",
		"amount": 1,
		"icon": "res://assets/ui/icon_undo.svg",
	},
	{
		"id": "upgrade_hint",
		"name": "+1 Hint / Level",
		"description": "Start every level with one extra Hint.",
		"price": BOX_PRICE,
		"rarity": "rare",
		"category": "helper",
		"kind": "hint",
		"amount": 1,
		"icon": "res://assets/ui/icon_hint.svg",
	},
	{
		"id": "upgrade_shuffle",
		"name": "+1 Shuffle / Level",
		"description": "Start every level with one extra Shuffle.",
		"price": BOX_PRICE,
		"rarity": "epic",
		"category": "helper",
		"kind": "shuffle",
		"amount": 1,
		"icon": "res://assets/ui/icon_shuffle.svg",
	},
]

const BACKGROUNDS := [
	{
		"id": "warm", "name": "Velvet Lounge", "description": "Warm champagne glow over a quiet lounge.",
		"price": 0, "legacy_price": 0, "rarity": "common", "category": "background",
		"texture": "res://assets/backgrounds/bg_warm.svg", "tint": "f4e3b2",
	},
	{
		"id": "bamboo", "name": "Green Felt", "description": "Classic emerald felt under soft table lights.",
		"price": BOX_PRICE, "legacy_price": 800, "rarity": "uncommon", "category": "background",
		"texture": "res://assets/backgrounds/bg_bamboo.svg", "tint": "0d5c43",
	},
	{
		"id": "dusk", "name": "Chrome Lobby", "description": "Blue-hour chrome and polished stone.",
		"price": BOX_PRICE, "legacy_price": 2000, "rarity": "rare", "category": "background",
		"texture": "res://assets/backgrounds/bg_dusk.svg", "tint": "1b2b55",
	},
	{
		"id": "sunrise", "name": "Marquee Glow", "description": "Warm marquee lights fading into gold.",
		"price": BOX_PRICE, "legacy_price": 4000, "rarity": "epic", "category": "background",
		"texture": "res://assets/backgrounds/bg_sunrise.svg", "tint": "ffd75e",
	},
	{
		"id": "velvet", "name": "Private Velvet", "description": "Deep burgundy velvet drapes and brass rails.",
		"price": BOX_PRICE, "rarity": "common", "category": "background",
		"texture": "res://assets/backgrounds/bg_velvet.svg", "tint": "2a0713",
	},
	{
		"id": "felt", "name": "Emerald Table", "description": "Rich green felt with a subtle gold border.",
		"price": BOX_PRICE, "rarity": "common", "category": "background",
		"texture": "res://assets/backgrounds/bg_felt.svg", "tint": "0d5c43",
	},
	{
		"id": "chrome", "name": "Chrome Hall", "description": "Polished chrome reflections and dark marble.",
		"price": BOX_PRICE, "rarity": "common", "category": "background",
		"texture": "res://assets/backgrounds/bg_chrome.svg", "tint": "9aa6b5",
	},
	{
		"id": "marquee", "name": "Bulb Marquee", "description": "A wall of warm gold marquee bulbs.",
		"price": BOX_PRICE, "rarity": "common", "category": "background",
		"texture": "res://assets/backgrounds/bg_marquee.svg", "tint": "ffcf6a",
	},
	{
		"id": "roulette", "name": "Roulette Ring", "description": "A spinning red-and-black wheel motif.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "background",
		"texture": "res://assets/backgrounds/bg_roulette.svg", "tint": "a30f27",
	},
	{
		"id": "chipstack", "name": "Chip Stack", "description": "Layered casino chips in gold and ruby.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "background",
		"texture": "res://assets/backgrounds/bg_chipstack.svg", "tint": "c69c3a",
	},
	{
		"id": "cocktail", "name": "Cocktail Lounge", "description": "Low light, glass glints, and velvet booths.",
		"price": BOX_PRICE, "rarity": "uncommon", "category": "background",
		"texture": "res://assets/backgrounds/bg_cocktail.svg", "tint": "d98aa6",
	},
	{
		"id": "highroller", "name": "High Roller Suite", "description": "A private suite in midnight blue and gold.",
		"price": BOX_PRICE, "rarity": "rare", "category": "background",
		"texture": "res://assets/backgrounds/bg_highroller.svg", "tint": "1b2b55",
	},
	{
		"id": "vaultdoor", "name": "Vault Door", "description": "Steel ribs and a brass bank-vault dial.",
		"price": BOX_PRICE, "rarity": "rare", "category": "background",
		"texture": "res://assets/backgrounds/bg_vaultdoor.svg", "tint": "6e7784",
	},
	{
		"id": "neonstrip", "name": "Neon Strip", "description": "Violet and pink neon reflections after dark.",
		"price": BOX_PRICE, "rarity": "epic", "category": "background",
		"texture": "res://assets/backgrounds/bg_neonstrip.svg", "tint": "a855f7",
	},
	{
		"id": "jackpotwheel", "name": "Jackpot Wheel", "description": "A luminous wheel of numbered gold segments.",
		"price": BOX_PRICE, "rarity": "epic", "category": "background",
		"texture": "res://assets/backgrounds/bg_jackpotwheel.svg", "tint": "ffd75e",
	},
	{
		"id": "goldroom", "name": "Millionaire's Vault", "description": "Wall-to-wall gold behind a private vault door.",
		"price": BOX_PRICE, "rarity": "legendary", "category": "background",
		"texture": "res://assets/backgrounds/bg_goldroom.svg", "tint": "ffd75e",
	},
]


static func themes() -> Array:
	return THEMES


static func backgrounds() -> Array:
	return BACKGROUNDS


static func all() -> Array:
	var out: Array = []
	out.append_array(THEMES)
	out.append_array(BACKGROUNDS)
	out.append_array(HELPER_UPGRADES)
	return out


static func find(prize_id: String) -> Dictionary:
	for item in all():
		if str(item["id"]) == prize_id:
			return item
	return {}


static func find_theme(theme_id: String) -> Dictionary:
	for item in THEMES:
		if str(item["id"]) == theme_id:
			return item
	return {}


static func find_background(background_id: String) -> Dictionary:
	for item in BACKGROUNDS:
		if str(item["id"]) == background_id:
			return item
	return {}


static func default_theme() -> Dictionary:
	return THEMES[0]


static func default_background() -> Dictionary:
	return BACKGROUNDS[0]


static func is_starter(prize_id: String) -> bool:
	var item := find(prize_id)
	return not item.is_empty() and int(item.get("price", 0)) == 0


static func rarity(prize_id: String) -> String:
	return str(find(prize_id).get("rarity", "common"))


static func color(prize_id: String) -> Color:
	return PrizeRarity.color(rarity(prize_id))


static func legacy_refund_value(prize_id: String) -> int:
	return int(find(prize_id).get("legacy_price", 0))


static func total_count() -> int:
	return THEMES.size() + BACKGROUNDS.size()


static func max_price() -> int:
	return BOX_PRICE


static func base_texture_path(theme_id: String) -> String:
	var theme := find_theme(theme_id)
	if theme.is_empty():
		theme = default_theme()
	return str(theme["base"])


static func background_texture_path(background_id: String) -> String:
	var background := find_background(background_id)
	if background.is_empty():
		background = default_background()
	return str(background["texture"])


static func theme_face_tint(theme_id: String) -> Color:
	var theme := find_theme(theme_id)
	if theme.is_empty():
		theme = default_theme()
	return Color(str(theme["face_tint"]))


static func theme_accent(theme_id: String) -> Color:
	var theme := find_theme(theme_id)
	if theme.is_empty():
		theme = default_theme()
	return Color(str(theme["accent"]))
