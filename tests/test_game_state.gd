extends TestCase


func _state(lot: Array) -> GameState:
	return GameState.new(LevelFixture.level(lot))


func C(x: int, y: int) -> Vector2i:
	return LevelFixture.cell(x, y)


func test_win() -> void:
	var s := GameState.new(LevelData.load_file("res://levels/level_01.json"))
	for id in 9:
		assert_eq(s.tap(id)["type"], "collect")
	assert_eq(s.status, GameState.Status.WON)
	assert_eq(s.moves, 9)


func test_lose() -> void:
	var s := _state(["RGBYPOC"])
	for id in 6:
		s.tap(id)
	assert_eq(s.status, GameState.Status.PLAYING)
	var r := s.tap(6)
	assert_eq(r["status"], GameState.Status.LOST, "khay 7 ô đầy, không ghép được")
	assert_eq(s.status, GameState.Status.LOST)


func test_tap_after_end_ignored() -> void:
	var s := _state(["RGBYPOCR"])
	for id in 7:
		s.tap(id)
	assert_eq(s.status, GameState.Status.LOST)
	assert_eq(s.tap(7)["type"], "ignored")


func test_blocked_costs_nothing() -> void:
	var s := _state(["RRR", "GGG", "BBB"])
	var id := s.board.block_at(C(1, 1))
	assert_eq(s.tap(id)["type"], "blocked")
	assert_eq(s.moves, 0)
	assert_true(s.board.has_block(id))


func test_tap_missing_block_ignored() -> void:
	var s := _state(["RRR"])
	s.tap(0)
	assert_eq(s.tap(0)["type"], "ignored")
	assert_eq(s.tap(99)["type"], "ignored")


func test_collect_returns_path_to_lane() -> void:
	var s := _state(["RRR"])
	var r := s.tap(s.board.block_at(C(1, 0)))
	assert_eq(r["path"], [Vector2i(2, 2)] as Array[Vector2i])


func test_collect_path_computed_before_removal() -> void:
	var s := _state(["GGG", "RRR"])
	s.tap(s.board.block_at(C(1, 1)))
	var r := s.tap(s.board.block_at(C(1, 0)))
	assert_eq(r["path"], [Vector2i(2, 2), Vector2i(2, 3)] as Array[Vector2i])


func test_collect_route_ends_in_its_slot() -> void:
	var s := _state(["RRR"])
	var r := s.tap(s.board.block_at(C(1, 0)))
	var route: Array[Vector2i] = r["route"]
	assert_eq(route, [Vector2i(2, 2), Vector2i(1, 2), Vector2i(1, 3)] as Array[Vector2i])
	assert_eq(route[-1], s.board.tray_cell(r["holder_index"]))
