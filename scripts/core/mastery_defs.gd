class_name MasteryDefs
extends RefCounted

const PRESTIGE_NAMES := [
	"Bronze",
	"Silver",
	"Gold",
	"Jade",
	"Ruby",
	"Sapphire",
	"Dragon",
	"Immortal",
	"Celestial",
	"Mythic",
]


static func level_for_three_stars(three_star_count: int) -> int:
	return maxi(1, int(three_star_count) / maxi(1, Balance.MASTERY_THREESTARS_PER_LEVEL) + 1)


static func progress_to_next(three_star_count: int) -> Dictionary:
	var per_level := maxi(1, Balance.MASTERY_THREESTARS_PER_LEVEL)
	var earned := maxi(0, three_star_count)
	var level := earned / per_level + 1
	var into := earned % per_level
	return {
		"level": level,
		"into": into,
		"needed": per_level,
		"remaining": per_level - into,
	}


static func prestige_index_for_level(level: int) -> int:
	return maxi(0, (maxi(1, level) - 1) / maxi(1, Balance.MASTERY_PRESTIGE_LEVELS))


static func prestige_name_for_level(level: int) -> String:
	var index := prestige_index_for_level(level)
	if index < PRESTIGE_NAMES.size():
		return str(PRESTIGE_NAMES[index])
	return "Mythic %d" % (index - PRESTIGE_NAMES.size() + 2)


static func level_reward(level: int) -> int:
	return Balance.MASTERY_LEVEL_REWARD + maxi(0, level - 1) * 50


static func prestige_reward(index: int) -> int:
	return Balance.MASTERY_PRESTIGE_REWARD + maxi(0, index) * 500
