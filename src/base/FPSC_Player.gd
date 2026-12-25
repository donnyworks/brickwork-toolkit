@tool
extends CharacterBody3D
class_name FPSC_Player

enum FadeTypes{
	FADE_NONE = 0,
	FADE_IN = 1,
	FADE_OUT = 2
}
@export var entrance_number := 0 ## Determines which entrance to use. See FPSC_TriggerChangelevel.
@export_group("Fade Controls")
@export_enum("No Fade","Fade In","Fade Out") var fade_type = 0
@export var fade_color : Color
@export var fade_duration : float = 1.0
@export_group("Player Move Control")
@export var can_crouch := true
@export_group("Player Speed Controls")
@export var SPEED = 5.0
@export var SPEED_SPRINT = 6.0
@export var SPEED_CROUCH = 4.0
@export var JUMP_VELOCITY = 4.5
@export var accel = 14 ## This variable was taken from SMORCE 3. The movement was smoother there, so that's why I took it.
@export var DRAG = 1.0 ## Drag resistance is used whenever the player is slowing down
@export var velocity_music : AudioStream
@export var velocity_music_threshold : float = 10.0
@export_group("Player Look Controls")
@export var lookMin = -90
@export var lookMax = 90

var footsteps = [preload("res://sound/player/footsteps1.wav"),preload("res://sound/player/footsteps2.wav"),preload("res://sound/player/footsteps3.wav")]

func chooseRandomFromArray(array:Array):
	return array[randi_range(0,len(array) - 1)]

static var base_speed = 5.0
static var base_jv = 4.5
static var base_speed_sprint = 6.0
static var base_speed_crouch = 4.0

var isListenServer = false

static var sessionPlayers : Array[FPSC_Player] = []

var currentViewmodel = Node3D.new()

var inventory = [[],[],[],[],[],[]]

var fov_desired = 90

var currentWeapon : FPSC_Weapon = null:
	set(value):
		if value.CanBeEquipped:
			currentWeapon = value
		else:
			print("Feature flag for weapon not enabled, cannot be equipped!")

func FPSC_SetupViewmodel(actual_viewmodel:Node):
	if isSimulated: return
	print("CLIENT ",BWTK_Coordinator.SH_GetClientID())
	if currentViewmodel.is_inside_tree():
		$ViewmodelRenderer.remove_child(currentViewmodel)
	$ViewmodelRenderer.add_child(actual_viewmodel)
	currentViewmodel = actual_viewmodel

var LegacyViewMode = false

var health = 100:
	set(v):
		if v <= 0 and health > 0: # this prevents duped player deaths caused by infinitely touching an ImpulseDamageActivatable
			FPSC_ExecuteFade(Color(1,0,0,0.5),FadeTypes.FADE_IN,2)
			$death.play()
			FPSC_CaptionSystem.FPSC_AddCaptionLine("Player.Death")
		health = v

var paused = false

func dynamo_setup_lightmodel():
	if isSimulated: return
	for light in get_tree().get_nodes_in_group("lights"):
		$ViewmodelRenderer.add_child(light.duplicate())

func dynamo_cam_track():
	if isSimulated: return
	if currentViewmodel != null:
		currentViewmodel.position = $Camera3D.global_position
		currentViewmodel.rotation = $Camera3D.global_rotation
	$ViewmodelRenderer/Camera3D.position = $Camera3D.global_position
	$ViewmodelRenderer/Camera3D.rotation = $Camera3D.global_rotation

func FPSC_GetHitscanRaycast():
	return $Camera3D/RayCast3D

func FPSC_ExecuteFade(fade_color : Color,fade_type : FadeTypes,fade_duration : float):
	if isSimulated: return # No,
	print("Fade type ",fade_type)
	print("for ",fade_duration)
	$TransFade.color = fade_color
	if fade_type != FadeTypes.FADE_NONE and fade_type != 0:
		var t = create_tween()
		t.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
		if fade_type == FadeTypes.FADE_IN or fade_type == 1:
			$TransFade.self_modulate = Color(1,1,1,1)
			t.tween_property($TransFade,"self_modulate",Color(1,1,1,0),fade_duration)
		if fade_type == FadeTypes.FADE_OUT or fade_type == 2:
			t.tween_property($TransFade,"self_modulate",Color(1,1,1,1),fade_duration)
		await get_tree().create_timer(fade_duration).timeout
		if BWTK_Coordinator.maxplayers < 2: get_tree().paused = false
	else:
		if BWTK_Coordinator.maxplayers < 2: get_tree().paused = false

func FPSC_ShowChapterTitle(title:String,color:Color,duration:float,subtext=""):
	title = FPSC_LocalizationSystem.FPSC_GetLocalString(title)
	subtext = FPSC_LocalizationSystem.FPSC_GetLocalString(subtext)
	$ChapterTitle.self_modulate = color
	$ChapterTitle.text = ""
	for character in title:
		$ChapterTitle.text += " "
	$ChapterTitle.text += "\n"
	for character in subtext:
		$ChapterTitle.text += " "
	var idx = 0
	var inBrackets = false
	@warning_ignore("shadowed_global_identifier")
	for char in range(0,len(title)):
		$ChapterTitle.text[char] = title[char]
		if title[char] == "[": inBrackets = true
		if title[char] == "]": inBrackets = false
		if not inBrackets: await get_tree().create_timer(0.01, true, false).timeout
		idx += 1
	idx += 1
	inBrackets = false
	for char in range(0,len(subtext)):
		$ChapterTitle.text[idx + char] = subtext[char]
		if subtext[char] == "[": inBrackets = true
		if subtext[char] == "]": inBrackets = false
		if not inBrackets: await get_tree().create_timer(0.01, true, false).timeout
	await get_tree().create_timer(duration).timeout
	var f = create_tween()
	f.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	var new_color = color
	new_color.a = 0
	f.tween_property($ChapterTitle,"self_modulate",new_color,0.5)

var simulator = false

var simulatedBody = CharacterBody3D.new()

var fps = true

var spos = Vector3.ZERO
var srot = Vector3.ZERO

func _togglefps():
	fps = not fps

static var cl_localPlayer : FPSC_Player = null ## CLIENT SIDE OWNER EXCLUSIVE!

var canPause = true

func _ready():
	if entrance_number != FPSC_LevelManager.entrance_number:
		queue_free()
		return
	if get_parent().name != "C_Level" and get_parent().name != "SV_Level":
		queue_free()
		return
	if not name.is_valid_int():
		print("Attempted to spawn player invalidly.")
		queue_free()
		BWTK_Coordinator.player_spawnpoints.append([global_position,global_rotation])
		return
	#force_grounded = true
	$velocity.stream = velocity_music
	$velocity.autoplay = true
	$velocity.playing = true
	base_speed = SPEED
	base_jv = JUMP_VELOCITY
	base_speed_sprint = SPEED_SPRINT
	base_speed_crouch = SPEED_CROUCH
	FPSC_ConsoleInstance.stale_mode = Input.MOUSE_MODE_CAPTURED
	$MapSelectionLabel.visible = FPSC_BuildFeatures.BuildFeatures.FEATURE_MAPSELECTOR
	isSimulated = true if (get_parent().name != "C_Level") else name != str(BWTK_Coordinator.GetFunnyID())
	# sorry atc_ch2_two_buttons_one_flip, we can't preserve this kinda state anymore
	$Camera3D.position.y = 0.7
	is_inverted = false
	$Camera3D.rotation.z = 0
	
	$CollisionShape3D.shape = $CollisionShape3D.shape.duplicate()
	var wpn = FPSC_TestWeapon.new()
	wpn.OwnerPlayer = self
	currentWeapon = wpn
	get_parent().add_child.call_deferred(wpn)
	sessionPlayers.append(self)
	if isSimulated:
		return
	else:
		cl_localPlayer = self
	if BWTK_Coordinator.maxplayers < 2: get_tree().paused = true
	FPSC_ExecuteFade(fade_color,fade_type,fade_duration)
	LegacyViewMode = not FPSC_BuildFeatures.BuildFeatures.FEATURE_DYNAMO
	if not LegacyViewMode:
		dynamo_setup_lightmodel()
	$Camera3D.fov = fov_desired
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	BWTK_Coordinator.ChatMessage.connect(OnChatMessageRecieved)
	await get_tree().process_frame
	mapNames = FPSC_GlobalState.maps_listed.keys()
	mapPaths = FPSC_GlobalState.maps_listed.values()
	var button = $MenuGUIElement/TemplateButton
	for item in FPSC_GlobalState.maps_listed:
		var button_item = button.duplicate()
		button_item.visible = true
		button_item.text = "Map: " + item
		button_item.connect("ButtonPressure",MapButtonHandler)
		$MenuGUIElement/GridContainer/MapControls.add_child(button_item)
	var button_item = button.duplicate()
	button_item.visible = true
	button_item.text = "Open Doors On Use"
	button_item.connect("ButtonPressure",PlayerButtonHandler)
	$MenuGUIElement/GridContainer/PlayerControls.add_child(button_item)
	if FPSC_LevelManager.PlayerRelPos != Vector3.ZERO:
		position = position + FPSC_LevelManager.PlayerRelPos
		global_rotation = global_rotation + FPSC_LevelManager.PlayerRelRot
		if FPSC_LevelManager.PlayerHeldProp != null:
			get_tree().current_scene.add_child(FPSC_LevelManager.PlayerHeldProp)
			host_object = FPSC_LevelManager.PlayerHeldProp
			pocket_object = FPSC_LevelManager.PlayerPocketProp
			FPSC_LevelManager.PlayerHeldProp = null
		FPSC_LevelManager.PlayerRelPos = Vector3.ZERO
	await get_tree().process_frame
	await get_tree().process_frame
	force_grounded = false
	$Camera3D.position.y = 0.7
	is_inverted = false
	$Camera3D.rotation.z = 0

var allow_open_on_use = false

func PlayerButtonHandler(btn_name:String):
	if btn_name == "Open Doors On Use":
		allow_open_on_use = not allow_open_on_use

func MapButtonHandler(btn_name:String):
	paused = false
	if BWTK_Coordinator.maxplayers < 2: get_tree().paused = false
	var mapName = btn_name.replace("Map: ","")
	get_tree().change_scene_to_file(FPSC_GlobalState.maps_listed[mapName])
	pass

func get_collision_polygon_volume(poly_3d: CollisionPolygon3D) -> float:
	var points = poly_3d.polygon
	# A polygon needs at least 3 points to have an area
	if points.size() < 3:
		return 0.0
	
	var area = 0.0
	var num_points = points.size()
	
	# Shoelace formula to calculate 2D polygon area
	for i in range(num_points):
		var p1 = points[i]
		var p2 = points[(i + 1) % num_points] # Loops back to the first point at the end
		area += (p1.x * p2.y) - (p2.x * p1.y)
		
	area = abs(area) * 0.5
	
	# Volume = 2D Area * Extrusion Depth
	return area * poly_3d.depth
var hasPauseFireEnded = false

var mapSelectorMap = 0

var mapNames = FPSC_GlobalState.maps_listed.keys()
var mapPaths = FPSC_GlobalState.maps_listed.values()

var camera_fov_extents = [75.0, 85.0]

var pocket_object = null

var host_object : RigidBody3D = null

var sprinting = false

var state_nukecode = [false,false,false,false,false,false,false,false,false]

func scanForThisDoor(door:CSGShape3D,node:Node):
	for object in node.get_children():
		pass
		#if object is FPSC_DoorActivatable:
		#	if object.object_as_door == door:
		#		object.on_enter(self)
		#else:
		#	scanForThisDoor(door,object)

func recurse_nuke(node:Node):
	for n in node.get_children():
		if n.has_method("FPSC_GetMPState"):
			if n is Node3D:
				n.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.visible = not randi_range(0,100) == 50
			#if n is FPSC_DoorActivatable or n is FPSC_RotatingDoorActivatable:
			#	var nn = n.object_as_door
			#	nn.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.visible = not randi_range(0,100) == 50
		if n is RigidBody3D:
			n.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			n.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			n.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			n.visible = not randi_range(0,100) == 50
			if n is Node3D:
				n.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
				n.visible = not randi_range(0,100) == 50
			#if n is FPSC_DoorActivatable or n is FPSC_RotatingDoorActivatable:
			#	var nn = n.object_as_door
			#	nn.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
			#	nn.visible = not randi_range(0,100) == 50
		#if n is FPSC_Trigger:
		#	n.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
		#	n.rotation += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
		#	n.scale += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
		#	n.visible = not randi_range(0,100) == 50
		if n is CanvasItem:
			n.position += Vector2(randf_range(-1,1),randf_range(-1,1))
			n.rotation += randf_range(-1,1)
			n.scale += Vector2(randf_range(-1,1),randf_range(-1,1))
			n.visible = not randi_range(0,100) == 50
		recurse_nuke(n)
			

var templatePauseMenu = preload("res://instances/mainmenu.tscn")

var pausemenu = null

func FPSC_DealDamageTurret():
	if health < 1: return
	health -= 0.5
	FPSC_ExecuteFade(Color(1.0,0.0,0.0,0.5),FadeTypes.FADE_IN,2)
	await get_tree().create_timer(2).timeout
	if health < 1: return
	health += 0.5

func OnChatMessageRecieved(msg:String):
	$ChatBaseboard/ChatHistory.text += msg + "\n"
	if not $ChatBaseboard.visible:
		var fade = create_tween()
		fade.tween_property($ChatBaseboard,"self_modulate",Color(1,1,1,1),0.5)
		$ChatBaseboard.visible = true
	await get_tree().create_timer(5.0).timeout
	if $ChatBaseboard.visible:
		var fade = create_tween()
		fade.tween_property($ChatBaseboard,"self_modulate",Color(1,1,1,0.0),2)
		await get_tree().create_timer(2.0).timeout
		$ChatBaseboard.visible = false

func _exit_tree() -> void:
	sessionPlayers.erase(self)

var stored_interact = false

var isSVHoldingProp = false

func _process(delta):
	if Engine.is_editor_hint(): return
	for item in sessionPlayers:
		if item == null: sessionPlayers.erase(item)
		if not is_instance_valid(item): sessionPlayers.erase(item)
	if stored_sprint:
		sprinting = true
		SPEED = SPEED_SPRINT if not stored_crouch else base_speed
	else:
		sprinting = false
		SPEED = base_speed if not stored_crouch else SPEED_CROUCH
	$CollisionShape3D.shape.height = 2.0 if not stored_crouch else 0.7*2.0
	#print(("CLIENT" if get_parent().name == "C_Level" and name == str(BWTK_Coordinator.GetFunnyID()) else "SIMULATED")," ",$CollisionShape3D.shape.height)
	isSimulated = true if (get_parent().name != "C_Level") else name != str(BWTK_Coordinator.GetFunnyID())
	
	if randi_range(0,500) == 500:
		$Camera3D/Label3D2.text = ">"
		await get_tree().create_timer(randf_range(0.1,0.5)).timeout
		$Camera3D/Label3D2.text = ":"
	if velocity.length() > 0.4:
		if currentWeapon == null:
			$AnimationPlayer.play("walk_nogun")
		else:
			$AnimationPlayer.play("walk_withgun")
	else:
		if currentWeapon == null:
			$AnimationPlayer.play("idle_nogun")
		else:
			$AnimationPlayer.play("idle_withgun")
	if stored_interact and not $Camera3D/GrabCast.is_colliding() and not isSVHoldingProp:
		FPSC_CaptionSystem.FPSC_AddCaptionLine("Player.InteractionFailed")
	if isSimulated:
		#print("Simulating character " + name)
		$Camera3D.current = false
		for child in get_children():
			if "visible" in child and not child is VisualInstance3D and not child is Camera3D:
				child.visible = false
		$Playtest.visible = true
		for child in $Playtest.get_children():
			if child is VisualInstance3D:
				child.layers = 1
		# ATTEMPTED PATCH: Move phys pickup to isSimulated so that we don't die
		
		if $Camera3D/RayCast3D.is_colliding():
			$Camera3D/RayCast3D/Sprite3D.global_position = $Camera3D/RayCast3D.get_collision_point()
		if host_object != null:
			host_object.visible = FPSC_LevelManager.propvis
			if $Camera3D/GrabCast.is_colliding() and $Camera3D/GrabCast.get_collider() != host_object:
				var host_collider = null
				for object in host_object.get_children():
					if object is CollisionShape3D:
						host_collider = object.shape.get_debug_mesh().get_aabb().get_volume()
					if object is CollisionPolygon3D:
						host_collider = get_collision_polygon_volume(object)
				host_object.global_position = $Camera3D/GrabCast.get_collision_point() + $Camera3D/GrabCast.get_collision_normal()*host_collider
				host_object.freeze = true
			else:
				host_object.freeze = true
				host_object.global_position = $Camera3D/RayEndpoint.global_position
		if stored_interact:
			stored_interact = false
			if $Camera3D/GrabCast.is_colliding():
				if $Camera3D/GrabCast.get_collider() is RigidBody3D:
					if pocket_object != null and host_object != null:
						host_object.set_physics_process(true)
						host_object.set_physics_process_internal(true)
						host_object.set_process(true)
						host_object.set_process_internal(true)
						host_object.visible = pocket_object.visible
						host_object.collision_layer = pocket_object.collision_layer
						host_object.collision_mask = pocket_object.collision_mask
						host_object.angular_velocity = pocket_object.angular_velocity
						host_object.linear_velocity = pocket_object.linear_velocity
						host_object.freeze = false
						var host_collider = null
						for object in host_object.get_children():
							if object is CollisionShape3D:
								host_collider = object.shape.get_debug_mesh().get_aabb().get_volume()
							if object is CollisionPolygon3D:
								host_collider = get_collision_polygon_volume(object)
						host_object.global_position = $Camera3D/GrabCast.get_collision_point() + $Camera3D/GrabCast.get_collision_normal()*host_collider
						#get_parent().add_child(pocket_object)
						pocket_object = null
						host_object = null
						isSVHoldingProp = false
					host_object = $Camera3D/GrabCast.get_collider()
					if not host_object.freeze and not host_object.is_in_group("Non-Pickup"):
						isSVHoldingProp = true
						host_object.set_physics_process(false)
						host_object.set_physics_process_internal(false)
						host_object.set_process(false)
						host_object.set_process_internal(false)
						pocket_object = host_object.duplicate()
						host_object.visible = false
						host_object.collision_layer = 0
						host_object.collision_mask = 0
					else:
						host_object = null
				elif $Camera3D/GrabCast.get_collider() is CSGShape3D and allow_open_on_use and host_object == null and pocket_object == null:
					# lag the game
					scanForThisDoor($Camera3D/GrabCast.get_collider(),get_tree().current_scene)
				else:
					if pocket_object != null and host_object != null:
						host_object.set_physics_process(false)
						host_object.set_physics_process_internal(false)
						host_object.set_process(false)
						host_object.set_process_internal(false)
						host_object.visible = pocket_object.visible
						host_object.collision_layer = pocket_object.collision_layer
						host_object.collision_mask = pocket_object.collision_mask
						var host_collider = null
						for object in host_object.get_children():
							if object is CollisionShape3D:
								host_collider = object.shape.get_debug_mesh().get_aabb().get_volume()
							if object is CollisionPolygon3D:
								host_collider = get_collision_polygon_volume(object)
						# This patch was made on CH2PT engine branch, but we're backporting it for my sanity.
						# The patch? host_object.global_position = $Camera3D/GrabCast.get_collision_point() + $Camera3D/GrabCast.get_collision_normal()*host_collider
						#host_object.global_position = $Camera3D/RayEndpoint.global_position
						host_object.global_position = $Camera3D/GrabCast.get_collision_point() + $Camera3D/GrabCast.get_collision_normal()*host_collider
						host_object.freeze = false
						#get_parent().add_child(pocket_object)
						pocket_object = null
						host_object = null
						isSVHoldingProp = false
				if $Camera3D/GrabCast.get_collider() is CSGShape3D:
					for object in $Camera3D/GrabCast.get_collider().get_children():
						if object is FPSC_InteractivityMarker:
							if object.activatable != null:
								if is_instance_valid(object.activatable):
									object.activatable.on_enter(self)
			else:
				if pocket_object != null and host_object != null:
					host_object.set_physics_process(false)
					host_object.set_physics_process_internal(false)
					host_object.set_process(false)
					host_object.set_process_internal(false)
					host_object.visible = pocket_object.visible
					host_object.collision_layer = pocket_object.collision_layer
					host_object.collision_mask = pocket_object.collision_mask
					host_object.angular_velocity = pocket_object.angular_velocity
					host_object.linear_velocity = pocket_object.linear_velocity
					host_object.freeze = false
					var host_collider = null
					for object in host_object.get_children():
						print(object.get_class())
						if object is CollisionShape3D:
							host_collider = object.shape.get_debug_mesh().get_aabb().get_volume()
							print($Camera3D/GrabCast.get_collision_normal()*host_collider)
						if object is CollisionPolygon3D:
							host_collider = get_collision_polygon_volume(object)
					host_object.global_position = $Camera3D/RayEndpoint.global_position
					#host_object.position = $Camera3D/GrabCast.get_collision_point() + ($Camera3D/GrabCast.get_collision_normal()*host_collider if host_collider != null else Vector3.ZERO)
					#get_parent().add_child(pocket_object)
					pocket_object = null
					host_object = null
		
		return
	if not is_inside_tree(): return
	if not LegacyViewMode:
		dynamo_cam_track()
	$ViewmodelRenderer.world_3d.environment = get_world_3d().environment
	$health.text = str(int(floor(health))) # finally, after 6 months, patched decimals appearing in the player's HP value when they got damaged
	$velocity.volume_linear = min(max((velocity.length() - SPEED_SPRINT)/velocity_music_threshold,0.0),1.0)
	camera_fov_extents = [FPSC_LevelManager.fov, FPSC_LevelManager.fov + 10.0]
	$MapSelectionLabel.text = """Map Selector
< %s >""".replace("%s",mapNames[mapSelectorMap])
	if Input.is_action_just_pressed("ui_right") and FPSC_BuildFeatures.BuildFeatures.FEATURE_MAPSELECTOR:
		if mapSelectorMap + 1 < len(mapNames):
			mapSelectorMap += 1
		else:
			mapSelectorMap = 0
	if Input.is_action_just_pressed("ui_left") and FPSC_BuildFeatures.BuildFeatures.FEATURE_MAPSELECTOR:
		if mapSelectorMap - 1 > -1:
			mapSelectorMap -= 1
		else:
			mapSelectorMap = len(mapNames) - 1
	if Input.is_action_just_pressed("pause") and canPause:
		paused = not paused
		if BWTK_Coordinator.maxplayers < 2: get_tree().paused = paused
		match Input.mouse_mode:
			Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			Input.MOUSE_MODE_VISIBLE:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if $ViewmodelRenderer.size != get_tree().root.size:
		$ViewmodelRenderer.size = get_tree().root.size
	if paused:
		if pausemenu == null and not FPSC_ConsoleInstance.visible:
			pausemenu = templatePauseMenu.duplicate().instantiate()
			add_child(pausemenu)
		$MenuGUIElement.visible = Input.is_action_pressed("p_devmenu")
		if currentWeapon != null:
			if currentWeapon.FPSC_CanPrimaryFire() and not hasPauseFireEnded:
				hasPauseFireEnded = true
				currentWeapon.FPSC_EndPrimaryFire()
			if currentWeapon.FPSC_CanSecondaryFire() and not hasPauseFireEnded:
				hasPauseFireEnded = true
				currentWeapon.FPSC_EndSecondaryFire()
		if Input.is_action_just_pressed("ui_accept") and FPSC_BuildFeatures.BuildFeatures.FEATURE_MAPSELECTOR:
			FPSC_LevelManager.ChangeLevel(mapPaths[mapSelectorMap])
		return
	else:
		if pausemenu != null:
			pausemenu.cancel()
			pausemenu.queue_free()
			pausemenu = null
		hasPauseFireEnded = false
	if Input.is_action_just_pressed("p_fwd") and FPSC_LevelManager.interloping:
		if not state_nukecode[0]:
			state_nukecode[0] = true
		else:
			if state_nukecode[1]:
				state_nukecode[2] = true
			else:
				state_nukecode[0] = false
				state_nukecode[1] = false
	if Input.is_action_just_pressed("p_bwd"):
		if state_nukecode[0] and not state_nukecode[1]:
			state_nukecode[1] = true
		else:
			state_nukecode[0] = false
			state_nukecode[1] = false
	if Input.is_action_just_pressed("p_rht"):
		if state_nukecode[3]:
			state_nukecode[4] = true
		else:
			state_nukecode[3] = true
	if Input.is_action_just_pressed("p_lft"):
		if state_nukecode[4]:
			state_nukecode[5] = true
		else:
			state_nukecode[3] = false
	if Input.is_action_just_pressed("p_jmp"):
		if state_nukecode[5]:
			state_nukecode[6] = true
		else:
			state_nukecode[4] = false
	if Input.is_action_just_pressed("p_flashlight"):
		if state_nukecode[7]:
			recurse_nuke(get_tree().current_scene)
			pass # todo: flashnuke
		if state_nukecode[6]:
			state_nukecode[7] = true
		
	if health <= 0:
		$Camera3D.position.y = -0.2
		if Input.is_action_just_pressed("ui_accept"):
			if BWTK_Coordinator.maxplayers > 1 or BWTK_Coordinator.is_client:
				$Camera3D.position.y = 0.7
				BWTK_Coordinator.SendMessageToServer(BWTK_CoordinatorCore.BMSG_PLAYER_RESPAWN,null)
			else:
				FPSC_LevelManager.ChangeLevel(BWTK_Coordinator.SV_targetMap)
		return
	#else:
	#	$Camera3D.position.y = 0.7 if $Camera3D.position.y == -0.2 else $Camera3D.position.y
	# SMORCE 3 / FPS CONTROLLER TEMPLATE
	if Input.is_action_pressed("p_zoom"):
		camera_fov_extents[0] = 30.0
	else:
		camera_fov_extents[0] = FPSC_LevelManager.fov
	if abs(velocity.x) > base_speed or abs(velocity.z) > base_speed:
		$Camera3D.fov = lerp($Camera3D.fov, camera_fov_extents[1], 10*delta)
	else:
		$Camera3D.fov = lerp($Camera3D.fov, camera_fov_extents[0], 10*delta)
	if Input.is_action_just_pressed("ui_accept") and FPSC_BuildFeatures.BuildFeatures.FEATURE_MAPSELECTOR:
		FPSC_LevelManager.ChangeLevel(mapPaths[mapSelectorMap])
	if currentWeapon == null: return
	if $Camera3D/RayCast3D.is_colliding():
		if $Camera3D/RayCast3D.get_collider() is FPSC_Weapon: # Gotta love how we have dedicated functions coded for sourcebox
			$Camera3D/RayCast3D.get_collider().FPSC_WeaponOnPickerHover()
	if Input.is_action_just_pressed("p_fire"):
		if currentWeapon.FPSC_CanPrimaryFire():
			currentWeapon.FPSC_StartPrimaryFire()
	if Input.is_action_pressed("p_fire"):
		if currentWeapon.FPSC_CanPrimaryFire():
			currentWeapon.FPSC_PrimaryFire()
	if Input.is_action_just_pressed("p_alt"):
		if currentWeapon.FPSC_CanSecondaryFire():
			currentWeapon.FPSC_StartSecondaryFire()
	if Input.is_action_pressed("p_alt"):
		if currentWeapon.FPSC_CanSecondaryFire():
			currentWeapon.FPSC_SecondaryFire()
	if Input.is_action_just_released("p_fire"):
		if currentWeapon.FPSC_CanPrimaryFire():
			currentWeapon.FPSC_EndPrimaryFire()
	if Input.is_action_just_released("p_alt"):
		if currentWeapon.FPSC_CanSecondaryFire():
			currentWeapon.FPSC_EndSecondaryFire()
	if Input.is_action_just_pressed("p_reload"):
		currentWeapon.FPSC_Reload()

var stored_jump = false
var stored_movedir = Vector2.ZERO
var stored_crouch = false
var stored_sprint = false

func modify_velocity(is_jumping:bool,move_vector:Vector2,delta:float):
	if not noclip:
		if is_jumping and mstk_is_on_floor():
			velocity.y = JUMP_VELOCITY if not is_inverted else -JUMP_VELOCITY

		# Get the input direction and handle the movement/deceleration.
		# As good practice, you should replace UI actions with custom gameplay actions.
		var input_dir := move_vector
		var direction := (global_transform.basis * Vector3(input_dir.x if not is_inverted else -input_dir.x, 0, input_dir.y)).normalized()
		if direction and mstk_is_on_floor() and not $AudioStreamPlayer3D.playing:
			$AudioStreamPlayer3D.stream = chooseRandomFromArray(footsteps)
			$AudioStreamPlayer3D.play()
		if not direction or not mstk_is_on_floor():
			if $AudioStreamPlayer3D.playing:
				$AudioStreamPlayer3D.stop()
		if (not abs(velocity.x) > SPEED_SPRINT) or mstk_is_on_floor(): velocity.x = lerp(velocity.x, direction.x * SPEED, accel * delta)
		if (not abs(velocity.z) > SPEED_SPRINT) or mstk_is_on_floor(): velocity.z = lerp(velocity.z, direction.z * SPEED, accel * delta)
	else:
		var input_dir := move_vector
		var direction = ($Camera3D.global_transform.basis * Vector3(input_dir.x if not is_inverted else -input_dir.x, 0, input_dir.y)).normalized()
		velocity.x = lerp(velocity.x, direction.x * SPEED*2, accel * delta)
		velocity.y = lerp(velocity.y, direction.y * SPEED*2, accel * delta)
		velocity.z = lerp(velocity.z, (direction.z * SPEED)*2, accel * delta)
	#if direction:
		#if not abs(velocity.x) > SPEED: velocity.x = direction.x * SPEED
		#if not abs(velocity.z) > SPEED: velocity.z = direction.z * SPEED
	#else:
	#	if is_on_floor():
	#		velocity.x = move_toward(velocity.x, 0, SPEED)
	#		velocity.z = move_toward(velocity.z, 0, SPEED)


var isSimulated = true # for one frame...

var isBeingFlung = false

func FPSC_GetMPState():
	return [
		velocity,
		position,
		rotation,
		$Camera3D.rotation,
		currentWeapon.FPSC_GetMPState() if currentWeapon != null else [],
		noclip,
		health,
		str(currentWeapon.get_path()) if currentWeapon != null else null,
		stored_interact,
		$Camera3D.position,
		is_inverted,
		$Camera3D/Label3D2.text,
		isSVHoldingProp]

var AS_SUPPRESS_ERR = false

func FPSC_ApplyMPState(state):
	velocity = state[0]
	position = state[1]
	if isSimulated: # clientside, not local player (or serverside!)
		rotation = state[2]
		$Camera3D.rotation = state[3]
	$Camera3D.rotation.z = state[3].z
	if currentWeapon != null: currentWeapon.FPSC_ApplyMPState(state[4])
	# todo: crouch (state[5])
	noclip = state[5]
	health = state[6] # dear donny: please for the love of god stop being SUCH A FU(nction call)ING MORON
	if state[7] != null and currentWeapon == null:
		if get_node_or_null(str(state[7]).replace("SV_Level","C_Level")) != null:
			currentWeapon = get_node_or_null(str(state[7]).replace("SV_Level","C_Level"))
			currentWeapon.FPSC_GivePlayerMyself(self)
		else:
			if not AS_SUPPRESS_ERR:
				push_error("Could not equip weapon: No such weapon (ref: $w)".replace("$w",str(state[7])))
				AS_SUPPRESS_ERR = true
	if state[8]: # stored_interact, set to false when server responds
		stored_interact = false
	$Camera3D.position = state[9]
	is_inverted = state[10]
	$Camera3D/Label3D2.text = state[11]
	isSVHoldingProp = state[12]

var noclip = false

func FPSC_GetInputs():
	stored_jump = Input.is_action_just_pressed("p_jmp")
	stored_movedir = Input.get_vector("p_lft", "p_rht", "p_fwd", "p_bwd")
	stored_crouch = Input.is_action_pressed("p_crouch")
	stored_sprint = Input.is_action_pressed("p_run")
	stored_interact = Input.is_action_just_pressed("p_use")
	return [
		stored_jump,
		stored_movedir,
		rotation,
		$Camera3D.rotation,
		stored_crouch,
		stored_sprint,
		currentWeapon.FPSC_GetInputs() if currentWeapon != null else [],
		stored_interact,
		currentWeapon.get_path() if currentWeapon != null else null]

func FPSC_ApplyInputs(m_args):
	stored_jump = m_args[0]
	stored_movedir = m_args[1]
	if isSimulated: # clientside, not local player (or serverside!)
		rotation = m_args[2]
		$Camera3D.rotation.x = m_args[3].x
	stored_crouch = m_args[4]
	stored_sprint = m_args[5]
	if currentWeapon != null and m_args[6] != []: currentWeapon.FPSC_ApplyInputs(m_args[6]) # if m_args[6] is null, it means the local client hasn't wielded their weapon yet
	stored_interact = m_args[7]
	if currentWeapon == null and m_args[8] != null: # inverse of previous operation in GetMPState
		var state = [0,0,0,0,0,0,0,m_args[8]]
		if get_node_or_null(str(state[7]).replace("C_Level","SV_Level")) != null:
			currentWeapon = get_node_or_null(str(state[7]).replace("C_Level","SV_Level"))
			currentWeapon.FPSC_GivePlayerMyself(self)
		else:
			if not AS_SUPPRESS_ERR:
				push_error("Could not equip weapon: No such weapon (ref: $w)".replace("$w",str(state[7])))
				AS_SUPPRESS_ERR = true

var has_gravity = true

var has_movement = true

var force_grounded = false

var is_inverted := false

@onready var world = get_world_3d()

var ptctr = false

func flip_up_is_up():
	var camera_roll_tween = create_tween()
	camera_roll_tween.tween_property($Camera3D,"rotation",$Camera3D.rotation * Vector3(1,0,0),1)
	var camera_pos_tween = create_tween()
	camera_pos_tween.tween_property($Camera3D,"position",Vector3(0,0.7,0),1)
	time_remaining = 1.0
	has_gravity = false
	#has_movement = false
	is_inverted = false
	velocity = Vector3.ZERO
	await get_tree().create_timer(1,false).timeout
	time_remaining = 1.0
	has_gravity = true
	has_movement = true
	velocity = velocity + Vector3(0,-velocity.y*2,0)

var time_remaining = 1.0

func flip_down_is_up():
	var camera_roll_tween = create_tween()
	camera_roll_tween.tween_property($Camera3D,"rotation",$Camera3D.rotation * Vector3(1,0,0) + Vector3(0,0,deg_to_rad(180)),1)
	var camera_pos_tween = create_tween()
	camera_pos_tween.tween_property($Camera3D,"position",Vector3(0,-0.7,0),1)
	time_remaining = 1.0
	has_gravity = false
	#has_movement = false
	is_inverted = true
	#var newvel = -velocity
	velocity = Vector3.ZERO
	await get_tree().create_timer(1,false).timeout
	time_remaining = 1.0
	has_gravity = true
	has_movement = true
	velocity = velocity + Vector3(0,-velocity.y*2,0)

func mstk_get_gravity():
	return (get_gravity() if not is_inverted else -get_gravity()) if has_gravity else Vector3.ZERO

func mstk_is_on_floor():
	var queery = PhysicsRayQueryParameters3D.create(position + Vector3(0,1,0), position + Vector3(0,1.1,0))
	var hr = world.direct_space_state.intersect_ray(queery)
	if hr: # we're running a manual RAY TRACE[tm]
		ptctr = true
	else:
		ptctr = false
	return (is_on_floor() if not is_inverted else (ptctr or is_on_ceiling())) or force_grounded

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	if not is_inside_tree(): return
	if paused: return
	if health <= 0: return
	isSimulated = true if (get_parent().name != "C_Level") else name != str(BWTK_Coordinator.GetFunnyID())
	# Add the gravity.
	if not is_on_floor():
		velocity += mstk_get_gravity() * delta
	if not isSimulated:
		BWTK_Coordinator.SendMessageToServer(BWTK_CoordinatorCore.BMSG_SEND_NODE_STATE,[get_path(),FPSC_GetInputs()])
	# Handle jump.
	# we call this on both the client and the server, only one actually matters
	modify_velocity(stored_jump,stored_movedir,delta)
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		
		# 3. Check if the object we bumped into is a RigidBody
		# Use RigidBody2D for 2D projects
		if collider is RigidBody3D: 
			# Calculate the push direction (away from the player)
			var push_dir = -collision.get_normal()
			
			# Define how heavy/strong the push force should be
			var push_force = 2.0 
			
			# Apply an impulse to the RigidBody
			# For 2D: collider.apply_impulse(push_dir * push_force)
			collider.apply_impulse(push_dir * push_force, collision.get_position() - collider.global_position)

func _input(event):
	if Engine.is_editor_hint(): return
	if not is_inside_tree(): return
	if isSimulated: return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation_degrees.y -= event.relative.x*FPSC_LevelManager.sensitivity
		var mody = $Camera3D.rotation_degrees.x - event.relative.y*FPSC_LevelManager.sensitivity
		if is_inverted:
			rotation_degrees.y += event.relative.x*FPSC_LevelManager.sensitivity*2.0
			mody = $Camera3D.rotation_degrees.x + event.relative.y*FPSC_LevelManager.sensitivity
		$Camera3D.rotation_degrees.x = clamp(mody,lookMin,lookMax)
