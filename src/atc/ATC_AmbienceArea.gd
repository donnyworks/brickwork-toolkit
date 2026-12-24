extends Area3D
class_name ATC_AmbienceArea

@export var tracks : Array[AudioStream]
@export var volume_db : float

var builtin_audio_player := AudioStreamPlayer.new()

func ChooseRandomTrack():
	return tracks[randi_range(0,len(tracks) - 1)]

func _ready():
	add_child(builtin_audio_player)
	builtin_audio_player.volume_db = volume_db
	builtin_audio_player.connect("finished",changeTrack)
	connect("body_entered",enter)
	connect("body_exited",exit)

func changeTrack():
	builtin_audio_player.stream = ChooseRandomTrack()
	builtin_audio_player.play()

func enter(body):
	if body is FPSC_Player:
		builtin_audio_player.stream = ChooseRandomTrack()
		print("Start ambience track " + builtin_audio_player.stream.resource_path)
		builtin_audio_player.play()

func exit(body):
	if body is FPSC_Player:
		print("Stop ambience track " + builtin_audio_player.stream.resource_path)
		builtin_audio_player.stop()
