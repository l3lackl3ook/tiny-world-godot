class_name Creature
extends Node3D
## One animal of the house: its model, its gait and what it does when nobody is talking to it.

signal caught(by: Creature)

const GAITS := "res://assets/models/gaits.json"
## Farther away than this from the eye, clips are good enough.
const NEAR := 34.0

static var _gaits := {}

var id := ""
var spec := {}
var home := Vector3.ZERO
var facing := 0.0
var speed := 0.0
var busy := false
var prey: Tik
var ground: Ground
var beat: Array[Vector3] = []
var calm := true

var _model: Node3D
var _player: AnimationPlayer
var _size := 1.0
var _clip := ""
var _clock := 0.0
var _rest := 0.0
var _leg := 0
var _route := PackedVector3Array()
var _light: OmniLight3D
var _angry := false
var _lift := 0.0
var _contact: Decal
var _loop := PackedVector3Array()
var _onward := 1
var _load: Node3D
var _heading := 0.0
var _feet: Footing
var _level := 0.0
var _up := Vector3.UP
var _was := Vector3.ZERO
var _faced := 0.0


static func gait(model: String, clip: String) -> float:
	if _gaits.is_empty():
		_gaits = (load(GAITS) as JSON).data
	return _gaits.get(model, {}).get(clip, 4.0)


static func make(who: String) -> Creature:
	var made := Creature.new()
	made.id = who
	made.name = who
	made.spec = Cast.TABLE[who]
	return made


func _ready() -> void:
	_size = spec.scale
	_model = (load("res://assets/models/%s.glb" % spec.model) as PackedScene).instantiate()
	CreatureSkin.dress(_model)
	_model.scale = Vector3.ONE * _size
	add_child(_model)
	_contact = CreatureSkin.contact(_size)
	add_child(_contact)
	if _is_solid():
		var form := CylinderShape3D.new()
		form.radius = 0.7 * _size
		form.height = 24.0
		add_child(Props.body(form, Props.FENCE))
	_player = _model.find_child("AnimationPlayer") as AnimationPlayer
	if spec.get("height", 0.0) == 0.0:
		_feet = Footing.add(_model, _size)
		_feet.speeds = Vector2(gait(spec.model, "walk"), gait(spec.model, "run"))
		_feet.strides = Vector2(_feet.speeds.x * _player.get_animation("walk").length, _feet.speeds.y * _player.get_animation("run").length) if _player.has_animation("run") else Vector2.ONE * _feet.speeds.x * _player.get_animation("walk").length
	_clock = randf() * 10.0
	if spec.has("light"):
		_light = OmniLight3D.new()
		_light.light_color = Color(spec.light)
		_light.omni_range = 11.0
		_light.position = Vector3(0, 0.4, -0.5)
		add_child(_light)
	if spec.has("hum"):
		add_child(Sound.hum(spec.hum))
	play("idle")
	_player.seek(randf() * _player.current_animation_length)


func settle(at: Vector3, degrees: float) -> void:
	home = at
	facing = deg_to_rad(degrees)
	position = at
	rotation.y = facing
	_route.clear()
	_angry = false
	speed = 0.0
	_lift = spec.get("height", 0.0)
	_stand()
	_was = Vector3.INF


## Walks there along free ground instead of appearing.
func go(to: Vector3, degrees: float) -> void:
	home = to
	facing = deg_to_rad(degrees)
	ground.occupy(self, position, 0.0)
	_route = ground.path(position, to)


func _is_solid() -> bool:
	return spec.get("way", "stay") == "stay" and not spec.get("quiet", false)


func _stand() -> void:
	if _is_solid():
		ground.occupy(self, position, 0.62 * _size + 0.6)


## Joins the two-way traffic of a trail.
func march(line: PackedVector3Array, from: int) -> void:
	_loop = line
	_leg = from
	_onward = 1 if from % 2 else -1
	settle(line[from], 0.0)


## Drags something behind on a short rope until it stands still.
func tow(what: Node3D) -> void:
	_load = what


func size() -> float:
	return _size


func play(clip: String, rate := 1.0) -> void:
	if not _player.has_animation(clip):
		clip = "idle"
	if clip != _clip:
		_clip = clip
		_player.play(clip, 0.18)
	_player.speed_scale = rate


func say(on: bool) -> void:
	busy = on
	if on:
		play("talk")
	else:
		play("idle")


func _process(delta: float) -> void:
	_clock += delta
	var eye := get_viewport().get_camera_3d().global_position
	CreatureSkin.veil(_model, eye, _size)
	_live(delta)
	if _feet:
		_plant(global_position.distance_to(eye) < NEAR, delta)
	_contact.position.y = _level - position.y


## Stands the body on whatever lies under it and hands its frame to the feet.
func _plant(near: bool, delta: float) -> void:
	_feet.active = near
	if not near or not visible:
		_was = Vector3.INF
		return
	var turned := Basis(Vector3.UP, rotation.y)
	var ahead := turned.z * 0.5 * _size
	var aside := turned.x * 0.4 * _size
	var front := _floor_at(position + ahead)
	var back := _floor_at(position - ahead)
	var right := _floor_at(position + aside)
	var left := _floor_at(position - aside)
	var level := (front + back + right + left + _floor_at(position)) / 5.0
	var up := (turned * Vector3((left - right) / (0.8 * _size), 1.0, (back - front) / _size)).normalized()
	up = Vector3.UP.slerp(up, minf(1.0, deg_to_rad(38.0) / maxf(Vector3.UP.angle_to(up), 0.001)))
	var jumped := _was.distance_to(position) > 3.0
	_level = level if jumped else lerpf(_level, level, 1.0 - exp(-12.0 * delta))
	_up = up if jumped else _up.slerp(up, 1.0 - exp(-10.0 * delta))
	var heart := Vector3(position.x, _level, position.z) + _up * Footing.HEART * _size
	_feet.clip = _clip
	var frame := _feet.settle(heart, _up, rotation.y) if jumped else _feet.walk(heart, _up, rotation.y, ((position - _was) * Vector3(1, 0, 1)) / delta, angle_difference(_faced, rotation.y) / delta, Vector3.ZERO, delta)
	_model.global_transform = frame.scaled_local(Vector3.ONE * _size)
	_was = position
	_faced = rotation.y


func _floor_at(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 1.4, at.z), Vector3(at.x, -1.0, at.z), Props.BIG | Props.CLUTTER))
	return hit.position.y if hit else 0.0


func _live(delta: float) -> void:
	if _light:
		var pulse := maxf(0.0, sin(_clock * 2.4)) ** 3
		_light.light_energy = 1.2 + 4.0 * pulse
	if busy:
		speed = 0.0
		_turn_to(prey.global_position, delta)
		return
	if not _loop.is_empty():
		_walk_loop(delta)
		_show_gait(delta)
		return
	match spec.get("way", "stay"):
		"stay": _stay(delta)
		"hover": _hover(delta)
		"patrol": _patrol(delta)
		"guard": _guard(delta)
		"shy": _shy(delta)
	_pull()
	_show_gait(delta)


func _walk_loop(delta: float) -> void:
	if _advance(_loop[_leg] + _lane(), spec.pace, delta):
		if _leg + _onward < 0 or _leg + _onward >= _loop.size():
			_onward = -_onward
		_leg += _onward


func _lane() -> Vector3:
	var along := _loop[mini(_leg + 1, _loop.size() - 1)] - _loop[maxi(_leg - 1, 0)]
	return along.normalized().cross(Vector3.UP) * 0.55 * _onward


func _pull() -> void:
	if _load == null:
		return
	var rope := _load.position - position
	rope.y = 0.0
	var long := 1.7 * _size
	if rope.length() > long:
		_load.position = position + rope.normalized() * long + Vector3.UP * _load.position.y
		_load.rotation.y = atan2(rope.x, rope.z)


func _stay(delta: float) -> void:
	if _follow_route(spec.get("pace", 3.0), delta):
		return
	speed = 0.0
	if prey and prey.global_position.distance_to(global_position) < 5.0 + _size:
		_turn_to(prey.global_position, delta)
	else:
		rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-2.0 * delta))


func _hover(delta: float) -> void:
	var tall: float = spec.height
	var target := home + Vector3(sin(_clock * 0.7) * 0.9, tall + sin(_clock * 1.9) * 0.28, cos(_clock * 0.53) * 0.9)
	var way := target - position
	speed = spec.pace
	position += way.limit_length(speed * delta * clampf(way.length(), 0.25, 1.6))
	var heading := prey.global_position - position if way.length() < 3.0 and prey else way
	rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.z), 1.0 - exp(-3.0 * delta))


## Walks between two ends of a dark passage, stops to listen, and rushes at an ant in the open.
func _patrol(delta: float) -> void:
	if beat.is_empty() or calm:
		_stay(delta)
		return
	if _angry:
		_chase(delta, 9.0)
		return
	if _sees_prey():
		_angry = true
		return
	if _rest > 0.0:
		_rest -= delta
		speed = 0.0
		if _rest < 0.9:
			_turn_to(beat[_leg], delta, 3.0)
		return
	if _advance(beat[_leg], spec.pace, delta):
		_leg = (_leg + 1) % beat.size()
		_rest = 2.6


func _sees_prey() -> bool:
	if prey == null or prey.hidden or prey.held:
		return false
	var way := prey.global_position - global_position
	way.y = 0.0
	if way.length() > 10.5:
		return false
	return way.length() < 2.4 or way.normalized().dot(Vector3(sin(rotation.y), 0, cos(rotation.y))) > 0.45


## Wakes a patrolling hunter; tells whether it was asleep to the ant until now.
func alarm() -> bool:
	if calm or _angry:
		return false
	_angry = true
	return true


## Circles its nest and drives away whoever comes too near, but never farther than its own ground.
func _guard(delta: float) -> void:
	var reach: float = spec.get("reach", 15.0)
	var near := prey != null and not prey.held and Vector2(prey.global_position.x - home.x, prey.global_position.z - home.z).length() < reach
	if near and not calm:
		_lift = lerpf(_lift, 1.0, 1.0 - exp(-1.6 * delta))
		_chase(delta, reach + 6.0)
	else:
		_angry = false
		_lift = lerpf(_lift, spec.height, 1.0 - exp(-1.2 * delta))
		var ring := home + Vector3(cos(_clock * 0.5), 0, sin(_clock * 0.5)) * 7.0
		_advance(ring, spec.pace, delta)
	position.y = _lift + sin(_clock * 2.6) * 0.2


func _shy(delta: float) -> void:
	var danger := prey != null and prey.global_position.distance_to(global_position) < (9.0 if prey.speed > 6.0 else 4.2)
	if danger and not _angry:
		_angry = true
		_rest = 5.0
		var away := (global_position - prey.global_position).normalized() * 9.0
		_route = ground.path(position, ground.nearest(home + Vector3(away.x, 0, away.z)))
	if _angry:
		_rest -= delta
		_follow_route(spec.rush, delta)
		if _rest <= 0.0:
			_angry = false
			_route = ground.path(position, home)
		return
	if not _follow_route(spec.pace, delta):
		speed = 0.0
		rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-3.0 * delta))


func _chase(delta: float, leash: float) -> void:
	var far := Vector2(position.x - home.x, position.z - home.z).length() > leash + 12.0
	if prey.held or prey.hidden or far:
		_angry = false
		_rest = 1.4
		return
	_advance(prey.global_position, spec.rush, delta)
	var gap := prey.global_position - global_position
	gap.y = 0.0
	if gap.length() < 1.5:
		_angry = false
		_rest = 2.0
		caught.emit(self)


func _follow_route(pace: float, delta: float) -> bool:
	if _route.is_empty():
		return false
	if _advance(_route[0], pace, delta):
		_route.remove_at(0)
		if _route.is_empty():
			_stand()
	return true


func _advance(to: Vector3, pace: float, delta: float) -> bool:
	var way := to - position
	way.y = 0.0
	if way.length() < 0.25:
		return true
	speed = move_toward(speed, pace, pace * 4.0 * delta)
	_turn_to(to, delta, 7.0)
	var straight := maxf(0.15, way.normalized().dot(Vector3(sin(rotation.y), 0, cos(rotation.y))))
	position += way.limit_length(speed * straight * delta)
	return false


func _turn_to(at: Vector3, delta: float, rate := 5.0) -> void:
	var way := at - global_position
	if Vector2(way.x, way.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-rate * delta))


func _show_gait(delta: float) -> void:
	var spin := absf(angle_difference(_heading, rotation.y)) / maxf(delta, 0.001)
	_heading = rotation.y
	if _player.has_animation("fly") and spec.get("height", 0.0) > 0.0:
		play("fly")
	elif speed < 0.15 and spin > 0.7:
		play("walk", clampf(spin * 0.45, 0.4, 1.2))
	elif speed < 0.15:
		play("idle")
	else:
		var clip := "run" if speed > gait(spec.model, "walk") * _size * 1.4 and _player.has_animation("run") else "walk"
		play(clip, clampf(speed / (gait(spec.model, clip) * _size), 0.4, 2.4))
