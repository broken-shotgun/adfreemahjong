class_name Balance
extends RefCounted

const POINTS_PER_MATCH := 100
const COINS_PER_POINT := 0.05
const COMPLETION_COIN_BONUS := 150
const REPLAY_COIN_MULT := 0.5
const REPLAY_COMPLETION_BONUS := 75
const COMBO_WINDOW_MS := 3200
const COMBO_MULTS := [1.0, 1.2, 1.5, 1.8, 2.2, 2.6, 3.0]
const MAX_UNLOCK_HOURS := 2.0
const TARGET_COINS_PER_HOUR := 5000.0


static func combo_multiplier(combo: int) -> float:
	var index: int = clampi(combo - 1, 0, COMBO_MULTS.size() - 1)
	return float(COMBO_MULTS[index])


static func points_for_match(combo: int) -> int:
	return int(round(float(POINTS_PER_MATCH) * combo_multiplier(combo)))


static func coins_for_points(points: int) -> int:
	return maxi(1, int(round(float(points) * COINS_PER_POINT)))


static func stars_for_helper_uses(helper_uses: int) -> int:
	if helper_uses <= 0:
		return 3
	if helper_uses <= 2:
		return 2
	return 1
