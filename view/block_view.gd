class_name BlockView
extends MeshInstance3D
## Hiển thị một khối (xe). Không chứa luật chơi; chỉ nhận lệnh animation từ GameView.
##
## Quy tắc chuyển động: khối CHỈ lăn từng ô một theo lộ trình trên lưới của màn (RoutePlanner), hoặc
## trượt dọc hàng khay. Không bay, không đi chéo.
## Một lộ trình đang lăn KHÔNG BAO GIỜ bị lệnh khác cắt ngang: lệnh dồn chỗ / nổ đến trong lúc
## đang lăn sẽ được giữ lại và chạy khi khối tới ô khay.

const SIZE := Vector3(0.9, 0.9, 0.9)  # khối lập phương để lăn được
const HEIGHT := 0.9
const ROLL_PIVOT := 0.5  # nửa ô: trục lăn nằm ở mép đáy, mỗi nhịp lăn đúng 1 ô
const STEP_TIME := 0.1  # thời gian lăn qua 1 ô
const SHIFT_TIME := 0.15  # trượt dọc hàng khay khi dồn chỗ
const MATCH_TIME := 0.23

static var _shared_mesh: BoxMesh

var block_id: int = -1
var _open_material: Material
var _closed_material: Material
var _tween: Tween

var _traveling: bool = false
var _arrive_msec: int = 0
var _has_pending_slide: bool = false
var _slide_target: Vector3
var _slide_not_before_msec: int = 0
var _pop_at_msec: int = -1


static func now_msec() -> int:
	return Time.get_ticks_msec()


func setup(id: int, open_material: Material, closed_material: Material) -> void:
	if _shared_mesh == null:
		_shared_mesh = BoxMesh.new()
		_shared_mesh.size = SIZE
	mesh = _shared_mesh
	block_id = id
	_open_material = open_material
	_closed_material = closed_material
	set_open(true)


## Khối chưa thoáng hiện tối màu hơn.
func set_open(open: bool) -> void:
	material_override = _open_material if open else _closed_material


## Lăn lần lượt qua từng ô trong `steps` (toạ độ tâm khối của mỗi ô trên lộ trình, ô cuối là ô khay).
func travel(steps: Array[Vector3]) -> void:
	set_open(true)
	_traveling = true
	_arrive_msec = now_msec() + int(steps.size() * STEP_TIME * 1000.0)
	var tw := _restart_tween()
	var pos := position
	var rot_now := basis.orthonormalized()
	for next in steps:
		var dir := Vector3(next.x - pos.x, 0, next.z - pos.z).normalized()
		var axis := Vector3.UP.cross(dir)  # lật mặt trên về phía hướng đi
		var pivot := pos + dir * ROLL_PIVOT + Vector3.DOWN * ROLL_PIVOT
		var from_pos := pos
		var from_rot := rot_now
		tw.tween_method(
			func(t: float) -> void:
				var r := Basis(axis, t * PI / 2.0)
				position = pivot + r * (from_pos - pivot)
				basis = r * from_rot,
			0.0, 1.0, STEP_TIME
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pos = Vector3(next.x, from_pos.y, next.z)
		rot_now = Basis(axis, PI / 2.0) * from_rot
	tw.finished.connect(_on_travel_finished)


## Thời điểm (ms) khối tới ô khay; nếu không lăn thì là bây giờ.
func arrival_msec() -> int:
	return _arrive_msec if _traveling else now_msec()


## Trượt dọc hàng khay tới `target`, không sớm hơn `not_before_msec`.
## Nếu đang lăn: giữ lại, chạy khi tới khay. Gọi lại nhiều lần thì chỉ giữ đích mới nhất.
func slide_to(target: Vector3, not_before_msec: int = 0) -> void:
	if _pop_at_msec >= 0:
		return  # sắp nổ, không dồn chỗ nữa
	var keep_wait := _slide_not_before_msec if _slide_not_before_msec > now_msec() else 0
	_has_pending_slide = true
	_slide_target = target
	_slide_not_before_msec = maxi(not_before_msec, keep_wait)
	if not _traveling:
		_run_pending()


## Phồng lên rồi biến mất tại thời điểm `at_msec` (đồng bộ cả bộ 3). Đang lăn thì nổ sau khi tới khay.
func pop_at(at_msec: int) -> void:
	_pop_at_msec = at_msec
	_has_pending_slide = false
	if not _traveling:
		_run_pending()


## Lắc ngang khi khối bị chặn (chỉ khi đang đứng yên).
func play_shake() -> void:
	if not is_idle():
		return
	var base := position
	var tw := _restart_tween()
	for dx in [0.08, -0.08, 0.08, 0.0]:
		tw.tween_property(self, "position", base + Vector3(dx, 0, 0), 0.03)


func is_idle() -> bool:
	return not _traveling and not _has_pending_slide and _pop_at_msec < 0 \
		and (_tween == null or not _tween.is_running())


func _on_travel_finished() -> void:
	_traveling = false
	_run_pending()


func _run_pending() -> void:
	if _pop_at_msec >= 0:
		var tw := _restart_tween()
		_wait_until(tw, _pop_at_msec)
		tw.tween_property(self, "scale", Vector3.ONE * 1.2, MATCH_TIME * 0.35)
		tw.tween_property(self, "scale", Vector3.ZERO, MATCH_TIME * 0.65).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
		return
	if _has_pending_slide:
		_has_pending_slide = false
		var tw := _restart_tween()
		_wait_until(tw, _slide_not_before_msec)
		tw.tween_property(self, "position", _slide_target, SHIFT_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _wait_until(tw: Tween, at_msec: int) -> void:
	var wait := (at_msec - now_msec()) / 1000.0
	if wait > 0.0:
		tw.tween_interval(wait)


func _restart_tween() -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	return _tween
