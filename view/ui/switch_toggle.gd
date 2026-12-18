class_name SwitchToggle
extends BaseButton
## Nút gạt ON/OFF dạng pill cố định kích thước (không co giãn làm giật panel).

@export var switch_size := Vector2(138, 60)
@export var track_on_color := Color("#5bd132")
@export var track_on_border := Color("#2f7e14")
@export var track_off_color := Color("#c6a9b6")
@export var track_off_border := Color("#8a5542")
@export var knob_color := Color("#fffdf5")
@export var knob_border := Color("#8a5542")
@export var anim_time := 0.16

var _knob_t: float = 1.0
var _tween: Tween

func _ready() -> void:
	toggle_mode = true
	custom_minimum_size = switch_size
	size_flags_horizontal = Control.SIZE_SHRINK_END
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_knob_t = 1.0 if button_pressed else 0.0
	toggled.connect(_on_toggled)
	pressed.connect(_on_pressed)

func set_state_immediate(on: bool) -> void:
	set_pressed_no_signal(on)
	if _tween != null:
		_tween.kill()
	_knob_t = 1.0 if on else 0.0
	queue_redraw()

func _on_pressed() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_click()

func _on_toggled(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_knob_t, _knob_t, 1.0 if on else 0.0, anim_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_knob_t(v: float) -> void:
	_knob_t = v
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var radius := h * 0.5
	var border_w := 4.0

	var track_col := track_off_color.lerp(track_on_color, _knob_t)
	var border_col := track_off_border.lerp(track_on_border, _knob_t)

	# Viền ngoài
	var outer := StyleBoxFlat.new()
	outer.bg_color = border_col
	outer.set_corner_radius_all(int(radius))
	draw_style_box(outer, Rect2(Vector2.ZERO, size))

	# Lòng track bên trong
	var inner_rect := Rect2(Vector2(border_w, border_w), size - Vector2(border_w * 2.0, border_w * 2.0))
	var inner := StyleBoxFlat.new()
	inner.bg_color = track_col
	inner.set_corner_radius_all(int(radius - border_w))
	draw_style_box(inner, inner_rect)

	# Nhãn ON / OFF
	var font := get_theme_default_font()
	var font_size := 22
	var label_text := "ON" if button_pressed else "OFF"
	var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var text_x := 20.0 if button_pressed else (w - text_size.x - 18.0)
	var text_y := (h + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(text_x, text_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

	# Nút tròn trượt (knob)
	var pad := 7.0
	var knob_r := (h - pad * 2.0) * 0.5
	var min_cx := pad + knob_r
	var max_cx := w - pad - knob_r
	var cx := lerpf(min_cx, max_cx, _knob_t)
	var cy := h * 0.5
	draw_circle(Vector2(cx, cy + 2.0), knob_r, Color(0.25, 0.1, 0.15, 0.22))
	draw_circle(Vector2(cx, cy), knob_r, knob_border)
	draw_circle(Vector2(cx, cy), knob_r - 3.0, knob_color)
