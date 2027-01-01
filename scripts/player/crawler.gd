class_name Crawler
extends RefCounted
## How an ant gets about: a small ball that clings to the real surfaces of the house. What it feels around it decides where up is, how fast it climbs and whether it slips.

signal landed(hard: float)

const RADIUS := 0.5
## His back and head reach this much higher than the ball.
const BACK := 0.36
const FEEL := 1.25
const GRASP := 0.4
const HEAD := 0.24
## Nothing notices when he is this little inside something.
const SKIN := 0.03
const STEP := 0.1
## Farthest he moves at once, however hard something pushes.
const LEAP := 0.15
const GRAVITY := 18.0
const WORLD := Props.BIG | Props.CLUTTER
const HIGHEST := 8.0
const SLIDE := 1.7
## Seconds that his pads cling to something smooth and steep before they let go.
const PADS := 0.55

## Steepest slope in degrees that feet hold on: rough sugar, and wet glass.
const ROUGH_HOLD := 112.0
const SLICK_HOLD := 28.0

## Middle of the ball. The feet stand at foot().
var heart := Vector3.ZERO
var up := Vector3.UP
var holding := true
var velocity := Vector3.ZERO
var slip := Vector3.ZERO
## 1 while the feet hold, 0 where the surface is too steep for its smoothness.
var grip := 1.0
var slick := 0.0
## How much of the climbing pace is left under a load.
var strength := 1.0
## His head, seen from the heart. Whatever it bumps into he rears up against.
var nose := Vector3(0, 0.6, 0)

var _space: PhysicsDirectSpaceState3D
var _ball := SphereShape3D.new()
var _trunk := CapsuleShape3D.new()
var _touch := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _feelers := PackedVector3Array([Vector3.DOWN])
var _want := Vector3.UP
var _slope := Vector3.UP
var _limit := HIGHEST
var _lost := 0.0
var _bump := Vector3.ZERO
var _stop := Vector3.ZERO
var _pads := PADS
var _slipping := false
var _hopped := 0.0


func _init(space: PhysicsDirectSpaceState3D) -> void:
	_space = space
	_trunk.radius = RADIUS
	_trunk.height = RADIUS * 2.0 + BACK
	_ray.collision_mask = WORLD
	for ring: Array in [[35.0, 6], [65.0, 8], [92.0, 8]]:
		for i: int in ring[1]:
			_feelers.append(Vector3.DOWN.rotated(Vector3.RIGHT, deg_to_rad(ring[0])).rotated(Vector3.UP, TAU * (i + 0.5 * float(ring[0] == 65.0)) / ring[1]))


func put(at: Vector3) -> void:
	heart = at + Vector3.UP * (RADIUS + 0.02)
	up = Vector3.UP
	_want = up
	_slope = up
	holding = true
	slip = Vector3.ZERO
	velocity = Vector3.ZERO
	grip = 1.0


func foot() -> Vector3:
	return heart - up * RADIUS


## Turns a direction on level ground into the same direction on the surface he stands on.
func turn() -> Quaternion:
	return Quaternion(Vector3.UP, up)


func hop(strong: float) -> void:
	velocity += (up + Vector3.UP).normalized() * strong
	holding = false
	_hopped = 0.1


## flat: the pace he wants, as if the world were level. push: what the air does to him.
func move(flat: Vector3, push: Vector3, delta: float) -> void:
	var before := heart
	if holding:
		_crawl(turn() * flat, push, delta)
	if holding:
		velocity = (heart - before) / delta
	else:
		_fall(flat + push, delta)
	_sense(delta)


func _crawl(way: Vector3, push: Vector3, delta: float) -> void:
	var rise := way.normalized().y
	if rise > 0.0:
		way *= lerpf(1.0, 0.52 * strength, rise) * lerpf(0.1, 1.0, grip) * clampf((_limit - heart.y) / 1.2, 0.0, 1.0)
	else:
		way *= lerpf(1.0, 0.7, -rise)
	way *= lerpf(0.5, 1.0, clampf(up.dot(_want) * 2.0 - 1.0, 0.0, 1.0))
	var down := Vector3.DOWN.slide(_slope).normalized()
	slip = slip.move_toward(down * SLIDE * (1.0 - grip), (7.0 if grip < 1.0 else 24.0) * delta)
	way += slip + push.slide(up)
	var steps := maxi(1, ceili(way.length() * delta / STEP))
	_bump = Vector3.ZERO
	_stop = Vector3.ZERO
	for i in steps:
		var before := heart
		var deep := _depth()
		heart += way * delta / steps
		_part(-way.normalized())
		_mind_head(-way.normalized())
		_cling(way.normalized(), delta / steps)
		heart = before + (heart - before).limit_length(LEAP)
		if _depth() > maxf(deep, SKIN):
			heart = before


## How far the body or the head is inside something.
func _depth() -> float:
	var trunk := _overlap()
	var head := _nose()
	return maxf(0.0 if trunk.is_empty() else RADIUS - trunk.gap.length(), 0.0 if head.is_empty() else HEAD - head.gap.length())


## Moves the body out of everything solid that it overlaps. back: the way out from under something that hangs over him.
func _part(back: Vector3) -> Dictionary:
	var first := {}
	for i in 4:
		var hit := _overlap()
		if hit.is_empty():
			break
		var gap: Vector3 = hit.gap
		var out := _upright(hit.normal, back)
		var along := gap.dot(out)
		heart += out * minf(sqrt(maxf(0.0, along * along + RADIUS * RADIUS - gap.length_squared())) - along + 0.0005, 0.15)
		if first.is_empty():
			first = hit
			_stop = hit.point - heart
	return first


func _nose() -> Dictionary:
	_ball.radius = HEAD
	_touch.shape = _ball
	_touch.collision_mask = WORLD
	_touch.transform = Transform3D(Basis.IDENTITY, heart + nose)
	var hit := _space.get_rest_info(_touch)
	if not hit.is_empty():
		hit.gap = heart + nose - hit.point
	return hit


func _mind_head(back: Vector3) -> void:
	var hit := _nose()
	if hit.is_empty():
		return
	var gap: Vector3 = hit.gap
	var out := _upright(gap.normalized(), back)
	heart += out * minf(HEAD - gap.length(), 0.12)
	_ray.from = heart + nose
	_ray.to = hit.point - gap.normalized() * 0.1
	var seen := _space.intersect_ray(_ray)
	_bump = out * (1.0 - 0.8 * Props.slick(seen) if seen else 1.0)


## Whatever hangs over him counts as a wall. He climbs round its edge and never crawls into the wedge below it.
func _upright(normal: Vector3, back: Vector3) -> Vector3:
	if not holding or normal.dot(up) > -0.05:
		return normal
	var level := normal.slide(up)
	if level.length() < 0.2:
		level = back.slide(up)
	return level.normalized() if level.length() > 0.01 else normal


## Holds on to the nearest surface. One that he is leaving behind loses to the ground below him.
func _cling(ahead: Vector3, delta: float) -> void:
	var hit := _nearest(RADIUS + GRASP, WORLD)
	if hit.is_empty() or grip <= 0.0 and _slope.y < -0.2:
		_lost += delta
		holding = _lost < 0.06
		return
	_lost = 0.0
	var way: Vector3 = hit.normal
	var gap := heart.distance_to(hit.point) - RADIUS
	if way.dot(up) < 0.64 and way.dot(ahead) > 0.1:
		_ray.from = heart
		_ray.to = heart - up * (RADIUS + GRASP)
		var under := _space.intersect_ray(_ray)
		if under:
			way = up
			gap = heart.distance_to(under.position) - RADIUS
	if gap > 0.0:
		heart -= way * minf(gap, 5.0 * delta)


func _fall(flat: Vector3, delta: float) -> void:
	_hopped -= delta
	velocity.x = move_toward(velocity.x, flat.x, 13.0 * delta)
	velocity.z = move_toward(velocity.z, flat.z, 13.0 * delta)
	velocity.y -= GRAVITY * delta
	var steps := maxi(1, ceili(velocity.length() * delta / STEP))
	for i in steps:
		heart += velocity * delta / steps
		var hit := _part(Vector3.ZERO)
		if hit.is_empty() or velocity.dot(hit.normal) >= 0.0:
			continue
		var hard := -velocity.dot(hit.normal)
		var on: CollisionObject3D = instance_from_id(hit.collider_id)
		if _hopped <= 0.0 and on.collision_layer & WORLD and hit.normal.y > -0.2:
			holding = true
			_lost = 0.0
			slip = Vector3.ZERO
			landed.emit(hard)
			return
		velocity += hit.normal * hard


func _nearest(radius: float, mask: int) -> Dictionary:
	_ball.radius = radius
	_touch.shape = _ball
	_touch.collision_mask = mask
	_touch.transform = Transform3D(Basis.IDENTITY, heart)
	var hit := _space.get_rest_info(_touch)
	if not hit.is_empty():
		hit.normal = (heart - hit.point).normalized()
	return hit


## What cuts deepest into the body, seen from the point of its axis that is nearest to it.
func _overlap() -> Dictionary:
	_touch.shape = _trunk
	_touch.collision_mask = WORLD | Props.FENCE
	_touch.transform = Transform3D(Basis(turn()), heart + up * BACK / 2)
	var hit := _space.get_rest_info(_touch)
	if not hit.is_empty():
		hit.gap = heart + up * clampf((hit.point - heart).dot(up), 0.0, BACK) - hit.point
		hit.normal = hit.gap.normalized()
	return hit


## Feels the surfaces all around. Near ones count most, and an edge counts with the direction to it, so the way over a rim is round.
func _sense(delta: float) -> void:
	var turned := turn()
	var lean := Vector3.ZERO
	var slope := Vector3.ZERO
	var smooth := 0.0
	var sum := 0.0
	var limit := HIGHEST
	_ray.from = heart
	for i in _feelers.size() + int(_stop != Vector3.ZERO):
		var way := turned * _feelers[i] if i < _feelers.size() else _stop.normalized()
		_ray.to = heart + way * FEEL
		var hit := _space.intersect_ray(_ray)
		if hit.is_empty():
			continue
		var near := 1.0 - heart.distance_to(hit.position) / FEEL
		near *= near * (3.0 if i == _feelers.size() else 1.0)
		var glossy := Props.slick(hit)
		lean += (_upright(hit.normal, -way) - way) * near * lerpf(1.0, 0.25, glossy * smoothstep(0.94, 0.7, hit.normal.y))
		slope += hit.normal * near
		smooth += glossy * near
		sum += near
		limit = minf(limit, hit.collider.get_meta("limit", HIGHEST))
	if not holding or sum < 0.001 or lean.length() < 0.01:
		_want = Vector3.UP
		_lean(5.0, delta)
		_slipping = false
		_pads = PADS
		grip = 1.0
		return
	_limit = limit
	_slope = slope.normalized()
	slick = smooth / sum
	var hold := lerpf(ROUGH_HOLD, SLICK_HOLD, sqrt(slick))
	_want = (lean.normalized() + _bump * 0.9).normalized()
	_want = Vector3.UP.slerp(_want, minf(1.0, deg_to_rad(hold + 14.0) / maxf(_want.angle_to(Vector3.UP), 0.001)))
	var firm := maxf(_footing(), clampf((hold + 8.0 - rad_to_deg(acos(clampf(_slope.y, -1.0, 1.0)))) / 12.0, 0.0, 1.0))
	_pads = minf(PADS, _pads + 2.0 * delta) if firm > 0.9 else _pads - (1.0 - firm) * delta
	_slipping = _pads <= 0.0 or _slipping and firm < 0.95
	grip = 0.0 if _slipping else maxf(firm, minf(1.0, _pads / 0.25))
	_lean(14.0, delta)


## Nothing slips while his hind feet still stand on something level: 1 there, 0 where they have left it.
func _footing() -> float:
	_ray.from = heart
	_ray.to = heart + Vector3.DOWN * 1.15
	var hit := _space.intersect_ray(_ray)
	return 1.0 - smoothstep(0.95, 1.15, heart.y - hit.position.y) if hit and hit.normal.y > 0.88 else 0.0


func _lean(rate: float, delta: float) -> void:
	var angle := up.angle_to(_want)
	if angle > 0.0005:
		var axis := up.cross(_want)
		axis = axis.normalized() if axis.length() > 0.0001 else Vector3.RIGHT
		var before := up
		var deep := _depth() if holding else INF
		up = up.rotated(axis, minf(angle * (1.0 - exp(-rate * delta)), 7.0 * delta)).normalized()
		if holding and _depth() > maxf(deep, SKIN):
			up = before
