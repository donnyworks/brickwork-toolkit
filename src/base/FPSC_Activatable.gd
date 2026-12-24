extends Node
class_name FPSC_Activatable

@export var delay := 0.0 ## Delay, in seconds

func recrursive(n:Node):
	if n.get_parent() == null:
		push_error("Cannot continue: Level not loaded properly!")
		owner_world = null
		return
	if n.get_parent().name == "C_Level" or n.get_parent().name == "SV_Level":
		owner_world = n.get_parent()
		return
	recrursive(n.get_parent())

var owner_world = null
func _ready():
	owner_world = recrursive(self)

func on_enter(_body:Node3D): pass
	#print("Replace this with function body.")

func on_exit(_body:Node3D): pass
	#print("Replace this with function body.")

func _on_enter(body:Node3D):
	on_enter(body)
	BWTK_Coordinator.BroadcastMessageToClients(BWTK_CoordinatorCore.BMSG_TRIGGER_FIRED,[get_path(),body.get_path(),true])

func _on_exit(body:Node3D,nullified = false):
	on_exit(body)
	BWTK_Coordinator.BroadcastMessageToClients(BWTK_CoordinatorCore.BMSG_TRIGGER_FIRED,[get_path(),(body.get_path() if not nullified else null), false])

func _delay_on_enter(body):
	if not is_inside_tree(): return
	await get_tree().create_timer(delay, true, false).timeout
	if is_instance_valid(body):
		_on_enter(body)

func _delay_on_exit(body):
	if not is_inside_tree(): return
	await get_tree().create_timer(delay, true, false).timeout
	if is_instance_valid(body):
		_on_exit(body) # Setting an instantiated box on a button that spawns the box causes a crash because it deletes the original.w
	else:
		_on_exit(Node3D.new(), true)
