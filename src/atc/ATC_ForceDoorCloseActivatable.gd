extends FPSC_Activatable
class_name ATC_ActivatableForceCloseNewDoor

@export var target_door : ATC_NewDoor

var self_contacts = []

func on_enter(_body:Node3D):
	if not is_instance_valid(target_door):
		return
	if target_door == null:
		return
	var oso = target_door.stay_open
	var oicl = target_door.ignore_contact_list
	target_door.ignore_contact_list = true
	target_door.stay_open = false
	#target_door.opening = false
	#target_door.contacts = []
	target_door.on_exit(_body)
	target_door.ignore_contact_list = oicl
	target_door.stay_open = oso
