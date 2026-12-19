class_name ComboDefs
extends RefCounted

const ORDER := [
	"big3_suit",
	"big3_rainbow",
	"rainbow_suits",
	"quad",
	"suit_streak",
	"wind_sweep",
	"dragon_rally",
	"flower_power",
	"season_cycle",
	"speed_demon",
	"comeback",
	"golden_pair",
	"scatter",
	"scatter_bonus",
	"fever",
	"jackpot",
	"clean_finish",
]

const DEFS := {
	"big3_suit": {
		"id": "big3_suit",
		"name": "BIG 3 · MONOCHROME",
		"short": "BIG 3",
		"description": "Match three pairs from the same suit back to back.",
		"tier": 3,
		"points": 900,
		"coins": 45,
		"charge": 22.0,
		"color": "ffd75e",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"big3_rainbow": {
		"id": "big3_rainbow",
		"name": "BIG 3 · RAINBOW",
		"short": "RAINBOW",
		"description": "Match three different faces back to back.",
		"tier": 2,
		"points": 650,
		"coins": 30,
		"charge": 16.0,
		"color": "4d9dff",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"rainbow_suits": {
		"id": "rainbow_suits",
		"name": "RAINBOW SUITS",
		"short": "SUITS",
		"description": "Match three different suits back to back.",
		"tier": 2,
		"points": 550,
		"coins": 24,
		"charge": 14.0,
		"color": "4d9dff",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"quad": {
		"id": "quad",
		"name": "QUAD · FOUR OF A KIND",
		"short": "QUAD",
		"description": "Match the same face twice in a row for four of a kind.",
		"tier": 3,
		"points": 800,
		"coins": 40,
		"charge": 18.0,
		"color": "ffd75e",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"suit_streak": {
		"id": "suit_streak",
		"name": "SUIT STREAK",
		"short": "STREAK",
		"description": "Keep matching the same suit four times in a row.",
		"tier": 3,
		"points": 1200,
		"coins": 55,
		"charge": 24.0,
		"color": "ff61ad",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"wind_sweep": {
		"id": "wind_sweep",
		"name": "WIND SWEEP",
		"short": "WINDS",
		"description": "Collect all four winds in one arrangement.",
		"tier": 3,
		"points": 1500,
		"coins": 70,
		"charge": 28.0,
		"color": "4d9dff",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"dragon_rally": {
		"id": "dragon_rally",
		"name": "DRAGON RALLY",
		"short": "DRAGONS",
		"description": "Collect the red, green, and white dragons.",
		"tier": 4,
		"points": 1800,
		"coins": 90,
		"charge": 30.0,
		"color": "ff61ad",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"flower_power": {
		"id": "flower_power",
		"name": "FLOWER POWER",
		"short": "FLOWERS",
		"description": "Clear both flower pairs in one arrangement.",
		"tier": 2,
		"points": 1000,
		"coins": 50,
		"charge": 18.0,
		"color": "ff61ad",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"season_cycle": {
		"id": "season_cycle",
		"name": "SEASON CYCLE",
		"short": "SEASONS",
		"description": "Clear both season pairs in one arrangement.",
		"tier": 2,
		"points": 1000,
		"coins": 50,
		"charge": 18.0,
		"color": "2fd39a",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"speed_demon": {
		"id": "speed_demon",
		"name": "SPEED DEMON",
		"short": "SPEED",
		"description": "Make three matches almost instantly.",
		"tier": 2,
		"points": 600,
		"coins": 28,
		"charge": 12.0,
		"color": "4d9dff",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"comeback": {
		"id": "comeback",
		"name": "COMEBACK",
		"short": "COMEBACK",
		"description": "Match again quickly after a shuffle.",
		"tier": 1,
		"points": 450,
		"coins": 20,
		"charge": 10.0,
		"color": "2fd39a",
		"icon": "res://assets/ui/icon_combo.svg",
	},
	"golden_pair": {
		"id": "golden_pair",
		"name": "GOLDEN TILE",
		"short": "GOLD",
		"description": "Match a glowing golden tile for instant coins.",
		"tier": 2,
		"points": 500,
		"coins": 40,
		"charge": 8.0,
		"color": "ffd75e",
		"icon": "res://assets/ui/icon_gold.svg",
	},
	"scatter": {
		"id": "scatter",
		"name": "LANTERN LIT",
		"short": "LANTERN",
		"description": "Match a scatter lantern tile.",
		"tier": 1,
		"points": 350,
		"coins": 18,
		"charge": 10.0,
		"color": "ff4d6d",
		"icon": "res://assets/ui/icon_scatter.svg",
	},
	"scatter_bonus": {
		"id": "scatter_bonus",
		"name": "SCATTER BONUS",
		"short": "SCATTER",
		"description": "Light all three lanterns for a scatter bonus.",
		"tier": 2,
		"points": 2200,
		"coins": 120,
		"charge": 35.0,
		"color": "ff61ad",
		"icon": "res://assets/ui/icon_scatter.svg",
	},
	"fever": {
		"id": "fever",
		"name": "FEVER MODE",
		"short": "FEVER",
		"description": "Fill the heat meter to boost your multipliers.",
		"tier": 3,
		"points": 800,
		"coins": 60,
		"charge": 25.0,
		"color": "ff4d6d",
		"icon": "res://assets/ui/icon_heat.svg",
	},
	"jackpot": {
		"id": "jackpot",
		"name": "JACKPOT!",
		"short": "JACKPOT",
		"description": "Fill the jackpot charge and win the growing pot.",
		"tier": 4,
		"points": 5000,
		"coins": 0,
		"charge": 0.0,
		"color": "ffd75e",
		"icon": "res://assets/ui/icon_jackpot.svg",
	},
	"clean_finish": {
		"id": "clean_finish",
		"name": "CLEAN FINISH",
		"short": "CLEAR",
		"description": "Clear the final pair and finish the arrangement.",
		"tier": 2,
		"points": 600,
		"coins": 30,
		"charge": 0.0,
		"color": "2fd39a",
		"icon": "res://assets/ui/icon_star.svg",
	},
}

const TIER_COLORS := {
	1: Color(0.957, 0.886, 0.698),
	2: Color(0.302, 0.678, 1.0),
	3: Color(1.0, 0.843, 0.369),
	4: Color(1.0, 0.380, 0.680),
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func order() -> Array:
	return ORDER


static func all() -> Array:
	var result: Array = []
	for id in ORDER:
		result.append(DEFS[id])
	return result


static func color(id: String) -> Color:
	var def := get_def(id)
	if def.is_empty():
		return Color.WHITE
	return Color(str(def.get("color", "ffffff")))


static func tier_color(tier: int) -> Color:
	return TIER_COLORS.get(clampi(tier, 1, 4), Color.WHITE)
