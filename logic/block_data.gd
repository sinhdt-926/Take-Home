class_name BlockData
extends RefCounted
## Một khối 1×1 trên bàn.

var id: int
var color: String
var cell: Vector2i

func _init(p_id: int, p_color: String, p_cell: Vector2i) -> void:
	id = p_id
	color = p_color
	cell = p_cell
