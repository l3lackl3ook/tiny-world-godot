class_name Footsteps
extends Node3D
## Somebody crosses the hall now and then. Jin warns first; a foot that lands on the ant ends the try.

signal warned
signal trod

const ROUTE := [Vector3(84, 0, 62), Vector3(84, 0, -98)]
const STRIDE := 25.0
const BEAT := 0.84
const LIFT := 6.5
const NOTICE := 3.0
const APART := 4.6

var active := false
var tik: Tik
var view: AntCamera

var _legs: Array[Node3D] = []
var _marks: Array[Decal] = []
var _wait := 8.0
var _notice := 0.0
var _walk := 0.0
var _walking := false
var _back := false
var _count := 0
var _length := 0.0


func _ready() -> void:
	for i in ROUTE.size() - 1:
		_length += ROUTE[i].distance_to(ROUTE[i + 1])
	for side: float in [-1.0, 1.0]:
		var leg := Props.place("leg_nam", Transform3D.IDENTITY.scaled(Vector3(side, 1, 1)), false)
		add_child(leg)
		_legs.append(leg)
		var mark := CreatureSkin.contact(5.4)
		add_child(mark)
		_marks.append(mark)
	stop()


func stop() -> void:
	_walking = false
	_wait = 8.0
	for i in 2:
		_legs[i].visible = false
		_marks[i].visible = false


## Where the feet are now, for the minimap.
func where() -> PackedVector3Array:
	var found := PackedVector3Array()
	if _walking and _notice <= 0.0:
		for leg in _legs:
			found.append(leg.position)
	return found


func coming() -> bool:
	return _walking


func _process(delta: float) -> void:
	if _walking:
		_notice -= delta
		if _notice <= 0.0:
			_walk += delta
			_stride()
		return
	if not active or Plan.room_at(tik.global_position) != "hall":
		_wait = maxf(_wait, 2.5)
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(12.0, 18.0)
		_walking = true
		_back = not _back
		_notice = NOTICE
		_walk = 0.0
		_count = 0
		warned.emit()


func _stride() -> void:
	var beat := _walk / BEAT
	var count := int(beat)
	var t := beat - count
	for i in 2:
		var swings := ceili(count / 2.0) if i == 0 else floori(count / 2.0)
		var from := STRIDE * (i + 2 * swings) - 20.0
		var swinging := count % 2 == i
		var eased := t * t * (3.0 - 2.0 * t)
		var at := _spot(from + STRIDE * 2.0 * eased if swinging else from, i)
		_legs[i].visible = true
		_legs[i].position = at[0] + Vector3.UP * (LIFT * sin(PI * t) if swinging else 0.0)
		_legs[i].rotation.y = at[1]
		_marks[i].visible = true
		_marks[i].position = _spot(from + STRIDE * 2.0, i)[0] if swinging else at[0]
		_marks[i].rotation.y = at[1]
		_marks[i].modulate.a = 0.2 + 0.7 * t if swinging else 0.9
		for patch: GeometryInstance3D in _marks[i].get_children():
			patch.transparency = 1.0 - _marks[i].modulate.a
	if count > _count:
		_count = count
		_land(_marks[(count - 1) % 2].position if t > 0.5 else _legs[(count - 1) % 2].position)
	if STRIDE * (count - 2) > _length:
		stop()
		_wait = randf_range(12.0, 18.0)


## Position and heading of a foot after walking this far along the route.
func _spot(far: float, foot: int) -> Array:
	var d := _length - far if _back else far
	var i := 0
	while i < ROUTE.size() - 2 and d > ROUTE[i].distance_to(ROUTE[i + 1]):
		d -= ROUTE[i].distance_to(ROUTE[i + 1])
		i += 1
	var way: Vector3 = (ROUTE[i + 1] - ROUTE[i]).normalized()
	var aside := way.cross(Vector3.UP) * APART * (1.0 if (foot == 1) != _back else -1.0)
	var ahead := -way if _back else way
	return [ROUTE[i] + way * d + aside, atan2(ahead.x, ahead.z)]


func _land(at: Vector3) -> void:
	var gap := tik.global_position - at
	Sound.play("thump", at)
	view.shake(clampf(0.5 - Vector2(gap.x, gap.z).length() * 0.011, 0.0, 0.4))
	if absf(gap.x) < 2.7 and absf(gap.z) < 6.2 and gap.y < 2.0 and not tik.held:
		trod.emit()
