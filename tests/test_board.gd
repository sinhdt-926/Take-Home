extends TestCase
## Lối ra duy nhất là làn (hàng ngay trên khay). Mép lưới không phải lối ra.


func _board(lot: Array) -> Board:
	return Board.new(LevelFixture.level(lot))


func C(x: int, y: int) -> Vector2i:
	return LevelFixture.cell(x, y)


func test_bottom_lot_row_exits_to_lane() -> void:
	var b := _board(["RRR"])
	assert_eq(b.exit_path(b.block_at(C(1, 0))), [Vector2i(2, 2)] as Array[Vector2i])


func test_top_border_is_not_an_exit() -> void:
	var b := _board(["R..", "GGG"])
	var id := b.block_at(C(0, 0))
	assert_true(not b.is_open(id), "sát viền trên, túi '..' cụt -> bị chặn")
	assert_eq(b.exit_path(id).size(), 0)


func test_surrounded_block_closed() -> void:
	var b := _board(["RRR", "RRR", "RRR"])
	var center := b.block_at(C(1, 1))
	assert_true(not b.is_open(center), "khối giữa bị bao kín")
	b.remove_block(b.block_at(C(1, 2)))
	assert_true(b.is_open(center), "sau khi thu khối phía dưới")


func test_enclosed_hole_not_open() -> void:
	var b := _board(["RRRRR", "RR.RR", "RRRRR"])
	var id := b.block_at(C(2, 0))
	assert_true(not b.is_open(id), "ô trống bị bao kín không tính là thoáng")
	b.remove_block(b.block_at(C(2, 2)))
	assert_true(b.is_open(id))


func test_exit_path_through_corridor() -> void:
	var b := _board(["R...", "RRR."])
	assert_eq(b.exit_path(b.block_at(C(0, 0))),
		[Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)] as Array[Vector2i])


func _winding() -> Board:
	return _board(["RRRRRRR", "R.....R", "R.RRR.R", "RRRRR.R"])


func test_exit_path_steps_adjacent_and_free() -> void:
	var b := _winding()
	var start := C(2, 2)
	var path := b.exit_path(b.block_at(start))
	assert_true(not path.is_empty())
	var prev := start
	for i in path.size():
		var c: Vector2i = path[i]
		assert_eq(absi(c.x - prev.x) + absi(c.y - prev.y), 1, "bước %d phải kề ô trước" % i)
		assert_true(b.is_free(c), "ô %s phải trống" % c)
		prev = c
	assert_eq(path[-1].y, b.lane_row, "bước cuối nằm trên làn")
	assert_eq(path.size(), 7)


func test_open_iff_has_exit_path() -> void:
	var b := _winding()
	for id in b.remaining():
		assert_eq(b.is_open(id), not b.exit_path(id).is_empty(), "khối %d" % id)


func test_exit_path_blocked_is_empty() -> void:
	var b := _board(["RRR", "RRR", "RRR"])
	assert_eq(b.exit_path(b.block_at(C(1, 1))).size(), 0)
	var h := _board(["RRRRR", "RR.RR", "RRRRR"])
	assert_eq(h.exit_path(h.block_at(C(2, 0))).size(), 0, "ô trống bị bao kín không phải lối ra")


func test_remove_updates_state() -> void:
	var b := _board(["RRR"])
	assert_eq(b.remaining().size(), 3)
	b.remove_block(0)
	assert_true(not b.has_block(0))
	assert_eq(b.block_at(C(0, 0)), -1)
	b.remove_block(1)
	b.remove_block(2)
	assert_true(b.is_empty())


func test_obstacle_is_not_free_and_not_a_block() -> void:
	var b := _board(["R#."])
	assert_eq(b.block_at(C(1, 0)), -1)
	assert_true(b.is_obstacle(C(1, 0)))
	assert_true(not b.is_free(C(1, 0)))
	assert_true(b.is_free(C(2, 0)))


func test_curbs_with_dead_end_pocket_block_the_exit() -> void:
	var b := _board(["R..#", "####"])
	var id := b.block_at(C(0, 0))
	assert_true(not b.is_open(id))
	assert_eq(b.exit_path(id).size(), 0)


func test_curb_lane_with_exit_is_open() -> void:
	var b := _board(["R...", "###."])
	var id := b.block_at(C(0, 0))
	assert_true(b.is_open(id))
	var path := b.exit_path(id)
	assert_eq(path.size(), 5)
	assert_eq(path[-1].y, b.lane_row)


func test_exit_path_never_enters_obstacle() -> void:
	var b := _board(["R.#", "#.#"])
	var path := b.exit_path(b.block_at(C(0, 0)))
	assert_eq(path, [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)] as Array[Vector2i])
	for c in path:
		assert_true(not b.is_obstacle(c), "đường đi không được vào vật cản %s" % c)


func test_lane_and_tray_cells_not_blocks() -> void:
	var b := _board(["RRR"])
	assert_eq([b.lane_row, b.tray_row], [2, 3])
	assert_eq(b.block_at(Vector2i(1, 2)), -1)
	assert_eq(b.block_at(Vector2i(1, 3)), -1)
	assert_true(b.is_free(Vector2i(1, 2)), "ô làn trống")
	assert_true(not b.is_free(Vector2i(1, 3)), "ô khay không phải ô đi qua")
	assert_true(not b.is_free(Vector2i(0, 3)), "ô '.' ở đầu hàng khay cũng không đi qua")
	assert_eq(b.tray_cell(0), Vector2i(1, 3))
	assert_eq(b.tray_cell(6), Vector2i(7, 3))
