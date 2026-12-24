extends FPSC_Weapon
class_name ATC_WeaponCamera

@export var pickup_activatable : FPSC_Activatable

func get_owner_raycast() -> RayCast3D:
	return OwnerPlayer.get_node("Camera3D/RayCast3D")

var stored_item : RigidBody3D = null
var duped_si : RigidBody3D = null

func get_bv():
	var host_collider : float
	for object in stored_item.get_children():
		if object is CollisionShape3D:
			host_collider = object.shape.get_debug_mesh().get_aabb().get_volume()
		if object is CollisionPolygon3D:
			host_collider = OwnerPlayer.get_collision_polygon_volume(object)
	return host_collider

var scaling_max = 3.0
var scaling_min = 1.0/3.0

var screenshot : Texture

var camera_used = false

func FPSC_LoadViewmodel():
	return preload("res://viewmodel/vmdl_camera.tscn").instantiate()
	
func _ready():
	super()
	InputMap.add_action("scroll_up")
	var mb_su = InputEventMouseButton.new()
	mb_su.button_index = MOUSE_BUTTON_WHEEL_UP
	InputMap.action_add_event("scroll_up",mb_su)
	InputMap.add_action("scroll_dn")
	var mb_sd = InputEventMouseButton.new()
	mb_sd.button_index = MOUSE_BUTTON_WHEEL_DOWN
	InputMap.action_add_event("scroll_dn",mb_sd)

func FPSC_StartPrimaryFire():
	# do the thing
	if stored_item != null:
		stored_item.mass = stored_item.scale.length()
		stored_item.collision_mask = duped_si.collision_mask
		stored_item.collision_layer = duped_si.collision_layer
		stored_item.freeze = false
		stored_item.visible = true
		stored_item = null
		duped_si = null
		camera_used = false
	if get_owner_raycast().is_colliding():
		if get_owner_raycast().get_collider() is RigidBody3D:
			var collider : RigidBody3D = get_owner_raycast().get_collider()
			if not collider.is_in_group("Non-Pickup"):
				OwnerPlayer.FPSC_ExecuteFade(Color(1,1,1),FPSC_Player.FadeTypes.FADE_IN,0.1)
				duped_si = collider.duplicate()
				stored_item = collider
				stored_item.visible = false
				stored_item.collision_mask = 0
				stored_item.collision_layer = 0
				stored_item.freeze = true
				$camera_capture.play()
				duped_si.freeze = true
				var cam = Camera3D.new()
				cam.rotation_degrees = Vector3(-45,45,0)
				cam.position = cam.transform.basis.z*3
				duped_si.position = Vector3.ZERO
				$SubViewport.add_child(duped_si)
				$SubViewport.add_child(cam)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				screenshot = ImageTexture.create_from_image($SubViewport.get_texture().get_image())
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				$SubViewport.remove_child(duped_si)
				$SubViewport.remove_child(duped_si)
				camera_used = true
			else:
				$camera_deny.play()
		else:
			$camera_deny.play()
	else:
		$camera_deny.play()

func FPSC_StartSecondaryFire():
	if stored_item != null:
		stored_item.visible = true
	else:
		$camera_deny.play()

func FPSC_SecondaryFire():
	if stored_item != null:
		if get_owner_raycast().is_colliding():
			stored_item.position = get_owner_raycast().get_collision_point() + get_bv()*stored_item.scale*get_owner_raycast().get_collision_normal()
		else:
			stored_item.position = get_owner_raycast().target_position * get_owner_raycast().global_transform.basis.z
		if Input.is_action_just_pressed("scroll_up"):
			stored_item.scale += Vector3.ONE*0.1
			if stored_item.scale.length() > scaling_max:
				stored_item.scale = Vector3.ONE*scaling_max
				$camera_deny.play()
		if Input.is_action_just_pressed("scroll_dn"):
			stored_item.scale -= Vector3.ONE*0.1
			if stored_item.scale.length() < scaling_min:
				stored_item.scale = Vector3.ONE*scaling_min
				$camera_deny.play()
	else:
		$camera_deny.play()

func FPSC_EndSecondaryFire():
	if stored_item != null:
		stored_item.mass = stored_item.scale.length()
		stored_item.collision_mask = duped_si.collision_mask
		stored_item.collision_layer = duped_si.collision_layer
		stored_item.freeze = false
		stored_item = null
		duped_si = null
		camera_used = false
		$camera_photo.play()
	else:
		$camera_deny.play()

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is FPSC_Player:
		FPSC_GivePlayerMyself(body)
		if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
		reparent.call_deferred(body) # patch for devtest sourcefall: we remove ourselves from the scene so that when the scene gets emancipated we don't
		visible = false
