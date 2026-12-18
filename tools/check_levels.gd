extends SceneTree
## Kiểm mọi màn trong res://levels: file hợp lệ và giải được.
## Chạy: godot --headless --path . -s tools/check_levels.gd
## Chỉ kiểm một số màn: thêm "-- level_02" (tên file chứa chuỗi đó).
## Thoát với mã 1 nếu có màn lỗi, không giải được, hoặc chưa kết luận được.
## Bộ giải dùng chính Board và Holder của game nên luật luôn khớp với lúc chơi.

## Giới hạn số trạng thái duyệt mỗi màn, tránh treo khi màn quá lớn.
const MAX_STATES := 200000

var _level: LevelData
var _dead: Dictionary = {}
var _states := 0

func _init() -> void:
	var filters := OS.get_cmdline_user_args()
	var failed := 0
	for path in LevelCatalog.list():
		if not filters.is_empty() and not Array(filters).any(func(f: String) -> bool: return path.contains(f)):
			continue
		if not _check(path):
			failed += 1
	print("%d màn có vấn đề" % failed if failed > 0 else "Mọi màn đều giải được")
	quit(1 if failed > 0 else 0)

func _check(path: String) -> bool:
	var file := path.get_file()
	var level := LevelData.load_file(path)
	if level == null:
		print("LỖI      %s: không đọc được file" % file)
		return false
	var errors := level.validate()
	if not errors.is_empty():
		print("LỖI      %s: %s" % [file, "; ".join(errors)])
		return false

	_level = level
	_dead.clear()
	_states = 0
	var solution: Variant = _solve([], [])
	if solution == null:
		if _states > MAX_STATES:
			print("CHƯA RÕ  %s: duyệt quá %d trạng thái mà chưa tìm ra lời giải" % [file, MAX_STATES])
		else:
			print("KHÔNG GIẢI ĐƯỢC  %s: đã thử hết %d trạng thái" % [file, _states])
		return false

	var board := Board.new(level)
	var steps := PackedStringArray()
	for id in solution:
		var b := board.get_block(id)
		steps.append("%s(%d,%d)" % [b.color, b.cell.x, b.cell.y])
	print("OK       %s: %d khối, %d trạng thái đã duyệt" % [file, level.blocks.size(), _states])
	print("         lời giải: %s" % " ".join(steps))
	return true

## Trả về dãy id khối cần chạm để thắng, hoặc null nếu không có.
## removed: id các khối đã rời bàn (đã sắp xếp); tray: màu các khối đang trong khay, theo thứ tự.
func _solve(removed: Array[int], tray: Array[String]) -> Variant:
	_states += 1
	if _states > MAX_STATES:
		return null
	var key := "%s|%s" % [removed, tray]
	if _dead.has(key):
		return null

	var board := Board.new(_level)
	for id in removed:
		board.remove_block(id)
	var last_move := board.remaining().size() == 1
	for id in _candidates(board, tray):
		var holder := Holder.new(_level.holder_capacity)
		for color in tray:
			holder.add(-1, color)
		holder.add(id, board.get_block(id).color)
		if last_move:
			if holder.is_empty():
				return [id]
			continue
		if holder.is_full():
			continue
		var next_removed := removed.duplicate()
		next_removed.append(id)
		next_removed.sort()
		var next_tray: Array[String] = []
		for item in holder.items():
			next_tray.append(item["color"])
		var rest: Variant = _solve(next_removed, next_tray)
		if rest != null:
			return [id] + rest
	_dead[key] = true
	return null

## Các khối chạm được, ưu tiên màu đang có nhiều trong khay để tìm ra lời giải sớm.
func _candidates(board: Board, tray: Array[String]) -> Array[int]:
	var open: Array[int] = []
	for id in board.remaining():
		if board.is_open(id):
			open.append(id)
	open.sort_custom(func(a: int, b: int) -> bool:
		return tray.count(board.get_block(a).color) > tray.count(board.get_block(b).color))
	return open
