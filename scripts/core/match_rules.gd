class_name MatchRules
extends RefCounted

const NORMAL_FACES := [
	"char_1", "char_2", "char_3", "char_4", "char_5", "char_6", "char_7", "char_8", "char_9",
	"bamboo_1", "bamboo_2", "bamboo_3", "bamboo_4", "bamboo_5", "bamboo_6", "bamboo_7", "bamboo_8", "bamboo_9",
	"circle_1", "circle_2", "circle_3", "circle_4", "circle_5", "circle_6", "circle_7", "circle_8", "circle_9",
	"wind_e", "wind_s", "wind_w", "wind_n",
	"dragon_red", "dragon_green", "dragon_white",
]

const FLOWER_FACES := ["flower_0", "flower_1", "flower_2", "flower_3"]
const SEASON_FACES := ["season_0", "season_1", "season_2", "season_3"]


static func group_for(face_id: String) -> String:
	if face_id.begins_with("flower_"):
		return "flower"
	if face_id.begins_with("season_"):
		return "season"
	return face_id


static func is_match(face_a: String, face_b: String) -> bool:
	return group_for(face_a) == group_for(face_b)


static func build_pair_pool() -> Array:
	var pool: Array = []
	for face in NORMAL_FACES:
		pool.append({"a": face, "b": face, "group": face})
		pool.append({"a": face, "b": face, "group": face})
	pool.append({"a": FLOWER_FACES[0], "b": FLOWER_FACES[1], "group": "flower"})
	pool.append({"a": FLOWER_FACES[2], "b": FLOWER_FACES[3], "group": "flower"})
	pool.append({"a": SEASON_FACES[0], "b": SEASON_FACES[1], "group": "season"})
	pool.append({"a": SEASON_FACES[2], "b": SEASON_FACES[3], "group": "season"})
	return pool


static func face_texture_path(face_id: String) -> String:
	return "res://assets/tiles/faces/%s.svg" % face_id


static func face_label(face_id: String) -> String:
	if face_id.begins_with("flower_"):
		return "Flower %s" % str(int(face_id.get_slice("_", 1)) + 1)
	if face_id.begins_with("season_"):
		return "Season %s" % str(int(face_id.get_slice("_", 1)) + 1)
	var parts := face_id.split("_")
	if parts.size() != 2:
		return face_id.capitalize()
	var suit: String = parts[0]
	var rank: String = parts[1]
	match suit:
		"char":
			return "Characters %s" % rank
		"bamboo":
			return "Bamboo %s" % rank
		"circle":
			return "Circles %s" % rank
		"wind":
			match rank:
				"e": return "East Wind"
				"s": return "South Wind"
				"w": return "West Wind"
				"n": return "North Wind"
		"dragon":
			return "%s Dragon" % rank.capitalize()
	return face_id.capitalize()
