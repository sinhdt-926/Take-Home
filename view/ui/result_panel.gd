class_name ResultPanel
extends Control
## Bảng Thắng (Next, Retry, Menu + sao, confetti) / Thua (Retry, Menu).

signal next_pressed
signal retry_pressed
signal menu_pressed

@export var pop_time := 0.28  ## thời gian thẻ bật ra
@export_group("Confetti")
@export var confetti_colors: Array[Color] = [
	Color("#FF5D73"),
	Color("#FFD34E"),
	Color("#79D837"),
	Color("#70BDF7"),
	Color("#B77CFF"),
	Color("#FF9A4D"),
]
@export var confetti_count := 24
@export var confetti_duration := Vector2(1.1, 1.9)  ## giây, ngẫu nhiên trong khoảng
@export var confetti_spread := 240.0  ## px, độ toả ngang khi rơi
@export_group("")

@onready var _confetti_layer: Control = %ConfettiLayer
@onready var _card: Control = %Card
@onready var _header_ribbon: PanelContainer = %HeaderRibbon
@onready var _title: Label = %TitleLabel
@onready var _win_decor: Control = %WinDecor
@onready var _lose_decor: Control = %LoseDecor
@onready var _star_1: Control = %Star1
@onready var _star_2: Control = %Star2
@onready var _star_3: Control = %Star3
@onready var _happy_jelly: Control = %HappyJelly
@onready var _sad_jelly: Control = %SadJelly
@onready var _message: Label = %MessageLabel
@onready var _next_button: Button = %NextButton
@onready var _win_secondary_row: Control = %WinSecondaryRow
@onready var _retry_small_button: Button = %RetrySmallButton
@onready var _win_menu_button: Button = %WinMenuButton
@onready var _retry_primary_button: Button = %RetryPrimaryButton
@onready var _lose_menu_button: Button = %LoseMenuButton

var _tween: Tween
var _decor_tween: Tween

func _ready() -> void:
	_next_button.pressed.connect(next_pressed.emit)
	_retry_small_button.pressed.connect(retry_pressed.emit)
	_retry_primary_button.pressed.connect(retry_pressed.emit)
	_win_menu_button.pressed.connect(menu_pressed.emit)
	_lose_menu_button.pressed.connect(menu_pressed.emit)

func show_result(won: bool, is_last_level: bool) -> void:
	_clear_confetti()
	_header_ribbon.theme_type_variation = &"RibbonWin" if won else &"RibbonLose"
	_title.text = "LEVEL CLEAR!" if won else "LEVEL FAILED"
	if won:
		_message.text = "You beat every level!" if is_last_level else "All candies cleared!"
	else:
		_message.text = "The tray is full! Match 3 of a kind sooner."

	_win_decor.visible = won
	_lose_decor.visible = not won
	_next_button.visible = won
	_win_secondary_row.visible = won
	_retry_primary_button.visible = not won
	_lose_menu_button.visible = not won
	_next_button.text = "PLAY AGAIN" if is_last_level else "NEXT LEVEL"

	show()
	_play_entrance.call_deferred(won)

func close() -> void:
	if _tween != null:
		_tween.kill()
	if _decor_tween != null:
		_decor_tween.kill()
	_clear_confetti()
	hide()

func _play_entrance(won: bool) -> void:
	if _tween != null:
		_tween.kill()
	if _decor_tween != null:
		_decor_tween.kill()

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * 0.8
	_card.rotation = 0.0
	modulate.a = 0.0

	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, pop_time * 0.6)
	_tween.tween_property(_card, "scale", Vector2.ONE, pop_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if won:
		_animate_win_decor()
		_spawn_confetti()
	else:
		_animate_lose_decor()

func _animate_win_decor() -> void:
	var stars: Array[Control] = [_star_1, _star_2, _star_3]
	var tilts: Array[float] = [-0.14, 0.0, 0.14]
	for i in stars.size():
		var s := stars[i]
		s.pivot_offset = s.size * 0.5
		s.scale = Vector2.ZERO
		s.rotation = tilts[i] - 0.35
		var t := create_tween()
		t.tween_interval(0.1 + i * 0.11)
		t.set_parallel(true)
		t.tween_property(s, "scale", Vector2.ONE, 0.32) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(s, "rotation", tilts[i], 0.32) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_happy_jelly.pivot_offset = _happy_jelly.size * 0.5
	_happy_jelly.scale = Vector2.ONE
	_decor_tween = create_tween().set_loops()
	_decor_tween.tween_property(_happy_jelly, "scale", Vector2(1.08, 0.92), 0.38) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_decor_tween.tween_property(_happy_jelly, "scale", Vector2(0.95, 1.07), 0.38) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _animate_lose_decor() -> void:
	var shake := create_tween()
	shake.tween_interval(pop_time * 0.5)
	shake.tween_property(_card, "rotation", 0.035, 0.06)
	shake.tween_property(_card, "rotation", -0.035, 0.08)
	shake.tween_property(_card, "rotation", 0.02, 0.07)
	shake.tween_property(_card, "rotation", 0.0, 0.07)

	_sad_jelly.pivot_offset = _sad_jelly.size * 0.5
	_sad_jelly.rotation = 0.0
	_decor_tween = create_tween().set_loops()
	_decor_tween.tween_property(_sad_jelly, "rotation", -0.09, 0.65) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_decor_tween.tween_property(_sad_jelly, "rotation", 0.09, 0.65) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _spawn_confetti() -> void:
	var vp := get_viewport_rect().size
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in confetti_count:
		var piece := ColorRect.new()
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.size = Vector2(rng.randf_range(12.0, 20.0), rng.randf_range(8.0, 14.0))
		piece.pivot_offset = piece.size * 0.5
		piece.color = confetti_colors[i % confetti_colors.size()]
		var start_x := vp.x * 0.5 + rng.randf_range(-160.0, 160.0)
		var start_y := rng.randf_range(-30.0, 80.0)
		piece.position = Vector2(start_x, start_y)
		_confetti_layer.add_child(piece)

		var end_pos := Vector2(
			start_x + rng.randf_range(-confetti_spread, confetti_spread),
			vp.y * rng.randf_range(0.55, 0.95)
		)
		var duration := rng.randf_range(confetti_duration.x, confetti_duration.y)
		var delay := rng.randf_range(0.0, 0.35)
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(piece, "position", end_pos, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(piece, "rotation", rng.randf_range(-7.0, 7.0), duration)
		tw.tween_property(piece, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
		tw.chain().tween_callback(piece.queue_free)

func _clear_confetti() -> void:
	if _confetti_layer == null:
		return
	for child in _confetti_layer.get_children():
		child.queue_free()
