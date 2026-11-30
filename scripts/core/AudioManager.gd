extends Node

## Music, ambience and sound effects. Registered as the 5th autoload, after SettingsManager, so
## the BGM/SFX buses and the player's saved volume already exist when the menu theme starts.
##
## Files are 44.1 kHz OGG Vorbis produced offline (see docs/音频素材与授权.md): BGM normalized to
## -18 LUFS integrated, ambience to -24, one-shots peak-normalized. Loop flags are import settings
## (.import `loop=true`), not runtime code - a BGM that stops after one pass means the import lost
## that flag, and tools/ui_check.gd asserts it.
##
## BGM and ambience both feed the BGM bus: the settings screen has one music slider, and players
## expect the rain layer to go down together with the music.

const BGM_DIR := "res://audio/bgm/"
const SFX_DIR := "res://audio/sfx/"
## Stored separately so file names never look like translation keys in a script: tools/ui_check.gd
## scans every dotted string literal in scripts/ as an i18n key, and `ogg` names would drown it.
const AUDIO_EXT := ".ogg"

const BGM_TRACKS := {
	"menu": "menu",
	"city": "city",
	"town": "town",
	"hunger": "hunger",
	"sad": "sad",
	"rain": "rain",
	"home": "home",
	"warm": "warm",
	"danger": "danger",
	"decision": "decision",
	"memory": "memory",
	"ending_happy": "ending_happy",
	"ending_regret": "ending_regret",
	"ending_special": "ending_special",
	"ending_dark": "ending_dark",
}

const AMBIENCE_TRACKS := {
	"rain": "amb_rain",
	"wind": "amb_wind",
	"city": "amb_city",
	"night": "amb_night",
	"purr": "amb_purr",
}

const SFX_TRACKS := {
	"ui_click": "ui_click",
	"ui_confirm": "ui_confirm",
	"ui_error": "ui_error",
	"ui_coin": "ui_coin",
	"ui_day": "ui_day",
	"cat_soft": "cat_meow_soft",
	"cat_food": "cat_meow_food",
	"cat_loud": "cat_meow_loud",
	"steps": "step_soft",
	"car": "car_pass",
	"cough": "cough",
	"dog_bark": "dog_bark",
	"tv_weather": "tv_weather",
	"truck_horn": "truck_horn",
	"shutter": "shutter",
	"latch": "latch",
}

## Ids the code plays directly rather than through scene data. tools/ui_check.gd unions this with
## the data's `sfx` values and requires every file in SFX_TRACKS to be reachable - an unreachable
## sound is the `visual` field problem again, only less visible.
const CODE_SFX_IDS := ["ui_click", "ui_confirm", "ui_error", "ui_coin", "ui_day", "steps"]

## Anything at or below this is treated as silent; fades move between SILENT_DB and 0.
const SILENT_DB := -40.0
const BGM_FADE := 1.2
const AMB_FADE := 1.5
const SFX_VOICES := 8
const STEP_COUNT := 3
const STEP_GAP := 0.18

var current_bgm: String = ""
var current_amb: String = ""

var _bgm_players: Array[AudioStreamPlayer] = []
var _amb_players: Array[AudioStreamPlayer] = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_active := 0
var _amb_active := 0
var _sfx_cursor := 0
var _tweens: Dictionary = {}
var _cache: Dictionary = {}
var _input_seen := false


func _ready() -> void:
	_bgm_players = [_make_player("BGM"), _make_player("BGM")]
	_amb_players = [_make_player("BGM"), _make_player("BGM")]
	for i in SFX_VOICES:
		_sfx_players.append(_make_player("SFX"))
	# One binding point for every button in the project: scenes keep their own pressed handlers
	# and never have to know about audio.
	get_tree().node_added.connect(_on_node_added)


func _make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.volume_db = SILENT_DB
	add_child(player)
	return player


# --------------------------------------------------------------------------- music

## Same id keeps playing (a language re-read or a quick-load must not restart the track from
## zero). Empty id stops. Unknown ids warn and keep whatever is already playing.
func play_bgm(id: String) -> void:
	if id == current_bgm:
		return
	if id == "":
		stop_bgm()
		return
	var stream := _stream(BGM_DIR, BGM_TRACKS, id)
	if stream == null:
		return
	current_bgm = id
	_bgm_active = _crossfade(_bgm_players, _bgm_active, stream, BGM_FADE)


func stop_bgm() -> void:
	current_bgm = ""
	var player := _bgm_players[_bgm_active]
	_kill_tween(player)
	if player.playing:
		_fade_to(player, SILENT_DB, BGM_FADE, true)


func play_ambience(id: String) -> void:
	if id == current_amb:
		return
	if id == "":
		stop_ambience()
		return
	var stream := _stream(SFX_DIR, AMBIENCE_TRACKS, id)
	if stream == null:
		return
	current_amb = id
	_amb_active = _crossfade(_amb_players, _amb_active, stream, AMB_FADE)


func stop_ambience() -> void:
	current_amb = ""
	var player := _amb_players[_amb_active]
	_kill_tween(player)
	if player.playing:
		_fade_to(player, SILENT_DB, AMB_FADE, true)


func _crossfade(players: Array[AudioStreamPlayer], active: int, stream: AudioStream, fade: float) -> int:
	var old := players[active]
	var next_index := 1 - active
	var fresh := players[next_index]
	# Switching again mid-fade reuses the player that is still fading out: kill its tween first,
	# otherwise the queued stop() would silence the track that just started.
	_kill_tween(fresh)
	fresh.stream = stream
	fresh.volume_db = SILENT_DB
	fresh.play()
	_fade_to(fresh, 0.0, fade, false)
	_kill_tween(old)
	if old.playing:
		_fade_to(old, SILENT_DB, fade, true)
	return next_index


func _fade_to(player: AudioStreamPlayer, to_db: float, duration: float, stop_after: bool) -> void:
	var tween := create_tween()
	tween.tween_property(player, "volume_db", to_db, duration)
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[player] = tween


func _kill_tween(player: AudioStreamPlayer) -> void:
	var tween: Tween = _tweens.get(player)
	if tween != null and tween.is_valid():
		tween.kill()
	_tweens.erase(player)


# --------------------------------------------------------------------------- sound effects

## "steps" is the one id that expands into a short sequence (three soft paw steps with a natural
## gap) instead of a single sample; playing it as one 0.15s click would read as a UI blip.
func play_sfx(id: String, db: float = 0.0) -> void:
	if id == "steps":
		play_steps()
		return
	var stream := _stream(SFX_DIR, SFX_TRACKS, id)
	if stream == null:
		return
	_play_voice(stream, db)


func play_steps() -> void:
	var stream := _stream(SFX_DIR, SFX_TRACKS, "steps")
	if stream == null:
		return
	_play_voice(stream, -2.0)
	for i in range(1, STEP_COUNT):
		get_tree().create_timer(STEP_GAP * i).timeout.connect(_play_voice.bind(stream, -6.0))


func _play_voice(stream: AudioStream, db: float) -> void:
	if _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = db
	player.play()


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null or button.has_meta("audio_bound"):
		return
	button.set_meta("audio_bound", true)
	button.pressed.connect(_on_button_pressed.bind(button))


## A scene may ask for a different sound with `button.set_meta("ui_sfx", "ui_confirm")`; an empty
## string opts the button out entirely (gallery tiles).
func _on_button_pressed(button: BaseButton) -> void:
	var id := String(button.get_meta("ui_sfx", "ui_click"))
	if id == "":
		return
	play_sfx(id)


# --------------------------------------------------------------------------- plumbing

func _stream(dir: String, table: Dictionary, id: String) -> AudioStream:
	var file_name := String(table.get(id, ""))
	if file_name == "":
		push_warning("Unknown audio id: " + id)
		return null
	var path := dir + file_name + AUDIO_EXT
	if _cache.has(path):
		return _cache[path]
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Missing audio file: " + path)
		return null
	_cache[path] = stream
	return stream


## Web builds start muted until the browser sees a gesture; if the menu theme was requested
## before that, the first press/skip re-arms it instead of leaving the game silent.
func _unhandled_input(event: InputEvent) -> void:
	if _input_seen or not event.is_pressed():
		return
	_input_seen = true
	if current_bgm == "":
		return
	var player := _bgm_players[_bgm_active]
	if player.stream == null or player.playing:
		return
	player.volume_db = SILENT_DB
	player.play()
	_fade_to(player, 0.0, BGM_FADE, false)