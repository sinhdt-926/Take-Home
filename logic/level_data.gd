class_name LevelData
extends RefCounted
## Dữ liệu một màn, đọc từ JSON. Không phụ thuộc scene/Node.
## "grid" là cả lưới của màn, mỗi ký tự một ô:
##   "#" vật cản (cả viền), "." trống, "K" ô khay, chữ cái khác tra trong "colors".
## Bố cục bắt buộc (W = chiều ngang, H = chiều cao):
##   hàng 0 toàn "#"; hàng 1..H-3 là bãi, có "#" ở cột đầu và cột cuối;
##   hàng H-2 là làn, toàn "."; hàng H-1 là khay: đúng 7 "K" liền nhau, nằm chính giữa.
##   W lẻ và >= 9.

const VALID_COLORS: Array[String] = [
	"red", "blue", "green", "yellow", "purple", "orange", "pink", "cyan",
]
const EMPTY := "."
const OBSTACLE := "#"
const TRAY := "K"
const RESERVED: Array[String] = [EMPTY, OBSTACLE, TRAY]
const TRAY_SIZE := 7
const MIN_WIDTH := 9
const MIN_HEIGHT := 4  # viền + ít nhất 1 hàng bãi + làn + khay

var name: String = ""
var width: int = 0
var height: int = 0
var lane_row: int = -1
var tray_row: int = -1
## Sức chứa khay = số ô "K" (không đọc từ JSON).
var holder_capacity: int = 0
var blocks: Array[BlockData] = []
var obstacles: Array[Vector2i] = []
## Các ô "K", từ trái sang phải.
var tray_cells: Array[Vector2i] = []
var _rows: Array[String] = []
var _parse_errors: Array[String] = []

static func from_dict(d: Dictionary) -> LevelData:
	var level := LevelData.new()
	level.name = str(d.get("name", ""))
	var colors: Dictionary = d.get("colors", {})
	var grid: Array = d.get("grid", [])

	for symbol in colors:
		if RESERVED.has(str(symbol)):
			level._parse_errors.append("symbol '%s' is reserved and cannot be a color" % symbol)
		if not VALID_COLORS.has(str(colors[symbol])):
			level._parse_errors.append("unknown color '%s'" % colors[symbol])

	level.height = grid.size()
	level.width = 0 if grid.is_empty() else str(grid[0]).length()
	level.lane_row = level.height - 2
	level.tray_row = level.height - 1
	for y in grid.size():
		var row := str(grid[y])
		level._rows.append(row)
		if row.length() != level.width:
			level._parse_errors.append(
				"row %d has length %d, expected %d" % [y, row.length(), level.width])
		for x in row.length():
			var symbol := row[x]
			var cell := Vector2i(x, y)
			if symbol == EMPTY:
				continue
			if symbol == OBSTACLE:
				level.obstacles.append(cell)
			elif symbol == TRAY:
				if y == level.tray_row:
					level.tray_cells.append(cell)
				else:
					level._parse_errors.append("tray: 'K' at (%d,%d) is outside the last row" % [x, y])
			elif not colors.has(symbol):
				level._parse_errors.append("unknown symbol '%s' at (%d,%d)" % [symbol, x, y])
			else:
				level.blocks.append(BlockData.new(level.blocks.size(), str(colors[symbol]), cell))
	level.holder_capacity = level.tray_cells.size()
	return level

static func load_file(path: String) -> LevelData:
	if not FileAccess.file_exists(path):
		push_error("Level file not found: " + path)
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Level file is not a JSON object: " + path)
		return null
	return from_dict(data)

## Trả về danh sách lỗi; rỗng nghĩa là màn hợp lệ.
func validate() -> Array[String]:
	var errors: Array[String] = _parse_errors.duplicate()
	if blocks.is_empty():
		errors.append("level has no blocks")
	var counts := {}
	for b in blocks:
		counts[b.color] = counts.get(b.color, 0) + 1
	for color in counts:
		if counts[color] % Holder.MATCH_COUNT != 0:
			errors.append("color %s has %d blocks, must be a multiple of %d" % [color, counts[color], Holder.MATCH_COUNT])
	if height < MIN_HEIGHT:
		errors.append("height must be >= %d (border, lot, lane, tray rows), got %d" % [MIN_HEIGHT, height])
		return errors
	if width < MIN_WIDTH or width % 2 == 0:
		errors.append("width must be odd and >= %d, got %d" % [MIN_WIDTH, width])
	_check_layout(errors)
	_check_walled(errors)
	return errors

func _symbol(x: int, y: int) -> String:
	if y < 0 or y >= _rows.size() or x < 0 or x >= _rows[y].length():
		return ""
	return _rows[y][x]

func _check_layout(errors: Array[String]) -> void:
	for x in width:
		if _symbol(x, 0) != OBSTACLE:
			errors.append("border: row 0 must be all '#' (found '%s' at x=%d)" % [_symbol(x, 0), x])
			break
	for y in range(1, lane_row):
		if _symbol(0, y) != OBSTACLE or _symbol(width - 1, y) != OBSTACLE:
			errors.append("border: row %d must start and end with '#'" % y)
	for x in width:
		if _symbol(x, lane_row) != EMPTY:
			errors.append("lane: row %d must be all '.' (found '%s' at x=%d)" % [lane_row, _symbol(x, lane_row), x])
			break
	for x in width:
		var s := _symbol(x, tray_row)
		if s != EMPTY and s != TRAY:
			errors.append("tray: row %d may only hold 'K' and '.' (found '%s' at x=%d)" % [tray_row, s, x])
	if tray_cells.size() != TRAY_SIZE:
		errors.append("tray: the last row needs exactly %d 'K' cells, found %d" % [TRAY_SIZE, tray_cells.size()])
		return
	var x0 := (width - TRAY_SIZE) / 2
	for i in TRAY_SIZE:
		if tray_cells[i] != Vector2i(x0 + i, tray_row):
			errors.append("tray: the %d 'K' cells must be contiguous and centered (x=%d..%d)" % [TRAY_SIZE, x0, x0 + TRAY_SIZE - 1])
			return

## Khối bị "#" vây kín: dù gỡ hết khối khác cũng không bao giờ tới được làn.
func _check_walled(errors: Array[String]) -> void:
	var reach := {}
	var queue: Array[Vector2i] = []
	for x in width:
		var c := Vector2i(x, lane_row)
		reach[c] = true
		queue.append(c)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			var n: Vector2i = c + d
			if n.y < 0 or n.y >= tray_row or reach.has(n):
				continue
			var s := _symbol(n.x, n.y)
			if s == "" or s == OBSTACLE:
				continue
			reach[n] = true
			queue.append(n)
	for b in blocks:
		if not reach.has(b.cell):
			errors.append("walled: block at (%d,%d) can never reach the lane (enclosed by '#')" % [b.cell.x, b.cell.y])
