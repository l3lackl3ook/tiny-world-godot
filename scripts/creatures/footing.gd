class_name Footing
extends SkeletonModifier3D
## Real footholds. Each foot finds a place on the surface, stays there while the body passes over it, then swings to the next one in alternating tripods. The body lies on the plane of its feet.
## Works for every rig whose legs are named leg_<side><number>_<part>.

signal touched(at: Vector3)

const PARTS := ["coxa", "femur", "tibia", "tarsus", "toe"]
## Share of a step in which a foot stays down.
const DUTY := 0.56
const BALL := 0.02
## Height of the heart over the ground, for a body of size 1.
const HEART := 0.5
## Least room between the middle of the body and what lies under it.
const BELLY := 0.24
## How far an animal on level ground can lift its front before the abdomen touches the floor.
const REARED := 0.62
## Steps per second of an animal that sorts out its feet on the spot.
const FIDGET := 2.6
const MASK := Props.BIG | Props.CLUTTER | Props.LOOSE
## Clips whose legs are replaced by real steps. In all others a foot that the clip lifts, to groom or to listen, belongs to the clip.
const STEPS := ["walk", "run", "air", "fly"]
const LIFTED := 0.09
## Top speed of the body when it tilts, in radians per second.
const TOPPLE := 8.0
## Top speed of a foot in the air, in lengths of the animal per second.
const SWIFT := 21.0
## Shortest distance between the first joint and the ankle, as a share of the leg. Closer than this the knee would whip round.
const FOLDED := 0.38
## Ways to hold a leg clear of things: how far the knee leans aside and how much steeper the foot stands, both in radians.
const HOLDS: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, 0.4), Vector2(0.45, 0.1), Vector2(-0.45, 0.1), Vector2(0.0, -0.3), Vector2(0.85, 0.35), Vector2(-0.85, 0.35)]


class Leg:
	var name := ""
	var bones := PackedInt32Array()
	var coxa := 0.0
	var femur := 0.0
	var tibia := 0.0
	var tarsus := 0.0
	var slant := 0.0
	## Longest stretch from the first joint to the claw.
	var reach := 0.0
	var hip := Vector3.ZERO
	var lean := Vector3.ZERO
	var side := Vector3.ZERO
	var home := Vector3.ZERO
	var under := Vector3.ZERO
	var joint := Vector3.ZERO
	var low := 0.0
	var turn := 0.0
	var fix: Array[Basis] = []
	var spot := Vector3.ZERO
	var normal := Vector3.UP
	var down := false
	var on: RigidBody3D
	var held := Vector3.ZERO
	var from := Vector3.ZERO
	var from_normal := Vector3.UP
	var swing := 1.0
	var time := 0.1
	var checked := false
	var high := 0.14
	var weight := 0.0
	## How far from home it stands when nothing better was found.
	var usual := 0.0
	var hanging := 0.0
	## Which of the HOLDS it uses, and how it is held on the way there.
	var pick := 0
	var hold := Vector2.ZERO
	## Seconds for which the clip has kept this foot in the air.
	var raised := 0.0
	## Hip, knee and foot joints as last drawn, in the world.
	var joints := PackedVector3Array()
	## Where the claw was last drawn, seen from the body.
	var claw := Vector3.INF

	func planted() -> bool:
		return swing >= 1.0 and down


var size := 1.0
var legs: Array[Leg] = []
## Lengths of a whole step, walking and running, and the speeds that belong to them.
var strides := Vector2(0.88, 1.2)
var speeds := Vector2(4.1, 8.5)
var clip := ""
var aloft := false
var crouch := 0.0
var frame := Transform3D.IDENTITY

var _space: PhysicsDirectSpaceState3D
var _ray := PhysicsRayQueryParameters3D.new()
var _body := -1
var _middle := Vector3.ZERO
var _tall := 1.0
var _pose := Transform3D.IDENTITY
var _bent := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _back := Transform3D.IDENTITY
var _bump := {}
var _moving := false
var _rate := 0.0
var _ahead := Vector3.ZERO
var _rough := 0.0
var _phase := 0.0
var _fidgets := false
var _lean := Vector3.UP
var _leaning := Vector3.ZERO
var _plane := Vector3.UP
var _seat := Vector3.ZERO
var _sink := 0.0
var _sinking := 0.0
var _ends: Array[Dictionary] = []
var _touch := PhysicsShapeQueryParameters3D.new()


static func add(model: Node3D, scale: float) -> Footing:
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var made := Footing.new()
	made.size = scale
	skeleton.add_child(made)
	made._read(skeleton)
	return made


func _read(skeleton: Skeleton3D) -> void:
	_space = skeleton.get_world_3d().direct_space_state
	_ray.collision_mask = MASK
	_body = skeleton.find_bone("body")
	_pose = skeleton.get_bone_global_rest(_body)
	_middle = _pose.origin
	_tall = _middle.y
	for number in range(1, 5):
		for side: String in ["L", "R"]:
			if skeleton.find_bone("leg_%s%d_coxa" % [side, number]) < 0:
				continue
			var leg := Leg.new()
			leg.name = side + str(number)
			var at: Array[Transform3D] = []
			for part: String in PARTS:
				leg.bones.append(skeleton.find_bone("leg_%s_%s" % [leg.name, part]))
				at.append(skeleton.get_bone_global_rest(leg.bones[-1]))
			leg.coxa = at[0].origin.distance_to(at[1].origin)
			leg.femur = at[1].origin.distance_to(at[2].origin)
			leg.tibia = at[2].origin.distance_to(at[3].origin)
			leg.tarsus = at[3].origin.distance_to(at[4].origin)
			leg.reach = leg.femur + leg.tibia + leg.tarsus
			leg.slant = asin(clampf((at[3].origin.y - at[4].origin.y) / leg.tarsus, -1.0, 1.0))
			leg.hip = _pose.affine_inverse() * at[0].origin
			leg.lean = _pose.basis.inverse() * (at[1].origin - at[0].origin).normalized()
			leg.home = Vector3(at[4].origin.x, 0, at[4].origin.z)
			leg.joint = _pose.affine_inverse() * at[1].origin
			leg.under = Vector3(at[1].origin.x, 0, at[1].origin.z)
			leg.low = at[4].origin.y
			leg.side = _flat(at[4].origin - at[1].origin)
			leg.turn = 0.0 if (number % 2 == 1) == (side == "L") else 0.5
			leg.joints.resize(5)
			var solved := _solve(leg, _pose, at[4].origin, Vector3.UP, Vector2.ZERO)
			for i in 5:
				leg.fix.append(solved[i].inverse() * at[i].basis.orthonormalized())
			legs.append(leg)


## A part at the end of the body that is lifted clear of things: a bone, and the length and thickness of what hangs on it. Returns its number for end_at().
func guard(bone: String, length: float, radius: float) -> int:
	var form := CapsuleShape3D.new()
	form.radius = (radius + 0.03) * size
	form.height = length * size
	_touch.collision_mask = Props.BIG | Props.CLUTTER
	_ends.append({"bone": get_skeleton().find_bone(bone), "form": form, "up": 0.0, "at": Vector3.INF})
	return _ends.size() - 1


## Where the middle of a guarded part was last drawn.
func end_at(which: int) -> Vector3:
	return _ends[which].at


## Puts all feet down at once, as after a jump cut.
func settle(heart: Vector3, up: Vector3, yaw: float) -> Transform3D:
	_lean = up
	_plane = up
	_leaning = Vector3.ZERO
	_sinking = 0.0
	_place(heart, yaw)
	_seat = frame.origin
	_fidgets = false
	for end in _ends:
		end.at = Vector3.INF
	for leg in legs:
		_find(leg, frame * (leg.home * size), Vector3.ZERO)
		leg.swing = 1.0
		leg.weight = 1.0
		leg.claw = Vector3.INF
		leg.usual = _off(leg)
	return frame


func bump(hard: float) -> void:
	_sinking -= hard * 0.8


func _place(heart: Vector3, yaw: float) -> void:
	frame = Transform3D(Basis(Quaternion(Vector3.UP, _lean)) * Basis(Vector3.UP, yaw), heart - _lean * HEART * size)
	_back = frame.affine_inverse()


## Moves the feet for one frame and returns where the model stands. heart floats half a body over the surface, up points away from it. slip is how the body slides without stepping.
func walk(heart: Vector3, up: Vector3, yaw: float, velocity: Vector3, spin: float, slip: Vector3, delta: float) -> Transform3D:
	_tilt(up, heart, yaw, delta)
	_place(heart, yaw)
	_ahead = velocity * 0.05
	if aloft:
		_plane = up
		for leg in legs:
			leg.down = false
			leg.swing = 1.0
			leg.weight = move_toward(leg.weight, 0.0, delta / 0.09)
		_ride(up, delta)
		return frame
	var pace := maxf((velocity - slip).length(), absf(spin) * 0.7 * size)
	var stride := size * lerpf(strides.x, strides.y, clampf(inverse_lerp(speeds.x, speeds.y, pace / size), 0.0, 1.0))
	stride *= lerpf(1.0, 0.45, clampf(slip.length() / 2.0, 0.0, 1.0)) * lerpf(1.0, 0.68, _rough)
	_moving = pace > 0.35 * size
	var rate := pace / stride if _moving else 0.0
	_fidgets = not _moving and _astray() > (0.06 if _fidgets else 0.17) * size
	if _fidgets:
		rate = FIDGET
	rate = maxf(rate, slip.length() * 4.0)
	_rate = rate
	var before := _phase
	_phase = fposmod(_phase + rate * delta, 1.0)
	for leg in legs:
		if leg.raised > 0.22 and clip not in STEPS:
			leg.down = false
			leg.swing = 1.0
			leg.weight = move_toward(leg.weight, 0.0, delta / 0.16)
			continue
		leg.weight = move_toward(leg.weight, 1.0, delta / 0.08)
		if leg.swing >= 1.0:
			_hold(leg, slip * delta)
			leg.hanging = 0.0 if leg.down else leg.hanging + delta
			var due := rate > 0.0 and fposmod(leg.turn - before, 1.0) < rate * delta
			var lost := leg.hanging > (0.0 if _moving else 0.7)
			var step := velocity - slip
			var strain := _strain(leg, leg.spot - step * delta * 1.6) if leg.down else 0.0
			var looks := _moving or Engine.get_process_frames() % 5 == leg.bones[0] % 5
			var stuck := leg.down and looks and not _manage(leg, leg.spot, leg.normal, step * 0.045)
			if due or lost or stuck or strain > 0.985 or strain > 0.95 and _may_lift():
				_lift(leg)
		if leg.swing < 1.0:
			var way := velocity - slip + frame.basis.y.cross(frame.basis * leg.home * size) * spin
			_reach(leg, way, delta)
	_ride(up, delta)
	return frame


func _lift(leg: Leg) -> void:
	leg.from = leg.joints[4]
	leg.from_normal = leg.normal
	leg.swing = 0.0
	leg.checked = false
	leg.time = clampf((1.0 - DUTY) / _rate if _rate > 0.0 else 0.14, 0.055, 0.19)


## Carries a foot forward. Its next foothold is chosen when it lifts and once more on the way.
func _reach(leg: Leg, way: Vector3, delta: float) -> void:
	var fresh := leg.swing == 0.0
	leg.swing = minf(1.0, leg.swing + delta / leg.time)
	if fresh or not leg.checked and leg.swing > 0.45:
		leg.checked = not fresh
		var rest := way * leg.time * (1.0 - leg.swing)
		var half := (way * DUTY * 0.5 / _rate if _rate > 0.0 else Vector3.ZERO).limit_length(0.3 * size)
		_find(leg, frame * (leg.home * size) + rest + half, rest)
		leg.high = 0.14 + 0.2 * (1.0 - leg.from_normal.dot(leg.normal))
		if _hit(leg.from + leg.from_normal * 0.08 * size, leg.spot + leg.normal * 0.08 * size):
			leg.high += 0.25
	if leg.swing >= 1.0 and leg.down:
		leg.usual = _off(leg) if _fidgets else 0.0
		touched.emit(leg.spot)


## Keeps a standing foot where it is, unless what it stands on moves, vanishes or is too smooth to hold it.
func _hold(leg: Leg, slip: Vector3) -> void:
	if leg.on:
		leg.spot = leg.on.global_transform * leg.held
	var slides := slip.length() > 0.0008 * size
	if slides:
		leg.spot += slip
	elif Engine.get_process_frames() % 6 != leg.bones[0] % 6:
		return
	var hit := _hit(leg.spot + leg.normal * 0.25 * size, leg.spot - leg.normal * 0.25 * size)
	if hit.is_empty() or slides and hit.position.distance_to(leg.spot) > 0.1 * size:
		leg.down = false
	elif slides:
		leg.spot = hit.position
		leg.normal = hit.normal


## A tired leg waits until enough others stand.
func _may_lift() -> bool:
	var standing := 0
	for leg in legs:
		standing += int(leg.planted())
	return standing > legs.size() / 2


func _off(leg: Leg) -> float:
	return (leg.spot - frame * (leg.home * size)).slide(frame.basis.y).length()


func _astray() -> float:
	var worst := 0.0
	for leg in legs:
		if leg.planted():
			worst = maxf(worst, _off(leg) - leg.usual)
	return worst


## How far a leg is stretched towards a place: 1 is as long as it gets.
func _strain(leg: Leg, spot: Vector3) -> float:
	return (_back * spot / size).distance_to(_pose * leg.joint) / leg.reach


func _hit(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return _space.intersect_ray(_ray)


## Chooses a foothold near a place that the leg can really use when the body has moved on by ahead. Without one the foot hangs.
func _find(leg: Leg, near: Vector3, ahead: Vector3) -> void:
	var under := frame * (leg.under * size) + ahead
	leg.pick = 0
	for pull: float in [0.0, 0.28, 0.55, -0.3]:
		var hit := _feel(near.lerp(under, pull))
		if hit.is_empty() or not _manage(leg, hit.position, hit.normal, ahead):
			continue
		leg.down = true
		leg.spot = hit.position
		leg.normal = hit.normal
		leg.on = hit.collider as RigidBody3D
		if leg.on:
			leg.held = leg.on.global_transform.affine_inverse() * leg.spot
		return
	leg.down = false
	leg.on = null
	leg.spot = near.lerp(under, 0.35) + frame.basis.y * 0.12 * size * _tall
	leg.normal = frame.basis.y


## The surface near a place: a wall on the way there, what lies below, or the side of an edge that the body stands on.
func _feel(near: Vector3) -> Dictionary:
	var up := frame.basis.y * size * _tall
	var over := near + up * 0.82
	var hit := _hit(frame.origin + up * 0.62, over)
	if hit.is_empty():
		hit = _hit(over, near - up * 1.0)
	if hit.is_empty():
		hit = _hit(near - up * 0.5, frame.origin - up * 0.5)
	return hit


## Finds a way to hold the leg so that it reaches a place and passes nothing solid, once the body has moved on by ahead.
func _manage(leg: Leg, spot: Vector3, normal: Vector3, ahead: Vector3) -> bool:
	var facing := (_back.basis * normal).normalized()
	var toe := _back * (spot - ahead) / size + facing * BALL
	if toe.distance_to(_pose * leg.joint) > leg.reach * 0.975:
		return false
	for i in HOLDS.size():
		var pick := (leg.pick + i) % HOLDS.size()
		_solve(leg, _pose, toe, facing, HOLDS[pick])
		if _passes(ahead):
			leg.pick = pick
			return true
	return false


## Whether the leg as it was last bent goes through nothing. _bump keeps what stops it.
func _passes(ahead: Vector3) -> bool:
	var from := frame * (_bent[1] * size) + ahead
	for i in [2, 3, 4]:
		var to := frame * ((_bent[i] if i < 4 else _bent[4].lerp(_bent[3], 0.2)) * size) + ahead
		_bump = _hit(from, to)
		if _bump:
			return false
		from = to
	return true


## The body leans onto the plane of its feet with a little spring. It rears up no farther than the abdomen has room above the ground.
func _tilt(up: Vector3, heart: Vector3, yaw: float, delta: float) -> void:
	var before := _lean
	var want := (_plane * 0.72 + up * 0.28).normalized()
	var steps := maxi(1, ceili(delta * 120.0))
	for i in steps:
		_leaning += (_lean.cross(want) * 210.0 - _leaning * 23.0) * delta / steps
		var turn := _leaning.length() * delta / steps
		if turn > 0.00001:
			_lean = _lean.rotated(_leaning.normalized(), turn).normalized()
	var rise := asin(clampf((Quaternion(Vector3.UP, _lean) * Vector3(sin(yaw), 0, cos(yaw))).y, -1.0, 1.0))
	if rise > REARED and not aloft:
		var under := _hit(heart, heart + Vector3.DOWN * 2.0 * size)
		var most: float = REARED + 0.9 * ((heart.y - under.position.y) / size - HEART) if under else PI
		if rise > most:
			_lean = _lean.slerp(Vector3.UP, 1.0 - most / rise)
			_leaning = Vector3.ZERO
	var turned := before.angle_to(_lean)
	if turned > TOPPLE * delta:
		_lean = before.slerp(_lean, TOPPLE * delta / turned)


## Fits a plane through the footholds. Its slope is where the body will lean, its height is where it rides.
func _ride(up: Vector3, delta: float) -> void:
	var inverse := frame.affine_inverse()
	var rows := Basis(Vector3.ZERO, Vector3(0, 0.03, 0), Vector3(0, 0, 0.03))
	var right := Vector3.ZERO
	var sum := 0.0
	for leg in legs:
		if leg.down:
			var p := inverse * leg.spot / size
			var w := 1.0 if leg.swing >= 1.0 else 0.6
			var row := Vector3(1, p.z, p.x) * w
			rows.x += row
			rows.y += row * p.z
			rows.z += row * p.x
			right += row * p.y
			sum += w
	var want := 0.0
	var uneven := 0.0
	_plane = up
	if sum > 2.5:
		var fit := rows.inverse() * right
		want = clampf(fit.x, -0.3, 0.35)
		_plane = (frame.basis * Vector3(-fit.z, 1.0, -fit.y)).normalized()
		for leg in legs:
			if leg.down:
				var p := inverse * leg.spot / size
				uneven = maxf(uneven, absf(p.y - fit.x - fit.y * p.z - fit.z * p.x))
		var apart := up.angle_to(_plane)
		if apart > 0.9:
			_plane = up.slerp(_plane, 0.9 / apart)
	_rough = lerpf(_rough, smoothstep(0.05, 0.3, uneven), 1.0 - exp(-8.0 * delta))
	want -= crouch
	var under := _hit(_seat + frame.basis.y * _tall * size, _seat - frame.basis.y * 0.3 * size)
	if under:
		want = maxf(want, (under.position - frame.origin).dot(frame.basis.y) / size + BELLY - _tall)
	_sink = (_seat - frame.origin).dot(frame.basis.y) / size
	var steps := maxi(1, ceili(delta * 120.0))
	for i in steps:
		_sinking += ((want - _sink) * 330.0 - _sinking * 26.0) * delta / steps
		_sink += _sinking * delta / steps
	_sink = clampf(_sink, -0.42, 0.45)
	_seat = frame.origin + frame.basis.y * _sink * size


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	for leg in legs:
		var up := skeleton.get_bone_global_pose(leg.bones[4]).origin.y - leg.low
		leg.raised = leg.raised + delta if up > (0.03 if leg.raised > 0.0 else LIFTED) else 0.0
	var place := skeleton.global_transform
	_pose = skeleton.get_bone_global_pose(_body)
	_pose.origin.y += _sink
	skeleton.set_bone_global_pose(_body, _pose)
	for end in _ends:
		_clear(skeleton, place, end, delta)
	for leg in legs:
		if leg.weight <= 0.0:
			for i in 5:
				leg.joints[i] = place * skeleton.get_bone_global_pose(leg.bones[i]).origin
		else:
			_bend(skeleton, place, leg, delta)


## Lifts or lowers the head or the abdomen when it would touch something.
func _clear(skeleton: Skeleton3D, place: Transform3D, end: Dictionary, delta: float) -> void:
	var pose := skeleton.get_bone_global_pose(end.bone)
	var side := signf(pose.basis.y.z)
	var turn := 0.0
	var form: CapsuleShape3D = end.form
	_touch.shape = form
	var tries := 16 if side > 0.0 else 18
	for i in tries + 1:
		if i == tries:
			var free := side > 0.0 and _hit(place * pose.origin, place * (pose.origin + pose.basis.y.normalized() * form.height / size)).is_empty()
			turn = 0.0 if free else 1.4
			break
		turn = (0.12 if i % 2 else -0.12) * ceilf(i / 2.0) if i < 9 else 0.12 * (i - 4)
		var turned := Basis(Vector3.LEFT, turn * side) * pose.basis.orthonormalized()
		_touch.transform = Transform3D(place.basis.orthonormalized() * turned, place * (pose.origin + turned.y * form.height / size / 2))
		if _space.intersect_shape(_touch, 1).is_empty() and _hit(place * _pose.origin, _touch.transform.origin).is_empty():
			_touch.transform.origin += _ahead
			if _space.intersect_shape(_touch, 1).is_empty():
				break
	end.up = lerpf(end.up, turn, 1.0 - exp((-42.0 if absf(turn) > absf(end.up) else -14.0) * delta))
	if absf(end.up) > 0.005:
		pose.basis = Basis(Vector3.LEFT, end.up * side) * pose.basis
		skeleton.set_bone_global_pose(end.bone, pose)
	end.at = place * (pose.origin + pose.basis.y.normalized() * form.height / size / 2)


func _bend(skeleton: Skeleton3D, place: Transform3D, leg: Leg, delta: float) -> void:
	var inverse := place.affine_inverse()
	var at := leg.spot
	var normal := leg.normal
	if leg.planted() and (absf(_strain(leg, at) - 0.6) > 0.395 or _moving and not _manage(leg, at, normal, Vector3.ZERO)):
		_lift(leg)
	if leg.swing < 1.0:
		var t := leg.swing * leg.swing * (3.0 - 2.0 * leg.swing)
		var over := (leg.from_normal + leg.normal + frame.basis.y * 0.5).normalized()
		at = leg.from.lerp(leg.spot, t) + over * leg.high * size * _tall * sin(PI * leg.swing)
		normal = leg.from_normal.slerp(leg.normal, t) if leg.from_normal.dot(leg.normal) > -0.95 else over
	leg.hold = leg.hold.move_toward(HOLDS[leg.pick], 9.0 * delta)
	var solved: Array[Basis]
	for attempt in 5:
		var facing := (inverse.basis * normal).normalized()
		var toe := inverse * at + facing * BALL
		solved = _solve(leg, _pose, toe, facing, leg.hold)
		if leg.swing >= 1.0 and not _moving or _passes(Vector3.ZERO):
			break
		var stop := _bump
		if _manage(leg, at, normal, Vector3.ZERO):
			leg.hold = HOLDS[leg.pick]
			solved = _solve(leg, _pose, toe, facing, leg.hold)
			break
		if attempt < 3:
			at += stop.normal * (0.08 * size + maxf(0.0, (stop.position - at).dot(stop.normal)))
		else:
			at = place * (_pose * leg.joint + leg.side * 0.3 * _tall - Vector3.UP * 0.32 * _tall)
			normal = frame.basis.y
	if not leg.planted() and leg.claw != Vector3.INF:
		var way := _pose.affine_inverse() * _bent[4] - leg.claw
		if way.length() > SWIFT * delta:
			var facing := (inverse.basis * normal).normalized()
			solved = _solve(leg, _pose, _pose * (leg.claw + way.limit_length(SWIFT * delta)), facing, leg.hold)
	leg.claw = _pose.affine_inverse() * _bent[4]
	var above := _pose.basis
	for i in 5:
		var turned := (above.inverse() * solved[i] * leg.fix[i]).get_rotation_quaternion()
		if leg.weight < 1.0:
			turned = skeleton.get_bone_pose_rotation(leg.bones[i]).slerp(turned, leg.weight)
		skeleton.set_bone_pose_rotation(leg.bones[i], turned)
		above = above * Basis(turned)
		leg.joints[i] = place * _bent[i]


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z).normalized()


## Bends one leg so that its claw stands at a place, all in the space of the skeleton. Returns the bases of the five bones; _bent keeps the joints.
func _solve(leg: Leg, body: Transform3D, toe: Vector3, normal: Vector3, hold: Vector2) -> Array[Basis]:
	var hip := body * leg.hip
	var swung := clampf(leg.side.signed_angle_to(_flat(toe - hip), Vector3.UP), -1.0, 1.0) * 0.45
	var lean := (body.basis * leg.lean).normalized().rotated(Vector3.UP, swung)
	var joint := hip + lean * leg.coxa
	var flat := Vector3(toe.x - joint.x, 0, toe.z - joint.z)
	var out := (flat + leg.side * (0.3 * _tall - minf(flat.dot(leg.side), 0.0))).normalized()
	var across := out.cross(Vector3.UP)
	var face := Vector2(normal.y, normal.dot(out))
	face = face.normalized() if face.length() > 0.2 else Vector2(1, 0)
	var along := out * face.x - Vector3.UP * face.y
	var off := Vector3.UP * face.x + out * face.y
	var slant := leg.slant + hold.y
	var ankle := toe + (off * sin(slant) - along * cos(slant)) * leg.tarsus
	var span := clampf(ankle.distance_to(joint), (leg.femur + leg.tibia) * FOLDED, (leg.femur + leg.tibia) * 0.985)
	if not is_equal_approx(span, ankle.distance_to(joint)):
		ankle = _bridge(joint, toe, ankle, span, leg.tarsus)
	var gap := ankle - joint
	var far := gap.length()
	var way := gap / far if far > 0.001 else Vector3.DOWN
	var bend := acos(clampf((leg.femur * leg.femur + far * far - leg.tibia * leg.tibia) / (2.0 * leg.femur * far), -1.0, 1.0))
	var turned := across.slide(way).normalized()
	if hold.x != 0.0:
		turned = turned.rotated(way, hold.x)
	var thigh := way * cos(bend) + turned.cross(way) * sin(bend)
	var knee := joint + thigh * leg.femur
	ankle = joint + way * far
	var shin := (ankle - knee).normalized()
	var foot := (toe - ankle).normalized()
	_bent[0] = hip
	_bent[1] = joint
	_bent[2] = knee
	_bent[3] = ankle
	_bent[4] = ankle + foot * leg.tarsus
	return [_bone(across, lean), _bone(turned, thigh), _bone(turned, shin), _bone(turned, foot), _bone(across, along)]


## A leg at either end of its reach turns the foot, so that the ankle lies as far from the first joint as thigh and shin allow.
static func _bridge(joint: Vector3, toe: Vector3, ankle: Vector3, span: float, tarsus: float) -> Vector3:
	var line := toe - joint
	var far := maxf(line.length(), 0.001)
	line /= far
	if far >= span + tarsus or far <= absf(span - tarsus):
		return joint + line * span * (1.0 if far >= span + tarsus or span > tarsus else -1.0)
	var part := (span * span - tarsus * tarsus + far * far) / (2.0 * far)
	return joint + line * part + (ankle - joint).slide(line).normalized() * sqrt(maxf(0.0, span * span - part * part))


static func _bone(across: Vector3, along: Vector3) -> Basis:
	var x := (across - along * across.dot(along)).normalized()
	return Basis(x, along, x.cross(along))
