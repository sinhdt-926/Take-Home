class_name Board
extends RefCounted
## Bàn chơi: khối nào còn, khối nào "thoáng" (thu được).
## Lối ra duy nhất là LÀN (hàng ngay trên hàng khay). Mép lưới không phải lối ra.
## Luật thoáng: có ít nhất 1 ô kề là ô trống thông tới làn.
## Ô trống = trong lưới, phía trên hàng khay, không có khối, không phải vật cản.

# Thứ tự quan trọng với exit_path: khi hai đường dài bằng nhau, ưu tiên đi xuống (phía khay), rồi trái/phải, cuối cùng là lên.
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]

var width: int
var height: int
var lane_row: int
var tray_row: int
var _tray_cells: Array[Vector2i] = []
var _blocks: Dictionary = {}   # id -> BlockData (chỉ khối còn trên bàn)
var _cells: Dictionary = {}    # Vector2i -> id
var _obstacles: Dictionary = {}  # tập ô vật cản (Vector2i -> true)
var _outside: Dictionary = {}  # tập ô trống thông tới làn, gồm cả ô làn (Vector2i -> true)
var _dirty: bool = true


func _init(level: LevelData) -> void:
	width = level.width
	height = level.height
	lane_row = level.lane_row
	tray_row = level.tray_row
	_tray_cells = level.tray_cells
	for b in level.blocks:
		_blocks[b.id] = b
		_cells[b.cell] = b.id
	for c in level.obstacles:
		_obstacles[c] = true


func has_block(id: int) -> bool:
	return _blocks.has(id)


func get_block(id: int) -> BlockData:
	return _blocks.get(id)


func block_at(cell: Vector2i) -> int:
	return _cells.get(cell, -1)


func is_obstacle(cell: Vector2i) -> bool:
	return _obstacles.has(cell)


## Ô trong lưới, phía trên hàng khay, không có khối, không phải vật cản.
func is_free(cell: Vector2i) -> bool:
	return _in_bounds(cell) and cell.y < tray_row and not _cells.has(cell) and not _obstacles.has(cell)


## Ô khay thứ i (đếm từ trái).
func tray_cell(i: int) -> Vector2i:
	return _tray_cells[i]


func is_empty() -> bool:
	return _blocks.is_empty()


func remaining() -> Array[int]:
	var ids: Array[int] = []
	for id in _blocks:
		ids.append(id)
	return ids


func remove_block(id: int) -> void:
	if not _blocks.has(id):
		return
	_cells.erase(_blocks[id].cell)
	_blocks.erase(id)
	_dirty = true


## Đường ngắn nhất (BFS) từ khối tới làn, chỉ đi qua ô trống, mỗi bước sang ô kề cạnh.
## Không gồm ô xuất phát; phần tử cuối là một ô của làn. Rỗng nếu không có đường.
func exit_path(id: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _blocks.has(id):
		return result
	var start: Vector2i = _blocks[id].cell
	var came_from := {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var n := c + d
			if not is_free(n) or came_from.has(n):
				continue
			came_from[n] = c
			if n.y == lane_row:
				var back := n
				while back != start:
					result.append(back)
					back = came_from[back]
				result.reverse()
				return result
			queue.append(n)
	return result


func is_open(id: int) -> bool:
	if not _blocks.has(id):
		return false
	if _dirty:
		_recompute_outside()
	var cell: Vector2i = _blocks[id].cell
	for d in DIRS:
		if _outside.has(cell + d):
			return true
	return false


func _in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


## Flood fill qua các ô trống, bắt đầu từ các ô của làn.
func _recompute_outside() -> void:
	_outside.clear()
	var stack: Array[Vector2i] = []
	for x in width:
		var c := Vector2i(x, lane_row)
		if is_free(c):
			_outside[c] = true
			stack.append(c)
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in DIRS:
			var n := c + d
			if is_free(n) and not _outside.has(n):
				_outside[n] = true
				stack.append(n)
	_dirty = false
