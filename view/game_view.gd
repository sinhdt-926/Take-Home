extends Node3D
## Script gốc của scenes/main.tscn: dựng màn từ LevelData, nhận chạm, chạy animation.
## Luật chơi nằm hết trong GameState; ở đây chỉ hiển thị kết quả tap().

## Kỹ thuật, không ảnh hưởng hình ảnh (camera trực giao): chỉ cần đủ xa để không cắt khối.
const CAMERA_DISTANCE := 20.0
const CANDY_SHADER := preload("res://view/candy.gdshader")

## Gốc của block_scene phải có script BlockView.
@export var block_scene: PackedScene = preload("res://scenes/jelly_block.tscn")
@export var curb_scene: PackedScene = preload("res://scenes/curb.tscn")
## Nghỉ thêm (giây) sau animation cuối rồi mới hiện bảng Thắng/Thua.
@export_range(0.0, 2.0, 0.05) var result_delay := 0.3

@export_group("Kẹo")
## Tên màu trong file màn (LevelData.VALID_COLORS) -> màu hiển thị.
@export var palette: Dictionary[String, Color] = {
	"red": Color("#ff5d73"),
	"blue": Color("#4fb3ff"),
	"green": Color("#5fd68a"),
	"yellow": Color("#ffcf3f"),
	"purple": Color("#b77cff"),
	"orange": Color("#ff9a4d"),
	"pink": Color("#ff8fc8"),
	"cyan": Color("#45dbe0"),
}
@export var outline_color := Color("#6b2335")
@export_range(0.0, 0.1, 0.002) var outline_width := 0.038
## Độ bóng của khối đang ngủ (bị chặn); 1 = bóng như khối thức.
@export_range(0.0, 1.0, 0.05) var sleep_gloss := 0.35

@export_group("Bàn chơi")
## Ô lưới nhỏ hơn 1 ô một chút -> khe hở thành đường kẻ lưới.
@export_range(0.5, 1.0, 0.01) var tile_size := 0.94
@export var tile_material: Material = preload("res://materials/board_tile.tres")
## Ô khay (mặc định: shader viền nét đứt, chỉnh màu/nét trong file material).
@export var slot_material: Material = preload("res://materials/tray_slot.tres")
@export_range(0.5, 1.0, 0.01) var slot_size := 0.96

@export_group("Camera")
## Lề quanh lưới (ô). Giảm để zoom gần hơn, tăng để lùi ra.
@export_range(0.0, 3.0, 0.05) var camera_margin: float = BoardLayout.MARGIN:
	set(v):
		camera_margin = v
		_fit_camera()
## Dời khung nhìn lên/xuống (ô). Dương = bàn chơi dịch xuống dưới màn hình.
@export_range(-3.0, 3.0, 0.05) var camera_shift: float = 0.4:
	set(v):
		camera_shift = v
		_fit_camera()
@export_group("")

var state: GameState
var layout: BoardLayout
var current_level: int = 0

var _block_views: Dictionary = {}  # id -> BlockView
var _tray_views: Array[BlockView] = []  # cùng thứ tự với state.holder.items()
var _slot_busy_until: Dictionary = {}  # slot_index -> msec (ô khay đang có bộ 3 chờ nổ)
var _materials: Dictionary = {}  # color -> [thức, ngủ] (shader kẹo cel + next_pass viền grow)
var _slot_mesh: PlaneMesh
var _tile_mesh: PlaneMesh
var _grid_root: Node3D

@onready var camera: Camera3D = $Camera3D
@onready var board_root: Node3D = %Board
@onready var tray_root: Node3D = %Tray
@onready var hud: Hud = %Hud
@onready var result_panel: ResultPanel = %ResultPanel
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var main_menu: MainMenu = %MainMenu
@onready var level_select: LevelSelect = %LevelSelect

func _ready() -> void:
	_build_materials()
	_grid_root = Node3D.new()
	_grid_root.name = "Grid"
	add_child(_grid_root)
	hud.settings_pressed.connect(func() -> void: _open_settings(false))
	hud.restart_pressed.connect(func() -> void: start(current_level))
	settings_panel.quit_pressed.connect(_open_main_menu)
	result_panel.retry_pressed.connect(func() -> void: start(current_level))
	result_panel.next_pressed.connect(func() -> void: start((current_level + 1) % LevelCatalog.count()))
	result_panel.menu_pressed.connect(_open_main_menu)
	main_menu.play_pressed.connect(_open_level_select)
	main_menu.settings_pressed.connect(func() -> void: _open_settings(true))
	level_select.back_pressed.connect(_open_main_menu)
	level_select.level_selected.connect(_on_level_selected)
	get_viewport().size_changed.connect(_fit_camera)
	start(0)
	_open_main_menu()

func start(level_index: int) -> void:
	var level := LevelCatalog.load_index(level_index)
	if level == null:
		_show_error("Failed to load level %d" % (level_index + 1))
		return
	var errors := level.validate()
	if not errors.is_empty():
		_show_error("Level %d error: %s" % [level_index + 1, ", ".join(errors)])
		return

	current_level = level_index
	state = GameState.new(level)
	layout = BoardLayout.new(level.width, level.height, level.tray_cells)
	_clear_children(board_root)
	_clear_children(tray_root)
	_clear_children(_grid_root)
	_block_views.clear()
	_tray_views.clear()
	_slot_busy_until.clear()

	for b in level.blocks:
		var view := block_scene.instantiate() as BlockView
		board_root.add_child(view)
		var mats: Array = _materials[b.color]
		view.setup(b.id, mats[0], mats[1], palette[b.color])
		view.position = layout.cell_to_world(b.cell) + Vector3(0, BlockView.HEIGHT / 2.0, 0)
		_block_views[b.id] = view

	for c in level.obstacles:
		var curb := curb_scene.instantiate() as Node3D
		curb.position = layout.cell_to_world(c)
		_grid_root.add_child(curb)
	for y in level.lane_row:  # làn và hàng khay không vẽ ô lưới
		for x in level.width:
			var c := Vector2i(x, y)
			if state.board.is_obstacle(c):
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = _tile_mesh
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tile.material_override = tile_material
			tile.position = layout.cell_to_world(c) + Vector3(0, 0.005, 0)
			_grid_root.add_child(tile)

	_build_tray(level.holder_capacity)

	hud.set_level(level_index + 1)
	result_panel.close()
	settings_panel.close()
	_refresh_open()
	_fit_camera()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and not main_menu.visible and not level_select.visible:
		audio.play_game_music()

## Điểm vào cho cả input lẫn script kiểm thử.
func tap_block(id: int) -> Dictionary:
	if state == null:
		return {"type": "ignored"}
	var result := state.tap(id)
	match result["type"]:
		"blocked":
			_block_views[id].play_shake()
		"collect":
			_animate_collect(result)
	return result

func _unhandled_input(event: InputEvent) -> void:
	if main_menu.visible or level_select.visible or settings_panel.visible or result_panel.visible:
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell := _screen_to_cell(mb.position)
	if cell.x < 0:
		return
	var id := state.board.block_at(cell)
	if id >= 0:
		tap_block(id)
		get_viewport().set_input_as_handled()

func _screen_to_cell(screen_pos: Vector2) -> Vector2i:
	if layout == null:
		return Vector2i(-1, -1)
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var hit: Variant = Plane(Vector3.UP, BlockView.HEIGHT / 2.0).intersects_ray(origin, dir)
	if hit == null:
		return Vector2i(-1, -1)
	return layout.world_to_cell(hit)

func _animate_collect(result: Dictionary) -> void:
	var view: BlockView = _block_views[result["block"]]
	var index: int = result["holder_index"]
	var matched: Array = result["matched"]
	var steps: Array[Vector3] = []
	for c in result["route"]:
		steps.append(layout.cell_to_world(c) + Vector3(0, BlockView.HEIGHT / 2.0, 0))
	_tray_views.insert(index, view)
	var enter_after: int = int(_slot_busy_until.get(index, 0))
	view.travel(steps, enter_after)
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_woosh()

	for i in _tray_views.size():
		if _tray_views[i] != view:
			_tray_views[i].slide_to(_tray_pos(i))

	if not matched.is_empty():
		var group: Array[BlockView] = []
		var group_slots: Array[int] = []
		var pop_time := 0
		for id in matched:
			var v: BlockView = _block_views[id]
			group.append(v)
			group_slots.append(_tray_views.find(v))
			pop_time = maxi(pop_time, v.arrival_msec())
		var gather_center := Vector3.ZERO
		var valid_slots := 0
		for s in group_slots:
			if s >= 0:
				gather_center += _tray_pos(s)
				valid_slots += 1
		if valid_slots > 0:
			gather_center /= float(valid_slots)
		var slot_clear_time := pop_time + group[0].pop_clear_msec()
		for s in group_slots:
			if s >= 0:
				_slot_busy_until[s] = maxi(int(_slot_busy_until.get(s, 0)), slot_clear_time)
		for v in group:
			_tray_views.erase(v)
			_block_views.erase(v.block_id)
			v.pop_at(pop_time, gather_center)
		for i in _tray_views.size():
			_tray_views[i].slide_to(_tray_pos(i), slot_clear_time)
		var burst_delay := maxf(0.0, float(pop_time - BlockView.now_msec()) / 1000.0 + group[0].match_time * group[0].pop_gather)
		var for_state := state
		get_tree().create_timer(burst_delay).timeout.connect(func() -> void:
			if state != for_state:
				return
			var pop_audio := get_node_or_null("/root/AudioManager")
			if pop_audio != null:
				pop_audio.play_bubble_pop()
		)

	_refresh_open()
	if result["status"] != GameState.Status.PLAYING:
		_show_result_when_idle(result["status"])

## Đợi mọi khối dừng hẳn (trượt xong, dồn chỗ xong, nổ xong) rồi mới hiện Thắng/Thua.
func _show_result_when_idle(status: GameState.Status) -> void:
	var for_state := state
	while true:
		await get_tree().process_frame
		if for_state != state:
			return
		if _all_blocks_idle():
			break
	await get_tree().create_timer(result_delay).timeout
	if for_state != state:
		return
	var won := status == GameState.Status.WON
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		if won:
			audio.play_win()
		else:
			audio.play_fail()
	result_panel.show_result(won, current_level == LevelCatalog.count() - 1)

func _all_blocks_idle() -> bool:
	for child in board_root.get_children():
		var v := child as BlockView
		if v != null and not v.is_queued_for_deletion() and not v.is_idle():
			return false
	return true

func _tray_pos(i: int) -> Vector3:
	return layout.tray_slot_pos(i) + Vector3(0, BlockView.HEIGHT / 2.0, 0)

func _refresh_open() -> void:
	for id in state.board.remaining():
		_block_views[id].set_open(state.board.is_open(id))

func _fit_camera() -> void:
	if layout == null:
		return
	# Góc nghiêng chỉnh ở Rotation X của node Camera3D trong main.tscn (-90 = nhìn thẳng xuống,
	# -60..-70 = nghiêng nhẹ). Ở đây chỉ tính vị trí + zoom cho vừa lưới theo góc đó.
	var pitch_deg := clampf(-camera.rotation_degrees.x, 10.0, 90.0)
	var pitch := deg_to_rad(pitch_deg)
	layout.margin = camera_margin
	var vp := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = layout.camera_size(vp.y / vp.x, pitch_deg)
	camera.rotation_degrees = Vector3(-pitch_deg, 0, 0)  # bỏ xoay Y/Z: công thức vị trí giả định nhìn thẳng về -Z
	# Nhìn vào giữa thân khối (không phải mặt sàn) để lưới cân giữa màn; camera_shift dời khung
	# nhìn theo trục dọc màn hình (camera.basis.y) -> bàn chơi né thanh HUD phía trên.
	var focus := Vector3(0, BlockView.HEIGHT / 2.0, 0)
	camera.position = focus + Vector3(0, sin(pitch), cos(pitch)) * CAMERA_DISTANCE \
			+ camera.basis.y * camera_shift

func _build_materials() -> void:
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.albedo_color = outline_color
	outline.grow = true
	outline.grow_amount = outline_width

	for color_name in LevelData.VALID_COLORS:
		if not palette.has(color_name):
			push_warning("palette thiếu màu '%s' -> dùng màu xám" % color_name)
			palette[color_name] = Color.GRAY
	for color_name in palette:
		var base: Color = palette[color_name]
		var open := ShaderMaterial.new()
		open.shader = CANDY_SHADER
		open.set_shader_parameter("base_color", base)
		open.next_pass = outline
		var closed := open.duplicate() as ShaderMaterial
		closed.set_shader_parameter("gloss", sleep_gloss)
		_materials[color_name] = [open, closed]
	_tile_mesh = PlaneMesh.new()
	_tile_mesh.size = Vector2(tile_size, tile_size)
	_slot_mesh = PlaneMesh.new()
	_slot_mesh.size = Vector2(slot_size, slot_size)

func _build_tray(capacity: int) -> void:
	for i in capacity:
		var slot := MeshInstance3D.new()
		slot.mesh = _slot_mesh
		slot.material_override = slot_material
		slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.position = layout.tray_slot_pos(i) + Vector3(0, 0.01, 0)
		tray_root.add_child(slot)

func _open_settings(from_menu: bool = false) -> void:
	if result_panel.visible:
		return
	if from_menu and not main_menu.visible:
		return
	if not from_menu and (main_menu.visible or level_select.visible):
		return
	settings_panel.open(from_menu)

func _open_main_menu() -> void:
	result_panel.close()
	settings_panel.close()
	level_select.close()
	hud.hide()
	main_menu.open()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_menu_music()

func _open_level_select() -> void:
	main_menu.close()
	settings_panel.close()
	hud.hide()
	level_select.open(LevelCatalog.count())
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_menu_music()

func _on_level_selected(level_index: int) -> void:
	level_select.close()
	hud.show()
	start(level_index)

func _show_error(message: String) -> void:
	hud.set_title(message)
	push_error(message)

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
