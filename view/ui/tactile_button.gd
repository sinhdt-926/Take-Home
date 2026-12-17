class_name TactileButton
extends Button
## Nút bấm 2.5D có độ nảy xúc giác: kết hợp StyleBoxFlat lún thật vào phần đế
## và hiệu ứng nhún nhẹ (squash & bounce) khi nhấn/thả mà không làm xô lệch bố cục.

const PRESS_TIME := 0.06
const RELEASE_TIME := 0.16
const PRESS_SCALE := Vector2(1.03, 0.95)

var _tween: Tween


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_update_pivot)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	_update_pivot.call_deferred()


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _on_button_down() -> void:
	if disabled:
		return
	_update_pivot()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", PRESS_SCALE, PRESS_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_button_up() -> void:
	_update_pivot()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, RELEASE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
