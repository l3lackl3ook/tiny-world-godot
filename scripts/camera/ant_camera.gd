class_name AntCamera
extends Node3D
## Orbits the ant, never enters furniture, and steps aside to frame a conversation.

const NEAREST := 2.6
const FARTHEST := 11.0
const PROBE := 0.28

var target: Tik
var camera := Camera3D.new()
var yaw := 0.0
var pitch := -0.24
var reach := 5.6
var locked := false

var _seen := 5.6
var _idle := 9.0
var _shake := 0.0
var _frame := Transform3D.IDENTITY
var _framing := 0.0
var _framed := false
var _ball := SphereShape3D.new()


static func lens(distance: float) -> CameraAttributesPractical:
	var made := CameraAttributesPractical.new()
	made.dof_blur_far_enabled = true
	made.dof_blur_amount = 0.075
	focus(made, distance)
	return made


static func focus(attributes: CameraAttributesPractical, distance: float) -> void:
	attributes.dof_blur_far_distance = distance * 1.7 + 4.0
	attributes.dof_blur_far_transition = distance * 4.0 + 16.0


func _ready() -> void:
	top_level = true
	_ball.radius = PROBE
	camera.near = 0.05
	camera.far = 700.0
	camera.fov = 58.0
	camera.attributes = lens(reach)
	add_child(camera)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if locked or _framed:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn((event as InputEventMouseMotion).relative * 0.0026 * Settings.sensitivity)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			reach = maxf(NEAREST, reach - 0.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			reach = minf(FARTHEST, reach + 0.6)


func turn(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -1.25, 0.22)
	_idle = 0.0


func shake(strength: float) -> void:
	if not Settings.reduced_motion:
		_shake = maxf(_shake, strength)


func snap() -> void:
	yaw = target.rotation.y + PI if target else yaw
	_seen = reach
	_framing = 0.0
	_framed = false


## Finds a clear three-quarter view of two creatures; returns to the ant with release().
func frame(a: Vector3, b: Vector3, size: float) -> void:
	var middle := (a + b) / 2 + Vector3.UP * (0.55 * size + 0.35)
	var line := (b - a) * Vector3(1, 0, 1)
	var side := line.normalized() if line.length() > 0.1 else Vector3.RIGHT
	var want := maxf(line.length() * 1.15 + 2.0, 2.6 * size + 2.0)
	var best := Vector3.ZERO
	var score := -1.0
	for angle: float in [62.0, -62.0, 90.0, -90.0, 118.0, -118.0, 35.0, -35.0]:
		var out := (side.rotated(Vector3.UP, deg_to_rad(angle)) + Vector3.UP * 0.30).normalized()
		var clear := _clear(middle, out * want)
		var worth := clear - absf(wrapf(atan2(out.x, out.z) - yaw, -PI, PI)) * 0.35
		if worth > score:
			score = worth
			best = out * maxf(clear, 1.2)
	_frame = Transform3D(Basis.IDENTITY, middle + best).looking_at(middle + Vector3.DOWN * best.length() * 0.17)
	_framed = true


func release() -> void:
	_framed = false


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _process(delta: float) -> void:
	if target == null:
		return
	_idle += delta
	if _idle > 1.6 and target.speed > 1.0 and not _framed:
		var behind := target.rotation.y + PI
		yaw = wrapf(lerp_angle(yaw, behind, 1.0 - exp(-1.1 * delta)), -PI, PI)
	var middle := target.middle()
	global_position = middle if global_position.distance_to(middle) > 12.0 else global_position.lerp(middle, 1.0 - exp(-14.0 * delta))
	var turned := Basis.from_euler(Vector3(pitch, yaw, 0))
	var free := _clear(global_position, turned.z * reach)
	_seen = free if free < _seen else lerpf(_seen, free, 1.0 - exp(-3.5 * delta))
	var view := Transform3D(turned, global_position + turned.z * _seen)
	view.origin.y = maxf(view.origin.y, 0.35)
	_framing = move_toward(_framing, 1.0 if _framed else 0.0, delta / (0.01 if Settings.reduced_motion else 0.55))
	var eased := 1.0 - pow(1.0 - _framing, 3.0)
	camera.global_transform = view.interpolate_with(_frame, eased) if eased > 0.0 else view
	if _shake > 0.001:
		_shake = lerpf(_shake, 0.0, 1.0 - exp(-7.0 * delta))
		camera.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	focus(camera.attributes, camera.global_position.distance_to(global_position))


func _clear(from: Vector3, way: Vector3) -> float:
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = _ball
	ask.transform.origin = from
	ask.motion = way
	ask.collision_mask = Props.BIG
	return way.length() * get_world_3d().direct_space_state.cast_motion(ask)[0]
