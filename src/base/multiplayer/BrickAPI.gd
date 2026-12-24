extends Node
class_name BrickAPI
## core API of the Coordinator, in its purest form

const B_PROTOCOL_VERSION = 2 # increment this with every public protocol release
const B_GAME_IDENT = "BWTK"

const BMSG_CONNECTION_DROP = 0 # sent by: both   | args: reason
const BMSG_CONNECTION_META = 1 # sent by: server | args: version, ident, list of player IDs, per-game args
# 2-5 are for basic processing things (in Brickwork Toolkit, this encompasses sending commands from the server and client (two seperate actions for some ungodly reason), posting messages to the console, and sending the state of a Node)
const BMSG_CONNECTION_CVER = 6 # sent by: client | args: version - yes, it's confusing that 6 is before 2, but this is because I only thought of this now
# 7 is for sendign what the current level is.
const BMSG_CONNECTION_SUCC = 8 # sent by: server | args: none

var maxplayers = 32

var sv_listen = 1

var is_client = false
var is_solo = false # this is important as hosting a game on your own self is its own thing and GlobalConfiguration needs to be prepared
var is_running = false

var latest_departures = {}
var latest_departures_c = {1:0}

var sv_port = 22013

var playerlist = []

var suicide = false ## This variable is named after what happens when the listen server recieves a disconnect request

# auxilary helpers
func CL_GetClientID():
	return 1 if maxplayers == 1 else multiplayer.get_unique_id()

func SH_GetClientID():
	return (multiplayer.get_remote_sender_id() if not is_client else CL_GetClientID())

# godot multiplayerpeer junk + listen server support

func start_client(ip):
	var cl_net = ENetMultiplayerPeer.new()
	if cl_net.create_client(ip.split(":")[0],int(ip.split(":")[1]) if ":" in ip else sv_port) == OK:
		multiplayer.peer_connected.connect(_cl_client_connected)
		multiplayer.peer_disconnected.connect(cl_client_disconnected)
		multiplayer.multiplayer_peer = cl_net
		is_running = true
		is_client = true
		

func start_server():
	if maxplayers == 1 or sv_listen == 1: is_solo = true
	
	# handle loading the map or whatever you need to do for initialization here.
	SV_Init()
	
	if is_solo:
		# we silently become the client
		# anyways, all client world handling has been moved to the client message recieve "thread"
		_sv_client_connected(1)
		is_running = true
		suicide = false # (revives)
		# fun fact: you cannot feasibly send BMSG_CONNECTION_META to the server. there's just no way to really do that like this.
	if maxplayers > 1:
		# godot multiplayer boilerplate and whatnot
		var mp_api = ENetMultiplayerPeer.new()
		if mp_api.create_server(sv_port,maxplayers) == OK:
			multiplayer.peer_connected.connect(_sv_client_connected)
			multiplayer.peer_disconnected.connect(_sv_client_disconnected)
			multiplayer.multiplayer_peer = mp_api
			is_running = true
		else:
			# Put some kinda error handler here
			is_running = false

func _sv_client_connected(id):
	latest_departures[id] = 0
	if is_solo: _cl_client_connected(id)
	SendMessageToClient(BMSG_CONNECTION_META,[B_PROTOCOL_VERSION,B_GAME_IDENT,playerlist,SV_GetAuxilaryGameinfo()],id)
	sv_client_connected(id)

func _sv_client_disconnected(id):
	playerlist.erase(id)
	if is_solo: cl_client_disconnected(id)
	sv_client_disconnected(id)

func _cl_client_connected(id):
	latest_departures[id] = 0
	cl_client_connected(id)

# BrickAPI networked message system
func sv_client_connected(id): pass # don't use this unless you absolutely MUST, BrickAPI has its own authorization layer that it goes through
func sv_client_disconnected(id): pass

func cl_client_connected(id): pass
func cl_client_disconnected(id): pass

func SV_MessageHandler(msg_id, msg_body, sender): pass
func SV_GetAuxilaryGameinfo() -> Array: return [] 
func SV_HandlePlayerJoin(player_id): pass
func SV_Init(): pass
func SOLO_OnKicked(): pass

func CL_MessageHandler(msg_id, msg_body): pass # since all messages are from the server...
func CL_HandleAuxilaryGameinfo(gameinfo): pass
func CL_Init(): pass # called after BMSG_CONNECTION_SUCC

# core stuff- do not touch, it all has a purpose

signal OnKicked(reason:String)

func _SV_MessageHandler(m_id,m_body,sender):
	match m_id:
		BMSG_CONNECTION_CVER:
			if m_body > B_PROTOCOL_VERSION:
				SendMessageToClient(BMSG_CONNECTION_DROP,"Server outdated!")
			elif m_body < B_PROTOCOL_VERSION:
				SendMessageToClient(BMSG_CONNECTION_DROP,"Client outdated!")
			else:
				if sender != 1:
					playerlist.append(SH_GetClientID())
					SendMessageToClient(BMSG_CONNECTION_SUCC,null)
					SV_HandlePlayerJoin(SH_GetClientID())
				else:
					playerlist.append(1)
					SendMessageToClient(BMSG_CONNECTION_SUCC,null,1)
					SV_HandlePlayerJoin(1)
		BMSG_CONNECTION_DROP:
			if sender != 1: multiplayer.multiplayer_peer.disconnect_peer(SH_GetClientID(), true)
			else:
				print("Notice for later: We should probably leave now, we're a listen server and we just got kicked from our own server.")
				sv_client_disconnected(1)
				SOLO_OnKicked()
		_:
			SV_MessageHandler(m_id,m_body,sender)

func _CL_MessageHandler(m_id, m_body):
	match m_id:
		BMSG_CONNECTION_DROP:
			if not is_solo:
				multiplayer.multiplayer_peer = null # kill peer
			else:
				suicide = true
			OnKicked.emit(m_body)
		BMSG_CONNECTION_META: # args: version, ident, list of player IDs - us since the server cannot trust us yet, per-game args
			if m_body[1] != B_GAME_IDENT:
				SendMessageToServer(BMSG_CONNECTION_DROP,"Server and client game identifiers differ!")
				return
			if m_body[0] != B_PROTOCOL_VERSION:
				SendMessageToServer(BMSG_CONNECTION_DROP,"Server and client game versions differ!")
				return
			playerlist = m_body[2]
			if not is_solo: playerlist.append(CL_GetClientID())
			CL_HandleAuxilaryGameinfo(m_body[3])
			SendMessageToServer(BMSG_CONNECTION_CVER,B_PROTOCOL_VERSION)
		BMSG_CONNECTION_SUCC:
			CL_Init()
		_:
			CL_MessageHandler(m_id, m_body)

# this is the exposed API down here
func SendMessageToServer(msg_id,msg_body):
	if is_solo:
		if suicide: return
		RecieveMessageFromClient({"_sender":1,"_src":"server","id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})
		return
	rpc_id(1,"RecieveMessageFromClient",{"_sender":CL_GetClientID(),"id":msg_id,"body":msg_body,"departure":Time.get_unix_time_from_system()})

func SendMessageToClient(msg_id,msg_body,client_id=SH_GetClientID()):
	if msg_id != 5: print("SV inbound MSG ",msg_id," for ",client_id)
	#print("Sending message ",AttemptMessageIDEnum(msg_id)," to client ",client_id)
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

@rpc("any_peer","unreliable")
func RecieveMessageFromClient(data_struct):
	if data_struct.departure >= latest_departures[SH_GetClientID() if not "_src" in data_struct else 1]:
		latest_departures[SH_GetClientID() if not "_src" in data_struct else 1] = data_struct.departure
		_SV_MessageHandler(data_struct.id,data_struct.body,data_struct._sender)
	else:
		print("[From: $] Message out of date, not processing.".replace("$",str(SH_GetClientID())))
		return

@rpc("any_peer","unreliable")
func RecieveMessageFromServer(data_struct):
	if data_struct.departure >= latest_departures_c[1]:
		latest_departures_c[1] = data_struct.departure
		_CL_MessageHandler(data_struct.id,data_struct.body)
	else:
		print("[From: SERVER] Message out of date, not processing.")
		return
