class_name BlockData
extends RefCounted
## Một "xe" trên bàn, tạm thời là khối vuông 1×1.

var id: int
var color: String
var cell: Vector2i


func _init(p_id: int, p_color: String, p_cell: Vector2i) -> void:
	id = p_id
	color = p_color
	cell = p_cell
