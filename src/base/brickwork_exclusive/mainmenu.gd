extends IMainMenu
class_name DefaultImpl_MainMenu

# Singleplayer
@export_group("Singleplayer Buttons")
@export var newsp_button : Button
@export var loadsp_button : Button
@export var savesp_button : Button

# Multiplayer
@export_group("Multiplayer Buttons")
@export var disconnect_btn : Button
@export var startmp_button : Button
@export var findmp_button : Button

# Shared
@export_group("Misc. Main Menu Buttons")
@export var resume_button : Button
@export var options_button : Button
@export var quit_button : Button

# Main menu system
@export_group("Main Menu Objects")
@export var name_label : Label
@export var version_label : Label
@export var main_menu : Control

# Options menu system
@export_group("Options Menu Objects")
@export var sensitivity_slider : Slider
@export var fov_slider : Slider
@export var volume_slider : Slider # this one can be empty since it didn't exist prior to Chapter 2 Playtest
@export var flags_container : Control # This control is expected to contain toggleable buttons whose names coorespond to variables inside LevelManager.
@export var buttonmap_container : Control # This control is expected to contain buttons.
@export var options_menu : Control

@export_group("Start Server Options")
@export var maxplayers_slider : Slider
@export var map_dropdown : MenuButton
@export var start_server_button : Button
@export var start_server_menu : Control

@export_group("Join Server Options")
@export var ip_address_input : LineEdit
@export var join_server_button : Button
@export var join_server_menu : Control

@export_group("New Game Menu Options")
@export var chapter_container : Container
@export var bonus_chapter_container : Container
@export var new_game_menu : Control

# List of "Cancel" buttons.
@export_group("Cancel Buttons")
@export var cancel_buttons : Array[Button] = []

func on_chapter_selected(map:String):
	BWTK_Coordinator.maxplayers = 1 # quick fix, why wasn't this here in history-hall?
	# well, I just overwrote the entire src/base/ directory just to be safe that we're up to date with atc_legacy
	FPSC_LevelManager.ChangeLevel("res://maps/" + map + ".tscn")
	if is_instance_valid(self) and is_inside_tree():
		get_tree().change_scene_to_file("res://instances/core/gameboot.tscn")

func _ready():
	if "-ForceMP" in OS.get_cmdline_args(): FPSC_LevelManager.metadata.HasMultiplayer = true
	if PostDisconnect:
		if not BWTK_Coordinator.is_solo:
			BWTK_Coordinator.SendMessageToServer(BWTK_Coordinator.BMSG_CONNECTION_DROP,"Disconnect from server")
		else:
			BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_CONNECTION_DROP,"Server shutting down")
		if BWTK_Coordinator.is_solo:
			BWTK_Coordinator.get_node("SV_Level").queue_free()
			BWTK_Coordinator.SV_targetMap = ""
			BWTK_Coordinator.is_solo = false
		BWTK_Coordinator.is_running = false
		BWTK_Coordinator.get_node("C_Level").queue_free()
		FPSC_Player.cl_localPlayer = null
		FPSC_Player.sessionPlayers = []
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	name_label.text = FPSC_LevelManager.metadata.GameName
	version_label.text = FPSC_LevelManager.metadata.Version
	if FPSC_Player.cl_localPlayer == null or not is_instance_valid(FPSC_Player.cl_localPlayer):
		var menubg = load("res://maps/" + FPSC_LevelManager.metadata.BackgroundMaps[0] + ".tscn").instantiate()
		add_child(menubg)
		disconnect_btn.visible = false
		resume_button.visible = false
	else:
		disconnect_btn.connect("pressed",_disconnect)
		resume_button.pressed.connect(func():
			FPSC_Player.cl_localPlayer.paused = false
			get_tree().paused = false
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			FPSC_ConsoleInstance.stale_mode = Input.MOUSE_MODE_VISIBLE
			FPSC_Player.cl_localPlayer.pausemenu.queue_free() # self
			cancel()
		)
	if not FPSC_LevelManager.metadata.HasMultiplayer:
		newsp_button.visible = true
		loadsp_button.visible = true
		savesp_button.visible = not (FPSC_Player.cl_localPlayer == null or not is_instance_valid(FPSC_Player.cl_localPlayer))
		startmp_button.visible = false
		findmp_button.visible = false
		disconnect_btn.visible = false
		for chapterName in FPSC_LevelManager.metadata.Chapters:
			var button = Button.new()
			button.text = FPSC_LocalizationSystem.FPSC_GetLocalString("Chapters." + chapterName)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(on_chapter_selected.bind(chapterName))
			chapter_container.add_child(button)
		for chapterName in FPSC_LevelManager.metadata.BonusChapters:
			var button = Button.new()
			button.text = FPSC_LocalizationSystem.FPSC_GetLocalString("BonusChapters." + chapterName)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(on_chapter_selected.bind(chapterName))
			bonus_chapter_container.add_child(button)
	quit_button.pressed.connect(func():
		if BWTK_Coordinator.is_client:
			BWTK_Coordinator.SendMessageToServer(BWTK_Coordinator.BMSG_CONNECTION_DROP,"Disconnect from server")
		else:
			if BWTK_Coordinator.is_running: BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_CONNECTION_DROP,"Server shutting down")
		get_tree().quit()
	)
	options_button.pressed.connect(func():
		main_menu.visible = false
		options_menu.visible = true
	)
	startmp_button.pressed.connect(func():
		main_menu.visible = false
		start_server_menu.visible = true
	)
	findmp_button.pressed.connect(func():
		main_menu.visible = false
		join_server_menu.visible = true
	)
	start_server_button.pressed.connect(func():
		if selected_item == -1:
			OS.alert("Cannot start server without a map selected!")
		else:
			var map = levels_by_id[selected_item]
			FPSC_LevelManager.ChangeLevel(map)
			if is_instance_valid(self) and is_inside_tree():
				get_tree().change_scene_to_file("res://instances/core/gameboot.tscn")
	)
	map_dropdown.get_popup().id_pressed.connect(id_pressed)
	join_server_button.pressed.connect(func():
		var ip : String = ip_address_input.text.split(":")[0]
		if not ip.is_valid_ip_address():
			OS.alert("Cannot join an IP that is not valid!")
		else:
			BWTK_Coordinator.start_client(ip_address_input.text)
			get_tree().change_scene_to_file("res://instances/core/gameboot.tscn")
	)
	newsp_button.pressed.connect(func():
		main_menu.visible = false
		new_game_menu.visible = true
	)
	
	# The format for an mconf file is this:
	
	# [KV pair (InputMap), sensitivity, fov, flagsmap (KV pair), volume (volume is exclusive to Chapter 2 Playtest branch)]
	
	FPSC_LevelManager.reload_config()
	
	sensitivity_slider.value = FPSC_LevelManager.sensitivity
	fov_slider.value = FPSC_LevelManager.fov
	
	if volume_slider != null:
		volume_slider.value = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Master"))
	
	rebuild_binds()
	
	for cancel_button in cancel_buttons:
		cancel_button.pressed.connect(_cancel)
	
	sensitivity_slider.value_changed.connect(set_value_to_slider.bind(sensitivity_slider,&"sensitivity"))
	fov_slider.value_changed.connect(set_value_to_slider.bind(fov_slider,&"fov"))
	if volume_slider != null: volume_slider.drag_ended.connect(set_volume)
	
	find_maps("res://maps")
	
	maxplayers_slider.drag_ended.connect(set_maxplayers)
	
	for item in flags_container.get_children():
		if item is Button:
			item.button_pressed = FPSC_LevelManager.get(item.name)
	

var selected_item = -1

var levels = {}

var levels_by_id = []

func id_pressed(id: int):
	selected_item = id

func find_maps(dir):
	for thing in DirAccess.get_files_at(dir):
		if thing.ends_with(".tscn.remap") or thing.ends_with(".tscn"):
			map_dropdown.get_popup().add_item(thing.split(".tscn")[0])
			levels[thing.split(".tscn")[0]] = dir + "/" + thing.replace(".remap","")
			levels_by_id.append(dir + "/" + thing.replace(".remap",""))
	for thing in DirAccess.get_directories_at(dir):
		find_maps(dir + "/" + thing)

var name_maps = {}

func _disconnect():
	get_tree().change_scene_to_file("res://instances/mainmenu.tscn")
	PostDisconnect = true

static var PostDisconnect = false

func _cancel():
	options_menu.visible = false
	start_server_menu.visible = false
	join_server_menu.visible = false
	main_menu.visible = true
	new_game_menu.visible = false
	save_config()

func rebuild_binds():
	for bind_name in buttonmap_container.get_children():
		if bind_name is Button:
			if not str(bind_name.name) in name_maps:
				bind_name.pressed.connect(set_target_bind.bind(bind_name.name))
				name_maps[str(bind_name.name)] = bind_name.text
			var events : Array[InputEvent] = InputMap.action_get_events(bind_name.name)
			# we don't accept secondary binds here at Masonry Toolkit (Brickwork Toolkit)
			var event : InputEvent = events[0]
			if event is InputEventKey:
				var keycode = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
				bind_name.text = name_maps[str(bind_name.name)].replace("%s",OS.get_keycode_string(keycode))
			elif event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT:
					bind_name.text = name_maps[str(bind_name.name)].replace("%s","Left Mouse Button")
				if event.button_index == MOUSE_BUTTON_RIGHT:
					bind_name.text = name_maps[str(bind_name.name)].replace("%s","Right Mouse Button")
				if event.button_index == MOUSE_BUTTON_MIDDLE:
					bind_name.text = name_maps[str(bind_name.name)].replace("%s","Middle Mouse Button")
				if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					bind_name.text = name_maps[str(bind_name.name)].replace("%s","Mouse Wheel Down")
				if event.button_index == MOUSE_BUTTON_WHEEL_UP:
					bind_name.text = name_maps[str(bind_name.name)].replace("%s","Mouse Wheel Up")
			else:
				bind_name.text = name_maps[str(bind_name.name)].replace("%s",event.as_text())
			

func save_config():
	var config_file = FileAccess.open("user://" + FPSC_LevelManager.metadata.GameInternalName + "/gameconfig.mconf",FileAccess.WRITE)
	# Build input map
	var inputmap = {}
	for action in InputMap.get_actions():
		inputmap[action] = InputMap.action_get_events(action)
	
	# Build flags map
	var kv_pairs = {}
	for item in flags_container.get_children():
		if item is Button:
			kv_pairs[item.name] = item.button_pressed
	
	var data = [
		inputmap,
		FPSC_LevelManager.sensitivity,
		FPSC_LevelManager.fov,
		kv_pairs,
		AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Master"))
	]
	
	config_file.store_var(data,true)
	config_file.close()

func set_maxplayers(changed:bool):
	if changed: BWTK_Coordinator.maxplayers = maxplayers_slider.value

func set_value_to_slider(value:float,slider:Slider,target:StringName):
	print("set_value_to_slider ",value," ",slider.name," ",target)
	FPSC_LevelManager.set(target,value)

func set_volume(changed:bool):
	if changed: AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Master"),volume_slider.value)

var target_bind = &""

func set_target_bind(bind_name:StringName):
	target_bind = bind_name

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		if event.is_pressed():
			#print("beep (" + event.as_text() + ")")
			if target_bind != &"":
				InputMap.action_erase_events(target_bind)
				InputMap.action_add_event(target_bind,event)
				target_bind = &""
				rebuild_binds()

func cancel():
	save_config()
