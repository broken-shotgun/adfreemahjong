extends Node

signal coins_changed(total: int)
signal cosmetics_changed

var _initialized := false


func _ready() -> void:
	ensure_defaults()


func ensure_defaults() -> void:
	if _initialized:
		return
	_initialized = true
	var unlocks: Dictionary = SaveManager.data.get("unlocks", {})
	if not unlocks.has("themes"):
		unlocks["themes"] = ["ivory"]
	if not unlocks.has("backgrounds"):
		unlocks["backgrounds"] = ["warm"]
	SaveManager.data["unlocks"] = unlocks

	var equipped: Dictionary = SaveManager.data.get("equipped", {})
	if not equipped.has("theme") or StoreCatalog.find_theme(str(equipped["theme"])).is_empty():
		equipped["theme"] = "ivory"
	if not equipped.has("background") or StoreCatalog.find_background(str(equipped["background"])).is_empty():
		equipped["background"] = "warm"
	SaveManager.data["equipped"] = equipped


func coins() -> int:
	return SaveManager.get_coins()


func add_coins(amount: int, reason: String = "play") -> void:
	if amount == 0:
		return
	ensure_defaults()
	SaveManager.data["coins"] = maxi(0, SaveManager.get_coins() + amount)
	var stats: Dictionary = SaveManager.data.get("stats", {})
	if amount > 0:
		stats["coins_earned"] = int(stats.get("coins_earned", 0)) + amount
	SaveManager.data["stats"] = stats
	SaveManager.save_game()
	coins_changed.emit(coins())


func remove_coins(amount: int) -> void:
	add_coins(-maxi(0, amount), "undo")


func can_afford(amount: int) -> bool:
	return coins() >= amount


func spend(amount: int) -> bool:
	if amount < 0 or not can_afford(amount):
		return false
	add_coins(-amount, "purchase")
	return true


func owned_themes() -> Array:
	ensure_defaults()
	return SaveManager.data.get("unlocks", {}).get("themes", [])


func owned_backgrounds() -> Array:
	ensure_defaults()
	return SaveManager.data.get("unlocks", {}).get("backgrounds", [])


func owns_theme(theme_id: String) -> bool:
	var theme := StoreCatalog.find_theme(theme_id)
	if theme.is_empty():
		return false
	if int(theme["price"]) == 0:
		return true
	return theme_id in owned_themes()


func owns_background(background_id: String) -> bool:
	var background := StoreCatalog.find_background(background_id)
	if background.is_empty():
		return false
	if int(background["price"]) == 0:
		return true
	return background_id in owned_backgrounds()


func buy_theme(theme_id: String) -> bool:
	var theme := StoreCatalog.find_theme(theme_id)
	if theme.is_empty():
		return false
	if owns_theme(theme_id):
		equip_theme(theme_id)
		return true
	var price := int(theme["price"])
	if not spend(price):
		return false
	var unlocks: Dictionary = SaveManager.data.get("unlocks", {})
	var themes: Array = unlocks.get("themes", [])
	if not theme_id in themes:
		themes.append(theme_id)
	unlocks["themes"] = themes
	SaveManager.data["unlocks"] = unlocks
	SaveManager.data["equipped"]["theme"] = theme_id
	SaveManager.save_game()
	coins_changed.emit(coins())
	cosmetics_changed.emit()
	return true


func buy_background(background_id: String) -> bool:
	var background := StoreCatalog.find_background(background_id)
	if background.is_empty():
		return false
	if owns_background(background_id):
		equip_background(background_id)
		return true
	var price := int(background["price"])
	if not spend(price):
		return false
	var unlocks: Dictionary = SaveManager.data.get("unlocks", {})
	var backgrounds: Array = unlocks.get("backgrounds", [])
	if not background_id in backgrounds:
		backgrounds.append(background_id)
	unlocks["backgrounds"] = backgrounds
	SaveManager.data["unlocks"] = unlocks
	SaveManager.data["equipped"]["background"] = background_id
	SaveManager.save_game()
	coins_changed.emit(coins())
	cosmetics_changed.emit()
	return true


func equip_theme(theme_id: String) -> void:
	if not owns_theme(theme_id):
		return
	SaveManager.data["equipped"]["theme"] = theme_id
	SaveManager.save_game()
	cosmetics_changed.emit()


func equip_background(background_id: String) -> void:
	if not owns_background(background_id):
		return
	SaveManager.data["equipped"]["background"] = background_id
	SaveManager.save_game()
	cosmetics_changed.emit()


func equipped_theme_id() -> String:
	ensure_defaults()
	return str(SaveManager.data.get("equipped", {}).get("theme", "ivory"))


func equipped_background_id() -> String:
	ensure_defaults()
	return str(SaveManager.data.get("equipped", {}).get("background", "warm"))


func current_theme() -> Dictionary:
	return StoreCatalog.find_theme(equipped_theme_id())


func current_background() -> Dictionary:
	return StoreCatalog.find_background(equipped_background_id())
