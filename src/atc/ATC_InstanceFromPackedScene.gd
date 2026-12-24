extends Node3D
class_name ATC_InstanceFromPackedScene

@export var ps : PackedScene

func _ready():
	var i = ps.instantiate()
	add_child(i)
