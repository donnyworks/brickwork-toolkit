extends FPSC_Activatable
class_name ATC_ForceCrouchActivatable

@export var keep_on = false

func on_enter(_body:Node3D):
	if _body is FPSC_Player:
		_body.force_crouch = true

func on_exit(_body:Node3D):
	if _body is FPSC_Player:
		if not keep_on: _body.force_crouch = false
