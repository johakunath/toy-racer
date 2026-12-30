extends Node
## Autoload "Music": the background music on the "Music" bus, with two players so tunes
## cross-fade. Races and Entdecken select the map's theme by ID. The last lap cross-fades
## into a faster recording of that same theme.
## Switched off with Game.music_on (options page). Test runs stay silent.

const TRACKS := {
	"menu": "res://assets/music/menu.wav",
	"race": "res://assets/music/race.wav",
	"race_final": "res://assets/music/race_final.wav",
	"lullaby": "res://assets/music/lullaby.wav",  # Entdecken: "Gute Nacht"
}
const FADE_SECONDS := 0.8
const SILENT := -40.0
const HUSHED := -15.0
const MAP_MUSIC_DIR := "res://assets/music/"

## The menu check listens to every tune with saving switched off.
var play_in_checks := false
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _current := ""
var _tweens: Array[Tween] = [null, null]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps playing in the pause menu
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)

func play_race(track_id: String) -> void:
	play(_map_theme("race", track_id, "race"))

func play_world(world_id: String) -> void:
	play(_map_theme("explore", world_id, "menu"))

func _map_theme(mode: String, map_id: String, fallback: String) -> String:
	var theme := "%s_%s" % [mode, map_id]
	return theme if ResourceLoader.exists(_map_music_path(theme)) else fallback

func _map_music_path(theme: String) -> String:
	return MAP_MUSIC_DIR + theme + ".ogg"

func play(track: String, fade := FADE_SECONDS) -> void:
	if not _allowed():
		stop()
		return
	if track == _current and _players[_active].playing:
		return
	_current = track
	var path: String = TRACKS.get(track, _map_music_path(track))
	var stream := load(path) as AudioStream
	if stream is AudioStreamWAV:
		# Loop the whole file, whatever the import settings say.
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var old := _active
	_active = 1 - _active
	var player := _players[_active]
	player.stream = stream
	player.volume_db = SILENT
	player.play()
	_fade(_active, 0.0, fade)
	if _players[old].playing:
		_fade(old, SILENT, fade, true)

## Last lap: cross-fade into the faster race tune.
func hurry() -> void:
	if not _players[_active].playing or not _current.begins_with("race") or _current.ends_with("_final"):
		return
	var faster := _current + "_final"
	if TRACKS.has(faster) or ResourceLoader.exists(_map_music_path(faster)):
		play(faster, 1.2)

## Quieter while something in the world plays a tune of its own (the chime bars), then back.
func hush(on: bool) -> void:
	if _players[_active].playing and _current != "":
		_fade(_active, HUSHED if on else 0.0, 0.35 if on else 1.5)

func stop(seconds := 1.2) -> void:
	_current = ""
	for i in 2:
		if _players[i].playing:
			_fade(i, SILENT, seconds, true)

## Called when the music switch changes.
func refresh(track_if_on: String) -> void:
	if _allowed():
		play(track_if_on)
	else:
		stop(0.3)

func _allowed() -> bool:
	# Test and screenshot runs (save_enabled off) stay silent.
	return Game.music_on and (Game.save_enabled or play_in_checks)

func _fade(index: int, db: float, seconds: float, stop_after := false) -> void:
	if _tweens[index]:
		_tweens[index].kill()
	var tween := create_tween()
	tween.tween_property(_players[index], "volume_db", db, maxf(seconds, 0.01))
	if stop_after:
		tween.tween_callback(_players[index].stop)
	_tweens[index] = tween
