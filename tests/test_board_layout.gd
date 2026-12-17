extends TestCase
## Cảnh 3D vẽ đúng lưới của màn: nội dung = cả lưới (bãi + làn + khay), căn giữa quanh gốc.


func _layout(w: int, h: int) -> BoardLayout:
	var tray: Array[Vector2i] = []
	var x0 := (w - LevelData.TRAY_SIZE) / 2
	for i in LevelData.TRAY_SIZE:
		tray.append(Vector2i(x0 + i, h - 1))
	return BoardLayout.new(w, h, tray)


func test_center_cell_is_origin() -> void:
	assert_eq(_layout(9, 9).cell_to_world(Vector2i(4, 4)), Vector3.ZERO)


func test_roundtrip() -> void:
	var l := _layout(9, 6)
	for y in 6:
		for x in 9:
			var c := Vector2i(x, y)
			assert_eq(l.world_to_cell(l.cell_to_world(c)), c)


func test_world_to_cell_tolerates_offset() -> void:
	var l := _layout(9, 6)
	var p := l.cell_to_world(Vector2i(2, 1)) + Vector3(0.4, 0, -0.4)
	assert_eq(l.world_to_cell(p), Vector2i(2, 1))


func test_outside_grid() -> void:
	var l := _layout(9, 6)
	assert_eq(l.world_to_cell(Vector3(100, 0, 0)), Vector2i(-1, -1))
	assert_eq(l.world_to_cell(l.cell_to_world(Vector2i(-1, 2))), Vector2i(-1, -1))


func test_tray_slot_pos_matches_cells() -> void:
	var l := _layout(11, 7)
	for i in LevelData.TRAY_SIZE:
		assert_eq(l.tray_slot_pos(i), l.cell_to_world(Vector2i(2 + i, 6)), "ô khay %d" % i)
	assert_eq(l.tray_slot_pos(3).x, 0.0, "ô khay giữa nằm chính giữa")


func test_content_is_whole_grid() -> void:
	var l := _layout(9, 8)
	assert_eq([l.content_width(), l.content_depth()], [9.0, 8.0])
	assert_eq([l.content_min_z(), l.content_max_z()], [-4.0, 4.0])
	assert_eq(l.focus_point(), Vector3.ZERO)


func test_camera_size_grows_with_board() -> void:
	assert_true(_layout(15, 12).camera_size(16.0 / 9.0) > _layout(9, 6).camera_size(16.0 / 9.0))


func test_camera_fits_landscape_depth() -> void:
	var l := _layout(9, 12)
	var size := l.camera_size(9.0 / 16.0)
	assert_true(size * 9.0 / 16.0 >= l.content_depth() * sin(deg_to_rad(BoardLayout.CAMERA_PITCH_DEG)))


func test_wider_grid_fits() -> void:
	assert_true(_layout(11, 8).camera_size(16.0 / 9.0) >= 11.0)
