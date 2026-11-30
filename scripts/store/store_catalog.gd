class_name StoreCatalog
extends RefCounted

const THEMES := [
	{
		"id": "ivory",
		"name": "Classic Ivory",
		"description": "Warm ivory faces with jade edges. The original set.",
		"price": 0,
		"base": "res://assets/tiles/tile_base_ivory.svg",
		"face_tint": "ffffff",
		"accent": "1d6b58",
	},
	{
		"id": "jade",
		"name": "Jade Garden",
		"description": "Soft green stone with deep jade trim.",
		"price": 1200,
		"base": "res://assets/tiles/tile_base_jade.svg",
		"face_tint": "e8fff4",
		"accent": "7fc7a4",
	},
	{
		"id": "slate",
		"name": "Midnight Slate",
		"description": "Cool slate tiles with a blue twilight edge.",
		"price": 3000,
		"base": "res://assets/tiles/tile_base_slate.svg",
		"face_tint": "e6edff",
		"accent": "8fb8d8",
	},
	{
		"id": "porcelain",
		"name": "Blue Porcelain",
		"description": "Pale porcelain with a hand-painted blue rim.",
		"price": 5000,
		"base": "res://assets/tiles/tile_base_porcelain.svg",
		"face_tint": "fff5e0",
		"accent": "4b78b8",
	},
]

const BACKGROUNDS := [
	{
		"id": "warm",
		"name": "Warm Paper",
		"description": "Cream paper with a subtle lattice pattern.",
		"price": 0,
		"texture": "res://assets/backgrounds/bg_warm.svg",
		"tint": "f6eedc",
	},
	{
		"id": "bamboo",
		"name": "Bamboo Grove",
		"description": "Quiet green bamboo silhouettes.",
		"price": 800,
		"texture": "res://assets/backgrounds/bg_bamboo.svg",
		"tint": "dcebdc",
	},
	{
		"id": "dusk",
		"name": "Jade Dusk",
		"description": "Deep teal dusk with gold lantern light.",
		"price": 2000,
		"texture": "res://assets/backgrounds/bg_dusk.svg",
		"tint": "163c36",
	},
	{
		"id": "sunrise",
		"name": "Soft Sunrise",
		"description": "Peach and gold morning light.",
		"price": 4000,
		"texture": "res://assets/backgrounds/bg_sunrise.svg",
		"tint": "f3c9a4",
	},
]


static func themes() -> Array:
	return THEMES


static func backgrounds() -> Array:
	return BACKGROUNDS


static func find_theme(theme_id: String) -> Dictionary:
	for theme in THEMES:
		if str(theme["id"]) == theme_id:
			return theme
	return {}


static func find_background(background_id: String) -> Dictionary:
	for background in BACKGROUNDS:
		if str(background["id"]) == background_id:
			return background
	return {}


static func default_theme() -> Dictionary:
	return THEMES[0]


static func default_background() -> Dictionary:
	return BACKGROUNDS[0]


static func max_price() -> int:
	var highest := 0
	for item in THEMES:
		highest = maxi(highest, int(item["price"]))
	for item in BACKGROUNDS:
		highest = maxi(highest, int(item["price"]))
	return highest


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
