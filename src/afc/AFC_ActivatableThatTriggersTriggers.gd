extends FPSC_Activatable
class_name AFC_TriggerTriggeringActivatable

@export var trigger : FPSC_Trigger

func on_enter(_body:Node3D):
	trigger.on_enter(_body)

func on_exit(_body:Node3D):
	trigger.on_exit(_body)
