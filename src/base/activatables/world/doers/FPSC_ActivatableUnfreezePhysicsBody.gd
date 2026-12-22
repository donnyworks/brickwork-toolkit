extends FPSC_Activatable
class_name FPSC_UnfreezeActivatable

@export var prop : RigidBody3D 
@export var inverse : bool = false

func on_enter(_body:Node3D):
	prop.freeze = inverse
