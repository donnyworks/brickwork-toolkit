extends FPSC_Weapon
class_name ATC_WeaponFlipDevice

@export var pickup_activatable : FPSC_Activatable

@export var pickup_area : Area3D

@export var start_dual = false

static var is_dual_flip_device = false

var allowed = true


var registered_world = null

func RegisterWorld(n:Node):
	if n.get_parent() == null:
		push_warning("NO REGISTERED WORLD!")
		return
	if n.get_parent().name == "C_Level" or n.get_parent().name == "SV_Level":
		registered_world = n.get_parent()
		print("Registered world ",n.get_parent().name," [FPSC_WeaponPortalgun]")
		return
	RegisterWorld(n.get_parent())

func _ready():
	super()
	RegisterWorld(self)
	#FPSC_LevelManager.AddConCommand("upgrade_flipdevice",upgrade_flipdevice,"Upgrade to the dual flip device.")
	if pickup_area != null:
		pickup_area.connect("body_entered",_on_pickup_radius_body_entered)
	if start_dual: is_dual_flip_device = true

func FPSC_LoadViewmodel():
	return preload("res://viewmodel/vmdl_flipdevice.tscn").instantiate()

func _process(delta: float) -> void:
	$CSGBox3D3.global_rotation = Vector3.ZERO

func upgrade_flipdevice(args):
	is_dual_flip_device = true

func FPSC_CanPrimaryFire():
	return allowed

func FPSC_CanSecondaryFire():
	return allowed

func FPSC_StartPrimaryFire():
	if not OwnerPlayer.is_inverted:
		OwnerPlayer.flip_down_is_up()
		if OwnerPlayer.host_object != null and not OwnerPlayer.host_object.is_in_group("Non-Flipable"):
			OwnerPlayer.host_object.gravity_scale = -1

func FPSC_StartSecondaryFire():
	if OwnerPlayer.is_inverted and is_dual_flip_device:
		OwnerPlayer.flip_up_is_up()
		if OwnerPlayer.host_object != null and not OwnerPlayer.host_object.is_in_group("Non-Flipable"):
			OwnerPlayer.host_object.gravity_scale = 1
	
func _on_pickup_radius_body_entered(body: Node3D) -> void:
	if body is FPSC_Player: # the last check is VERY scary (only runs if local client player) but should be in valid context if fail-early rules exist
		if body.get_parent() == registered_world or (registered_world.name == "C_Level" and body.name == FPSC_Player.cl_localPlayer.name): # this (registered world = client and body = local player) happens because when running lo, the game disables client collision
			#if registered_world.name == "C_Level" and body.name == FPSC_Player.cl_localPlayer.name: print("Passed LO check: ",body.name," from universe ",body.get_parent().name)
			if registered_world.name == "SV_Level" and body.get_parent().name == "SV_Level":
				print("Right now, we're the server and we're equipping a weapon. Player ",body.name)
				if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
				FPSC_GivePlayerMyself(body)
			if registered_world.name == "C_Level" and body.name == FPSC_Player.cl_localPlayer.name:
				print("Right now, we're the client and we're equipping a weapon. Player ",body.name)
				if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
				FPSC_GivePlayerMyself(FPSC_Player.cl_localPlayer)
			$Area3D.queue_free()
			visible = false
		else:
			print("Failed check: Player ",body.name," from universe ",body.get_parent().name," against ",registered_world.name)
	pass # Replace with function body.

func FPSC_GetMPState():
	var data = [visible]
	return data

func FPSC_ApplyMPState(state):
	if not state is Array: return
	if not state[0]:
		if get_node_or_null("Area3D") != null:
			$Area3D.queue_free()
			visible = false

#func _on_pickup_radius_body_entered(body: Node3D) -> void:
#	if body is FPSC_Player:
#		FPSC_GivePlayerMyself(body)
#		if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
#		reparent.call_deferred(body) # patch for devtest sourcefall: we remove ourselves from the scene so that when the scene gets emancipated we don't
#		visible = false
