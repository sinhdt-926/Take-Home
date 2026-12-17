class_name SettingsPanel
extends Control
## Bảng Cài đặt (scenes/ui/settings_panel.tscn):
## Toggle Sound (SFX) và Music (BGM) sẵn sàng nối audio, cùng 2 nút Resume và Quit.

signal resume_pressed
signal quit_pressed
signal sound_toggled(enabled: bool)
signal music_toggled(enabled: bool)

const POP_TIME := 0.24
const ICON_SOUND_ON := preload("res://assets/ui_icons/icon_sound_on.svg")
const ICON_SOUND_OFF := preload("res://assets/ui_icons/icon_sound_off.svg")
const ICON_MUSIC_ON := preload("res://assets/ui_icons/icon_music_on.svg")
const ICON_MUSIC_OFF := preload("res://assets/ui_icons/icon_music_off.svg")

var sound_enabled: bool = true
var music_enabled: bool = true

@onready var _card: Control = %Card
@onready var _sound_icon: TextureRect = %SoundIcon
@onready var _sound_button: Button = %SoundToggle
@onready var _music_icon: TextureRect = %MusicIcon
@onready var _music_button: Button = %MusicToggle
@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton

var _tween: Tween


func _ready() -> void:
	_sound_button.pressed.connect(_on_sound_pressed)
	_music_button.pressed.connect(_on_music_pressed)
	_resume_button.pressed.connect(_on_resume_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_refresh_toggles()


func open() -> void:
	_refresh_toggles()
	show()
	_play_pop.call_deferred()


func close() -> void:
	hide()


func _on_sound_pressed() -> void:
	sound_enabled = not sound_enabled
	_refresh_toggles()
	sound_toggled.emit(sound_enabled)


func _on_music_pressed() -> void:
	music_enabled = not music_enabled
	_refresh_toggles()
	music_toggled.emit(music_enabled)


func _on_resume_pressed() -> void:
	close()
	resume_pressed.emit()


func _on_quit_pressed() -> void:
	close()
	quit_pressed.emit()


func _refresh_toggles() -> void:
	_sound_icon.texture = ICON_SOUND_ON if sound_enabled else ICON_SOUND_OFF
	_sound_button.text = "ON" if sound_enabled else "OFF"
	_sound_button.theme_type_variation = &"GreenButton" if sound_enabled else &"MutedButton"

	_music_icon.texture = ICON_MUSIC_ON if music_enabled else ICON_MUSIC_OFF
	_music_button.text = "ON" if music_enabled else "OFF"
	_music_button.theme_type_variation = &"GreenButton" if music_enabled else &"MutedButton"


func _play_pop() -> void:
	if _tween != null:
		_tween.kill()
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * 0.84
	modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, POP_TIME * 0.6)
	_tween.tween_property(_card, "scale", Vector2.ONE, POP_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
