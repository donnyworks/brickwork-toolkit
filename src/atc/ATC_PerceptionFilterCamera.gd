extends Camera3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	global_position = get_tree().root.get_camera_3d().global_position
	global_rotation = get_tree().root.get_camera_3d().global_rotation
	fov = get_tree().root.get_camera_3d().fov
