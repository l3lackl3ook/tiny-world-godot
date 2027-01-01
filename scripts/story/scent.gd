class_name Scent
extends MultiMeshInstance3D
## The smell trail ants follow: drops on the floor towards the next goal.

const COUNT := 26
const SPACING := 1.7

var _spots := PackedVector3Array()
var _clock := 0.0


func _ready() -> void:
	var drop := QuadMesh.new()
	drop.size = Vector2(0.62, 0.62)
	drop.orientation = PlaneMesh.FACE_Y
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/scent.gdshader")
	drop.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = drop
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lays the drops at fixed distances from the goal, so that they stay in place while the ant walks along them.
func lead(path: PackedVector3Array) -> void:
	_spots.clear()
	var left := 0.0
	for i in range(1, path.size()):
		left += path[i - 1].distance_to(path[i])
	var run := 0.0
	var next := fposmod(left, SPACING) + SPACING
	for i in range(1, path.size()):
		var gap := path[i - 1].distance_to(path[i])
		while run + gap >= next and next < left - 1.4 and _spots.size() < COUNT:
			_spots.append(_on_top(path[i - 1].lerp(path[i], (next - run) / gap)))
			next += SPACING
		run += gap


func _on_top(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN, 3))
	return hit.position if hit else at


func _process(delta: float) -> void:
	_clock += delta
	for i in _spots.size():
		var fade := (1.0 - 0.8 * i / COUNT) * (0.6 + 0.4 * sin(_clock * 3.4 - i * 0.6))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _spots[i] + Vector3.UP * 0.05))
		multimesh.set_instance_color(i, Color(1, 1, 1, fade))
	multimesh.visible_instance_count = _spots.size()
