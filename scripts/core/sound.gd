extends Node
## Plays the sounds that tools/audio/make_sounds.py makes, and a quiet tune that never repeats exactly.

const DIR := "res://assets/audio/"
const LEVEL := {
	"step": -25.0, "hop": -20.0, "thump": 2.0, "cricket": -9.0, "gust": -6.0, "sniff": -12.0, "chime": -9.0, "pick": -9.0, "done": -8.0, "caught": -8.0, "web": -7.0,
	"clink": -6.0, "scrape": -12.0, "splash": -10.0, "tick": -30.0, "press": -18.0, "page": -14.0, "fiddle": -12.0, "khim": -17.0, "ranat": -21.0, "flute": -27.0,
}
const AIR := {"afternoon": ["rain", -15.0], "dusk": ["rain", -19.0], "night": ["night", -15.0], "morning": ["morning", -14.0], "garden": ["morning", -11.0]}

## Beats and semitones above A. Four original phrases in the five notes G A B D E.
const PHRASES := [
	[[0.0, 5], [1.0, 7], [1.5, 10], [2.5, 7], [4.0, 5], [5.0, 2], [6.0, 5]],
	[[0.0, 2], [0.5, 5], [1.5, 7], [3.0, 10], [4.0, 14], [5.5, 10], [6.5, 7]],
	[[0.0, 14], [1.0, 10], [2.0, 12], [2.5, 10], [4.0, 7], [5.0, 5], [6.0, 2]],
	[[0.0, -2], [1.0, 2], [2.0, 5], [3.5, 2], [4.0, -2], [6.0, -5]],
]
const TUNE := {
	"afternoon": {"pace": 1.15, "with": "ranat", "rest": 6.0, "shift": 0}, "dusk": {"pace": 0.9, "with": "flute", "rest": 9.0, "shift": -5},
	"night": {"pace": 0.72, "with": "flute", "rest": 14.0, "shift": -12}, "morning": {"pace": 1.25, "with": "ranat", "rest": 5.0, "shift": 0},
	"garden": {"pace": 1.15, "with": "flute", "rest": 4.0, "shift": 0}, "ending": {"pace": 0.95, "with": "flute", "rest": 1.0, "shift": 0},
}

var _air := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _flat: Array[AudioStreamPlayer] = []
var _near: Array[AudioStreamPlayer3D] = []
var _turn := 0
var _tune := {}
var _notes: Array = []
var _beat := -4.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for player: AudioStreamPlayer in _air:
		player.volume_db = -60.0
		add_child(player)
	for i in 12:
		var flat := AudioStreamPlayer.new()
		add_child(flat)
		_flat.append(flat)
		var near := AudioStreamPlayer3D.new()
		near.unit_size = 9.0
		near.max_distance = 130.0
		near.attenuation_filter_cutoff_hz = 9000.0
		add_child(near)
		_near.append(near)


## `at` is a place in the world, or null for a sound without one.
func play(what: String, at: Variant = null, pitch := 1.0) -> void:
	_turn = (_turn + 1) % _flat.size()
	var loud: float = LEVEL.get(what, -10.0) + randf_range(-1.0, 1.0)
	if at is Vector3:
		_near[_turn].global_position = at
		_start(_near[_turn], what, loud, pitch * randf_range(0.96, 1.04))
	else:
		_start(_flat[_turn], what, loud, pitch)


func _start(player: Node, what: String, loud: float, pitch: float) -> void:
	player.stream = load(DIR + what + ".wav")
	player.volume_db = loud
	player.pitch_scale = pitch
	player.play()


## A sound that goes on for as long as its owner lives.
static func hum(what: String) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = endless(what)
	player.unit_size = 5.0
	player.max_distance = 45.0
	player.volume_db = -14.0
	player.autoplay = true
	return player


static func endless(what: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(DIR + what + ".wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func mood(id: String) -> void:
	_tune = TUNE[id]
	if not AIR.has(id):
		return
	var wanted := endless(AIR[id][0])
	var fades := create_tween().set_parallel()
	if _air[0].stream != wanted:
		_air.reverse()
		_air[0].stream = wanted
		_air[0].play(randf() * wanted.get_length())
		fades.tween_property(_air[1], "volume_db", -60.0, 4.0)
	fades.tween_property(_air[0], "volume_db", AIR[id][1], 3.0)


func _process(delta: float) -> void:
	if _tune.is_empty():
		return
	_beat += delta * _tune.pace
	while not _notes.is_empty() and _notes[0][0] <= _beat:
		var note: Array = _notes.pop_front()
		play(note[2], null, pow(2.0, note[1] / 12.0))
	if _notes.is_empty() and _beat > 0.0:
		_write_phrase()


func _write_phrase() -> void:
	var phrase: Array = PHRASES.pick_random()
	_beat = 0.0
	for note: Array in phrase:
		if randf() < 0.14:
			continue
		_notes.append([note[0] + randf_range(0.0, 0.04), note[1] + _tune.shift, "khim"])
		if randf() < 0.22:
			_notes.append([note[0] + 0.5, note[1] + _tune.shift + 12, _tune.with])
	_notes.append([0.02, phrase[0][1] + _tune.shift - 12, "khim"])
	_notes.append([8.0 + _tune.rest, -40, "tick"])
	_notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
