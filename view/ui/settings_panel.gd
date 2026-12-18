class_name SettingsPanel
extends Control
## Bảng Cài đặt: bật/tắt Sound, Music bằng switch ON/OFF; nút X đóng; Resume, Quit khi đang chơi.

signal quit_pressed
signal sound_toggled(enabled: bool)
signal music_toggled(enabled: bool)

const ICON_SOUND_ON := preload("res://assets/ui_icons/icon_sound_on.svg")
const ICON_SOUND_OFF := preload("res://assets/ui_icons/icon_sound_off.svg")
const ICON_MUSIC_ON := preload("res://assets/ui_icons/icon_music_on.svg")
const ICON_MUSIC_OFF := preload("res://assets/ui_icons/icon_music_off.svg")

@export var pop_time := 0.24  ## thời gian bảng bật ra

var sound_enabled: bool = true
var music_enabled: bool = true

@onready var _card: Control = %Card
@onready var _close_button: Button = %CloseButton
@onready var _sound_icon: TextureRect = %SoundIcon
@onready var _sound_toggle: SwitchToggle = %SoundToggle
@onready var _music_icon: TextureRect = %MusicIcon
@onready var _music_toggle: SwitchToggle = %MusicToggle
@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton

var _tween: Tween

func _ready() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		sound_enabled = audio.sound_enabled
		music_enabled = audio.music_enabled
	_close_button.pressed.connect(_on_close_pressed)
	_sound_toggle.toggled.connect(_on_sound_toggled)
	_music_toggle.toggled.connect(_on_music_toggled)
	_resume_button.pressed.connect(_on_close_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_refresh_toggles()

func open(from_menu: bool = false) -> void:
	_resume_button.visible = not from_menu
	_quit_button.visible = not from_menu
	_refresh_toggles()
	show()
	_play_pop.call_deferred()

func close() -> void:
	hide()

func _on_sound_toggled(enabled: bool) -> void:
	sound_enabled = enabled
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.set_sound_enabled(enabled)
	_refresh_icons()
	sound_toggled.emit(sound_enabled)

func _on_music_toggled(enabled: bool) -> void:
	music_enabled = enabled
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.set_music_enabled(enabled)
	_refresh_icons()
	music_toggled.emit(music_enabled)

func _on_close_pressed() -> void:
	close()

func _on_quit_pressed() -> void:
	close()
	quit_pressed.emit()

func _refresh_toggles() -> void:
	_sound_toggle.set_state_immediate(sound_enabled)
	_music_toggle.set_state_immediate(music_enabled)
	_refresh_icons()

func _refresh_icons() -> void:
	_sound_icon.texture = ICON_SOUND_ON if sound_enabled else ICON_SOUND_OFF
	_music_icon.texture = ICON_MUSIC_ON if music_enabled else ICON_MUSIC_OFF

func _play_pop() -> void:
	if _tween != null:
		_tween.kill()
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * 0.84
	modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, pop_time * 0.6)
	_tween.tween_property(_card, "scale", Vector2.ONE, pop_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
