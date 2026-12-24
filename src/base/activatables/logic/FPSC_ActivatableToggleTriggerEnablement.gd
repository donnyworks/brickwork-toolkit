extends FPSC_Activatable
class_name FPSC_TriggerStatusActivatable
## Turns on/off a trigger when activated.

@export var trigger : FPSC_Trigger

@export var inverted := false ## On when not activated instead of on when activated

@export var one_way := false

var pretrigger_state : FPSC_Trigger.ConnectFlags

func FPSC_GetMPState():
	return trigger.interact_with

func FPSC_ApplyMPState(state):
	trigger.interact_with = state

var inside_bodies = []

func _ready():
	super()
	print("HEY LOOK! I'm FINDING THE OWNER WORLD! MY NAME IS $ AND I'M FROM @".replace("$",name).replace("@",owner_world.name if owner_world != null else "[INVALID CONTEXT]"))
	if trigger == null:
		queue_free()
		return
	pretrigger_state = trigger.interact_with
	print("old trigger state: ",trigger.interact_with)
	if not inverted:
		trigger.interact_with = 0
	else:
		trigger.interact_with = pretrigger_state
	print("new trigger state: ",trigger.interact_with)

func _process(_delta: float) -> void:
	for b in inside_bodies:
		if not is_instance_valid(b) or b == null: inside_bodies.erase(b)

func on_enter(_body:Node3D):
	if owner_world == null or owner_world.name != "SV_Level": return
	print("WE'RE BEING SAMPLED (by #)".replace("#",_body.name))
	print("old trigger state: ",trigger.interact_with)
	if inverted:
		trigger.interact_with = 0
	else:
		trigger.interact_with = pretrigger_state
	print("new trigger state: ",trigger.interact_with)
	inside_bodies.append(_body)

func on_exit(_body:Node3D):
	if owner_world == null or owner_world.name != "SV_Level": return
	inside_bodies.erase(_body)
	if len(inside_bodies) > 0: return
	print("DELPMAS GNIEB ER'EW (by #)".replace("#",_body.name))
	if one_way:
		trigger.interact_with = pretrigger_state
		for body in trigger.get_overlapping_bodies():
			trigger.on_exit(body)
		trigger.interact_with = 0
		return
	print("old trigger state: ",trigger.interact_with)
	if not inverted:
		trigger.interact_with = 0
	else:
		trigger.interact_with = pretrigger_state
	print("new trigger state: ",trigger.interact_with)
