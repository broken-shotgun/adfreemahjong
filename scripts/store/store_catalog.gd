class_name StoreCatalog
extends RefCounted

# Compatibility wrapper. PrizeCatalog is now the single source of truth for
# backgrounds and tile sets; the old boutique no longer sells anything directly.


static func themes() -> Array:
	return PrizeCatalog.themes()


static func backgrounds() -> Array:
	return PrizeCatalog.backgrounds()


static func find_theme(theme_id: String) -> Dictionary:
	return PrizeCatalog.find_theme(theme_id)


static func find_background(background_id: String) -> Dictionary:
	return PrizeCatalog.find_background(background_id)


static func default_theme() -> Dictionary:
	return PrizeCatalog.default_theme()


static func default_background() -> Dictionary:
	return PrizeCatalog.default_background()


static func max_price() -> int:
	return PrizeCatalog.max_price()


static func base_texture_path(theme_id: String) -> String:
	return PrizeCatalog.base_texture_path(theme_id)


static func background_texture_path(background_id: String) -> String:
	return PrizeCatalog.background_texture_path(background_id)


static func theme_face_tint(theme_id: String) -> Color:
	return PrizeCatalog.theme_face_tint(theme_id)


static func theme_accent(theme_id: String) -> Color:
	return PrizeCatalog.theme_accent(theme_id)
