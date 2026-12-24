extends Node3D

@export var on_upgrade_activatable : FPSC_Activatable

func _process(delta: float) -> void:
	$CSGBox3D3.global_rotation = Vector3.ZERO
	$CSGBox3D4.global_rotation_degrees = Vector3(180,0,0)

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is FPSC_Player:
		ATC_WeaponFlipDevice.is_dual_flip_device = true
		if on_upgrade_activatable != null:
			on_upgrade_activatable.on_enter(body)
		queue_free()
