class_name Plan
## The whole house as data. One unit is 2.5 cm, x runs east and z runs south.

const HEIGHT := 104.0
const WALL := 4.0

const ROOMS := {
	"kitchen": {"name": "ครัว", "rect": Rect2(-60, -42, 120, 84), "floor": "tile"},
	"hall": {"name": "โถงกลาง", "rect": Rect2(64, -90, 38, 132), "floor": "boards"},
	"living": {"name": "ห้องนั่งเล่น", "rect": Rect2(106, -96, 100, 92), "floor": "boards"},
	"garden": {"name": "สวนหลังบ้าน", "rect": Rect2(210, -96, 104, 92), "floor": "soil"},
}

## Rooms that can be seen from a room through its doors and windows.
const SEEN_FROM := {"kitchen": ["hall", "living"], "hall": ["kitchen", "living", "garden"], "living": ["hall", "garden", "kitchen"], "garden": ["living", "hall"]}

## line: fixed coordinate of the wall's middle. holes: [from, to, bottom, top]. bare: stretches without skirting.
const WALLS := [
	{"room": "kitchen", "along": "x", "line": -44.0, "from": -64.0, "to": 64.0, "holes": [[-44.0, -2.0, 40.0, 84.0]]},
	{"room": "kitchen", "along": "x", "line": 44.0, "from": -64.0, "to": 62.0, "holes": []},
	{"room": "hall", "along": "x", "line": 44.0, "from": 62.0, "to": 104.0, "holes": [[72.0, 96.0, 0.0, 82.0]]},
	{"room": "kitchen", "along": "z", "line": -62.0, "from": -42.0, "to": 42.0, "holes": [[11.0, 17.0, 0.0, 3.7]], "bare": [-2.0, 30.0]},
	{"room": "kitchen", "along": "z", "line": 62.0, "from": -42.0, "to": 42.0, "holes": [[-40.0, -35.0, 0.0, 3.2], [0.0, 30.0, 0.0, 84.0]]},
	{"room": "hall", "along": "z", "line": 62.0, "from": -94.0, "to": -46.0, "holes": []},
	{"room": "hall", "along": "x", "line": -92.0, "from": 64.0, "to": 102.0, "holes": [[72.0, 96.0, 0.0, 82.0]]},
	{"room": "hall", "along": "z", "line": 104.0, "from": -94.0, "to": 42.0, "holes": [[-72.0, -42.0, 0.0, 84.0]]},
	{"room": "living", "along": "x", "line": -98.0, "from": 102.0, "to": 210.0, "holes": []},
	{"room": "living", "along": "x", "line": -2.0, "from": 106.0, "to": 210.0, "holes": []},
	{"room": "living", "along": "z", "line": 208.0, "from": -96.0, "to": -4.0, "holes": [[-78.0, -46.0, 0.0, 86.0], [-36.0, -12.0, 2.2, 86.0]]},
]

## [prop, x, z, yaw, extras]; a prop faces south at yaw 0. extras: y, s (scale), tilt, solid.
const PROPS := {
	"kitchen": [
		["counter_2", -38, -30, 0], ["counter_1", 17.2, -30, 0], ["pipes", -9, -32, 0], ["fridge", 45.5, -19.1, 0],
		["fish_sauce", -26, -14.0, 24], ["sugar_jar", 4.5, -13.5, -18], ["bowl", -15, 4, 40], ["mortar", 25, 31, 0], ["stool", 21, 9, 20],
		["rice_basket", -47, 32, 30], ["pot_mint", -27, 34, 0], ["pot_basil", -10, 35, 40], ["pot", 7, 35, 0], ["lemongrass_clump", 7, 35, 0, {"y": 8.2, "solid": false}],
		["towel", 40, 39.5, 180, {"y": 6.0}], ["broom", 55.5, 38, -40, {"tilt": Vector3(-7, 0, 5)}],
		["garlic", -34, -13.5, 0], ["garlic", -31.4, -12.2, 70], ["chili", -20.5, -10.5, 28], ["chili", -19.2, -13.0, -36], ["lemongrass_stalk", -40, -11.5, 74],
		["nest_gate", -60, 14, 90], ["crumb_a", -24, 9, 0, {"s": 1.5, "y": 0.8}], ["crumb_b", -20.4, 12.6, 60, {"s": 1.05, "y": 0.6}], ["crumb_c", -27.5, 13.0, 10, {"s": 0.8, "y": 0.35}],
		["crumb_a", 11.5, 4.0, 140, {"s": 1.1, "y": 0.6}], ["crystal_a", -8.9, 12.6, 20, {"s": 1.15, "y": 0.62}], ["crystal_b", -7.3, 11.2, 70, {"s": 0.8, "y": 0.42}], ["fluff_a", 37, -40, 0], ["fluff_b", 50.5, -39.6, 0], ["fluff_b", 40.5, -25, 40, {"s": 0.8}],
		["web", 32.6, -37.5, 90, {"y": 4.0}], ["web", 57.6, -38.6, 60, {"y": 5.0, "s": 0.8}], ["leaf_dry", -52, 24, 40], ["leaf_lime", -33, 25, 200],
	],
	"hall": [
		["shoe_rack", 96, -8, -90], ["flipflop_red", 96.4, -14, 88, {"y": 4.35}], ["flipflop_red", 96.4, -8.6, 92, {"y": 4.35}], ["house_slipper", 96.6, 0.6, 90, {"y": 4.35}],
		["flipflop_navy", 84, 20, 168], ["flipflop_navy", 78.4, 18.4, 186], ["mat", 84, 32, 0], ["night_light", 64.4, -30, 90, {"y": 10.6}],
		["house_slipper", 99, -70, 200], ["house_slipper", 95.4, -78, 176], ["flipflop_red", 71, -62, 24], ["fluff_b", 66.4, -11, 0, {"s": 0.7}], ["fluff_a", 99, 26, 0, {"s": 0.6}],
	],
	"living": [
		["rug", 152, -56, 0], ["low_table", 152, -57, 0, {"y": 0.4}], ["sofa", 146, -22, 180], ["shelf", 138, -86.8, 0], ["turntable", 184, -84, -20], ["spool_purple", 172.5, -80, 0],
		["spool_cream", 175.6, -86, 40, {"tilt": Vector3(90, 0, 0), "y": 2.25}], ["button", 169.5, -74.6, 0], ["floor_lamp", 197, -14, 0], ["fan", 115, -15, 35], ["vacuum", 117, -74, 24],
		["axe_cushion", 183, -48, -64], ["sketchbook", 190, -26.4, 24], ["crayon_red", 179.4, -30.5, 40], ["crayon_green", 186, -15.0, 110], ["crayon_blue", 199, -37.4, 75],
		["curtain", 204.0, -85.5, -90], ["curtain", 204.0, -41, -90, {"solid": false}], ["picture_frame", 146, -4.6, 180, {"y": 46}], ["house_slipper", 112, -40, 90], ["house_slipper", 112, -34.6, 84],
		["spool_cream", 131, -72, 0, {"s": 0.8}],
	],
	"garden": [
		["paver_a", 219, -61, 4, {"y": 0.5}], ["paver_b", 236, -59.4, -5, {"y": 0.5}], ["paver_c", 253, -61.4, 3, {"y": 0.5}], ["paver_a", 270, -58.6, 96, {"y": 0.5}], ["paver_b", 287, -60, 184, {"y": 0.5}],
		["insect_hotel", 297, -58, -90], ["planter", 244, -88, 0], ["planter", 290, -88, 0], ["planter", 306, -30, -90],
		["shrub_basil", 232, -88, 0, {"y": 10.4}], ["shrub_betel", 245, -88, 70, {"y": 10.4}], ["shrub_basil", 257, -88, 160, {"y": 10.4}], ["shrub_betel", 280, -88, 200, {"y": 10.4}], ["shrub_basil", 296, -88, 20, {"y": 10.4}],
		["lemongrass_clump", 306, -42, 0, {"y": 10.6}], ["lemongrass_clump", 306, -30, 80, {"y": 10.6}], ["lemongrass_clump", 306, -19, 160, {"y": 10.6}],
		["pot_mint", 276, -34, 0], ["pot_basil", 262, -26, 60], ["hose", 252, -42, 8], ["rock_a", 268, -74, 0, {"s": 3.4, "y": 1.0}], ["rock_b", 278, -76, 60, {"s": 2.2, "y": 0.8}], ["rock_c", 224, -76, 20, {"s": 2.6, "y": 0.9}],
		["leaf_dry", 243, -52, 30], ["leaf_dry", 262, -49, 200], ["leaf_dry", 279, -68, 110], ["leaf_lime", 230, -69, 60], ["wasp_nest", 232, -20, 0, {"y": 11.3, "s": 1.3}],
	],
}

## [prop, room, how many, smallest, largest, area, seed]
const SCATTER := [
	["grit", "kitchen", 5200, 0.03, 0.11, Rect2(-59, -41, 118, 82), 1], ["morsel", "kitchen", 90, 0.10, 0.34, Rect2(-36, -8, 56, 34), 2], ["crystal_a", "kitchen", 46, 0.14, 0.42, Rect2(-4, -12, 16, 12), 3],
	["crystal_b", "kitchen", 24, 0.12, 0.36, Rect2(-22, -4, 26, 22), 4], ["rice", "kitchen", 60, 0.9, 1.1, Rect2(-54, 18, 24, 18), 5], ["grit", "hall", 420, 0.03, 0.11, Rect2(65, -89, 36, 130), 6],
	["grit", "living", 420, 0.03, 0.09, Rect2(107, -95, 98, 90), 7], ["grass", "garden", 330, 0.6, 1.4, Rect2(212, -94, 98, 88), 8], ["rock_a", "garden", 60, 0.15, 0.7, Rect2(212, -94, 98, 88), 9],
	["flower", "garden", 26, 0.6, 1.1, Rect2(212, -80, 90, 70), 10], ["petal", "garden", 54, 0.55, 0.95, Rect2(212, -80, 90, 70), 11],
]

## Places in the garden kept free of grass: x, z, radius.
const TRODDEN := [
	Vector3(219, -61, 11), Vector3(236, -59.4, 11), Vector3(253, -61.4, 11), Vector3(270, -58.6, 11), Vector3(287, -60, 13), Vector3(297, -58, 12), Vector3(276, -34, 8), Vector3(262, -26, 8),
	Vector3(268, -74, 5), Vector3(278, -76, 4), Vector3(224, -76, 4), Vector3(244, -88, 9), Vector3(230, -88, 9), Vector3(258, -88, 9), Vector3(290, -88, 9), Vector3(276, -88, 9), Vector3(304, -88, 9), Vector3(306, -30, 9), Vector3(306, -42, 9), Vector3(306, -18, 9),
]

## Rain that came in under the kitchen door: its shoreline, x and z.
const PUDDLE := [
	Vector2(62.6, -1.2), Vector2(58.4, -2.6), Vector2(54.6, -0.4), Vector2(52.2, 3.6), Vector2(50.6, 8.6), Vector2(50.0, 13.0), Vector2(50.2, 17.2), Vector2(51.0, 21.4),
	Vector2(52.6, 26.0), Vector2(55.6, 30.2), Vector2(59.2, 32.6), Vector2(62.8, 31.2), Vector2(63.6, 26.4), Vector2(62.4, 21.0), Vector2(61.8, 15.0), Vector2(62.6, 8.4), Vector2(63.8, 3.4),
]

## Ways the story opens. block: what shuts the way until then. free: the cells an ant can use afterwards.
const WAYS := {
	"bridge": {"block": Rect2(49.8, 13.3, 12.6, 3.4), "free": Rect2i(48, 14, 16, 2)},
	"cap": {"block": Rect2(28.6, -10.4, 3.8, 2.6), "free": Rect2i(29, -12, 3, 6)},
	"path": {"block": Rect2(60.4, -40.0, 3.0, 5.0), "free": Rect2i(58, -39, 7, 3)},
	"garden": {"block": Rect2(206.4, -62.0, 3.2, 16.0), "free": Rect2i(205, -61, 6, 14)},
}

## Drag lines of the spider behind the fridge, as x, z of both ends.
const STRANDS := [[Vector2(40.4, -42.0), Vector2(40.4, -37.7)], [Vector2(48.6, -37.8), Vector2(48.6, -33.0)]]
const UNDER_FRIDGE := Rect2(32.0, -32.8, 27.0, 25.4)

## sun: pitch and yaw of the light. sky: what shows through the windows. lamps: brightness of lamps and glow.
const MOODS := {
	"afternoon": {"sun": Vector2(-34, 206), "warmth": "ffce98", "power": 5.2, "sky": "ffe9cf", "glare": 1.8, "room": "cfc6ba", "fill": 0.42, "lamps": 0.0, "dust": 0.0011},
	"dusk": {"sun": Vector2(-14, 214), "warmth": "ffa873", "power": 1.7, "sky": "c3a0ac", "glare": 0.9, "room": "a99cab", "fill": 0.55, "lamps": 1.0, "dust": 0.0011},
	"night": {"sun": Vector2(-48, 40), "warmth": "8fb0ff", "power": 0.55, "sky": "2b3a63", "glare": 0.5, "room": "6d76a0", "fill": 0.55, "lamps": 1.25, "dust": 0.0009},
	"garden": {"sun": Vector2(-40, 62), "warmth": "ffd9a0", "power": 4.4, "sky": "ffe2bd", "glare": 1.0, "room": "cdbf9f", "fill": 0.6, "lamps": 0.0, "dust": 0.0009},
	"morning": {"sun": Vector2(-24, 78), "warmth": "ffdcb0", "power": 3.0, "sky": "ffe6c4", "glare": 1.15, "room": "d9c2a4", "fill": 0.55, "lamps": 0.0, "dust": 0.0011},
}


static func corners(r: Rect2) -> PackedVector2Array:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


static func room_at(at: Vector3) -> String:
	for id: String in ROOMS:
		if (ROOMS[id].rect as Rect2).grow(WALL / 2).has_point(Vector2(at.x, at.z)):
			return id
	return ""
