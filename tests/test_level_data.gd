extends TestCase
## Định dạng màn: một lưới duy nhất = viền "#" + bãi + làn trống + hàng khay 7 ô "K".


func _colors() -> Dictionary:
	return {"R": "red", "B": "blue", "G": "green"}


func _valid() -> Array:
	return [
		"#########",
		"#RRRBBB.#",
		"#GGG.#..#",
		".........",
		".KKKKKKK.",
	]


func _errors_with(grid: Array, colors: Dictionary = _colors()) -> Array[String]:
	return LevelData.from_dict({"colors": colors, "grid": grid}).validate()


func _replace_row(y: int, row: String) -> Array:
	var g := _valid()
	g[y] = row
	return g


func test_parse_full_layout() -> void:
	var l := LevelData.from_dict({"colors": _colors(), "grid": _valid()})
	assert_eq([l.width, l.height, l.lane_row, l.tray_row], [9, 5, 3, 4])
	assert_eq(l.blocks.size(), 9)
	assert_eq(l.tray_cells.size(), 7)
	assert_eq(l.tray_cells[0], Vector2i(1, 4))
	assert_eq(l.tray_cells[6], Vector2i(7, 4))
	assert_eq(l.holder_capacity, 7)
	assert_true(l.obstacles.has(Vector2i(5, 2)), "vật cản trong bãi")
	assert_true(l.obstacles.has(Vector2i(0, 0)), "viền cũng là vật cản")
	assert_eq(l.validate(), [] as Array[String])


func test_block_ids_in_reading_order() -> void:
	var l := LevelData.from_dict({"colors": _colors(), "grid": _valid()})
	assert_eq(l.blocks[0].cell, Vector2i(1, 1))
	assert_eq(l.blocks[0].color, "red")
	assert_eq(l.blocks[3].cell, Vector2i(4, 1))
	assert_eq(l.blocks[6].cell, Vector2i(1, 2), "(id đọc trái→phải, trên→dưới)")


func test_holder_capacity_key_is_ignored() -> void:
	var l := LevelData.from_dict({"colors": _colors(), "grid": _valid(), "holder_capacity": 3})
	assert_eq(l.holder_capacity, 7, "sức chứa = số ô K")


func test_validate_ragged_rows() -> void:
	assert_true(has_error(_errors_with(_replace_row(2, "#GGG.#..#.")), "row"))


func test_validate_unknown_symbol() -> void:
	assert_true(has_error(_errors_with(_replace_row(1, "#RRRBBBX#")), "symbol"))


func test_validate_unknown_color() -> void:
	assert_true(has_error(_errors_with(_valid(), {"R": "rainbow", "B": "blue", "G": "green"}), "color"))


func test_validate_color_count() -> void:
	assert_true(has_error(_errors_with(_replace_row(1, "#RRRBB..#")), "multiple of 3"))


func test_validate_reserved_symbol() -> void:
	var colors := _colors()
	colors["K"] = "red"
	assert_true(has_error(_errors_with(_valid(), colors), "reserved"))
	colors = _colors()
	colors["#"] = "red"
	assert_true(has_error(_errors_with(_valid(), colors), "reserved"))


func test_validate_width_even() -> void:
	var g := ["##########", "#RRRBBB..#", "#GGG.#...#", "..........", ".KKKKKKK.."]
	assert_true(has_error(_errors_with(g), "width"))


func test_validate_width_too_small() -> void:
	var g := ["#######", "#RRR..#", ".......", "KKKKKKK"]
	assert_true(has_error(_errors_with(g, {"R": "red"}), "width"))


func test_validate_too_short() -> void:
	var g := ["#########", ".........", ".KKKKKKK."]
	assert_true(has_error(_errors_with(g), "height"))


func test_validate_top_border() -> void:
	assert_true(has_error(_errors_with(_replace_row(0, "####.####")), "border"))


func test_validate_side_border() -> void:
	assert_true(has_error(_errors_with(_replace_row(1, ".RRRBBB.#")), "border"))
	assert_true(has_error(_errors_with(_replace_row(2, "#GGG.#...")), "border"))


func test_validate_lane_must_be_empty() -> void:
	assert_true(has_error(_errors_with(_replace_row(3, "....#....")), "lane"), "# trên làn")
	var g := _replace_row(3, "....R....")
	g[1] = "#RR.BBB.#"
	assert_true(has_error(_errors_with(g), "lane"), "khối trên làn")


func test_validate_tray_count() -> void:
	assert_true(has_error(_errors_with(_replace_row(4, ".KKKKKK..")), "tray"))


func test_validate_tray_not_centered() -> void:
	assert_true(has_error(_errors_with(_replace_row(4, "KKKKKKK..")), "tray"))


func test_validate_tray_row_no_obstacle() -> void:
	assert_true(has_error(_errors_with(_replace_row(4, "#KKKKKKK.")), "tray"))


func test_validate_old_format() -> void:
	var g := _valid()
	g.pop_back()
	assert_true(has_error(_errors_with(g), "tray"), "màn kiểu cũ không có hàng khay")


func test_validate_walled_in_block() -> void:
	var g := [
		"#########",
		"#RRR#BBB#",
		"#GG#G#..#",
		"#...#...#",
		".........",
		".KKKKKKK.",
	]
	assert_true(has_error(_errors_with(g), "walled"), "G ở (4,2) bị # vây kín 4 phía")


func test_valid_wider_grid() -> void:
	var g := ["###########", "#RRRBBBGGG#", "#.........#", "...........", "..KKKKKKK.."]
	assert_eq(_errors_with(g), [] as Array[String])


func test_fixture_builds_valid_grid() -> void:
	assert_eq(LevelFixture.grid(["R.R"]),
		["#########", "#R.R#####", ".........", ".KKKKKKK."] as Array[String])
	assert_eq(LevelFixture.level(["RRR", "GGG", "BBB"]).validate(), [] as Array[String])
	assert_eq(LevelFixture.grid(["RRRRRRRR"])[0].length(), 11, "ruột chẵn được nới thành lẻ")
	assert_eq(LevelFixture.cell(0, 0), Vector2i(1, 1))


func test_load_level_01() -> void:
	var level := LevelData.load_file("res://levels/level_01.json")
	assert_true(level != null)
	assert_eq(level.validate(), [] as Array[String])
	assert_eq(level.blocks.size(), 9)
