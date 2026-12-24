extends Node
class_name ATC_MirrorObject

@export var real : Node3D
@export var mirror : Node3D

@export var origin : Node3D ## The origin of the mirror world
@export_enum("X","Y","Z") var axis = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	mirror.position = real.position*Vector3(-1 if axis == 0 else 1, -1 if axis == 1 else 1, -1 if axis == 2 else 2)
	mirror.rotation = real.rotation*Vector3(-1 if axis == 0 else 1, -1 if axis == 1 else 1, -1 if axis == 2 else 2)
	if origin != null:
		mirror.position += origin.position
