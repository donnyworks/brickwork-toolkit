extends FPSC_Trigger
class_name FPSC_ServerTrigger

func recrursive(n:Node):
	if n.get_parent() == null:
		push_error("Cannot continue: Level not loaded properly!")
		queue_free()
		return
	if n.get_parent().name == "C_Level":
		queue_free()
		return
	if n.get_parent().name == "SV_Level":
		return
	recrursive(n.get_parent())

func _ready():
	recrursive(self)
	super()
