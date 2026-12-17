extends TestCase
## Lộ trình từ khối tới ô khay nằm hoàn toàn trên lưới của màn:
## mỗi bước sang ô kề cạnh, chỉ qua ô trống (bãi + làn), chỉ bước cuối vào hàng khay, đúng ô khay của nó.


func _board(lot: Array) -> Board:
	return Board.new(LevelFixture.level(lot))


func C(x: int, y: int) -> Vector2i:
	return LevelFixture.cell(x, y)


func _check_route(b: Board, start: Vector2i, slot: int, route: Array[Vector2i]) -> void:
	assert_true(not route.is_empty(), "phải có lộ trình")
	if route.is_empty():
		return
	var prev := start
	for i in route.size():
		var c: Vector2i = route[i]
		assert_eq(absi(c.x - prev.x) + absi(c.y - prev.y), 1, "bước %d (%s→%s) phải sang ô kề cạnh" % [i, prev, c])
		if i < route.size() - 1:
			assert_true(b.is_free(c), "ô %s phải trống (không khối, không #, không phải hàng khay)" % c)
			assert_true(c.y < b.tray_row, "chỉ bước cuối được vào hàng khay (%s)" % c)
		prev = c
	assert_eq(route[-1], b.tray_cell(slot), "phải kết thúc đúng ô khay")


func test_bottom_block_goes_down_then_into_slot() -> void:
	var b := _board(["RRRRRRR"])
	assert_eq(RoutePlanner.route(b, Vector2i(1, 1), 0), [Vector2i(1, 2), Vector2i(1, 3)] as Array[Vector2i])


func test_route_runs_along_lane_to_far_slot() -> void:
	var b := _board(["RRRRRRR"])
	var expected: Array[Vector2i] = []
	for x in range(1, 8):
		expected.append(Vector2i(x, 2))
	expected.append(Vector2i(7, 3))
	assert_eq(RoutePlanner.route(b, Vector2i(1, 1), 6), expected)


func test_route_through_corridor_avoids_blocks_and_curbs() -> void:
	var b := _board(["RRRRRRR", "R.....R", "R.RRR.R", "RR#RR.R"])
	var start := C(2, 2)
	b.remove_block(b.block_at(start))
	var route := RoutePlanner.route(b, start, 3)
	_check_route(b, start, 3, route)
	for c in route:
		assert_true(not b.is_obstacle(c), "không đi vào vật cản %s" % c)


func test_blocked_block_has_no_route() -> void:
	var b := _board(["RRR", "RRR", "RRR"])
	assert_eq(RoutePlanner.route(b, C(1, 1), 0).size(), 0)


func test_route_blocked_by_curbs_is_empty() -> void:
	var b := _board(["R..#", "####"])
	assert_eq(RoutePlanner.route(b, C(0, 0), 0).size(), 0)


func test_route_never_crosses_tray_row_early() -> void:
	var b := _board(["RRR"])
	var start := C(0, 0)
	b.remove_block(b.block_at(start))
	var route := RoutePlanner.route(b, start, 6)
	_check_route(b, start, 6, route)
	assert_eq(route.size(), 8, "xuống làn, dọc làn 6 ô, vào khay")


func test_route_exists_iff_open() -> void:
	var b := _board(["RRRRRRR", "R.....R", "R.RRR.R", "RRRRR.R"])
	for id in b.remaining():
		var cell := b.get_block(id).cell
		var has_route := not RoutePlanner.route(b, cell, 0).is_empty()
		assert_eq(has_route, b.is_open(id), "khối %d tại %s" % [id, cell])
