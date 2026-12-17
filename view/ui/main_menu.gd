class_name MainMenu
extends Control
## Màn hình Main Menu (scenes/ui/main_menu.tscn) phong cách hybrid-casual:
## Logo JELLY MATCH + biểu tượng thạch & sao trang trí + chọn nhanh Level 1-4 + nút PLAY to ở vùng ngón cái.

signal play_pressed(level_index: int)

const TACTILE_SCRIPT := preload("res://view/ui/tactile_button.gd")

var _selected_level: int = 0
var _level_buttons: Array[Button] = []
var _idle_tween: Tween

@onready var _mascot: Control = %MascotIcon
@onready var _level_row: HBoxContainer = %LevelRow
@onready var _play_button: Button = %PlayButton


func _ready() -> void:
	_play_button.pressed.connect(func() -> void: play_pressed.emit(_selected_level))


func open(selected_level: int, level_count: int) -> void:
	_selected_level = clampi(selected_level, 0, maxi(level_count - 1, 0))
	_rebuild_level_buttons(level_count)
	_refresh_selection()
	show()
	_start_idle_anim.call_deferred()


func close() -> void:
	if _idle_tween != null:
		_idle_tween.kill()
		_idle_tween = null
	hide()


func _rebuild_level_buttons(level_count: int) -> void:
	for child in _level_row.get_children():
		child.queue_free()
	_level_buttons.clear()
	for i in level_count:
		var btn := Button.new()
		btn.set_script(TACTILE_SCRIPT)
		btn.custom_minimum_size = Vector2(96, 84)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "%d" % (i + 1)
		var idx := i
		btn.pressed.connect(func() -> void: _select_level(idx))
		_level_row.add_child(btn)
		_level_buttons.append(btn)


func _select_level(index: int) -> void:
	_selected_level = index
	_refresh_selection()


func _refresh_selection() -> void:
	for i in _level_buttons.size():
		_level_buttons[i].theme_type_variation = &"GoldButton" if i == _selected_level else &""


func _start_idle_anim() -> void:
	if _idle_tween != null:
		_idle_tween.kill()
	_mascot.pivot_offset = _mascot.size * 0.5
	_mascot.scale = Vector2.ONE
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(_mascot, "scale", Vector2(1.06, 0.94), 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(_mascot, "scale", Vector2(0.96, 1.05), 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
