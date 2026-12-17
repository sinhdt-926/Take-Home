class_name Hud
extends Control
## Floating Top HUD (scenes/ui/hud.tscn) chuẩn hybrid-casual:
## Trái = nút icon Settings, Giữa = pill LEVEL X, Phải = nút icon Restart.

signal settings_pressed
signal restart_pressed

@onready var _level_label: Label = %LevelLabel
@onready var _settings_button: Button = %SettingsButton
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	_settings_button.pressed.connect(settings_pressed.emit)
	_restart_button.pressed.connect(restart_pressed.emit)


func set_level(level_number: int) -> void:
	_level_label.text = "LEVEL %d" % level_number


func set_title(text: String) -> void:
	_level_label.text = text
