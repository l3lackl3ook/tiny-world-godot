class_name Tik
extends Node3D
## The player's ant: camera-relative walking on every surface that holds him, short hops, things in his jaws and things he drags.

const WALK := 4.4
const RUN := 8.8
const LEAP := 7.0
const HELD := {"leaf_mint": 1.5, "letter": 1.3, "wing_scale": 1.1, "fibre": 1.2}

var view: AntCamera
var crawler: Crawler
var speed := 0.0
var held := true
var hidden := false
var wind := Vector3.ZERO
## How little light reaches this place: 1 under furniture. A faint glow then keeps the way readable.
var shade := 0.0

var feet: Footing

var _model: Node3D
var _player: AnimationPlayer
var _clip := ""
var _flat := Vector3.ZERO
var _grace := 0.0
var _eager := 0.0
var _still := 0.0
var _quiet := 0.0
var _burden := 0.0
var _face := 0
var _laden := false
var _hand: BoneAttachment3D
var _shove := AnimatableBody3D.new()
var _reach := PhysicsShapeQueryParameters3D.new()
var _glow := OmniLight3D.new()
var _rods: Array[Node3D] = []
var _tails: Array[Vector3] = []


func _ready() -> void:
	name = "Tik"
	crawler = Crawler.new(get_world_3d().direct_space_state)
	_model = (load("res://assets/models/tik.glb") as PackedScene).instantiate()
	CreatureSkin.dress(_model)
	add_child(_model)
	_model.add_child(CreatureSkin.contact(1.0))
	_player = _model.find_child("AnimationPlayer") as AnimationPlayer
	feet = Footing.add(_model, 1.0)
	feet.guard("gaster", 0.66, 0.2)
	_face = feet.guard("head", 0.42, 0.15)
	feet.touched.connect(_tap)
	crawler.landed.connect(func(hard: float) -> void:
		feet.bump(hard)
		Sound.play("step", global_position, clampf(1.1 - hard * 0.04, 0.6, 1.0)))
	_hand = BoneAttachment3D.new()
	(_model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(_hand)
	_hand.bone_name = "carry"
	_add_shove()
	_glow.position = Vector3(0, 2.2, -1.2)
	_glow.light_color = Color("ffd3a6")
	_glow.light_energy = 0.0
	_glow.light_specular = 0.15
	_glow.omni_range = 15.0
	_glow.omni_attenuation = 1.4
	add_child(_glow)
	play("idle")


## The part of his body that pushes loose things along.
func _add_shove() -> void:
	var form := CapsuleShape3D.new()
	form.radius = 0.34
	form.height = 1.5
	var holder := CollisionShape3D.new()
	holder.shape = form
	holder.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.42, 0.05))
	_shove.sync_to_physics = false
	_shove.collision_layer = Props.ANT
	_shove.collision_mask = 0
	_shove.add_child(holder)
	_model.add_child(_shove)
	_reach.shape = SphereShape3D.new()
	(_reach.shape as SphereShape3D).radius = 0.5
	_reach.collision_mask = Props.LOOSE


## Weight of the loose things that he is pushing with his head.
func _weigh(delta: float) -> void:
	var mass := 0.0
	if _flat.length() > 0.5:
		_reach.transform.origin = crawler.heart + crawler.turn() * _flat.normalized() * 0.55
		for hit in get_world_3d().direct_space_state.intersect_shape(_reach, 6):
			mass += (hit.collider as RigidBody3D).mass
	_burden = lerpf(_burden, mass, 1.0 - exp(-12.0 * delta))


func put(at: Vector3, degrees: float) -> void:
	crawler.put(at)
	rotation.y = deg_to_rad(degrees)
	_flat = Vector3.ZERO
	global_position = crawler.foot()
	crawler.nose = Vector3(0, 0.6, 0)
	_model.global_transform = feet.settle(crawler.heart, crawler.up, rotation.y)


## The middle of his body, which the camera follows.
func middle() -> Vector3:
	return crawler.heart + crawler.up * 0.55


## Shows what the ant holds in its jaws; an empty name lets go.
func carry(prop: String) -> void:
	for old: Node in _hand.get_children() + _rods:
		old.queue_free()
	_rods.clear()
	_tails.clear()
	_laden = not prop.is_empty()
	if prop.is_empty():
		return
	var held_mesh := MeshInstance3D.new()
	held_mesh.mesh = Props.mesh(prop)
	var box := held_mesh.mesh.get_aabb()
	held_mesh.scale = Vector3.ONE * (HELD.get(prop, 0.85) / maxf(box.size.x, maxf(box.size.y, box.size.z)))
	held_mesh.position = -box.get_center() * held_mesh.scale.x + Vector3(0, 0.12, 0)
	_hand.add_child(held_mesh)


## Takes a long thing by its end and pulls it along the floor.
func drag(rod: Node3D) -> void:
	_rods.append(rod)
	_tails.append(rod.global_position)


## A stalk hangs between his grip and the ground: it rides over whatever lies under it and drops back behind.
func _pull_rods(delta: float) -> void:
	for i in _rods.size():
		var box := (_rods[i] as MeshInstance3D).mesh.get_aabb()
		var size := _rods[i].scale.x
		var half := box.size.z * size / 2
		var grip := _model.global_transform * Vector3((1 - i) * 0.75, 0.55, -0.9)
		var back := _tails[i] - grip
		back.y = 0.0
		back = back.normalized() if back.length() > 0.01 else -_model.global_basis.z.slide(Vector3.UP).normalized()
		var end := grip + back * half * 2.0
		var low := -INF
		for part: float in [0.3, 0.55, 0.8, 1.0]:
			var under := _ground_under(grip.lerp(end, part)) + 0.3
			low = maxf(low, (under - grip.y * (1.0 - part)) / part)
		end.y = maxf(low, _tails[i].y - 9.0 * delta)
		_tails[i] = end
		var along := (end - grip).normalized()
		_rods[i].global_basis = Basis.looking_at(along).scaled_local(Vector3.ONE * size)
		_rods[i].global_position = grip + along * half - _rods[i].global_basis * box.get_center()


func _ground_under(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 9.0, Crawler.WORLD))
	return hit.position.y if hit else at.y


func play(clip: String, rate := 1.0) -> void:
	if clip != _clip:
		_clip = clip
		_player.play(clip, 0.14)
	_player.speed_scale = rate


func talk(on: bool) -> void:
	play("talk" if on else "idle")


func look_at_spot(at: Vector3, delta: float) -> void:
	var way := at - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-8.0 * delta))


func _process(delta: float) -> void:
	var wish := _wish()
	if feet.end_at(_face) != Vector3.INF:
		crawler.nose = feet.end_at(_face) - crawler.heart
	_weigh(delta)
	var pace := (RUN if Input.is_action_pressed("run") else WALK) * (1.0 - 0.09 * _rods.size()) / (1.0 + 0.3 * _burden)
	_flat = _flat.move_toward(wish * pace, (42.0 if crawler.holding else 13.0) * delta)
	_grace = 0.12 if crawler.holding else _grace - delta
	_eager = 0.13 if not held and Input.is_action_just_pressed("jump") else _eager - delta
	if _eager > 0.0 and _grace > 0.0:
		_grace = 0.0
		_eager = 0.0
		crawler.hop(LEAP)
		Sound.play("hop", global_position)
	crawler.strength = 1.0 - 0.15 * _rods.size() - 0.2 * float(_laden)
	crawler.move(_flat, wind, delta)
	speed = crawler.velocity.length()
	var before := rotation.y
	if _flat.length() > 0.4:
		rotation.y = lerp_angle(rotation.y, atan2(_flat.x, _flat.z), 1.0 - exp(-13.0 * delta))
	if crawler.heart.y < -6.0:
		put(Vector3(global_position.x, 1.0, global_position.z), rad_to_deg(rotation.y))
	global_position = crawler.foot()
	_pose(delta)
	feet.clip = _clip
	feet.aloft = not crawler.holding
	var low := 0.3 * smoothstep(12.0, 55.0, rad_to_deg(crawler.up.angle_to(Vector3.UP))) + (0.07 if speed > 6.0 else 0.0)
	feet.crouch = lerpf(feet.crouch, low, 1.0 - exp(-9.0 * delta))
	_model.global_transform = feet.walk(crawler.heart, crawler.up, rotation.y, crawler.velocity, angle_difference(before, rotation.y) / delta, crawler.slip, delta)
	_quiet += delta
	_pull_rods(delta)
	RenderingServer.global_shader_parameter_set("ant", global_position)
	_glow.light_energy = lerpf(_glow.light_energy, 1.5 * shade, 1.0 - exp(-2.5 * delta))
	CreatureSkin.veil(_model, get_viewport().get_camera_3d().global_position, 1.0)


## Three feet land together and make one sound.
func _tap(at: Vector3) -> void:
	if _quiet > 0.07:
		_quiet = 0.0
		Sound.play("step", at)


func _wish() -> Vector3:
	if held:
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var ahead := view.forward()
	return (ahead.cross(Vector3.UP) * stick.x - ahead * stick.y).limit_length()


func _pose(delta: float) -> void:
	if not crawler.holding and _grace < 0.05:
		play("air")
	elif _flat.length() > 0.35 and speed > 0.3:
		var clip := "run" if speed > 6.0 else "walk"
		play(clip, clampf(speed / Creature.gait("tik", clip), 0.5, 1.8))
	elif _clip != "talk" or not held:
		_still += delta
		play("groom" if fmod(_still, 13.0) > 9.5 else "idle")
		return
	_still = 0.0
