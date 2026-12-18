class_name LevelSelect
extends Control
## Màn hình chọn màn: tự động đọc mọi file .json trong res://levels và có nút quay về Main Menu.

signal level_selected(level_index: int)
signal back_pressed

const TACTILE_SCRIPT := preload("res://view/ui/tactile_button.gd")

@export var level_button_size := Vector2(168, 112)

@onready var _back_button: Button = %BackButton
@onready var _level_grid: GridContainer = %LevelGrid

func _ready() -> void:
	_back_button.pressed.connect(back_pressed.emit)

func open(level_count: int) -> void:
	_rebuild_levels(level_count)
	show()

func close() -> void:
	hide()

func _rebuild_levels(level_count: int) -> void:
	for child in _level_grid.get_children():
		child.queue_free()
	for i in level_count:
		var btn := Button.new()
		btn.set_script(TACTILE_SCRIPT)
		btn.custom_minimum_size = level_button_size
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = &"GoldButton"
		btn.add_theme_font_size_override(&"font_size", 28)
		btn.text = "LEVEL %d" % (i + 1)
		var idx := i
		btn.pressed.connect(func() -> void: level_selected.emit(idx))
		_level_grid.add_child(btn)
