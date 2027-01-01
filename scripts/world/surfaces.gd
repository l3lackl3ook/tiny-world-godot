class_name Surfaces

const DIR := "res://assets/textures/"

const TABLE := {
	"tile": {"vertex": true, "tex": "tile", "uv": Vector2.ONE, "rough": 1.0, "fine": 5.0, "bump": 0.3},
	"tile_edge": {"tint": "a08a68", "rough": 0.7},
	"grout": {"tex": "grout", "size": 5.0, "world": true, "tint": "e8d6bd"},
	"grit": {"tint": "ffffff", "rough": 0.95, "vertex": true, "srgb": true},
	"boards": {"tex": "teak", "uv": Vector2.ONE, "tint": "c2a88e", "rough": 1.0, "fine": 4.0, "grain": true},
	"plaster": {"tex": "plaster", "size": 70.0, "world": true, "tint": "fbf1e0", "bump": 0.14},
	"skirting": {"tex": "paint", "size": 34.0, "world": true, "tint": "efe3cc", "bump": 0.5},
	"frame": {"tex": "paint", "size": 30.0, "world": true, "tint": "f1e8d6", "bump": 0.5},
	"sage": {"tex": "paint", "size": 30.0, "world": true, "tint": "93ad8f", "bump": 0.5},
	"oak": {"tex": "wood", "size": 12.0, "tint": "e2b67f", "fine": 4.0, "grain": true},
	"teak": {"tex": "wood", "size": 12.0, "tint": "c08a5c", "fine": 4.0, "grain": true},
	"bamboo": {"tex": "wood", "size": 8.0, "tint": "e8c878"},
	"brass": {"slick": 0.8, "tint": "d8a94f", "rough": 0.34, "metal": 1.0, "fine": 3.0},
	"steel": {"slick": 0.8, "tex": "steel", "size": 30.0, "tint": "eceeef", "metal": 0.35, "bump": 0.04},
	"wire": {"tex": "steel", "size": 30.0, "tint": "eceeef", "metal": 0.35, "bump": 0.04},
	"steel_dark": {"slick": 0.8, "tex": "steel", "size": 30.0, "tint": "5d5f61", "metal": 0.8, "bump": 0.10},
	"plastic_black": {"slick": 0.12, "tint": "1b1a1a", "rough": 0.42, "fine": 5.0},
	"plastic_white": {"slick": 0.12, "tint": "ece7da", "rough": 0.38, "fine": 5.0},
	"plastic_grey": {"slick": 0.12, "tint": "85868a", "rough": 0.45, "fine": 5.0},
	"plastic_red": {"slick": 0.12, "tint": "c4392b", "rough": 0.34, "fine": 5.0},
	"plastic_teal": {"slick": 0.12, "tint": "2f8d8a", "rough": 0.34, "fine": 5.0},
	"plastic_yellow": {"slick": 0.12, "tint": "f0b93a", "rough": 0.4, "fine": 5.0},
	"rubber_grey": {"tint": "4c4b4a", "rough": 0.85, "fine": 4.0},
	"rubber_navy": {"tint": "27406b", "rough": 0.78, "fine": 4.0},
	"rubber_red": {"tint": "b8382a", "rough": 0.78, "fine": 4.0},
	"glass": {"slick": 1.0, "tint": "f4fbf7", "alpha": 0.15, "rough": 0.03, "spec": 0.8},
	"glass_amber": {"slick": 1.0, "tint": "7a2f06", "alpha": 0.82, "rough": 0.05, "spec": 0.8, "light": "ff8a2a"},
	"pane": {"slick": 1.0, "tint": "eaf6f4", "alpha": 0.07, "rough": 0.02, "spec": 0.6},
	"ceramic": {"slick": 1.0, "tex": "ceramic", "uv": Vector2(2, -1), "rough": 0.13, "coat": 0.5},
	"glaze": {"slick": 1.0, "tint": "f3efe4", "rough": 0.13, "coat": 0.5},
	"terracotta": {"tex": "terracotta", "size": 15.0, "bump": 0.4},
	"concrete": {"tex": "stone", "size": 24.0, "tint": "e6e2d8", "world": true},
	"stone": {"tex": "stone", "size": 18.0, "world": true, "tint": "f2ead9"},
	"soil": {"tex": "soil", "size": 14.0, "world": true},
	"jute": {"tex": "jute", "size": 6.0},
	"linen_sand": {"tex": "linen", "size": 7.0, "tint": "ecdcc0"},
	"indigo": {"tex": "linen", "size": 7.0, "tint": "35508a"},
	"canvas_white": {"tex": "linen", "size": 4.0, "tint": "f5efe2"},
	"cloth_dark": {"tex": "linen", "size": 5.0, "tint": "343842"},
	"felt": {"tex": "linen", "size": 3.0, "tint": "dcc5a0"},
	"felt_dark": {"tex": "linen", "size": 3.0, "tint": "8d6a48"},
	"curtain": {"tex": "linen", "size": 9.0, "tint": "f6ead4", "thin": "c9a46a"},
	"lampshade": {"tex": "linen", "size": 6.0, "tint": "f4dcae", "thin": "ffb45c", "lamp": "ff9f45"},
	"check": {"tex": "check", "uv": Vector2(2, 3), "thin": "5a4a38"},
	"stripe": {"tex": "stripe", "size": 11.0},
	"rug": {"tex": "rug", "uv": Vector2.ONE, "fine": 3.0},
	"skin": {"tint": "c98d66", "rough": 0.55, "fine": 6.0},
	"bread": {"tex": "bread", "size": 1.9, "bump": 0.7},
	"rice": {"tint": "d9ccb0", "rough": 0.45},
	"garlic": {"tint": "efe3d2", "rough": 0.5, "fine": 1.6, "grain": true},
	"chili": {"slick": 0.6, "tint": "c3200f", "rough": 0.16, "coat": 0.8},
	"stalk": {"tint": "c8cf86", "rough": 0.5, "fine": 1.6, "grain": true},
	"sugar": {"tint": "dcdad4", "rough": 0.12, "alpha": 0.66, "spec": 0.8},
	"sugar_core": {"tint": "cfc7b8", "rough": 0.5, "light": "6a5d49"},
	"stem": {"tint": "6f8c3c", "rough": 0.6},
	"leaf_basil": {"tex": "leaf_basil", "uv": Vector2.ONE, "thin": "3f6a12"},
	"leaf_mint": {"tex": "leaf_mint", "uv": Vector2.ONE, "thin": "4c8018"},
	"leaf_lime": {"tex": "leaf_lime", "uv": Vector2.ONE, "thin": "2c5a14"},
	"leaf_betel": {"tex": "leaf_betel", "uv": Vector2.ONE, "thin": "35620f"},
	"leaf_dry": {"tex": "leaf_dry", "uv": Vector2.ONE, "thin": "6a3a10"},
	"leaf_grass": {"tex": "leaf_grass", "uv": Vector2.ONE, "thin": "3d5a14", "vertex": true},
	"petal": {"tint": "ff7f5e", "rough": 0.6, "thin": "d2442a"},
	"straw": {"tint": "d6b066", "rough": 0.8},
	"cone": {"tint": "7d5433", "rough": 0.85},
	"hose": {"tint": "4c9a49", "rough": 0.42, "fine": 4.0},
	"pvc": {"slick": 0.8, "tint": "cdd5d8", "rough": 0.36},
	"tin_red": {"slick": 0.6, "tex": "paint", "size": 1.7, "tint": "c53a24", "metal": 0.25, "rough": 0.8, "bump": 0.5},
	"tin_bare": {"slick": 0.8, "tint": "c9c1b1", "rough": 0.36, "metal": 1.0, "fine": 2.0},
	"cord_red": {"tint": "b8392c", "rough": 0.9},
	"thread_cream": {"tint": "efe2c6", "rough": 0.95},
	"fringe": {"tint": "cdb68f", "rough": 0.95},
	"thread_purple": {"tint": "70458a", "rough": 0.8, "fine": 1.0, "grain": true},
	"leather": {"tint": "6b3a22", "rough": 0.5, "fine": 2.0},
	"vinyl": {"slick": 0.6, "tint": "121113", "rough": 0.22},
	"wax_red": {"tint": "d8432f", "rough": 0.55, "fine": 2.0},
	"wax_green": {"tint": "4d9a4a", "rough": 0.55, "fine": 2.0},
	"wax_blue": {"tint": "3f6fc0", "rough": 0.55, "fine": 2.0},
	"paper": {"tint": "f4ead4", "rough": 0.9, "fine": 3.0},
	"paper_nest": {"tint": "c2ab8a", "rough": 0.95, "fine": 2.0, "grain": true},
	"book_red": {"tint": "a8382c", "rough": 0.7, "fine": 4.0},
	"book_teal": {"tint": "2c7a73", "rough": 0.7, "fine": 4.0},
	"book_cream": {"tint": "e9dcc0", "rough": 0.8, "fine": 4.0},
	"book_navy": {"tint": "2b3a5e", "rough": 0.7, "fine": 4.0},
	"book_ochre": {"tint": "d29a3a", "rough": 0.7, "fine": 4.0},
	"print_label": {"pic": "print_label.png", "rough": 0.6},
	"print_sugar": {"pic": "print_sugar.png", "rough": 0.6},
	"print_note": {"pic": "print_note.png", "rough": 0.85, "thin": "6a5010"},
	"print_letter": {"pic": "print_letter.png", "rough": 0.9, "thin": "5a4a2a"},
	"print_map": {"pic": "print_map.jpg", "rough": 0.85},
	"scale": {"tex": "scale", "uv": Vector2.ONE, "thin": "8a3a50", "shine": "ff8a60", "power": 0.35},
	"glow": {"tint": "ffe0a0", "shine": "ffb347", "power": 5.0},
	"void": {"tint": "050302", "rough": 1.0, "spec": 0.0},
	"dust": {"tint": "9a8f82", "rough": 1.0},
	"dust_core": {"tint": "6f665c", "rough": 1.0, "fine": 1.0},
	"web": {"tint": "f4f1ea", "rough": 0.3, "shine": "cfd6e6", "power": 0.25},
	"dew": {"tint": "f8fcff", "rough": 0.05, "shine": "cfe4ff", "power": 0.3},
}

static var materials := {}


static func material(name: String) -> Material:
	if not materials.has(name):
		assert(TABLE.has(name), "no surface called " + name)
		materials[name] = _grass() if name == "leaf_grass" else _make(name, TABLE[name])
	return materials[name]


## 0 holds an ant's claws and pads on any slope, 1 lets them slide.
static func slick(name: String) -> float:
	return TABLE[name].get("slick", 0.0)


## Blades that sway and make room for the ant.
static func _grass() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.resource_name = "leaf_grass"
	made.shader = preload("res://shaders/grass.gdshader")
	made.set_shader_parameter("picture", load(DIR + "leaf_grass_albedo.jpg"))
	made.set_shader_parameter("thin", Color(TABLE.leaf_grass.thin))
	return made


static func _make(name: String, spec: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = Color(spec.get("tint", "ffffff")) * float(spec.get("gain", 1.0))
	m.albedo_color.a = 1.0
	m.roughness = spec.get("rough", 1.0)
	m.metallic = spec.get("metal", 0.0)
	m.metallic_specular = spec.get("spec", 0.5)
	m.vertex_color_use_as_albedo = spec.get("vertex", false)
	m.vertex_color_is_srgb = spec.get("srgb", false)
	if spec.has("tex"):
		_textures(m, spec)
	if spec.has("pic"):
		m.albedo_texture = load(DIR + spec.pic)
	if spec.has("fine"):
		_fine(m, spec)
	if spec.has("alpha"):
		m.albedo_color.a = spec.alpha
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if spec.has("coat"):
		m.clearcoat_enabled = true
		m.clearcoat = spec.coat
		m.clearcoat_roughness = 0.08
	if spec.has("thin") or spec.has("light"):
		m.backlight_enabled = true
		m.backlight = Color(spec.get("thin", spec.get("light", "000000")))
	if spec.has("thin") or spec.has("pic"):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if spec.has("shine"):
		m.emission_enabled = true
		m.emission = Color(spec.shine)
		m.emission_energy_multiplier = spec.power
	return m


static func _textures(m: StandardMaterial3D, spec: Dictionary) -> void:
	m.albedo_texture = load(DIR + spec.tex + "_albedo.jpg")
	if ResourceLoader.exists(DIR + spec.tex + "_normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(DIR + spec.tex + "_normal.jpg")
		m.normal_scale = spec.get("bump", 1.0)
		var orm: Texture2D = load(DIR + spec.tex + "_orm.jpg")
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.ao_enabled = true
		m.ao_texture = orm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if spec.has("uv"):
		m.uv1_scale = Vector3(spec.uv.x, spec.uv.y, 1)
	else:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = spec.get("world", false)
		m.uv1_scale = Vector3.ONE / spec.size


static func _fine(m: StandardMaterial3D, spec: Dictionary) -> void:
	var grain: bool = spec.get("grain", false)
	var tex := DIR + ("fibre" if grain else "fine")
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = load(tex + "_albedo.jpg")
	m.uv2_triplanar = true
	m.uv2_scale = Vector3(1, 0.35 if grain else 1.0, 0.35 if grain else 1.0) / spec.fine
