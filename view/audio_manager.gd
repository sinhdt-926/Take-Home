extends Node
## Quản lý nhạc nền và hiệu ứng âm thanh (SFX) toàn cục.

enum MusicTrack { NONE, MENU, GAME }

const MENU_MUSIC_PATH := "res://assets/audio/Main Menu Music.mp3"
const GAME_MUSIC_PATH := "res://assets/audio/Backgound Music.mp3"
const CLICK_SFX_PATH := "res://assets/audio/Click UI.mp3"
const WOOSH_SFX_PATH := "res://assets/audio/woosh.mp3"
const POP_SFX_PATH := "res://assets/audio/bubble-pop.mp3"
const WIN_SFX_PATH := "res://assets/audio/Win.mp3"
const FAIL_SFX_PATH := "res://assets/audio/Fail.mp3"

const SFX_POOL_SIZE := 8

var sound_enabled: bool = true
var music_enabled: bool = true

var _current_track: MusicTrack = MusicTrack.NONE
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var _menu_music: AudioStream
var _game_music: AudioStream
var _click_sfx: AudioStream
var _woosh_sfx: AudioStream
var _pop_sfx: AudioStream
var _win_sfx: AudioStream
var _fail_sfx: AudioStream

func _ready() -> void:
	_menu_music = _load_looping_stream(MENU_MUSIC_PATH)
	_game_music = _load_looping_stream(GAME_MUSIC_PATH)
	_click_sfx = _load_stream(CLICK_SFX_PATH)
	_woosh_sfx = _load_stream(WOOSH_SFX_PATH)
	_pop_sfx = _load_stream(POP_SFX_PATH)
	_win_sfx = _load_stream(WIN_SFX_PATH)
	_fail_sfx = _load_stream(FAIL_SFX_PATH)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		add_child(player)
		_sfx_players.append(player)

func play_menu_music() -> void:
	_switch_music(MusicTrack.MENU)

func play_game_music() -> void:
	_switch_music(MusicTrack.GAME)

func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if not music_enabled:
		if _music_player != null and _music_player.playing:
			_music_player.stop()
	else:
		_play_current_track()

func set_sound_enabled(enabled: bool) -> void:
	sound_enabled = enabled

func play_click() -> void:
	_play_sfx(_click_sfx)

func play_woosh() -> void:
	_play_sfx(_woosh_sfx)

func play_bubble_pop() -> void:
	_play_sfx(_pop_sfx)

func play_win() -> void:
	_play_sfx(_win_sfx)

func play_fail() -> void:
	_play_sfx(_fail_sfx)

func _switch_music(track: MusicTrack) -> void:
	if _current_track == track and _music_player != null and (_music_player.playing or not music_enabled):
		return
	_current_track = track
	if music_enabled:
		_play_current_track()

func _play_current_track() -> void:
	if _music_player == null:
		return
	var stream: AudioStream = null
	match _current_track:
		MusicTrack.MENU:
			stream = _menu_music
		MusicTrack.GAME:
			stream = _game_music
	if stream == null:
		_music_player.stop()
		return
	if _music_player.stream != stream:
		_music_player.stream = stream
	if not _music_player.playing:
		_music_player.play()

func _on_music_finished() -> void:
	if music_enabled and _current_track != MusicTrack.NONE:
		_music_player.play()

func _play_sfx(stream: AudioStream) -> void:
	if not sound_enabled or stream == null or _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = stream
	player.play()

func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream

func _load_looping_stream(path: String) -> AudioStream:
	var stream := _load_stream(path)
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	return stream
