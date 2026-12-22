extends FPSC_Activatable
class_name FPSC_SpawninActivatable
## An Activatable that triggers on map spawn.
## It only fires on_enter though.

@export var activatables : Array[FPSC_Activatable]

@export var use_delay_on_enter := false

@export var use_delay_on_exit := false

func _ready():
	await get_tree().process_frame
	_on_enter(Node3D.new())

func on_enter(_body:Node3D):
	@warning_ignore("standalone_ternary")
	for a in activatables:
		if a == null: continue
		if not use_delay_on_enter:
			a._on_enter(_body)
		else:
			a._delay_on_enter(_body)

func on_exit(_body:Node3D):
	@warning_ignore("standalone_ternary")
	for a in activatables:
		if a == null: continue
		if not use_delay_on_exit:
			a._on_exit(_body)
		else:
			a._delay_on_exit(_body)
