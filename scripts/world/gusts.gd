class_name Gusts
extends Node3D
## The vacuum cleaner breathes out in gusts across the corner of the rug.

const MOUTH := Vector3(120.0, 1.5, -66.0)
const WAY := Vector3(0.86, 0, 0.51)
const REACH := 26.0
const PUSH := 6.4

var active := false
var tik: Tik

var _clock := 0.0
var _dust := GPUParticles3D.new()


func _ready() -> void:
	position = MOUTH
	var fly := ParticleProcessMaterial.new()
	fly.direction = WAY
	fly.spread = 13.0
	fly.initial_velocity_min = 13.0
	fly.initial_velocity_max = 22.0
	fly.gravity = Vector3.ZERO
	fly.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	fly.emission_sphere_radius = 2.0
	fly.scale_min = 0.5
	fly.scale_max = 1.5
	fly.turbulence_enabled = true
	fly.turbulence_noise_strength = 1.2
	_dust.process_material = fly
	_dust.draw_pass_1 = _streak()
	_dust.amount = 130
	_dust.lifetime = 1.5
	_dust.emitting = false
	_dust.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 30, 60))
	add_child(_dust)


func blowing() -> bool:
	return active and fmod(_clock, 4.6) > 2.4


func _process(delta: float) -> void:
	_clock += delta
	var on := blowing()
	if on and not _dust.emitting:
		Sound.play("gust", global_position)
	_dust.emitting = on
	tik.wind = Vector3.ZERO
	if not on:
		return
	var gap := tik.global_position - position
	var along := gap.dot(WAY)
	var aside := (gap - WAY * along).length()
	if along > -2.0 and along < REACH and aside < 6.0 + along * 0.2:
		tik.wind = WAY * PUSH * (1.0 - along / REACH * 0.6)


func _streak() -> Mesh:
	var made := QuadMesh.new()
	made.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.93, 0.88, 0.78, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.material = m
	return made
