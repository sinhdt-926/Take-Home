class_name GameState
extends RefCounted
## Ghép Board + Holder. View chỉ gọi tap() và đọc kết quả trả về.

enum Status { PLAYING, WON, LOST }

var level: LevelData
var board: Board
var holder: Holder
var status: Status = Status.PLAYING
var moves: int = 0


func _init(p_level: LevelData) -> void:
	level = p_level
	board = Board.new(level)
	holder = Holder.new(level.holder_capacity)


## Kết quả là một trong:
##   {"type": "ignored"}
##   {"type": "blocked", "block": id}
##   {"type": "collect", "block": id, "path": Array[Vector2i], "route": Array[Vector2i],
##    "holder_index": int, "matched": Array[int], "status": Status}
##   path  = đường ngắn nhất từ khối tới làn (bước cuối là một ô của làn)
##   route = lộ trình đầy đủ trên lưới từ khối tới ô khay holder_index (bước cuối là ô khay)
func tap(id: int) -> Dictionary:
	if status != Status.PLAYING or not board.has_block(id):
		return {"type": "ignored"}
	if not board.is_open(id):
		return {"type": "blocked", "block": id}

	var path := board.exit_path(id)  # tính TRƯỚC khi gỡ khối khỏi bàn
	var block := board.get_block(id)
	board.remove_block(id)
	var result := holder.add(id, block.color)
	var route := RoutePlanner.route(board, block.cell, result["index"])
	moves += 1

	if board.is_empty() and holder.is_empty():
		status = Status.WON
	elif holder.is_full() or board.is_empty():
		status = Status.LOST
	return {
		"type": "collect",
		"block": id,
		"path": path,
		"route": route,
		"holder_index": result["index"],
		"matched": result["matched"],
		"status": status,
	}
