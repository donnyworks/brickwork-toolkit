@tool
extends Node3D

@export var flip_objects := true
@export var flip_player := true
@export var flip_objects_with_player := true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$CSGBox3D.material = $CSGBox3D.material.duplicate(true)
	$CSGBox3D2.material = $CSGBox3D2.material.duplicate(true)
	$CSGBox3D3.material = $CSGBox3D3.material.duplicate(true)
	$CSGBox3D4.material = $CSGBox3D4.material.duplicate(true)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Label3D.text = "STAND HERE\nTO FLIP GRAVITY" if flip_player else "PLACE OBJECT HERE\nTO FLIP ITS GRAVITY"
	$CPUParticles3D.gravity = Vector3(0,9.8,0) * transform.basis.y
	$CSGBox3D.material.albedo_color = Color("009bb0" if flip_player else "00b09b")
	$CSGBox3D2.material.albedo_color = Color("00879a" if flip_player else "009a87")
	$CSGBox3D3.material.albedo_color = Color("006b7a" if flip_player else "007a6b")
	$CSGBox3D4.material.albedo_color = Color("00525e" if flip_player else "005e52")
	#$CSGBox3D2.material = $CSGBox3D2.material.duplicate(true)
	#$CSGBox3D3.material = $CSGBox3D3.material.duplicate(true)
	#$CSGBox3D4.material = $CSGBox3D4.material.duplicate(true)
	pass


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is FPSC_Player:
		var OwnerPlayer : FPSC_Player = body
		
		if not OwnerPlayer.is_inverted:
			if flip_player: OwnerPlayer.flip_down_is_up()
			if OwnerPlayer.host_object != null and not OwnerPlayer.host_object.is_in_group("Non-Flipable"):
				if flip_objects_with_player: OwnerPlayer.host_object.gravity_scale = -1
		else:
			if flip_player: OwnerPlayer.flip_up_is_up()
			if OwnerPlayer.host_object != null and not OwnerPlayer.host_object.is_in_group("Non-Flipable"):
				if flip_objects_with_player: OwnerPlayer.host_object.gravity_scale = 1
	if body is RigidBody3D and flip_objects:
		body.gravity_scale = -body.gravity_scale
