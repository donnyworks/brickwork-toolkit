extends Node
class_name FPSC_MultiStreamPlayerWrangler

@export var players : Array[AudioStreamPlayer3D]

signal finished

func _ready():
	if len(players) == 0: # Generate players from children.
		for child in get_children():
			if child is AudioStreamPlayer3D:
				players.append(child)
	players[0].connect("finished",finished.emit)

var stream :
	set(v):
		for player in players:
			player.stream = v
		stream = v

var playing :
	set(v):
		for player in players:
			player.playing = v
			await get_tree().create_timer(0.0001).timeout
		playing = v
	get():
		return players[0].playing

func play():
	for player in players:
		player.play()
		await get_tree().create_timer(0.0001).timeout

func get_playback_position():
	return players[0].get_playback_position()
