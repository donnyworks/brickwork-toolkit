extends Node3D

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if not FPSC_Player.cl_localPlayer.currentWeapon is ATC_WeaponCamera:
		return
	var cw : ATC_WeaponCamera = FPSC_Player.cl_localPlayer.currentWeapon
	$camera.visible = not cw.camera_used
	$photo.visible = not $camera.visible


func _on_photo_visibility_changed() -> void:
	if not FPSC_Player.cl_localPlayer.currentWeapon is ATC_WeaponCamera:
		return
	var cw : ATC_WeaponCamera = FPSC_Player.cl_localPlayer.currentWeapon
	$photo/CSGBox3D/CSGBox3D2/Sprite3D.texture = cw.screenshot
	pass # Replace with function body.
