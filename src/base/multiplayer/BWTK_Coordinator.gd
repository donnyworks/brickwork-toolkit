extends BrickAPI
class_name BWTK_CoordinatorCore

var sv_cheats = 1

func GetFunnyID():
	return CL_GetClientID()

func recitems(n:Node):
	for item in n.get_children():
		if item is AudioStreamPlayer: item.volume_db = -100
		if item is AudioStreamPlayer3D: item.volume_db = -100
		if item is BWTK_PlayerSpawn: player_spawnpoints.append([item.position, item.rotation])
		else: recitems(item)

var hooks : Array[IServerHook] = []

var SV_targetMap = "":
	set(v):
		if is_running:# and v != SV_targetMap:
			var map = load(v)
			if map == null or not map is PackedScene:
				FPSC_LevelManager.cmd_print("Failed to load level " + v + " - map does not exist or is not a valid scene")
			else:
				SV_targetMap = v
				if has_node("SV_Level"): get_node("SV_Level").free() # we cannot queue, we must FUCKING EXTERMINATE.
				BroadcastMessageToClients(BMSG_SEND_LEVEL_UPD,[v])
				var scn : Node = map.instantiate()
				scn.name = "SV_Level" # this is important
				if scn is Node3D: scn.visible = false # this is also important
				player_spawnpoints = []
				recitems(scn)
				add_child(scn)
				# readd all players
				for player in playerlist:
					var pi : FPSC_Player = p.instantiate()
					pi.name = str(player)
					if len(player_spawnpoints) > 0:
						pi.position = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][0]
						pi.rotation = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][1]
					get_node("SV_Level").add_child(pi)
					for hook in hooks:
						hook.GivePlayerWeapons(pi,SV_targetMap)
					
		else:
			SV_targetMap = v

func SV_Init():
	var map = load(SV_targetMap)
	if map == null or not map is PackedScene:
		FPSC_LevelManager.cmd_print("Failed to load level " + SV_targetMap + " - map does not exist or is not a valid scene")
		return
	var scn : Node = map.instantiate()
	scn.name = "SV_Level" # this is important
	if scn is Node3D: scn.visible = false # this is also important
	recitems(scn)
	add_child(scn)

var enumerated = [
	"BMSG_CONNECTION_DROP",
	"BMSG_CONNECTION_META",
	"BMSG_SEND_SERVER_CMD",
	"BMSG_SEND_CLIENT_CMD",
	"BMSG_SEND_CONSOLE_MSG",
	"BMSG_SEND_NODE_STATE",
	"BMSG_CONNECTION_CVER",
	"BMSG_SEND_LEVEL_UPD",
	"BMSG_CONNECTION_SUCC"
]

func AttemptMessageIDEnum(m_id):
	if m_id >= len(enumerated):
		return "?" + str(m_id)
	else:
		return enumerated[m_id]

const BMSG_SEND_SERVER_CMD = 2 # sent by: client | args: command
const BMSG_SEND_CLIENT_CMD = 3 # sent by: server | args: command
const BMSG_SEND_CONSOLE_MSG = 4 #sent by: server | args: message, devmode only
const BMSG_SEND_NODE_STATE = 5 # sent by: both   | args: node path (string), node state
# client will send BMSG_SEND_NODE_STATE with the node path being their own node path, and the state being the client's input state
const BMSG_SEND_LEVEL_UPD = 7 #  sent by: server | args: map
# bro really said "succ" instead of success :crying:

# this is part of the surface area of FPSC_InstanceActivatable (and by property of also being responsible for the destruction of objects, FPSC_ImpulseDamageActivatable)
const BMSG_SEND_PACKED_NODE = 9 #sent by: server | args: PackedScene, node path (string)
const BMSG_FREE_SCENE_NODE = 10 #sent by: server | args: node path (string)

# this is part of the surface area for FPSC_Activatable and FPSC_Trigger (both expose on_enter methods, so both can run through this.)
const BMSG_TRIGGER_FIRED = 11 #  sent by: server | args: node path, entered/exited body path, is enter

const BMSG_PLAYER_RESPAWN = 12 # sent by: client | args: none

const BMSG_CHAT_MESSAGE = 13   # sent by: both   | args: chat message text

const BMSG_SEND_NODE_REFERENCE = 14 #sent by: server | args: instance path in game folder, ideal name [OARGS: position]

const BMSG_SEND_COLLAPSED_UPDATE = 15#ent by: server | args: node path, node state, added in protocol version 2
# server will send this in favor of BMSG_SEND_NODE_STATE because it saves bandwidth, and on playit, we NEED that bandwidth

var ActiveClient = ""

var WeaponClassRegistry = {}

func _ready() -> void:
	for thing in ProjectSettings.get_global_class_list():
		if thing.base == "FPSC_Weapon" or thing.class == "FPSC_Weapon" or thing.base in WeaponClassRegistry:
			WeaponClassRegistry[thing.class] = load(thing.path)
		if thing.base == "IServerHook":
			var h = IServerHook.new()
			h.set_script(load(thing.path))
			hooks.append(h)

func sv_client_disconnected(id):
	if get_node_or_null("SV_Level") != null:
		if get_node("SV_Level").get_node_or_null(str(id)) != null:
			get_node("SV_Level").get_node(str(id)).queue_free()

var dummies = []

func cl_client_connected(id):
	if not id in dummyIDs:
		print("CL (",GetFunnyID(),") E_CREATE: ",id)
		var pi : FPSC_Player = p.instantiate()
		pi.name = str(id)
		if get_node_or_null("C_Level") != null:
			pi.collision_layer = 0
			pi.collision_mask = 0
			get_node("C_Level").add_child(pi)
		else:
			dummies.append(pi)
		dummyIDs.append(id)

func cl_client_disconnected(id):
	if get_node_or_null("C_Level") != null:
		if get_node("C_Level").get_node_or_null(str(id)) != null:
			get_node("C_Level").get_node(str(id)).queue_free()

var p = preload("res://instances/player.tscn")

var player_spawnpoints = []

func SV_HandlePlayerJoin(player_id):
	var pi : FPSC_Player = p.instantiate()
	pi.name = str(player_id)
	if len(player_spawnpoints) > 0:
		pi.position = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][0]
		pi.rotation = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][1]
	get_node("SV_Level").add_child(pi)
	for hook in hooks:
		hook.GivePlayerWeapons(pi,SV_targetMap)

func SOLO_OnKicked():
	if get_node_or_null("C_Level") != null: get_node("C_Level").free() # destroy client level

func SV_MessageHandler(m_id,m_body,sender):
	if m_id != BMSG_SEND_NODE_STATE: print("Recieved message ",AttemptMessageIDEnum(m_id)," from client ", getClientID())
	match m_id:
		BMSG_SEND_CONSOLE_MSG:
			pass
		BMSG_SEND_NODE_STATE:
			if get_node_or_null(str(m_body[0]).replace("C_Level","SV_Level")) == null:
				SendMessageToClient(BMSG_SEND_CONSOLE_MSG,["Client sent local state update for object that does not exist. ($)".replace("$",str(m_body[0]).replace("C_Level","SV_Level")),true])
			else:
				if str(m_body[0]).rsplit("/",true,1)[1] != str(getClientID()) and str(m_body[0]).rsplit("/",true,1)[1] != "1":
					SendMessageToClient(BMSG_SEND_CONSOLE_MSG,["Client sent local state update for object that they do not have ownership of. ($)".replace("$",str(m_body[0]).replace("C_Level","SV_Level")),true])
				else:
					get_node_or_null(str(m_body[0]).replace("C_Level","SV_Level")).FPSC_ApplyInputs(m_body[1])
		BMSG_CHAT_MESSAGE:
			BroadcastMessageToClients(BMSG_CHAT_MESSAGE,"[b]" + str(sender) + "[/b] " + m_body)
		BMSG_SEND_SERVER_CMD:
			# we run command
			FPSC_LevelManager.CMDLine(m_body)
		BMSG_PLAYER_RESPAWN:
			get_node("SV_Level").get_node(str(sender)).health = 100
			if len(player_spawnpoints) > 0:
				get_node("SV_Level").get_node(str(sender)).position = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][0]
				get_node("SV_Level").get_node(str(sender)).rotation = player_spawnpoints[randi_range(0,len(player_spawnpoints) - 1)][1]
			else:
				get_node("SV_Level").get_node(str(sender)).position = Vector3.ZERO
				get_node("SV_Level").get_node(str(sender)).rotation = Vector3.ZERO

func gmod_nocollide_ahh(node:Node):
	for child in node.get_children():
		if child is CollisionObject3D and not child is StaticBody3D:
			child.collision_layer = 0
			child.collision_mask = 0
		if child is CSGShape3D and is_solo: # dear godot: please, next time, just extend CollisionObject3D. it collides. it's an object. it does not need to extend FUCKING VISUALINSTANCE3D-
			child.use_collision = false
			child.collision_layer = 0
			child.collision_mask = 0
		gmod_nocollide_ahh(child)

var cl_map_todo : PackedScene

var dummyIDs = []

func SV_GetAuxilaryGameinfo() -> Array:
	return [SV_targetMap]

func CL_Init():
	print("we exist, todo: client ",CL_GetClientID())
	var map = cl_map_todo.instantiate()
	map.name = "C_Level"
	gmod_nocollide_ahh(map)
	add_child(map)
	for dummy in dummies:
		print("CL (",GetFunnyID(),") DUMMYLIST PROCESS: ",dummy.name)
		if dummy.name != str(getClientID()) or is_solo: # overlapping physics will make godot run pissicks
			dummy.collision_layer = 0
			dummy.collision_mask = 0
		if map.get_node_or_null(str(dummy.name)) == null:
			map.add_child(dummy)
		else:
			push_warning("WARN: Client already has player that was in dummy list. Dummy? More like dumbass.")
	dummies = []

func CL_HandleAuxilaryGameinfo(gameinfo):
	var cl_map = load(gameinfo[0])
	if cl_map == null or not cl_map is PackedScene:
		SendMessageToServer(BMSG_CONNECTION_DROP,"Client does not have scene " + gameinfo[0])
		return
	else:
		cl_map_todo = cl_map
	for player in playerlist:
		if not player in dummyIDs:
			var pi : FPSC_Player = p.instantiate()
			pi.name = str(player)
			dummies.append(pi)
			dummyIDs.append(player)

func CL_MessageHandler(m_id, m_body):
	match m_id:
		BMSG_SEND_LEVEL_UPD:
			var cl_map = load(m_body[0])
			if cl_map == null or not cl_map is PackedScene:
				SendMessageToServer(BMSG_CONNECTION_DROP,"Client does not have scene " + m_body[0])
				return
			else:
				cl_map_todo = cl_map
			get_node("C_Level").free()
			var map = cl_map_todo.instantiate()
			map.name = "C_Level"
			gmod_nocollide_ahh(map)
			add_child(map)
			dummies = []
			dummyIDs = []
			for player in playerlist:
				if not player in dummyIDs:
					print("CL (",GetFunnyID(),")PLAYERLIST PROCESS: ",player)
					var pi : FPSC_Player = p.instantiate()
					pi.name = str(player)
					dummies.append(pi)
					dummyIDs.append(player)
			for dummy in dummies:
				print("CL (",GetFunnyID(),") DUMMYLIST PROCESS: ",dummy.name)
				if dummy.name != str(getClientID()) or is_solo: # overlapping physics will make godot run pissicks
					dummy.collision_layer = 0
					dummy.collision_mask = 0
				map.add_child(dummy)
		BMSG_SEND_NODE_STATE:
			var nodepath = str(m_body[0]).replace("SV_Level","C_Level")
			if get_node_or_null(nodepath) == null:
				FPSC_LevelManager.cmd_print("WARN: Could not find node " + nodepath + " CID " + str(multiplayer.get_unique_id()))
			else:
				var node = get_node(nodepath)
				if node is RigidBody3D: # Here's the relevant expected state for a RigidBody3D: [position, rotation, scale, sleeping, frozen, angular_velocity, linear_velocity, FPSC_GetMPState()]
					# [position, rotation, scale, sleeping, frozen, angular_velocity, linear_velocity, FPSC_GetMPState()]
					node.position = m_body[1]
					node.rotation = m_body[2]
					node.scale = m_body[3]
					node.sleeping = m_body[4]
					node.freeze = m_body[5]
					node.angular_velocity = m_body[6]
					node.linear_velocity = m_body[7]
					if "FPSC_ApplyMPState" in node: node.FPSC_ApplyMPState(m_body[8])
				else:
					if "FPSC_ApplyMPState" in node: node.FPSC_ApplyMPState(m_body[1])
					else: FPSC_LevelManager.cmd_print("WARN: Client replicated object " + nodepath + " has no application")
		BMSG_SEND_CONSOLE_MSG:
			if not m_body[1]:
				FPSC_LevelManager.cmd_print("[SERVER] " + m_body[0])
			else:
				print("DEV: [SERVER] " + m_body[0])
		BMSG_CHAT_MESSAGE:
			ChatMessage.emit(m_body)
			CL_ChatMessageBuffer += m_body + "\n"
		BMSG_TRIGGER_FIRED: # trigger path, target path, on_enter
			var trigger_path = get_node_or_null(str(m_body[0]).replace("SV_Level","C_Level"))
			var target_path = get_node_or_null(str(m_body[1]).replace("SV_Level","C_Level")) if m_body[1] != null else Node3D.new()
			if trigger_path == null or target_path == null:
				push_warning("Cannot. Just can't.")
				return
			#trigger_path.on_enter(target_path) if m_body[2] else trigger_path.on_exit(target_path)
			trigger_path.call_deferred("on_enter" if m_body[2] else "on_exit",target_path)
		BMSG_FREE_SCENE_NODE:
			if get_node_or_null(str(m_body).replace("SV_Level","C_Level")) != null:
				get_node(str(m_body).replace("SV_Level","C_Level")).queue_free()
		BMSG_SEND_PACKED_NODE:
			print("Producing PackedScene object")
			var ps : PackedScene = bytes_to_var_with_objects(m_body[0])
			print("PackedScene produced, creating instance")
			var o : Node = ps.instantiate()
			print("Instance produced, adding instance.")
			if o is CollisionObject3D:
				o.collision_layer = 0
				o.collision_mask = 0
			get_node("C_Level").add_child(o)
			print("Creating object ",o.name," SV path ",m_body[1])
			if str(o.get_path()) != str(m_body[1]).replace("SV_Level","C_Level"):
				o.name = str(m_body[1]).rsplit("/",true,1)[1]
		BMSG_SEND_NODE_REFERENCE:
			var ni = load(m_body[0]).instantiate()
			ni.name = m_body[1]
			if len(m_body) > 2:
				ni.position = m_body[2]
			get_node("C_Level").add_child(ni)
		BMSG_SEND_COLLAPSED_UPDATE: # Added in PV2, basically a more efficient version of BMSG_SEND_NODE_STATE
			for f_body in m_body:
				#print("Applying collapsed update to ",f_body[0])
				var nodepath = str(f_body[0]).replace("SV_Level","C_Level")
				if get_node_or_null(nodepath) == null:
					FPSC_LevelManager.cmd_print("WARN: Could not find node " + nodepath + " CID " + str(multiplayer.get_unique_id()))
				else:
					var node = get_node(nodepath)
					if node is RigidBody3D: # Here's the relevant expected state for a RigidBody3D: [position, rotation, scale, sleeping, frozen, angular_velocity, linear_velocity, FPSC_GetMPState()]
						# [position, rotation, scale, sleeping, frozen, angular_velocity, linear_velocity, FPSC_GetMPState()]
						node.position = f_body[1]
						node.rotation = f_body[2]
						node.scale = f_body[3]
						node.sleeping = f_body[4]
						node.freeze = f_body[5]
						node.angular_velocity = f_body[6]
						node.linear_velocity = f_body[7]
						if "FPSC_ApplyMPState" in node: node.FPSC_ApplyMPState(f_body[8])
					else:
						if "FPSC_ApplyMPState" in node: node.FPSC_ApplyMPState(f_body[1])
						else: FPSC_LevelManager.cmd_print("WARN: Client replicated object " + nodepath + " has no application")
			

var CL_ChatMessageBuffer = "" # we do use a global, shared buffer for all chat messages ever sent

signal ChatMessage(msg:String)

func getClientID():
	return SH_GetClientID()

var tickrate_props = 30
var tickrate_players = 60
var tickrate_extraneous = 15

var state_rb = []
var state_players = []
var state_extraneous = []

func mass(n:Node): # attend the network protocol en mass
	for child in n.get_children():
		if child is RigidBody3D:
			state_rb.append([
				child.get_path(),
				child.position,
				child.rotation,
				child.scale,
				child.sleeping,
				child.freeze,
				child.angular_velocity,
				child.linear_velocity,
				child.FPSC_GetMPState() if "FPSC_GetMPState" in child else []
			])
		else:
			if "FPSC_GetMPState" in child:
				if child is FPSC_Player:
					state_players.append([child.get_path(),child.FPSC_GetMPState()])
				else:
					state_extraneous.append([
					child.get_path(),
					child.FPSC_GetMPState()
				])
		mass(child)

var elapsed_extr = 0.0
var elapsed_rb = 0.0
var elapsed_player = 0.0

func _process(delta: float) -> void:
	if SV_targetMap != "" and is_running and has_node("SV_Level"): # this is the best check for if we're a server or not
		elapsed_extr += delta
		elapsed_rb += delta
		elapsed_player += delta
		if elapsed_extr >= 1.0/float(tickrate_extraneous) or elapsed_rb >= 1.0/float(tickrate_props) or elapsed_player >= 1.0/float(tickrate_players):
			state_rb = []
			state_players = []
			state_extraneous = []
			mass(get_node("SV_Level"))
			if elapsed_extr >= 1.0/float(tickrate_extraneous):
				#print("extr. update, sv")
				BroadcastMessageToClients(BMSG_SEND_COLLAPSED_UPDATE,state_extraneous)
				elapsed_extr = 0.0
			if elapsed_rb >= 1.0/float(tickrate_props):
				#print("prop update, sv")
				BroadcastMessageToClients(BMSG_SEND_COLLAPSED_UPDATE,state_rb)
				elapsed_rb = 0.0
			if elapsed_player >= 1.0/float(tickrate_players):
				BroadcastMessageToClients(BMSG_SEND_COLLAPSED_UPDATE,state_players)
				elapsed_player = 0.0
