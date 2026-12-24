extends Node3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if FPSC_Player.cl_localPlayer.currentWeapon == null or not is_instance_valid(FPSC_Player.cl_localPlayer.currentWeapon):
		return # how???
	if not FPSC_Player.cl_localPlayer.currentWeapon is ATC_WeaponFlipDevice:
		return
	var cw : ATC_WeaponFlipDevice = FPSC_Player.cl_localPlayer.currentWeapon
	var randang = Vector3(randf_range(deg_to_rad(-359),deg_to_rad(359)),randf_range(deg_to_rad(-359),deg_to_rad(359)),randf_range(deg_to_rad(-359),deg_to_rad(359)))
	$flipdevice/CSGBox3D3.global_rotation = Vector3.ZERO if cw.allowed else randang
	$flipdevice/CSGBox3D4.global_rotation = Vector3.ZERO if cw.allowed else randang
	$flipdevice/CSGBox3D4.global_rotation += Vector3(0,0,deg_to_rad(-180))
	if FPSC_Player.cl_localPlayer.currentWeapon.is_dual_flip_device:
		$flipdevice/CSGBox3D3.position.x = 0.02
		$flipdevice/CSGBox3D4.position.x = -0.02
		$flipdevice/CSGBox3D4.visible = true
	$flipdevice/Label3D.text = ("FLIP READY" if FPSC_Player.cl_localPlayer.currentWeapon.is_dual_flip_device or not FPSC_Player.cl_localPlayer.is_inverted else "NOT READY") if cw.allowed else "?ERROR?"
