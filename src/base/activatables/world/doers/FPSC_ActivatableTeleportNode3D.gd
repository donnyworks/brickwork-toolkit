extends FPSC_Activatable
class_name FPSC_TeleportActivatable

@export var destination : Marker3D

@export var target : Node3D ## Optional. The thing being teleported.

@export var apply_rotation := false

func on_enter(_body:Node3D):
	if target == null:
		_body.global_position = destination.global_position
		if apply_rotation:
			_body.global_rotation = destination.global_rotation
	else:
		target.global_position = destination.global_position
		target.global_rotation = destination.global_rotation
