class_name RoutePlanner
extends RefCounted
## Lộ trình trên lưới của màn, từ một khối tới ô khay của nó. Mọi bước đều sang ô kề cạnh.
## Khối chỉ đi qua ô trống (Board.is_free: bãi + làn) và đúng ô khay đích; không bao giờ ra ngoài lưới.


## Đường ngắn nhất (BFS) từ `start` tới ô khay `slot_index` (board.tray_cell).
## Không gồm `start`, phần tử cuối là ô khay. Rỗng nếu không có đường (khối bị vây).
## Khi hai đường dài bằng nhau, thứ tự Board.DIRS quyết định (ưu tiên đi xuống phía khay).
static func route(board: Board, start: Vector2i, slot_index: int) -> Array[Vector2i]:
	var target := board.tray_cell(slot_index)
	var came_from := {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		if c == target:
			var result: Array[Vector2i] = []
			var back := c
			while back != start:
				result.append(back)
				back = came_from[back]
			result.reverse()
			return result
		for d in Board.DIRS:
			var n := c + d
			if came_from.has(n) or not (n == target or board.is_free(n)):
				continue
			came_from[n] = c
			queue.append(n)
	return [] as Array[Vector2i]
