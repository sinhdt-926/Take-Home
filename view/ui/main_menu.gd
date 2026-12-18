class_name MainMenu
extends Control
## Màn hình chính: ảnh nền Main Menu.png, nút PLAY ở giữa phía dưới, nút Settings góc trên phải.

signal play_pressed
signal settings_pressed

@onready var _play_button: Button = %PlayButton
@onready var _settings_button: Button = %SettingsButton

func _ready() -> void:
	_play_button.pressed.connect(play_pressed.emit)
	_settings_button.pressed.connect(settings_pressed.emit)

func open() -> void:
	show()

func close() -> void:
	hide()
