class_name LevelCatalog
extends RefCounted

const LEVELS_PATH := "res://data/levels.json"
const LAYOUT_DIR := "res://data/layouts"

static var _loaded := false
static var _levels: Array = []
static var _levels_by_id: Dictionary = {}
static var _layouts: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_layouts()
	_load_levels()


static func reset_cache() -> void:
	_loaded = false
	_levels.clear()
	_levels_by_id.clear()
	_layouts.clear()
	Solvability._order_cache.clear()


static func levels() -> Array:
	ensure_loaded()
	return _levels


static func level_count() -> int:
	ensure_loaded()
	return _levels.size()


static func get_level(level_id: int) -> Dictionary:
	ensure_loaded()
	return _levels_by_id.get(level_id, {})


static func get_layout(layout_id: String) -> LayoutData:
	ensure_loaded()
	return _layouts.get(layout_id, null)


static func layout_for_level(level_id: int) -> LayoutData:
	var level := get_level(level_id)
	if level.is_empty():
		return null
	return get_layout(str(level.get("layout", "")))


static func _load_layouts() -> void:
	var dir := DirAccess.open(LAYOUT_DIR)
	if dir == null:
		push_error("Unable to open layout directory: %s" % LAYOUT_DIR)
		return
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var path := "%s/%s" % [LAYOUT_DIR, file_name]
		var data := _read_json(path)
		if data.is_empty():
			continue
		var layout := LayoutData.from_dict(data)
		var errors := layout.validate()
		for error in errors:
			push_error("Layout %s: %s" % [layout.id, error])
		if not errors.is_empty():
			continue
		_layouts[layout.id] = layout


static func _load_levels() -> void:
	var data := _read_json(LEVELS_PATH)
	var raw_levels: Variant = data.get("levels", [])
	if not (raw_levels is Array):
		push_error("Invalid levels file: %s" % LEVELS_PATH)
		return
	for raw in raw_levels:
		if not (raw is Dictionary):
			continue
		var level_id := int(raw.get("id", 0))
		if level_id <= 0:
			continue
		var entry := {
			"id": level_id,
			"layout": str(raw.get("layout", "")),
			"name": str(raw.get("name", "Level %d" % level_id)),
			"seed": int(raw.get("seed", level_id)),
		}
		_levels.append(entry)
		_levels_by_id[level_id] = entry
	_levels.sort_custom(func(a, b): return int(a["id"]) < int(b["id"]))


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing JSON file: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Empty JSON file: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("Malformed JSON file: %s" % path)
		return {}
	return parsed
