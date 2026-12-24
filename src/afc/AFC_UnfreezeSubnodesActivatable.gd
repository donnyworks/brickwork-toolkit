extends FPSC_Activatable
class_name AFC_UnfreezeSubnodesActivatable

@export var kablooey = false

func on_enter(_body:Node3D):
	for child in get_children():
		if child is RigidBody3D:
			child.freeze = false
			if kablooey:
				child.angular_velocity = Vector3(randf_range(deg_to_rad(0),deg_to_rad(359)),randf_range(deg_to_rad(0),deg_to_rad(359)),randf_range(deg_to_rad(0),deg_to_rad(359)))
