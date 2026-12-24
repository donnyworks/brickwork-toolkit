extends FPSC_Weapon
class_name ATC_WeaponFlingDevice

@export var pickup_activatable : FPSC_Activatable

func get_owner_raycast() -> RayCast3D:
	return OwnerPlayer.get_node("Camera3D/RayCast3D")

func get_owner_camera() -> Camera3D:
	return OwnerPlayer.get_node("Camera3D")

func FPSC_LoadViewmodel():
	return preload("res://viewmodel/vmdl_flingdevice.tscn").instantiate()
	
func _ready():
	super()

var push_force = 50

var cooled_down = true

func FPSC_CanPrimaryFire():
	return cooled_down

func FPSC_StartPrimaryFire():
	OwnerPlayer.velocity = get_owner_camera().global_transform.basis.z*-push_force
	cooled_down = false
	await get_tree().create_timer(1.5).timeout
	cooled_down = true

func FPSC_StartSecondaryFire():
	pass

func FPSC_SecondaryFire():
	pass

func FPSC_EndSecondaryFire():
	pass

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is FPSC_Player:
		FPSC_GivePlayerMyself(body)
		if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
		reparent.call_deferred(body) # patch for devtest sourcefall: we remove ourselves from the scene so that when the scene gets emancipated we don't
		visible = false
