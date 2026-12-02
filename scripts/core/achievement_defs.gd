class_name AchievementDefs
extends RefCounted

const ORDER := [
	"first_combo",
	"first_big3",
	"chain_5",
	"chain_10",
	"first_fever",
	"four_of_a_kind",
	"wind_sweep",
	"dragon_rally",
	"lantern_master",
	"first_jackpot",
	"bonus_spin",
	"first_clear",
	"three_stars",
	"codex_complete",
]

const DEFS := {
	"first_combo": {
		"id": "first_combo",
		"name": "Spark",
		"description": "Trigger your first combo.",
	},
	"first_big3": {
		"id": "first_big3",
		"name": "Triple Threat",
		"description": "Match three pairs back to back.",
	},
	"chain_5": {
		"id": "chain_5",
		"name": "On a Roll",
		"description": "Match five pairs in a row.",
	},
	"chain_10": {
		"id": "chain_10",
		"name": "Unstoppable",
		"description": "Match ten pairs in a row.",
	},
	"first_fever": {
		"id": "first_fever",
		"name": "Fever Dream",
		"description": "Fill the heat meter and enter Fever Mode.",
	},
	"four_of_a_kind": {
		"id": "four_of_a_kind",
		"name": "Four of a Kind",
		"description": "Match the same face twice in a row.",
	},
	"wind_sweep": {
		"id": "wind_sweep",
		"name": "Wind Sweep",
		"description": "Collect all four winds in one arrangement.",
	},
	"dragon_rally": {
		"id": "dragon_rally",
		"name": "Dragon Rally",
		"description": "Collect all three dragons in one arrangement.",
	},
	"lantern_master": {
		"id": "lantern_master",
		"name": "Lantern Master",
		"description": "Light all three lanterns in one arrangement.",
	},
	"first_jackpot": {
		"id": "first_jackpot",
		"name": "Jackpot!",
		"description": "Win the growing jackpot.",
	},
	"bonus_spin": {
		"id": "bonus_spin",
		"name": "Lucky Spin",
		"description": "Collect a bonus spin at the end of an arrangement.",
	},
	"first_clear": {
		"id": "first_clear",
		"name": "First Bloom",
		"description": "Complete your first arrangement.",
	},
	"three_stars": {
		"id": "three_stars",
		"name": "Perfect Arrangement",
		"description": "Earn three stars on an arrangement.",
	},
	"codex_complete": {
		"id": "codex_complete",
		"name": "Codex Complete",
		"description": "Discover every combo in the codex.",
	},
}


static func order() -> Array:
	return ORDER


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func all() -> Array:
	var result: Array = []
	for id in ORDER:
		result.append(DEFS[id])
	return result
