class_name MahjongTile
extends RefCounted

var slot_id: int = 0
var face_id: String = ""
var group_id: String = ""
var x: float = 0.0
var y: float = 0.0
var z: int = 0
var removed: bool = false
var bonus: String = ""
var covered_by: Array = []
var left_blockers: Array = []
var right_blockers: Array = []


func _init(slot_id_: int, face_id_: String, group_id_: String, x_: float, y_: float, z_: int) -> void:
	slot_id = slot_id_
	face_id = face_id_
	group_id = group_id_
	x = x_
	y = y_
	z = z_
