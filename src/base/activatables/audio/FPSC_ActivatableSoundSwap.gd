extends FPSC_Activatable
class_name FPSC_SoundSwapActivatable

@export var sound_player : AudioStreamPlayer3D
#@export var sound_a : AudioStream
@export var sound_b : AudioStream
@export var keep_time : bool = false

func on_enter(_body:Node3D):
	var timestamp = sound_player.get_playback_position()
	sound_player.stream = sound_b
	sound_player.play(timestamp)
