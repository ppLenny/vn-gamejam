extends Node
## Autoload: Music. One persistent pair of players so a track carries across scene changes
## and crossfades when the mood changes.
##
## Tracks (swap the paths below if you want a different song for a mood):
##   "menu"   main menu, and Day 0 (bright, Lumen still online)
##   "school" Monday-Friday story + planner (quiet, the digital shine has gone)
##   "play"   minigames and the exam
## Music.play("") fades everything out.

const TRACKS := {
	"menu": {"path": "res://assets/audio/MAINTHEME.mp3", "db": 0.0},
	"school": {"path": "res://assets/audio/sad_school.mp3", "db": 3.0},
	"play": {"path": "res://assets/audio/ye.ogg", "db": 0.0},
}
const FADE_TIME := 0.8
const SILENT_DB := -60.0

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _current: String = ""
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep playing (and fading) while the pause menu is open
	for _i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)


func current_track() -> String:
	return _current


func play(track_id: String) -> void:
	if track_id == _current:
		return
	_current = track_id

	var outgoing := _players[_active]
	_active = 1 - _active
	var incoming := _players[_active]

	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)

	if outgoing.playing:
		_tween.tween_property(outgoing, "volume_db", SILENT_DB, FADE_TIME)
		_tween.tween_callback(outgoing.stop).set_delay(FADE_TIME)

	var stream := _load_stream(track_id)
	if stream == null:
		return
	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()
	var data: Dictionary = TRACKS[track_id]
	_tween.tween_property(incoming, "volume_db", float(data["db"]), FADE_TIME)


func _load_stream(track_id: String) -> AudioStream:
	if not TRACKS.has(track_id):
		return null
	var data: Dictionary = TRACKS[track_id]
	var stream := load(str(data["path"])) as AudioStream
	if stream != null:
		stream.set("loop", true) # AudioStreamMP3 and AudioStreamOggVorbis both expose "loop"
	return stream
