extends Marker3D
class_name BWTK_PlayerProxy

var last_pos : Vector3

var fdelta = 1.0/30.0

var elapsed = 0.0

func _ready() -> void:
	last_pos = global_position

func _process(delta: float) -> void:
	if get_parent().name != "SV_Level":
		queue_free()
		return
	if elapsed < fdelta:
		elapsed += delta
	else:
		elapsed = 0.0
	if last_pos != global_position:
		print("telefrag time (from # to !)".replace("#",str(last_pos)).replace("!",str(global_position)))
		for player in FPSC_Player.sessionPlayers:
			var dist = player.position - last_pos
			print("moving player P from S to E".replace("P",player.name).replace("S",str(player.position)).replace("E",str(dist + global_position)))
			player.position = dist + global_position
		last_pos = global_position
