extends Node
## Player choices and progress, kept in one file under user://.

signal changed

const FILE := "user://tiny_world.cfg"

var volume := 0.8
var sensitivity := 1.0
var reduced_motion := false
var mission := 0
var met: PackedStringArray = []
var finished := false
var path := FILE


func _ready() -> void:
	load_file()


## What scripts keep for the whole run must go before the renderer does.
func _exit_tree() -> void:
	for kept: Dictionary in [Surfaces.materials, Props.meshes, Props.shapes, Props.slicks, CreatureSkin.skins, Paper.fonts]:
		kept.clear()
	CreatureSkin.blot = null
	Minimap.plan = null


func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		volume = file.get_value("settings", "volume", volume)
		sensitivity = file.get_value("settings", "sensitivity", sensitivity)
		reduced_motion = file.get_value("settings", "reduced_motion", reduced_motion)
		mission = file.get_value("progress", "mission", 0)
		met = file.get_value("progress", "met", PackedStringArray())
		finished = file.get_value("progress", "finished", false)
	apply()


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("settings", "volume", volume)
	file.set_value("settings", "sensitivity", sensitivity)
	file.set_value("settings", "reduced_motion", reduced_motion)
	file.set_value("progress", "mission", mission)
	file.set_value("progress", "met", met)
	file.set_value("progress", "finished", finished)
	file.save(path)


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	changed.emit()


func meet(who: String) -> bool:
	if met.has(who):
		return false
	met.append(who)
	return true


func forget_progress() -> void:
	mission = 0
	finished = false
	met = PackedStringArray()
	save()
