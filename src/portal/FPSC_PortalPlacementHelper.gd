@tool
extends Marker3D
class_name FPSC_PortalPlacementHelper

static var helpers = []

@export var distance_max : float = 1.0

var item : CSGSphere3D

func _ready() -> void:
	if Engine.is_editor_hint():
		item = CSGSphere3D.new()
		item.material = load("res://materials/hh_glass.tres")
		add_child(item)
	else:
		helpers.append(self)

func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		helpers.erase(self)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		item.radius = distance_max
