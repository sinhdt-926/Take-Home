class_name BlockView
extends Node3D
## Hiển thị một viên thạch (scenes/jelly_block.tscn); chỉ nhận lệnh từ GameView, không chứa luật chơi.
## Body đặt gốc ở đáy nên mọi biến dạng nhún/nghiêng đều bám sát sàn.

enum Mode { BOARD, TRAVEL, TRAY, POP }

## Chiều cao khối: phải khớp size của RoundedBoxMesh trong jelly_block.tscn (GameView dùng để đặt khối lên sàn).
const HEIGHT := 0.88
const ESTIMATE_DT := 1.0 / 120.0  # bước mô phỏng khi ước lượng thời gian trượt (kỹ thuật)
const POP_BURST_SPLIT := 0.28  # trong pha bung: phần đầu phồng to, phần sau co lại biến mất

@export_group("Trượt")
@export var max_speed := 15.5  ## ô/giây
@export var corner_speed := 7.5
@export var acceleration := 88.0
@export var deceleration := 92.0
@export var min_speed := 2.8

@export_group("Khay")
@export var tray_stiffness := 380.0
@export var tray_damping := 34.0
## Khối tới sớm khi ô đích còn bận (bộ 3 cũ chưa nổ xong) thì chờ thêm ít nhất chừng này (ms).
@export var tray_enter_wait_msec := 150

@export_group("Nổ bộ 3")
@export_range(0.05, 1.5, 0.01) var match_time := 0.30  ## tổng thời gian: nhấc lên, tụ vào tâm, bung nổ
## Sau match_time * tỉ lệ này bộ 3 đã nhấc khỏi khay -> nhường ô cho khối tiếp theo.
@export_range(0.0, 1.0, 0.01) var pop_clear_ratio := 0.28
@export var pop_lift := 1.35  ## độ cao nhấc lên khỏi mặt khay
@export_range(0.05, 0.95, 0.01) var pop_gather := 0.55  ## tỉ lệ thời gian bay lên & tụ lại trước khi bung
@export var pop_gather_scale := 1.15  ## phồng lên khi đang tụ
@export var pop_burst_scale := 1.34  ## phồng to nhất ngay trước khi biến mất

@export_group("Rung khi bị chặn")
@export var shake_time := 0.28
@export var shake_amplitude := 0.08
@export var shake_frequency := 60.0

@export_group("Nhún")
@export_range(0.0, 2.0, 0.05) var wobble := 1.0
@export var stretch_amount := 0.16
@export var skid_kick := 0.32
@export var lean_kick := 0.65
@export var twist_kick := 0.75
@export var start_squash := 3.2
@export var land_squash := 3.4
@export var corner_squash := 0.6  ## nén thêm khi ôm cua (nhân với tốc độ)
@export var wake_squash := 3.0
@export var land_bounce := 1.35  ## nảy lại khi rơi xuống sau cú bật thức dậy

@export_group("Lò xo")
@export var squash_stiffness := 250.0
@export var squash_damping := 8.5
@export_range(0.0, 1.0, 0.01) var squash_limit := 0.35
@export var lean_stiffness := 170.0  ## dùng chung cho nghiêng và xoắn
@export var lean_damping := 11.0
@export var skid_stiffness := 120.0
@export var skid_damping := 13.0

@export_group("Sống động")
@export var idle_jiggle := 0.032  ## nhún thở dẻo khi đứng yên
@export var idle_period := 2.4
@export var sleep_sink := 0.04  ## khối ngủ xẹp thấp xuống nhẹ
@export var breath_depth := 0.04  ## khối ngủ thở êm
@export var breath_period := 2.2
@export var wake_hop := 2.6  ## bật vui lên khi được đánh thức
@export var gravity := 30.0
@export var zzz_period := 2.4
@export var sleep_fade_speed := 3.0  ## tốc độ chuyển giữa thức/ngủ (1/giây)

var block_id: int = -1

var _mode: Mode = Mode.BOARD
var _open := true
var _open_material: Material
var _closed_material: Material

var _path: PackedVector3Array = []
var _seg := 0
var _s := 0.0
var _v := 0.0
var _dir := Vector3.BACK
var _arrive_msec := 0
var _enter_after_msec := 0

var _tray_target := Vector3.ZERO
var _tray_vel := Vector3.ZERO
var _slides: Array[Dictionary] = []  # hàng đợi {"target": Vector3, "not_before": int} theo thứ tự thời gian
var _pop_at_msec := -1
var _pop_t := 0.0
var _pop_start_pos := Vector3.ZERO
var _pop_gather_target := Vector3.INF
var _shake_t := 0.0

var _squash := 0.0
var _squash_vel := 0.0
var _lean := Vector3.ZERO
var _lean_vel := Vector3.ZERO
var _twist := 0.0
var _twist_vel := 0.0
var _skid := Vector3.ZERO
var _skid_vel := Vector3.ZERO
var _hop_y := 0.0
var _hop_vel := 0.0

var _time := 0.0
var _phase := randf() * TAU
var _sleep_w := 0.0

@onready var body: Node3D = $Body
@onready var mesh: MeshInstance3D = $Body/Mesh
@onready var face: JellyFace = $Body/Face
@onready var zzz: Node3D = $Zzz
@onready var _body_rest: Vector3 = body.position

static func now_msec() -> int:
	return Time.get_ticks_msec()

func setup(id: int, open_material: Material, closed_material: Material, tint: Color) -> void:
	block_id = id
	_open_material = open_material
	_closed_material = closed_material
	face.set_tint(tint)
	set_open(true)

func set_open(open: bool) -> void:
	var waking := open and not _open and _mode == Mode.BOARD
	_open = open
	mesh.material_override = _open_material if open else _closed_material
	face.set_expr(JellyFace.Expr.IDLE if open else JellyFace.Expr.SLEEP)
	if waking:
		_wake()

func _wake() -> void:
	_hop_vel = wake_hop * wobble
	_squash_vel -= wake_squash * wobble

func travel(steps: Array[Vector3], enter_after_msec: int = 0) -> void:
	set_open(true)
	_path = _corners(position, steps)
	_enter_after_msec = enter_after_msec
	if _path.size() < 2:
		_arrive()
		return
	_mode = Mode.TRAVEL
	_seg = 0
	_s = 0.0
	_v = 0.0
	_dir = (_path[1] - _path[0]).normalized()
	var now := now_msec()
	_arrive_msec = now + int(_estimate_duration() * 1000.0)
	if _enter_after_msec > now:
		_arrive_msec = maxi(_arrive_msec, _enter_after_msec + tray_enter_wait_msec)
	_squash_vel -= start_squash * wobble

## Thời điểm (sau lúc bắt đầu nổ) ô khay được trả lại cho khối tiếp theo.
func pop_clear_msec() -> int:
	return int(match_time * pop_clear_ratio * 1000.0)

func arrival_msec() -> int:
	return _arrive_msec if _mode == Mode.TRAVEL else now_msec()

func slide_to(target: Vector3, not_before_msec: int = 0) -> void:
	if _pop_at_msec >= 0:
		return
	var now := now_msec()
	if not_before_msec > now:
		# Trượt trễ (ví dụ dồn chỗ sau khi bộ 3 nổ): giữ các bước trượt sớm hơn (như lùi nhường chỗ),
		# chỉ thay thế các bước cùng hoặc muộn hơn mốc mới.
		while not _slides.is_empty() and int(_slides[_slides.size() - 1]["not_before"]) >= not_before_msec:
			_slides.pop_back()
		_slides.append({"target": target, "not_before": not_before_msec})
	else:
		# Trượt ngay (nhường chỗ): nếu đang chờ một lần nổ trước đó chưa xong thì cập nhật đích
		# của bước chờ đó để không trượt đè lên khối đang nổ; ngược lại trượt ngay lập tức.
		if not _slides.is_empty() and int(_slides[_slides.size() - 1]["not_before"]) > now:
			_slides[_slides.size() - 1]["target"] = target
		else:
			_slides.clear()
			_slides.append({"target": target, "not_before": 0})

func pop_at(at_msec: int, gather_target: Vector3 = Vector3.INF) -> void:
	_pop_at_msec = at_msec
	_pop_gather_target = gather_target
	while not _slides.is_empty() and int(_slides[_slides.size() - 1]["not_before"]) >= at_msec:
		_slides.pop_back()

func play_shake() -> void:
	if not is_idle():
		return
	_shake_t = shake_time

func is_idle() -> bool:
	if _mode == Mode.TRAVEL or _mode == Mode.POP or not _slides.is_empty() or _pop_at_msec >= 0:
		return false
	if _shake_t > 0.0 or _hop_y > 0.0 or _hop_vel != 0.0:
		return false
	if _mode == Mode.TRAY:
		return _tray_vel.length() < 0.05 and position.distance_to(_tray_target) < 0.01
	return true

func _process(delta: float) -> void:
	match _mode:
		Mode.TRAVEL:
			_step_travel(delta)
		Mode.TRAY:
			_step_tray(delta)
		Mode.POP:
			_step_pop(delta)
	_step_springs(delta)
	_apply_body()

func _step_pop(delta: float) -> void:
	_pop_t += delta
	if _pop_t >= match_time:
		queue_free()
		return
	var u := clampf(_pop_t / match_time, 0.0, 1.0)
	var g := clampf(u / pop_gather, 0.0, 1.0)
	# Nhấc vọt lên nhanh (ease-out bậc 3) để hở hẳn ô khay bên dưới, đồng thời kéo tụ ngang về tâm bộ 3.
	var lift_e := 1.0 - pow(1.0 - g, 3.0)
	var gather_e := g * g * (3.0 - 2.0 * g)
	var peak_y := _pop_gather_target.y + pop_lift
	position = Vector3(
		lerpf(_pop_start_pos.x, _pop_gather_target.x, gather_e),
		lerpf(_pop_start_pos.y, peak_y, lift_e),
		lerpf(_pop_start_pos.z, _pop_gather_target.z, gather_e)
	)

func _step_travel(delta: float) -> void:
	var a := _path[_seg]
	var b := _path[_seg + 1]
	var length := a.distance_to(b)
	var last := _seg == _path.size() - 2
	_dir = (b - a).normalized()

	# Nếu ô khay đích đang bận chờ bộ 3 cũ nổ xong, khối mới dừng gọn trên làn (cách khay 1 ô)
	# rồi lọt ngay vào ô khi khối cũ biến mất để không bao giờ cắm chồng lên nhau.
	if last and _enter_after_msec > now_msec():
		var hold_s := maxf(0.0, length - 1.0)
		if _s >= hold_s:
			_s = hold_s
			_v = 0.0
			position = a + _dir * _s
			face.look = Vector2(_dir.x, -_dir.z)
			return
		_v = _next_speed(_v, hold_s - _s, true, delta)
		_s = minf(_s + _v * delta, hold_s)
		position = a + _dir * _s
		face.look = Vector2(_dir.x, -_dir.z)
		return

	_v = _next_speed(_v, length - _s, last, delta)
	_s += _v * delta
	if _s >= length:
		if last:
			position = b
			_arrive()
			return
		var out := (_path[_seg + 2] - b).normalized()
		_kick_corner(_dir, out)
		_s -= length
		_seg += 1
		_dir = out
		a = _path[_seg]
	position = a + _dir * _s
	face.look = Vector2(_dir.x, -_dir.z)

func _step_tray(delta: float) -> void:
	var now := now_msec()
	while not _slides.is_empty() and now >= int(_slides[0]["not_before"]):
		_tray_target = _slides.pop_front()["target"]
	if _pop_at_msec >= 0 and now >= _pop_at_msec:
		_mode = Mode.POP
		_pop_t = 0.0
		_pop_start_pos = position
		if _pop_gather_target == Vector3.INF:
			_pop_gather_target = position
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.look = Vector2.ZERO
		return
	_tray_vel += (tray_stiffness * (_tray_target - position) - tray_damping * _tray_vel) * delta
	position += _tray_vel * delta
	if _tray_vel.length() > 0.6:
		_dir = _tray_vel.normalized()
		face.look = Vector2(_dir.x, -_dir.z)
	else:
		face.look = Vector2.ZERO

func _arrive() -> void:
	_mode = Mode.TRAY
	_tray_target = position
	_tray_vel = Vector3.ZERO
	_v = 0.0
	_squash_vel += land_squash * wobble
	face.look = Vector2.ZERO

func _kick_corner(dir_in: Vector3, dir_out: Vector3) -> void:
	var k := wobble * _v
	var turn := signf(dir_in.cross(dir_out).y)
	_skid_vel += dir_in * skid_kick * k
	_lean_vel += dir_in * lean_kick * k
	_twist_vel += turn * twist_kick * k
	_squash_vel += corner_squash * k

func _next_speed(v: float, remaining: float, last: bool, delta: float) -> float:
	var v_end := 0.0 if last else corner_speed
	var v_allow := sqrt(v_end * v_end + 2.0 * deceleration * maxf(0.0, remaining))
	return maxf(min_speed, minf(minf(v + acceleration * delta, max_speed), v_allow))

func _estimate_duration() -> float:
	var t := 0.0
	var v := 0.0
	var seg := 0
	var s := 0.0
	while seg < _path.size() - 1 and t < 30.0:
		var length := _path[seg].distance_to(_path[seg + 1])
		var last := seg == _path.size() - 2
		v = _next_speed(v, length - s, last, ESTIMATE_DT)
		s += v * ESTIMATE_DT
		t += ESTIMATE_DT
		if s >= length:
			if last:
				break
			s -= length
			seg += 1
	return t

static func _corners(start: Vector3, steps: Array[Vector3]) -> PackedVector3Array:
	var pts: PackedVector3Array = [start]
	for p in steps:
		if not p.is_equal_approx(pts[pts.size() - 1]):
			pts.append(p)
	if pts.size() <= 2:
		return pts
	var out: PackedVector3Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var d_in := (pts[i] - pts[i - 1]).normalized()
		var d_out := (pts[i + 1] - pts[i]).normalized()
		if not d_in.is_equal_approx(d_out):
			out.append(pts[i])
	out.append(pts[pts.size() - 1])
	return out

func _step_springs(delta: float) -> void:
	_squash_vel += (-squash_stiffness * _squash - squash_damping * _squash_vel) * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_limit, squash_limit)
	_lean_vel += (-lean_stiffness * _lean - lean_damping * _lean_vel) * delta
	_lean += _lean_vel * delta
	_twist_vel += (-lean_stiffness * _twist - lean_damping * _twist_vel) * delta
	_twist += _twist_vel * delta
	_skid_vel += (-skid_stiffness * _skid - skid_damping * _skid_vel) * delta
	_skid += _skid_vel * delta
	_shake_t = maxf(0.0, _shake_t - delta)
	if _hop_y > 0.0 or _hop_vel != 0.0:
		_hop_vel -= gravity * delta
		_hop_y += _hop_vel * delta
		if _hop_y <= 0.0 and _hop_vel < 0.0:
			_squash_vel += -_hop_vel * land_bounce
			_hop_y = 0.0
			_hop_vel = 0.0
	_time += delta
	_sleep_w = move_toward(_sleep_w, 0.0 if _open else 1.0, delta * sleep_fade_speed)

func _apply_body() -> void:
	var stretch := 0.0
	if _mode == Mode.TRAVEL:
		stretch = stretch_amount * wobble * minf(1.0, _v / max_speed)
	elif _mode == Mode.TRAY:
		stretch = minf(0.15, _tray_vel.length() * 0.03) * wobble
	var pop_scale := 1.0
	if _mode == Mode.POP:
		var u := clampf(_pop_t / match_time, 0.0, 1.0)
		if u < pop_gather:
			pop_scale = lerpf(1.0, pop_gather_scale, u / pop_gather)
		else:
			var b := (u - pop_gather) / (1.0 - pop_gather)
			if b < POP_BURST_SPLIT:
				pop_scale = lerpf(pop_gather_scale, pop_burst_scale, b / POP_BURST_SPLIT)
			else:
				var shrink := (b - POP_BURST_SPLIT) / (1.0 - POP_BURST_SPLIT)
				pop_scale = lerpf(pop_burst_scale, 0.001, shrink * shrink)
		pop_scale = maxf(pop_scale, 0.001)

	var orient := Basis(Vector3.UP, atan2(_dir.x, _dir.z))
	var along := orient * Basis.from_scale(Vector3(1.0 - stretch * 0.6, 1.0 - stretch * 0.3, 1.0 + stretch)) \
		* orient.inverse()
	var lean := Basis.IDENTITY
	if _lean.length() > 0.0001:
		lean = Basis(Vector3.UP.cross(_lean).normalized(), _lean.length())

	var breath := 0.5 - 0.5 * cos(_time * TAU / breath_period + _phase)
	var ambient := _sleep_w * (sleep_sink + breath_depth * breath)
	if _mode == Mode.BOARD or _mode == Mode.TRAY:
		ambient += (1.0 - _sleep_w) * idle_jiggle * sin(_time * TAU / idle_period + _phase)
	ambient *= wobble

	var wide := 1.0 + _squash + 0.6 * ambient
	var squash := Basis.from_scale(Vector3(wide, 1.0 - _squash - ambient, wide) * pop_scale)
	body.basis = lean * Basis(Vector3.UP, _twist) * along * squash

	var shake_x := 0.0
	if _shake_t > 0.0:
		shake_x = sin(_shake_t * shake_frequency) * shake_amplitude * (_shake_t / shake_time)
	body.position = _body_rest + _skid + Vector3(shake_x, _hop_y, 0.0)

	face.breath = breath
	_apply_zzz()

func _apply_zzz() -> void:
	zzz.visible = _sleep_w > 0.5
	if not zzz.visible:
		return
	var labels := zzz.get_children()
	for i in labels.size():
		var label := labels[i] as Label3D
		var t := fposmod(_time / zzz_period + _phase / TAU + float(i) / labels.size(), 1.0)
		label.position = Vector3(0.08 * t, 0.2 * t, 0.0)
		var a := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.6, 1.0, t)) * (_sleep_w * 2.0 - 1.0)
		label.modulate.a = a
		label.outline_modulate.a = a
