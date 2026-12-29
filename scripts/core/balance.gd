class_name Balance
extends RefCounted

const POINTS_PER_MATCH := 100
const COINS_PER_POINT := 0.05
const COMPLETION_COIN_BONUS := 150
const REPLAY_COIN_MULT := 0.5
const REPLAY_COMPLETION_BONUS := 75
const COMBO_WINDOW_MS := 3200
const COMBO_MULTS := [1.0, 1.2, 1.5, 1.8, 2.2, 2.6, 3.0, 3.5, 4.0, 5.0]
const COMBO_GROWTH_PER_CHAIN := 0.75
const COMBO_REWARD_GROWTH := 0.06
const MAX_UNLOCK_HOURS := 2.0
const TARGET_COINS_PER_HOUR := 5000.0

# Per-level helper attempts (base). Persistent upgrades add to these.
const BASE_UNDOS := 1
const BASE_HINTS := 1
const BASE_SHUFFLES := 1

const FEVER_MULT := 1.5
const FEVER_COIN_MULT := 1.25
const HEAT_MAX := 100.0
const HEAT_PER_MATCH := 10.0
const HEAT_CHAIN_BONUS := 4.0
const HEAT_DECAY_PER_SEC := 5.0
const FEVER_DURATION_MS := 8000
const SPEED_MATCH_MS := 1200
const JACKPOT_CHARGE_MAX := 100.0
const JACKPOT_CHARGE_PER_MATCH := 2.0
const JACKPOT_SEED := 1000
const JACKPOT_CONTRIB := 0.08
const BONUS_SPIN_MIN := 1
const BONUS_SPIN_MAX := 3

# Senior-friendly match rack (same tile set builds streak; different set resets)
const RACK_SLOTS := 6
const RACK_MATCH_BASE := 90
const RACK_FILL_BONUS := 1200
const RACK_FILL_BONUS_PER_MULT := 300
const RACK_SPECIAL_X2_MATCHES := 3
const RACK_SPECIAL_GRACE_MATCHES := 1 # protects rack from one off-type reset
const RACK_SPECIAL_WILD_MATCHES := 2 # adds flat bonus per rack match
const RACK_COMBO_GRACE_CHAIN := 3 # combo chain that grants rack protection


static func combo_multiplier(combo: int) -> float:
	var n := maxi(1, combo)
	if n <= COMBO_MULTS.size():
		return float(COMBO_MULTS[n - 1])
	return float(COMBO_MULTS[COMBO_MULTS.size() - 1]) + float(n - COMBO_MULTS.size()) * COMBO_GROWTH_PER_CHAIN


static func combo_reward_scale(combo: int) -> float:
	return 1.0 + float(maxi(0, combo - 1)) * COMBO_REWARD_GROWTH


static func points_for_match(combo: int) -> int:
	return int(round(float(POINTS_PER_MATCH) * combo_multiplier(combo)))


static func coins_for_points(points: int) -> int:
	return maxi(1, int(round(float(points) * COINS_PER_POINT)))


static func jackpot_contribution(coins: int) -> int:
	return maxi(1, int(round(float(maxi(0, coins)) * JACKPOT_CONTRIB)))


static func stars_for_helper_uses(helper_uses: int) -> int:
	if helper_uses <= 0:
		return 3
	if helper_uses <= 2:
		return 2
	return 1
