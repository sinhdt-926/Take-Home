extends TestCase
## Kiểm nội dung các màn thật trong levels/ (không chỉ dữ liệu giả trong test).


func _cells(xs: Array, y: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in xs:
		out.append(Vector2i(x, y))
	return out


func _play(index: int, order: Array[Vector2i]) -> GameState:
	var s := GameState.new(LevelCatalog.load_index(index))
	for c in order:
		var r := s.tap(s.board.block_at(c))
		assert_eq(r["type"], "collect", "màn %d, ô %s" % [index + 1, c])
	return s


func test_all_levels_valid() -> void:
	for path in LevelCatalog.list():
		var level := LevelData.load_file(path)
		assert_true(level != null, path)
		assert_eq(level.validate(), [] as Array[String], path)


func test_level_01_every_block_open() -> void:
	var b := Board.new(LevelCatalog.load_index(0))
	for id in b.remaining():
		assert_true(b.is_open(id), "màn 1: khối %d" % id)


func test_level_02_has_buried_blocks() -> void:
	var b := Board.new(LevelCatalog.load_index(1))
	for c in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		assert_true(b.block_at(c) >= 0, "phải có khối tại %s" % c)
		assert_true(not b.is_open(b.block_at(c)), "khối giữa %s phải bị chặn" % c)


func test_level_02_tap_buried_is_blocked() -> void:
	var s := GameState.new(LevelCatalog.load_index(1))
	assert_eq(s.tap(s.board.block_at(Vector2i(3, 3)))["type"], "blocked")
	assert_eq(s.moves, 0)


func test_level_02_winnable() -> void:
	var order: Array[Vector2i] = [
		Vector2i(3, 2), Vector2i(2, 3), Vector2i(4, 5),  # đỏ
		Vector2i(4, 2), Vector2i(5, 3), Vector2i(5, 4),  # xanh dương
		Vector2i(2, 4), Vector2i(3, 5), Vector2i(4, 4),  # xanh lá (khối giữa đã lộ ra)
		Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4),  # vàng
	]
	assert_eq(_play(1, order).status, GameState.Status.WON)


func test_level_03_middle_rows_buried() -> void:
	var level := LevelCatalog.load_index(2)
	var b := Board.new(level)
	for y in [3, 4, 5]:
		for c in _cells([3, 4, 5], y):
			assert_true(b.block_at(c) >= 0, "phải có khối tại %s" % c)
			assert_true(not b.is_open(b.block_at(c)), "màn 3: %s bị lề đường hai bên chặn" % c)
	for y in [2, 6]:
		for c in _cells([3, 4, 5], y):
			assert_true(b.is_open(b.block_at(c)), "màn 3: %s thoáng" % c)


func test_level_03_winnable() -> void:
	var order: Array[Vector2i] = []
	for y in [2, 6, 3, 4, 5]:
		order.append_array(_cells([3, 4, 5], y))
	assert_eq(_play(2, order).status, GameState.Status.WON)


func test_level_03_greedy_top_down_loses() -> void:
	# Lấy lần lượt từ trên xuống mà không tính khay -> đầy khay. Màn này buộc phải suy nghĩ.
	var s := GameState.new(LevelCatalog.load_index(2))
	var order: Array[Vector2i] = _cells([3, 4, 5], 2) + _cells([3, 4, 5], 3) + _cells([3], 4)
	for c in order:
		s.tap(s.board.block_at(c))
	assert_eq(s.status, GameState.Status.LOST)
