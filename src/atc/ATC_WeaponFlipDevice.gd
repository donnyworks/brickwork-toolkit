extends FPSC_Weapon
class_name ATC_WeaponFlipDevice

@export var pickup_activatable : FPSC_Activatable

@export var pickup_area : Area3D

@export var start_dual = false

static var is_dual_flip_device = false

var allowed = true

func _ready():
	super()
	FPSC_LevelManager.AddConCommand("upgrade_flipdevice",upgrade_flipdevice,"Upgrade to the dual flip device.")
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
	if body is FPSC_Player:
		FPSC_GivePlayerMyself(body)
		if pickup_activatable != null: pickup_activatable._delay_on_enter(body)
		reparent.call_deferred(body) # patch for devtest sourcefall: we remove ourselves from the scene so that when the scene gets emancipated we don't
		visible = false
