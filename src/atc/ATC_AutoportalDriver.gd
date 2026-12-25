extends FPSC_Activatable

@export var target_portal : FPSC_Portal
@export var start_portal_open := false
@export var close_portal_on_exit := false
@export var portal_visible_when_closed := false
var portal_open = false

func _ready() -> void:
	super()
	portal_open = start_portal_open

func FPSC_GetMPState():
	return [portal_open]

func FPSC_ApplyMPState(state):
	portal_open = state[0]

func on_enter(_body:Node3D):
	portal_open = true

func on_exit(_body:Node3D):
	if close_portal_on_exit:
		portal_open = false

func _process(delta: float) -> void:
	if target_portal == null: return
	if not portal_open:
		if not portal_visible_when_closed:
			target_portal.visible = false
		else:
			target_portal.visible = true
		target_portal.linked = false
		target_portal.other_portal = null
	else:
		target_portal.visible = true
