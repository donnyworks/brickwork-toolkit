extends Node
class_name BWTK_CoordinatorCore

var maxplayers = 32

var sv_cheats = 1

var sv_listen = 1

var is_client = false
var is_solo = false # this is important as hosting a game on your own self is its own thing and GlobalConfiguration needs to be prepared
var is_running = false

const B_PROTOCOL_VERSION = 1

func start_client(ip):
	var cl_net = ENetMultiplayerPeer.new()
	if cl_net.create_client(ip.split(":")[0],int(ip.split(":")[1]) if ":" in ip else sv_port) == OK:
		print("CONNECTION ESTABLISHED")
		multiplayer.peer_connected.connect(cl_client_connected)
		multiplayer.peer_disconnected.connect(cl_client_disconnected)
		multiplayer.multiplayer_peer = cl_net
		ActiveClient = str(getClientID())
		is_running = true
		is_client = true

func GetFunnyID():
	return 1 if maxplayers == 1 else multiplayer.get_unique_id()

var SV_targetMap = "":
	set(v):
		if is_running and v != SV_targetMap:
			var map = load(v)
			if map == null or not map is PackedScene:
				FPSC_LevelManager.cmd_print("Failed to load level " + v + " - map does not exist or is not a valid scene")
			else:
				SV_targetMap = v
				get_node("SV_Level").free() # we cannot queue, we must FUCKING EXTERMINATE.
				BroadcastMessageToClients(BMSG_SEND_LEVEL_UPD,v)
				var scn : Node = map.instantiate()
				scn.name = "SV_Level" # this is important
				if scn is Node3D: scn.visible = false # this is also important
				add_child(scn)
				# readd all players
				for player in playerlist:
					var pi : FPSC_Player = p.instantiate()
					pi.name = str(player)
					get_node("SV_Level").add_child(pi)
		else:
			SV_targetMap = v

var sv_port = 22013

func start_server():
	if maxplayers == 1 or sv_listen == 1: is_solo = true
	# current scene should always be gameboot. secretly we do all the work.
	print(SV_targetMap)
	var map = load(SV_targetMap)
	if map == null or not map is PackedScene:
		FPSC_LevelManager.cmd_print("Failed to load level " + SV_targetMap + " - map does not exist or is not a valid scene")
		return
	var scn : Node = map.instantiate()
	scn.name = "SV_Level" # this is important
	if scn is Node3D: scn.visible = false # this is also important
	add_child(scn)
	if is_solo:
		# we silently become the client
		# anyways, all client world handling has been moved to the client message recieve thread
		sv_client_connected(1)
		ActiveClient = "1"
		is_running = true
		# fun fact: you cannot feasibly send BMSG_CONNECTION_META to the server. there's just no way to really do that like this.
	if maxplayers > 1:
		# godot multiplayer boilerplate and whatnot
		var mp_api = ENetMultiplayerPeer.new()
		if mp_api.create_server(sv_port,maxplayers) == OK:
			multiplayer.peer_connected.connect(sv_client_connected)
			multiplayer.peer_disconnected.connect(sv_client_disconnected)
			multiplayer.multiplayer_peer = mp_api
		else:
			FPSC_LevelManager.cmd_print("Failed to start server: Uhh I forgor")
			is_running = true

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

const BMSG_CONNECTION_DROP = 0 # sent by: both   | args: reason
const BMSG_CONNECTION_META = 1 # sent by: server | args: map, version, list of player IDs
const BMSG_CONNECTION_CVER = 6 # sent by: client | args: version - yes, it's confusing that 6 is before 2, but this is because I only thought of this now
const BMSG_SEND_SERVER_CMD = 2 # sent by: client | args: command
const BMSG_SEND_CLIENT_CMD = 3 # sent by: server | args: command
const BMSG_SEND_CONSOLE_MSG = 4 #sent by: server | args: message, devmode only
const BMSG_SEND_NODE_STATE = 5 # sent by: both   | args: node path (string), node state
# client will send BMSG_SEND_NODE_STATE with the node path being their own node path, and the state being the client's input state
const BMSG_SEND_LEVEL_UPD = 7 #  sent by: server | args: map
const BMSG_CONNECTION_SUCC = 8 # sent by: server | args: none
# bro really said "succ" instead of success :crying:

# this is part of the surface area of FPSC_InstanceActivatable (and by property of also being responsible for the destruction of objects, FPSC_ImpulseDamageActivatable)
const BMSG_SEND_PACKED_NODE = 9 #sent by: server | args: PackedScene
const BMSG_FREE_SCENE_NODE = 10 #sent by: server | args: node path (string)

# this is part of the surface area for FPSC_Activatable and FPSC_Trigger (both expose on_enter methods, so both can run through this.)
const BMSG_TRIGGER_FIRED = 11 #  sent by: server | args: node path, entered/exited body path, is enter

const BMSG_PLAYER_RESPAWN = 12 # sent by: client | args: none

var ActiveClient = ""

var playerlist = []

func sv_client_connected(id):
	print("SV JOIN: ",id)
	latest_departures[id] = 0
	if is_solo: cl_client_connected(id)
	SendMessageToClient(BMSG_CONNECTION_META,[SV_targetMap,B_PROTOCOL_VERSION,playerlist],id)

func sv_client_disconnected(id):
	playerlist.erase(id)
	if is_solo: cl_client_disconnected(id)
	if get_node_or_null("SV_Level") != null:
		if get_node("SV_Level").get_node_or_null(str(id)) != null:
			get_node("SV_Level").get_node(str(id)).queue_free()

var dummies = []

func cl_client_connected(id):
	print("CL (",GetFunnyID(),") JOIN: ",id)
	latest_departures[id] = 0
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

func sv_get_msg(m_id,m_body,sender):
	if m_id != BMSG_SEND_NODE_STATE: print("Recieved message ",AttemptMessageIDEnum(m_id)," from client ", getClientID())
	match m_id:
		BMSG_CONNECTION_CVER:
			if m_body > B_PROTOCOL_VERSION:
				SendMessageToClient(BMSG_CONNECTION_DROP,"Server outdated!")
			elif m_body < B_PROTOCOL_VERSION:
				SendMessageToClient(BMSG_CONNECTION_DROP,"Client outdated!")
			else:
				if sender != 1:
					playerlist.append(getClientID())
					SendMessageToClient(BMSG_CONNECTION_SUCC,null)
					var pi : FPSC_Player = p.instantiate()
					pi.name = str(getClientID())
					get_node("SV_Level").add_child(pi)
				else:
					playerlist.append(1)
					SendMessageToClient(BMSG_CONNECTION_SUCC,null,1)
					var pi : FPSC_Player = p.instantiate()
					pi.name = "1"
					get_node("SV_Level").add_child(pi)
		BMSG_SEND_CONSOLE_MSG:
			pass
		BMSG_CONNECTION_DROP:
			print("Client disconnect: " + m_body)
			if sender != 1: multiplayer.multiplayer_peer.disconnect_peer(getClientID(), true)
			else:
				print("Notice for later: We should probably leave now, we're a listen server and we just got kicked from our own server.")
				sv_client_disconnected(1)
				suicide = true
				if get_node_or_null("C_Level") != null: get_node("C_Level").free() # destroy client level
		BMSG_SEND_NODE_STATE:
			if get_node_or_null(str(m_body[0]).replace("C_Level","SV_Level")) == null:
				SendMessageToClient(BMSG_SEND_CONSOLE_MSG,["Client sent local state update for object that does not exist. ($)".replace("$",str(m_body[0]).replace("C_Level","SV_Level")),true])
			else:
				if str(m_body[0]).rsplit("/",true,1)[1] != str(getClientID()) and str(m_body[0]).rsplit("/",true,1)[1] != "1":
					SendMessageToClient(BMSG_SEND_CONSOLE_MSG,["Client sent local state update for object that they do not have ownership of. ($)".replace("$",str(m_body[0]).replace("C_Level","SV_Level")),true])
				else:
					get_node_or_null(str(m_body[0]).replace("C_Level","SV_Level")).FPSC_ApplyInputs(m_body[1])

func gmod_nocollide_ahh(node:Node):
	for child in node.get_children():
		if child is CollisionObject3D and not child is StaticBody3D:
			child.collision_layer = 0
			child.collision_mask = 0
		#if child is CSGShape3D: # dear godot: please, next time, just extend CollisionObject3D. it collides. it's an object. it does not need to extend FUCKING VISUALINSTANCE3D-
		#	child.use_collision = false
		#	child.collision_layer = 0
		#	child.collision_mask = 0
		gmod_nocollide_ahh(child)

var cl_map_todo : PackedScene

var suicide := false ## Most people would say not to name a variable this, but if you love safe wording so much, why don't you make yourself a new shooty shooty bang bang that unalives your sorry buttocks out the door because you're FIRED!

var dummyIDs = []

func cl_get_msg(m_id, m_body):
	match m_id:
		BMSG_CONNECTION_DROP:
			if not is_solo:
				multiplayer.multiplayer_peer = null # kill peer
			OS.alert(m_body,"Kicked")
		BMSG_CONNECTION_META: # map, version, playerlist - us since the server can't trust us
			var cl_map = load(m_body[0])
			if cl_map == null or not cl_map is PackedScene:
				SendMessageToServer(BMSG_CONNECTION_DROP,"Client does not have scene " + m_body[0])
				return
			else:
				cl_map_todo = cl_map
			playerlist = m_body[2]
			print("CL (",GetFunnyID(),") VERSION ",B_PROTOCOL_VERSION," SERVER VERSION ",m_body[1])
			# this causes double doop on is_solo
			#playerlist.append(getClientID() if not is_solo else 1)
			#replacement:
			if not is_solo: playerlist.append(getClientID())
			for player in playerlist:
				if not player in dummyIDs:
					print("CL (",GetFunnyID(),") META PLAYERLIST PROCESS: ",player)
					var pi : FPSC_Player = p.instantiate()
					pi.name = str(player)
					dummies.append(pi)
					dummyIDs.append(player)
			SendMessageToServer(BMSG_CONNECTION_CVER,B_PROTOCOL_VERSION)
		BMSG_CONNECTION_SUCC:
			print("we exist, todo: client")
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

func getClientID():
	return (multiplayer.get_remote_sender_id() if not is_client else multiplayer.get_unique_id())

func SendMessageToServer(msg_id,msg_body):
	if msg_id != BMSG_SEND_NODE_STATE: print("CL (",GetFunnyID(),") Sending message ",AttemptMessageIDEnum(msg_id)," to server")
	if is_solo:
		if suicide: return
		RecieveMessageFromClient({"_sender":1,"_src":"server","id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})
		return
	rpc_id(1,"RecieveMessageFromClient",{"_sender":GetFunnyID(),"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})

func SendMessageToClient(msg_id,msg_body,client_id=getClientID()):
	#print("Sending message ",AttemptMessageIDEnum(msg_id)," to client ",client_id)
	if msg_id != BMSG_SEND_NODE_STATE: print("Sending message ",AttemptMessageIDEnum(msg_id)," to client ",client_id)
	if is_solo and client_id == 1:
		if suicide: return
		RecieveMessageFromServer({"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})
	else:
		rpc_id(client_id,"RecieveMessageFromServer",{"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})

func BroadcastMessageToClients(msg_id,msg_body):
	if is_solo:
		if not suicide:
			RecieveMessageFromServer({"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})
	if maxplayers == 1: return # We never started a server in this timeline so...
	rpc("RecieveMessageFromServer",{"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})

var latest_departures = {}
var latest_departures_c = {1:0}

@rpc("any_peer")
func RecieveMessageFromClient(data_struct):
	if data_struct.departure >= latest_departures[getClientID() if not "_src" in data_struct else 1]:
		latest_departures[getClientID() if not "_src" in data_struct else 1] = data_struct.departure
		sv_get_msg(data_struct.id,data_struct.body,data_struct._sender)
	else:
		FPSC_LevelManager.cmd_print("[From: $] Message out of date, not processing.".replace("$",str(getClientID())))
		return

@rpc("any_peer")
func RecieveMessageFromServer(data_struct):
	if data_struct.departure >= latest_departures_c[1]:
		latest_departures_c[1] = data_struct.departure
		cl_get_msg(data_struct.id,data_struct.body)
	else:
		FPSC_LevelManager.cmd_print("[From: SERVER] Message out of date, not processing.")
		return

func mass(n:Node): # attend the network protocol en mass
	for child in n.get_children():
		if child is RigidBody3D:
			BroadcastMessageToClients(BMSG_SEND_NODE_STATE,[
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
				BroadcastMessageToClients(BMSG_SEND_NODE_STATE,[
					child.get_path(),
					child.FPSC_GetMPState()
				])
		mass(child)

func _process(delta: float) -> void:
	if SV_targetMap != "": # this is the best check for if we're a server or not
		mass(get_node("SV_Level"))
