class_name JellyFace
extends Node3D
## Mặt viên thạch: biểu cảm thức/ngủ, chớp mắt, liếc nhìn.

enum Expr { IDLE, SLEEP }

const TEX_DIR := "res://assets/jelly/"
const PARTS := {
	Expr.IDLE: ["eye_idle", "mouth_idle"],
	Expr.SLEEP: ["eye_sleep", "mouth_sleep"],
}
## Má vẽ ở FACE_PRIORITY - 1 để nằm dưới mắt và miệng.
const FACE_PRIORITY := 1

@export var look_distance := 0.036  ## mắt/miệng dịch theo hướng nhìn bao xa
@export var pop_amount := 0.25  ## các mảnh phồng thêm khi đổi biểu cảm
@export var pop_decay := 14.0
@export var blink_interval := Vector2(2.2, 5.6)  ## khoảng nghỉ giữa hai lần chớp (giây)
@export var blink_time := 0.12
@export var glance_interval := Vector2(2.8, 6.2)  ## khoảng nghỉ giữa hai lần liếc mắt lúc đứng yên
@export var glance_duration := Vector2(0.75, 1.35)
@export var glance_reach := Vector2(0.55, 0.85)  ## liếc xa bao nhiêu (tỉ lệ của look_distance)
@export var look_smoothing := 10.0  ## mắt bám theo hướng nhìn nhanh cỡ nào
@export_range(0.0, 1.0, 0.01) var blink_squash := 0.12  ## mắt dẹt còn bao nhiêu khi chớp

@export_group("Màu")
@export var cheek_color := Color("#ff6b4a")  ## má trộn giữa màu khối và màu này
@export_range(0.0, 1.0, 0.01) var cheek_mix := 0.58
@export_range(0.0, 1.0, 0.01) var cheek_alpha := 0.68
@export_range(0.0, 1.0, 0.01) var snot_whiten := 0.68  ## bong bóng mũi: màu khối pha trắng

## Hướng nhìn trên mặt (x: phải, y: lên màn hình), độ dài 0..1.
var look := Vector2.ZERO
## Nhịp thở 0..1 (BlockView cập nhật) — bong bóng mũi phập phồng theo.
var breath := 0.0

var _expr: Expr = Expr.IDLE
var _shown: int = -1
var _pop := 0.0
var _blink_left := 0.0
var _next_blink := 0.0
var _glance_target := Vector2.ZERO
var _glance_left := 0.0
var _next_glance := 0.0
var _look := Vector2.ZERO

var _eye_mat: StandardMaterial3D
var _mouth_mat: StandardMaterial3D
var _cheek_mat: StandardMaterial3D
var _snot_mat: StandardMaterial3D

static var _textures: Dictionary = {}

@onready var _eye_l: Node3D = $EyeL
@onready var _eye_r: Node3D = $EyeR
@onready var _mouth: Node3D = $Mouth
@onready var _cheeks: Node3D = $Cheeks
@onready var _snot: Node3D = $Snot
@onready var _rest := {
	_eye_l: [_eye_l.position, _eye_l.scale],
	_eye_r: [_eye_r.position, _eye_r.scale],
	_mouth: [_mouth.position, _mouth.scale],
	_cheeks: [_cheeks.position, _cheeks.scale],
	_snot: [_snot.position, _snot.scale],
}

func _ready() -> void:
	_eye_mat = _make_material(null, FACE_PRIORITY)
	_mouth_mat = _make_material(null, FACE_PRIORITY)
	_cheek_mat = _make_material(_tex("cheek"), FACE_PRIORITY - 1)
	_snot_mat = _make_material(_tex("snot"), FACE_PRIORITY)
	(_eye_l as GeometryInstance3D).material_override = _eye_mat
	(_eye_r as GeometryInstance3D).material_override = _eye_mat
	(_mouth as GeometryInstance3D).material_override = _mouth_mat
	for cheek in _cheeks.get_children():
		(cheek as GeometryInstance3D).material_override = _cheek_mat
	(_snot as GeometryInstance3D).material_override = _snot_mat
	_next_blink = randf_range(blink_interval.x, blink_interval.y)
	_next_glance = randf_range(glance_interval.x, glance_interval.y)
	_show(_expr)
	_pop = 0.0
	_apply()

## Tô má và bong bóng mũi theo màu khối.
func set_tint(base: Color) -> void:
	var cheek := base.lerp(cheek_color, cheek_mix)
	cheek.a = cheek_alpha
	_cheek_mat.albedo_color = cheek
	_snot_mat.albedo_color = base.lerp(Color.WHITE, snot_whiten)

func set_expr(expr: Expr) -> void:
	_expr = expr

func _process(delta: float) -> void:
	if _expr != _shown:
		_show(_expr)
	_pop *= exp(-pop_decay * delta)

	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink_left = blink_time
		_next_blink = randf_range(blink_interval.x, blink_interval.y)
	_blink_left -= delta

	if _expr == Expr.IDLE and look.length_squared() < 0.01:
		if _glance_left > 0.0:
			_glance_left -= delta
			if _glance_left <= 0.0:
				_glance_target = Vector2.ZERO
				_next_glance = randf_range(glance_interval.x, glance_interval.y)
		else:
			_next_glance -= delta
			if _next_glance <= 0.0:
				var angle := randf() * TAU
				_glance_target = Vector2(cos(angle), sin(angle) * 0.7) * randf_range(glance_reach.x, glance_reach.y)
				_glance_left = randf_range(glance_duration.x, glance_duration.y)
	else:
		_glance_target = Vector2.ZERO
		_glance_left = 0.0

	var target := Vector2.ZERO
	if _expr == Expr.IDLE:
		target = look if look.length_squared() >= 0.01 else _glance_target
	_look = _look.lerp(target, 1.0 - exp(-look_smoothing * delta))
	_apply()

func _show(expr: Expr) -> void:
	var parts: Array = PARTS[expr]
	_eye_mat.albedo_texture = _tex(parts[0])
	_mouth_mat.albedo_texture = _tex(parts[1])
	_snot.visible = expr == Expr.SLEEP
	_shown = expr
	_pop = 1.0

func _apply() -> void:
	var grow := 1.0 + pop_amount * _pop
	var eye_y := blink_squash if _blink_left > 0.0 and _shown == Expr.IDLE else 1.0
	var offset := Vector3(_look.x, _look.y, 0.0) * look_distance
	_place(_eye_l, offset, Vector2(grow, grow * eye_y))
	_place(_eye_r, offset, Vector2(grow, grow * eye_y))
	_place(_mouth, offset * 0.55, Vector2(grow, grow))
	_place(_cheeks, offset * 0.2, Vector2.ONE)
	var bubble := lerpf(0.6, 1.15, breath)
	_place(_snot, Vector3.ZERO, Vector2(bubble, bubble))

func _place(part: Node3D, offset: Vector3, s: Vector2) -> void:
	var rest: Array = _rest[part]
	var rest_scale: Vector3 = rest[1]
	part.position = rest[0] + offset
	part.scale = Vector3(rest_scale.x * s.x, rest_scale.y * s.y, rest_scale.z)

static func _tex(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(TEX_DIR + name + ".svg")
	return _textures[name]

static func _make_material(texture: Texture2D, priority: int = FACE_PRIORITY) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = texture
	m.render_priority = priority
	return m
