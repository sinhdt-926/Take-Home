extends Node3D
## Script gốc của scenes/main.tscn: dựng màn từ LevelData, nhận chạm, chạy animation.
## Luật chơi nằm hết trong GameState; ở đây chỉ hiển thị kết quả tap().

const CAMERA_DISTANCE := 20.0
const RESULT_PADDING := 0.3  # nghỉ thêm sau animation cuối rồi mới hiện Thắng/Thua
const TILE_SIZE := 0.94  # ô lưới nhỏ hơn 1 ô một chút -> khe hở thành đường kẻ lưới
const CANDY_SHADER := preload("res://view/candy.gdshader")
const OUTLINE_COLOR := Color("#6b2335")
const PALETTE := {  # màu thạch
	"red": Color("#ff5d73"),
	"blue": Color("#4fb3ff"),
	"green": Color("#5fd68a"),
	"yellow": Color("#ffcf3f"),
	"purple": Color("#b77cff"),
	"orange": Color("#ff9a4d"),
	"pink": Color("#ff8fc8"),
	"cyan": Color("#45dbe0"),
}

## Viên thạch (gốc phải có script BlockView) và bệ chặn "#": chỉnh hình dáng trong scene của chúng.
@export var block_scene: PackedScene = preload("res://scenes/jelly_block.tscn")
@export var curb_scene: PackedScene = preload("res://scenes/curb.tscn")

var state: GameState
var layout: BoardLayout
var current_level: int = 0

var _block_views: Dictionary = {}  # id -> BlockView
var _tray_views: Array[BlockView] = []  # cùng thứ tự với state.holder.items()
var _slot_busy_until: Dictionary = {}  # slot_index -> msec (ô khay đang có bộ 3 chờ nổ)
var _materials: Dictionary = {}  # color -> [thức, ngủ] (shader kẹo cel + next_pass viền grow)
var _slot_mesh: PlaneMesh
var _slot_material: StandardMaterial3D
var _tile_mesh: PlaneMesh
var _tile_material: StandardMaterial3D
var _road_material: StandardMaterial3D
var _grid_root: Node3D

@onready var camera: Camera3D = $Camera3D
@onready var floor_mesh: MeshInstance3D = $Floor
@onready var board_root: Node3D = %Board
@onready var tray_root: Node3D = %Tray
@onready var hud: Hud = %Hud
@onready var result_panel: ResultPanel = %ResultPanel
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var main_menu: MainMenu = %MainMenu


func _ready() -> void:
	_build_materials()
	_grid_root = Node3D.new()
	_grid_root.name = "Grid"
	add_child(_grid_root)
	hud.settings_pressed.connect(_open_settings)
	hud.restart_pressed.connect(func() -> void: start(current_level))
	settings_panel.quit_pressed.connect(_open_main_menu)
	result_panel.retry_pressed.connect(func() -> void: start(current_level))
	result_panel.next_pressed.connect(func() -> void: start((current_level + 1) % LevelCatalog.count()))
	result_panel.menu_pressed.connect(_open_main_menu)
	main_menu.play_pressed.connect(_on_menu_play)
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
		_show_error("Level %d error: %s" % [level_index + 1, errors[0]])
		push_error("Level %d invalid: %s" % [level_index + 1, ", ".join(errors)])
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
		view.setup(b.id, mats[0], mats[1], PALETTE[b.color])
		view.position = layout.cell_to_world(b.cell) + Vector3(0, BlockView.HEIGHT / 2.0, 0)
		_block_views[b.id] = view

	# Vẽ đúng lưới của màn: ô bãi màu kem, làn màu caramel, "#" là thanh socola, ô "K" là khay
	# (bên dưới). Ô "." ở hai đầu hàng khay không vẽ gì.
	for c in level.obstacles:
		var curb := curb_scene.instantiate() as Node3D
		curb.position = layout.cell_to_world(c)
		_grid_root.add_child(curb)
	for y in level.tray_row:
		for x in level.width:
			var c := Vector2i(x, y)
			if state.board.is_obstacle(c):
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = _tile_mesh
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tile.material_override = _road_material if y == level.lane_row else _tile_material
			tile.position = layout.cell_to_world(c) + Vector3(0, 0.005, 0)
			_grid_root.add_child(tile)

	for i in level.holder_capacity:
		var slot := MeshInstance3D.new()
		slot.mesh = _slot_mesh
		slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.material_override = _slot_material
		slot.position = layout.tray_slot_pos(i) + Vector3(0, 0.01, 0)
		tray_root.add_child(slot)

	hud.set_level(level_index + 1)
	result_panel.close()
	settings_panel.close()
	_refresh_open()
	_fit_camera()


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
	if main_menu.visible or settings_panel.visible or result_panel.visible:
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
		var slot_clear_time := pop_time + int(BlockView.MATCH_TIME * BlockView.POP_CLEAR_RATIO * 1000.0)
		for s in group_slots:
			if s >= 0:
				_slot_busy_until[s] = maxi(int(_slot_busy_until.get(s, 0)), slot_clear_time)
		for v in group:
			_tray_views.erase(v)
			_block_views.erase(v.block_id)
			v.pop_at(pop_time, gather_center)
		for i in _tray_views.size():
			_tray_views[i].slide_to(_tray_pos(i), slot_clear_time)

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
	await get_tree().create_timer(RESULT_PADDING).timeout
	if for_state != state:
		return
	var won := status == GameState.Status.WON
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
	var vp := get_viewport().get_visible_rect().size
	var pitch := deg_to_rad(BoardLayout.CAMERA_PITCH_DEG)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = layout.camera_size(vp.y / vp.x)
	camera.rotation_degrees = Vector3(-BoardLayout.CAMERA_PITCH_DEG, 0, 0)
	camera.position = layout.focus_point() + Vector3(0, sin(pitch), cos(pitch)) * CAMERA_DISTANCE
	(floor_mesh.mesh as PlaneMesh).size = layout.floor_size()
	floor_mesh.position = Vector3(layout.focus_point().x, 0, layout.focus_point().z)


func _build_materials() -> void:
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.albedo_color = OUTLINE_COLOR
	outline.grow = true
	outline.grow_amount = 0.038

	for color_name in PALETTE:
		var base: Color = PALETTE[color_name]
		var open := ShaderMaterial.new()
		open.shader = CANDY_SHADER
		open.set_shader_parameter("base_color", base)
		open.next_pass = outline
		var closed := open.duplicate() as ShaderMaterial
		closed.set_shader_parameter("gloss", 0.35)
		closed.next_pass = outline
		_materials[color_name] = [open, closed]
	_tile_mesh = PlaneMesh.new()
	_tile_mesh.size = Vector2(TILE_SIZE, TILE_SIZE)
	_tile_material = StandardMaterial3D.new()
	_tile_material.albedo_color = Color("#efd6c0")
	_tile_material.roughness = 1.0
	_road_material = StandardMaterial3D.new()
	_road_material.albedo_color = Color("#d8a065")
	_road_material.roughness = 1.0
	_slot_mesh = PlaneMesh.new()
	_slot_mesh.size = Vector2(0.95, 0.95)
	_slot_material = StandardMaterial3D.new()
	_slot_material.albedo_color = Color(0.84, 0.55, 0.66, 0.78)
	_slot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slot_material.roughness = 1.0

func _open_settings() -> void:
	if result_panel.visible or main_menu.visible:
		return
	settings_panel.open()

func _open_main_menu() -> void:
	result_panel.close()
	settings_panel.close()
	hud.hide()
	main_menu.open(current_level, LevelCatalog.count())

func _on_menu_play(level_index: int) -> void:
	main_menu.close()
	hud.show()
	start(level_index)

func _show_error(message: String) -> void:
	hud.set_title(message)
	push_error(message)

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
