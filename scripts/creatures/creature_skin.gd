class_name CreatureSkin
extends RefCounted

const FOLDER := "res://assets/models/textures/"

const LAYER := 2

static var skins := {}
static var blot: GradientTexture2D


static func dress(model: Node3D) -> void:
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.layers = LAYER
		for i in node.mesh.get_surface_count():
			var source := node.mesh.surface_get_material(i)
			if source:
				node.set_surface_override_material(i, material(source.resource_name))


static func material(name: String) -> BaseMaterial3D:
	if skins.has(name):
		return skins[name]
	var made := ORMMaterial3D.new()
	made.albedo_texture = _texture(name + "_albedo")
	made.orm_texture = _texture(name + "_orm")
	made.normal_enabled = true
	made.normal_texture = _texture(name + "_normal")
	made.ao_light_affect = 0.25
	made.rim_enabled = true
	made.rim = 0.22
	made.rim_tint = 0.65
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var glow := _texture(name + "_emission")
	if glow:
		made.emission_enabled = true
		made.emission_texture = glow
		made.emission_energy_multiplier = 2.2
	if name.ends_with("_wing"):
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		made.backlight_enabled = true
		made.backlight = Color(0.55, 0.42, 0.28)
		made.clearcoat_enabled = true
		made.clearcoat = 0.4
	skins[name] = made
	return made


## Makes a body thin out when the camera comes so near that it would fill the view.
static func veil(model: Node3D, eye: Vector3, size: float) -> void:
	var gap := eye.distance_to(model.global_position + Vector3.UP * 0.55 * size)
	var clear := snappedf(clampf(inverse_lerp(1.75 * size, 1.15 * size, gap), 0.0, 1.0) * 0.92, 0.04)
	if clear == model.get_meta("veil", 0.0):
		return
	model.set_meta("veil", clear)
	for node: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		node.transparency = clear


## The soft dark patch under a body that keeps it on the ground where no sun reaches.
static func contact(size: float) -> Decal:
	if blot == null:
		var fall := Gradient.new()
		fall.offsets = [0.0, 0.45, 1.0]
		fall.colors = [Color(0.03, 0.015, 0.0, 0.85), Color(0.03, 0.015, 0.0, 0.42), Color(0.03, 0.015, 0.0, 0.0)]
		blot = GradientTexture2D.new()
		blot.gradient = fall
		blot.fill = GradientTexture2D.FILL_RADIAL
		blot.fill_from = Vector2(0.5, 0.5)
		blot.fill_to = Vector2(1.0, 0.5)
		blot.width = 128
		blot.height = 128
	var made := Decal.new()
	made.texture_albedo = blot
	made.size = Vector3(1.5, 1.6, 2.2) * size
	made.cull_mask = 1
	made.modulate.a = 0.8
	if OS.has_feature("web"):
		made.add_child(_patch(made.size))
	return made


## The Compatibility renderer draws no decals, so the web build lays a flat patch instead.
static func _patch(size: Vector3) -> MeshInstance3D:
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.albedo_texture = blot
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(size.x, size.z)
	sheet.material = skin
	var made := MeshInstance3D.new()
	made.mesh = sheet
	made.position.y = 0.03
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


static func _texture(name: String) -> Texture2D:
	for ending in [".jpg", ".png"]:
		if ResourceLoader.exists(FOLDER + name + ending):
			return load(FOLDER + name + ending)
	return null
