extends FPSC_Activatable
class_name ATC_ForceDisableUpdaterActivatable

@export var inverted = false

func on_enter(_body:Node3D):
	FPSC_BuildFeatures.BuildFeatures.FORCE_MATERIALS = inverted
