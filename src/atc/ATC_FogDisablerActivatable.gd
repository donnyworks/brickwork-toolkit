extends FPSC_Activatable
class_name ATC_FogDisablerActivatable

@export var target_we : WorldEnvironment

@export var inverse : bool = false

func on_enter(_body:Node3D):
	target_we.environment.fog_enabled = inverse
