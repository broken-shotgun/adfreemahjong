extends Node

const SIZES := {
	"phone": Vector2i(1080, 1920),
	"tablet_7": Vector2i(1200, 1920),
	"tablet_10": Vector2i(1600, 2560),
}

const OUT := "res://../ad-free-mahjong-marketing/screenshots"

var _host: Control
var _backup: Dictionary = {}
var _motion_before := false
var _flash_before := false


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("CAPTURE START")
	_backup = SaveManager.data.duplicate(true)
	_motion_before = AppSettings.reduce_motion
	_flash_before = AppSettings.reduce_flashing
	AppSettings.set_reduce_motion(false)
	AppSettings.set_reduce_flashing(false)
	_seed_demo_state()

	for device in SIZES.keys():
		var size: Vector2i = SIZES[device]
		await _capture_device(device, size)

	_restore()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)


func _capture_device(device: String, size: Vector2i) -> void:
	print("DEVICE ", device, " ", size)
	get_window().size = size
	get_window().content_scale_size = Vector2i(0, 0)
	await _settle(6)
	await _shot(device, "01_main_menu", _scene_main_menu)
	await _shot(device, "02_journey", _scene_journey)
	await _shot(device, "03_gameplay", _scene_gameplay_calm)
	await _shot(device, "04_combo_heat", _scene_gameplay_combo)
	await _shot(device, "05_jackpot_fever", _scene_gameplay_jackpot)
	await _shot(device, "06_prize_reveal", _scene_prize_reveal)
	await _shot(device, "07_vault", _scene_vault)
	await _shot(device, "08_combo_codex", _scene_codex)


func _shot(device: String, name: String, builder: Callable) -> void:
	_clear_host()
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().root.add_child(_host)
	await builder.call()
	await _settle(12)
	var img := get_viewport().get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path("%s/%s/%s.png" % [OUT, device, name])
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err := img.save_png(abs_path)
	print("SHOT ", device, "/", name, " err=", err, " size=", img.get_width(), "x", img.get_height())
	_clear_host()


func _clear_host() -> void:
	if _host != null and is_instance_valid(_host):
		_host.queue_free()
		_host = null
	await get_tree().process_frame


func _settle(frames: int = 4) -> void:
	for i in range(frames):
		await get_tree().process_frame


func _seed_demo_state() -> void:
	SaveManager.data = SaveManager.default_data()
	SaveManager.data["version"] = 2
	SaveManager.data["prize_vault"]["migration_v2_done"] = true
	Economy.ensure_defaults()
	SaveManager.set_coins(12850)
	SaveManager.data["jackpot_pot"] = 7777
	SaveManager.data["progress"]["highest_unlocked"] = 6
	var levels: Dictionary = SaveManager.data["progress"]["levels"]
	for i in range(1, 6):
		levels[str(i)] = {"cleared": true, "stars": 3 if i < 4 else 2, "best_score": 9000 - i * 300}
	SaveManager.data["progress"]["levels"] = levels
	SaveManager.data["stats"]["best_chain"] = 12
	SaveManager.data["stats"]["best_multiplier"] = 5.0
	SaveManager.data["stats"]["combos_triggered"] = 48
	SaveManager.data["stats"]["jackpots_won"] = 3
	SaveManager.data["stats"]["scatter_sets"] = 7
	SaveManager.data["stats"]["bonus_spins"] = 9
	SaveManager.data["stats"]["coins_earned"] = 54000
	SaveManager.data["stats"]["tutorial_seen"] = true
	for id in ["jade", "ruby", "sapphire", "midnight", "neon", "bamboo", "roulette", "neonstrip", "goldroom", "royalflush"]:
		Economy.unlock_prize(id)
	for cid in ["big3_suit", "suit_streak", "dragon_rally", "scatter_bonus", "golden_pair", "jackpot", "fever", "wind_sweep", "quad"]:
		SaveManager.register_combo(cid)
	SaveManager.save_game()


func _restore() -> void:
	AppSettings.set_reduce_motion(_motion_before)
	AppSettings.set_reduce_flashing(_flash_before)
	SaveManager.data = _backup
	SaveManager.save_game()


func _scene_main_menu() -> void:
	var scene: Node = load("res://scenes/main_menu.tscn").instantiate()
	_host.add_child(scene)


func _scene_journey() -> void:
	var scene: Node = load("res://scenes/level_select.tscn").instantiate()
	_host.add_child(scene)


func _scene_gameplay_calm() -> void:
	GameState.pending_level_id = 3
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	_host.add_child(game)
	await _settle(10)
	_style_gameplay(game, 4200, 4, 142.0, false)
	if game.model != null and game.model.has_moves():
		var pair: Array = game.model.hint_pair()
		if not pair.is_empty():
			game.board_view.show_hint(pair)


func _scene_gameplay_combo() -> void:
	GameState.pending_level_id = 5
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	_host.add_child(game)
	await _settle(10)
	_style_gameplay(game, 18450, 9, 263.0, true)
	await _settle(2)
	var center := _board_center(game)
	var result := {
		"combos": ["big3_suit", "dragon_rally", "suit_streak"],
		"combo_points": 2400,
		"combo_coins": 180,
		"chain": 9,
		"scatter_count": 1,
		"golden_count": 1,
		"jackpot": 0,
		"fever_started": true,
		"multiplier": 4.0,
	}
	game.celebration.celebrate(result, center, game.board_view)
	_spawn_score(game, 3250, center)
	await _settle(8)


func _scene_gameplay_jackpot() -> void:
	GameState.pending_level_id = 8
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	_host.add_child(game)
	await _settle(10)
	_style_gameplay(game, 48600, 12, 411.0, true)
	SaveManager.data["jackpot_pot"] = 12400
	Economy.jackpot_changed.emit(12400)
	game._on_jackpot_changed(12400)
	await _settle(2)
	var center := _board_center(game)
	var result := {
		"combos": ["big3_rainbow", "golden_pair", "scatter_bonus", "jackpot"],
		"combo_points": 5200,
		"combo_coins": 420,
		"chain": 12,
		"scatter_count": 3,
		"golden_count": 2,
		"jackpot": 5000,
		"fever_started": false,
		"multiplier": 5.0,
	}
	game.celebration.set_fever(true)
	game.celebration.celebrate(result, center, game.board_view)
	_spawn_score(game, 7777, center)
	await _settle(10)


func _scene_prize_reveal() -> void:
	var screen: Node = load("res://scenes/prize_unboxing.tscn").instantiate()
	_host.add_child(screen)
	await _settle(6)
	var result := {
		"id": "royalflush",
		"name": "Royal Flush",
		"description": "A legendary gold-and-violet exhibition set.",
		"category": "tileset",
		"rarity": "legendary",
		"asset_path": "res://assets/tiles/tile_base_royalflush.svg",
		"duplicate": false,
		"refund": 0,
		"used_free_key": true,
		"keys_remaining": 3,
	}
	# Fire-and-forget reveal (do not await close lifecycle).
	screen._show_reveal(result)
	await _settle(16)


func _scene_vault() -> void:
	var vault: Node = load("res://scenes/vault.tscn").instantiate()
	_host.add_child(vault)
	await _settle(6)
	var prize := PrizeCatalog.find("neon")
	if prize.is_empty():
		prize = PrizeCatalog.find("royalflush")
	if not prize.is_empty():
		vault._select_prize(prize)
		await _settle(4)


func _scene_codex() -> void:
	var codex: Node = load("res://scenes/combo_codex.tscn").instantiate()
	_host.add_child(codex)


func _style_gameplay(game: Node, score: int, chain: int, elapsed: float, fever: bool) -> void:
	game.score = score
	game.elapsed = elapsed
	game.session_coins = maxi(100, int(float(score) / 8.0))
	game.tracker.chain = chain
	game.tracker.best_chain = maxi(game.tracker.best_chain, chain)
	game.tracker.heat = Balance.HEAT_MAX if fever else 62.0
	game.tracker.best_multiplier = 5.0 if fever else 3.0
	game.tracker.scatter_count = 2 if fever else 1
	game.tracker.jackpot_charge = Balance.JACKPOT_CHARGE_MAX if fever else 55.0
	if fever:
		game.tracker.fever_until_ms = Time.get_ticks_msec() + 18000
		game._fever_active = true
		game.celebration.set_fever(true)
	if game.has_method("_update_hud"):
		game._update_hud()
	if game.has_method("_update_combo"):
		game._update_combo()
	if game.has_method("_update_casino_hud"):
		game._update_casino_hud(Time.get_ticks_msec())


func _board_center(game: Node) -> Vector2:
	var board: Control = game.board_view
	return board.get_global_transform() * (board.size * 0.5)


func _spawn_score(game: Node, points: int, global_center: Vector2) -> void:
	var local: Vector2 = game.board_view.get_global_transform().affine_inverse() * global_center
	var popup := Label.new()
	popup.text = "+%d" % points
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.add_theme_font_size_override("font_size", 64)
	popup.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	popup.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.1, 1.0))
	popup.add_theme_constant_override("outline_size", 10)
	popup.size = Vector2(360, 90)
	popup.position = local - Vector2(180, 45)
	popup.z_index = 4000
	game.board_view.add_child(popup)
