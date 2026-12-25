extends Node
class_name FPSC_GlobalState

static var maps_listed = {"Waiting to Pear":""}

static var metadata = {}

static func FPSC_LoadGameConfig():
	metadata = JSON.parse_string(FileAccess.get_file_as_string("res://resources/FPSC_GameMetadata.json"))
	maps_listed = metadata.DebugMapList
	FPSC_GlobalState.maps_listed = metadata.DebugMapList
	FPSC_BuildFeatures.BuildFeatures = metadata.BuildFeatures

var target_scene_path: String
var is_loading: bool = false

var LatestLoadedSave = "autosave"

@onready var setters = [FPSC_LocalizationSystem, BWTK_Coordinator]

signal LevelChanged()

var sensitivity := 0.25

var source_mount_path = ""

var entrance_number := 0 ## The number of the player's entry point. Used for multi-entrance levels.

var PlayerRelPos : Vector3
var PlayerRelRot : Vector3
var PlayerHeldProp : RigidBody3D
var PlayerPocketProp : RigidBody3D
var PlayerInverted : bool = false

var console = null

func cmd_print(arg):
	print("[CONSOLE] ",arg)
	if console is Callable:
		console.call(str(arg))

const MTK_Version = 10

var demoname = ""

var demo_starttime = 0.0

var demo_data = {}

var current_frame = 0

var interloping = false

var interloper_active = false

var randomPos = Vector3.ZERO

var randomInitialRotation = Vector3.ZERO

var type = 0

var registered_commands = {}

const MULTIPLAYER_ALLOWED = true

func cmd_map(cmda):
	cmd_print("Changing level to " + cmda[1])
	if FileAccess.file_exists("res://maps/" + cmda[1] + ".tscn") or FileAccess.file_exists("res://maps/" + cmda[1] + ".tscn.remap"):
		FPSC_LevelManager.ChangeLevel("res://maps/" + cmda[1] + ".tscn")
	else:
		cmd_print("Okay, bad news. While Masonry Toolkit supported loading maps from user://, Brickwork Toolkit cannot do that because its server expects reliable systems to be in place")

func cmd_connect(cmda):
	if not MULTIPLAYER_ALLOWED: return
	FPSC_LevelManager.drop_current_level()
	BWTK_Coordinator.start_client(cmda[1])

func cmd_record(cmda):
	demoname = cmda[1]
	cmd_print("Forcing full state update!")
	BWTK_Coordinator.cached_entities = []
	BWTK_Coordinator.build_tree(get_tree().current_scene)
	demo_starttime = Time.get_unix_time_from_system()

func cmd_stop(cmda):
	pass

func OpenFile(path,type:FileAccess.ModeFlags):
	return FileAccess.open("user://" + metadata.GameInternalName + "/" + path,type)

func cmd_playdemo(cmda):
	cmd_print("Can't do that.")

func cmd_setdemo_framerate(cmda):
	demo_frame_interval = 1/float(cmda[1])

func cmd_setdemo_freeroam(cmda):
	demo_freeroam = cmda[1] == "1" or cmda[1] == "true"

func cmd_setdemo_freelook(cmda):
	demo_freelook = cmda[1] == "1" or cmda[1] == "true"

func cmd_version(cmda):
	cmd_print("Godot Engine version " + Engine.get_version_info().string)
	cmd_print("Masonry Toolkit version " + str(MTK_Version))
	cmd_print("Brickwork Toolkit version " + str(BWTK_Coordinator.B_PROTOCOL_VERSION))
	cmd_print(metadata.GameName + " version " + metadata.Version)
	cmd_print("This game DOES NOT support multiplayer!" if not MULTIPLAYER_ALLOWED else "This game supports multiplayer.")

func cmd_noclip(_cmda):
	# there's no sessionPlayer in multiplayer
	if BWTK_Coordinator.is_client:
		BWTK_Coordinator.SendMessageToServer(BWTK_Coordinator.BMSG_SEND_SERVER_CMD,_cmda[0] + " " + str(BWTK_Coordinator.getClientID()))

func cmd_help(cmda):
	if len(cmda) < 2:
		cmd_print("Masonry Toolkit version " + str(MTK_Version))
		cmd_print("Brickwork Toolkit version " + str(BWTK_Coordinator.B_PROTOCOL_VERSION))
		for key in registered_commands:
			cmd_print(key + ": " + registered_commands[key][1])
	else:
		if cmda[1] in registered_commands.keys():
			cmd_print(cmda[1] + " " + registered_commands[cmda[1]][2] + ": " + registered_commands[cmda[1]][1])

func cmd_save(cmda):
	if len(cmda) < 2:
		cmd_print("Invalid syntax for 'save'.")

func cmd_load(cmda):
	if len(cmda) < 2:
		cmd_print("Invalid syntax for 'load'.")

func set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		if child.owner == node: # no. no. no. NO. NO . O > .
			continue
		child.owner = new_owner
		set_owner_recursive(child, new_owner) # Keep digging down

var fov = 75.0

var legacy_buttons = false
var propvis = true
var disable_box_dropper_logic = true

var server = TCPServer.new()

func CMDLine(command:String):
	var cmda = command.split(" ")
	var cmd_found = false
	for key in registered_commands:
		if cmda[0] == key:
			registered_commands[key][0].call(cmda)
			cmd_found = true
	if cmda[0] == "INTERLOPE":
		interloping = true
		cmd_found = true
	if cmda[0] == "get" and interloping:
		cmd_found = true
	if not cmd_found: # The dedicated maxplayers clause got wiped out by doing this, it's just a variable
		for setter in setters:
			if setter.has_method(cmda[0]):
				setter.call(cmda[0])
			elif setter.get(cmda[0]) != null:
				#setter.set(cmda[0],cmda[1])
				var varia = setter.get(cmda[0])
				if varia is String:
					setter.set(cmda[0],cmda[1])
				if varia is int:
					setter.set(cmda[0],int(cmda[1]))
				if varia is bool:
					setter.set(cmda[0],cmda[1] == "true" or cmda[1] == "1")
				if varia is float:
					setter.set(cmda[0],float(cmda[1]))
				if varia is Vector2:
					setter.set(cmda[0],Vector2(float(cmda[1]),float(cmda[2])))
				if varia is Vector3:
					setter.set(cmda[0],Vector3(float(cmda[1]),float(cmda[2]),float(cmda[3])))

func AddConCommand(cmd_name,cmd_function,cmd_helpmessage="TODO: Replace this help message",cmd_args="",requires_cheats:=false):
	registered_commands[cmd_name] = [cmd_function,cmd_helpmessage,cmd_args,requires_cheats]

var mixins = []

var SpecialLaunchMap = ""

func reload_config():
	if FileAccess.file_exists("user://" + FPSC_LevelManager.metadata.GameInternalName + "/gameconfig.mconf"):
		var fa = FileAccess.open("user://" + FPSC_LevelManager.metadata.GameInternalName + "/gameconfig.mconf",FileAccess.READ)
		var multivar = fa.get_var(true)
		for action in multivar[0]:
			InputMap.action_erase_events(action)
			for event in multivar[0][action]:
				InputMap.action_add_event(action,event)
		FPSC_LevelManager.sensitivity = multivar[1]
		FPSC_LevelManager.fov = multivar[2]
		if len(multivar) > 2:
			for key in multivar[3]: # K:V in LevelManager
				FPSC_LevelManager.set(key,multivar[3][key])
		if len(multivar) > 3:
			AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Master"),multivar[4])

func _ready():
	if MULTIPLAYER_ALLOWED:
		setters.append(BWTK_Coordinator)
	FPSC_LocalizationSystem.FPSC_LoadLocalization("en_US")
	FPSC_LoadGameConfig()
	server = TCPServer.new()
	server.listen(4328)
	connect("tree_exiting",func():
		#if wConsole.ownedBy == self: wConsole.get_parent().queue_free() # This line will never be useful if you're using SeekHostConsole.
		server.stop()
	)
	if not DirAccess.dir_exists_absolute("user://" + metadata.GameInternalName):
		DirAccess.make_dir_absolute("user://" + metadata.GameInternalName)
	reload_config()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Parse commands
	AddConCommand("map",cmd_map,"Changes level.","[Level name]")
	AddConCommand("connect",cmd_connect,"Connects to a remote server","[IP:Port]")
	AddConCommand("record",cmd_record,"Records a demo","[Demo name]")
	AddConCommand("stop",cmd_stop,"Stops recording if a demo is being recorded.")
	AddConCommand("playdemo",cmd_playdemo,"Plays back a demo if it exists.","[Demo name]")
	AddConCommand("set_demo_framerate",cmd_setdemo_framerate,"Sets the demo record tick rate.","[DemoTPS:int]")
	AddConCommand("set_freeroam",cmd_setdemo_freeroam,"Sets if the player can free-roam during a demo","[freeroam:bool]")
	AddConCommand("set_freelook",cmd_setdemo_freelook,"Sets if the player can look around while a demo is playing","[freelook:bool]")
	AddConCommand("version",cmd_version,"Displays version information")
	#AddConCommand("bsploader_mount",cmd_bsploader_mount,"Mounts a Source Engine game via BSPLoader.","[Game Path] [Game Mod Folder Name]")
	AddConCommand("help",cmd_help,"Displays a help message.","[Command]")
	AddConCommand("noclip",cmd_noclip,"Toggles noclip.")
	AddConCommand("save",cmd_save,"Saves your game.","[Save name]")
	AddConCommand("load",cmd_load,"Loads a pre-existing save game.","[Save name]")
	AddConCommand("give",cmd_creatwep,"Gives a weapon","[weapon path] [OPTIONAL:target player]")
	await get_tree().process_frame
	await get_tree().process_frame
	DisplayServer.window_set_title(metadata.GameName)
	if get_tree().current_scene.scene_file_path != "res://instances/core/gameboot.tscn" and get_tree().current_scene.scene_file_path != "res://instances/mainmenu.tscn":
		SpecialLaunchMap = get_tree().current_scene.scene_file_path
		get_tree().change_scene_to_file("res://instances/core/gameboot.tscn")
		await get_tree().scene_changed
		print("HAS THE GAME STARTED YET?")
		#ChangeLevel(SpecialLaunchMap)
	#ChangeLevel("res://instances/mainmenu.tscn")
	#await LevelChanged
	print("CMDLine init!")
	var args: String = " ".join(OS.get_cmdline_user_args())
	var argv: PackedStringArray = args.split("+")
	for command in argv:
		print("Command: " + command)
		if command.split(" ")[0] != "await":
			CMDLine(command)
		else:
			await get_tree().create_timer(float(command.split(" ")[1])).timeout

func ChangeLevel(target_path: String):
	if target_path == "res://instances/mainmenu.tscn":
		get_tree().change_scene_to_file("res://instances/mainmenu.tscn")
		DefaultImpl_MainMenu.PostDisconnect = true
		await get_tree().scene_changed
	else:
		BWTK_Coordinator.SV_targetMap = target_path
		if not BWTK_Coordinator.is_running:
			BWTK_Coordinator.start_server()
			print("Server detected as: not started")
		else:
			print("Server detected as: started")
	#push_error("Until we've sorted out all the issues, none of this is gonna work")

func cmd_creatwep(args):
	if BWTK_Coordinator.is_client:
		BWTK_Coordinator.SendMessageToServer(BWTK_Coordinator.BMSG_SEND_SERVER_CMD,args[0] + " " + args[1] + " " + str(BWTK_Coordinator.CL_GetClientID()))
	else:
		var target = 1
		if len(args) < 3:
			pass
		else:
			target = args[2]
		if len(args) < 2:
			pass
		else:
			if not BWTK_Coordinator.sv_cheats == 1:
				BWTK_Coordinator.SendMessageToClient(BWTK_Coordinator.BMSG_SEND_CONSOLE_MSG,"You do not have sufficient authority to do that.",target)
			var thing = load(args[1]).instantiate()
			thing.position = BWTK_Coordinator.get_node("SV_Level").get_node(str(target)).position
			BWTK_Coordinator.get_node("SV_Level").add_child(thing)
			BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[args[1],thing.name,thing.position])

var demo_timeline = []

var demo_frame_interval = 0.2

var demo_freeroam = false
var demo_freelook = false

var elapsed = 0.0

var lastmapname = ""
var ctval = Vector2.ZERO

func _process(_delta): # Server _process takes care of establishing connections and assigning them.
	for mixin in mixins:
		mixin.OnGameTick(_delta)

func recursively_enforce_mats(node:Node):
	for child in node.get_children():
		if "material" in child:
			if child.material == null:
				child.material = load("res://materials/you_forgot_to_apply_materials_dumbass.tres")
		recursively_enforce_mats(child)

func drop_current_level():
	get_tree().unload_current_scene()
	await get_tree().process_frame
	LevelChanged.emit()
