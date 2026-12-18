class_name TactileButton
extends Button
## Nút nhún nhẹ khi nhấn/thả (chỉ đổi scale nên không xô lệch bố cục).

@export_group("Nhún khi bấm")
@export var press_time := 0.06
@export var release_time := 0.16
@export var press_scale := Vector2(1.03, 0.95)
@export_group("")

var _tween: Tween

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_update_pivot)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	pressed.connect(_on_pressed)
	_update_pivot.call_deferred()

func _on_pressed() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_click()

func _update_pivot() -> void:
	pivot_offset = size * 0.5

func _on_button_down() -> void:
	if disabled:
		return
	_update_pivot()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", press_scale, press_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_button_up() -> void:
	_update_pivot()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, release_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
