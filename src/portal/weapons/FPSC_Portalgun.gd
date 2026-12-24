extends FPSC_Weapon
class_name FPSC_WeaponPortalgun

func FPSC_LoadViewmodel():
	var wpn_portalgun = preload("res://viewmodel/vmdl_Portalgun.tscn").instantiate()
	wpn_portalgun.OwnerWeapon = self
	return wpn_portalgun


@export var pickup_activatable : FPSC_Activatable

var current_portal1 : FPSC_Portal = null
var current_portal2 : FPSC_Portal = null
var portal_template = preload("res://instances/portal/PortalInstance.tscn")
var edict = {} # edict because source hates me
func FPSC_Reload():
	if current_portal1 != null:
		current_portal1.queue_free()
	if current_portal2 != null:
		current_portal2.queue_free()
	current_portal1 = null
	current_portal2 = null
	pass

func Portalgun_CanFire():
	var base = OwnerPlayer.get_node("Camera3D/RayCast3D").is_colliding()
	if not base:
		return false
	if not OwnerPlayer.get_node("Camera3D/RayCast3D").get_collider().is_in_group("Non-Portalable"):
		return true
	return false

func FPSC_CanPrimaryFire(): return Portalgun_CanFire()

func FPSC_CanSecondaryFire(): return Portalgun_CanFire()

func get_euler_from_normal(normal: Vector3) -> Vector3:
	# 1. Use World UP as a reference. If looking straight up/down, use Forward.
	var up_reference = Vector3.UP if abs(normal.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	
	# 2. Calculate correct perpendicular X and Z axes
	var right = normal.cross(up_reference).normalized()
	var forward = right.cross(normal).normalized()
	
	# 3. Build a fresh, clean Basis
	var basis = Basis(right, normal, forward)
	
	# 4. Extract the correct Euler angles
	return basis.get_euler()

func ModifyHelper(portal : FPSC_Portal, point, normal):
	if portal.marked_collider != null:
		portal.marked_collider.use_collision = true
	if portal.marked_other_collider != null:
		portal.marked_other_collider.use_collision = true
	portal.global_position = point
	for helper in FPSC_PortalPlacementHelper.helpers:
		if helper.global_position.distance_to(portal.global_position) <= helper.distance_max:
			portal.global_position = helper.global_position #snap
	
	# 1. Establish stable world sky reference
	var up_reference = Vector3.UP if abs(normal.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	
	# 2. Calculate horizontal side vector perpendicular to the wall
	var calculated_z = normal.cross(up_reference).normalized()
	
	# 3. Calculate true vertical vector perpendicular to both
	var calculated_y = calculated_z.cross(normal).normalized()
	
	# 4. Map vectors directly to your X-oriented CSG mesh layout
	# X = Wall Normal, Y = Sky Up, Z = Side Horizon
	portal.global_transform.basis = Basis(normal, calculated_y, calculated_z)
	if normal.y == 1 or normal.y == -1:
		portal.rotation.y = OwnerPlayer.rotation.y - deg_to_rad(90)

func get_cam_raycast():
	return OwnerPlayer.get_node("Camera3D/RayCast3D")

var justFiredLeft = false
var justFiredRight = false

func FPSC_GetMPState():
	var data = [visible]
	return data

func FPSC_ApplyMPState(state):
	if not state is Array: return
	if not state[0]:
		if get_node_or_null("PickupRadius") != null:
			$PickupRadius.queue_free()
			visible = false

func FPSC_StartPrimaryFire():
	var point = get_cam_raycast().get_collision_point()
	var normal = get_cam_raycast().get_collision_normal()
	if current_portal1 == null:
		if OwnerPlayer.get_parent().name != "C_Level":
			print("Registering portal 1 (SERVER)")
			current_portal1 = portal_template.instantiate()
			current_portal1.portal_pair_linkage_id = int(OwnerPlayer.name)
			current_portal1.name = OwnerPlayer.name + "_P1"
			BWTK_Coordinator.get_node("SV_Level").add_child(current_portal1)
			#var psp = PackedScene.new()
			#FPSC_LevelManager.set_owner_recursive(current_portal1,current_portal1)
			#current_portal1.scene_file_path = portal_template.resource_path
			#var dupe = current_portal1.duplicate(DUPLICATE_USE_INSTANTIATION)
			#dupe.set_script(current_portal1.get_script())
			#psp.pack(dupe) # extremely memory wasteful, but it must be done
			BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[portal_template.resource_path,current_portal1.name])
		else:
			print("Attempting to register portal 1 (CLIENT, ID $i WORLD $w)".replace("$i",OwnerPlayer.name).replace("$w",OwnerPlayer.get_parent().name))
			if BWTK_Coordinator.get_node("C_Level").has_node(OwnerPlayer.name + "_P1"):
				current_portal1 = BWTK_Coordinator.get_node("C_Level").get_node(OwnerPlayer.name + "_P1")
				current_portal1.portal_pair_linkage_id = int(OwnerPlayer.name) + 128
			else:
				return
	ModifyHelper(current_portal1,point,normal)

func FPSC_StartSecondaryFire():
	var point = get_cam_raycast().get_collision_point()
	var normal = get_cam_raycast().get_collision_normal()
	if current_portal2 == null:
		if OwnerPlayer.get_parent().name != "C_Level":
			print("Registering portal 2 (SERVER)")
			current_portal2 = portal_template.duplicate().instantiate()
			current_portal2.portal_pair_linkage_id = int(OwnerPlayer.name)
			current_portal2.name = OwnerPlayer.name + "_P2"
			BWTK_Coordinator.get_node("SV_Level").add_child(current_portal2)
			BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[portal_template.resource_path,current_portal2.name])
		else:
			if BWTK_Coordinator.get_node("C_Level").has_node(OwnerPlayer.name + "_P2"):
				current_portal2 = BWTK_Coordinator.get_node("C_Level").get_node(OwnerPlayer.name + "_P2")
				current_portal2.portal_pair_linkage_id = int(OwnerPlayer.name) + 128
			else:
				return
	ModifyHelper(current_portal2,point,normal)

func _process(delta: float) -> void:
	#super(delta)
	if get_node_or_null("PickupRadius") != null:
		$PickupRadius.collision_layer = 1
		$PickupRadius.collision_mask = 1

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
			$PickupRadius.queue_free()
			visible = false
		else:
			print("Failed check: Player ",body.name," from universe ",body.get_parent().name," against ",registered_world.name)
	pass # Replace with function body.
