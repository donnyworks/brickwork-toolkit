extends FPSC_Activatable
class_name ATC_PauseDisablerActivatable

@export var inverse := false

@export var revert_on_exit := false

@export var disregard_enterer := false

func on_enter(_body:Node3D):
	if disregard_enterer: _body = FPSC_Player.cl_localPlayer
	if _body is FPSC_Player:
		_body.canPause = inverse

func on_exit(body):
	if disregard_enterer: body = FPSC_Player.cl_localPlayer
	if body is FPSC_Player and revert_on_exit:
		body.canPause = not inverse
