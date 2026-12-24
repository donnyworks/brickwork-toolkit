extends FPSC_Activatable
class_name ATC_NewDoor

@export var stay_open = false

@export var speed = 5.0

@export var spin_speed = 10.0

@export var ignore_contact_list = false ## Ignore the contact list. Useful for doors you just want to close without any puzzle attatchment.

var opening = false

var contacts = []

func on_enter(_body:Node3D):
	if not opening:
		$AudioStreamPlayer3D.play()
	opening = true
	contacts.append(_body)

func on_exit(_body:Node3D):
	if not stay_open:
		contacts.erase(_body)
		if len(contacts) == 0 or ignore_contact_list:
			if opening:
				$AudioStreamPlayer3D2.play()
			opening = false

func FPSC_GetMPState():
	return [opening]

func FPSC_ApplyMPState(args):
	opening = args[0]

func _process(delta: float) -> void:
	contacts = contacts.filter(func(obj): return is_instance_valid(obj))
	if opening and $spinroot.rotation_degrees.z < 180:
		$spinroot.rotation.z += delta*spin_speed
		return
	if opening:
		$spinroot.rotation_degrees.z = 180
	if opening and $CSGCylinder3D.position > Vector3(-1,0,0):
		#print("door open.")
		$CSGCylinder3D.position.x -= delta*speed
		$CSGCylinder3D2.position.x += delta*speed
		$spinroot/CSGCylinder3D3.position.x -= delta*speed
		$spinroot/CSGCylinder3D4.position.x += delta*speed
	elif $CSGCylinder3D.position < Vector3(0,0,0) and not opening:
		#print("door close.")
		$CSGCylinder3D.position.x += delta*speed
		$CSGCylinder3D2.position.x -= delta*speed
		$spinroot/CSGCylinder3D3.position.x += delta*speed
		$spinroot/CSGCylinder3D4.position.x -= delta*speed
	else:
		#if get_parent().name == "door_ch0_solve": print(opening)
		#print("door idle.")
		$CSGCylinder3D.position.x = round($CSGCylinder3D.position.x)
		$CSGCylinder3D2.position.x = round($CSGCylinder3D2.position.x)
		$spinroot/CSGCylinder3D3.position.x = round($spinroot/CSGCylinder3D3.position.x)
		$spinroot/CSGCylinder3D4.position.x = round($spinroot/CSGCylinder3D4.position.x)
		if $spinroot.rotation_degrees.z > 0 and not opening:
			$spinroot.rotation.z -= delta*spin_speed
			return
		if not opening:
			$spinroot.rotation_degrees.z = 0
