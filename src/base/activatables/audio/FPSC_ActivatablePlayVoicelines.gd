extends FPSC_Activatable
class_name FPSC_MultiVoicelineActivatable

@export var voiceline_player : Node ## AudioStreamPlayer of some kind
@export var character_voicelines : Array[AudioStream] ## Could be an MP3, a WAV, or any other stream.
@export var delay_between_voicelines : float = 0.5
@export var localized_caption_prefix : String ## The caption category to go along with these voiceline.
@export var after_all_voicelines_activatable : FPSC_Activatable

var parent_universe = null

func dad(n:Node):
	if n.get_parent() == get_node("/root"):
		return
	if n.get_parent().name == "C_Level" or n.get_parent().name == "SV_Level":
		parent_universe = n.get_parent()
		return
	dad(n.get_parent())

func _ready():
	dad(self)
	

func on_enter(_body:Node3D):
	if voiceline_player.playing:
		await get_tree().create_timer(voiceline_player.stream.get_length() - voiceline_player.get_playback_position()).timeout
	for character_voiceline_id in range(len(character_voicelines)):
		var character_voiceline = character_voicelines[character_voiceline_id]
		var specialized_string = ("0" + str(character_voiceline_id+1) if (character_voiceline_id+1) < 10 else str(character_voiceline_id+1))
		var localized_caption = localized_caption_prefix + specialized_string
		voiceline_player.stream = character_voiceline
		voiceline_player.play()
		if (BWTK_Coordinator.is_client or parent_universe.name == "C_Level"): FPSC_CaptionSystem.FPSC_AddCaptionLine(FPSC_LocalizationSystem.FPSC_GetLocalString(localized_caption),character_voiceline.get_length() + delay_between_voicelines*2)
		await get_tree().create_timer(character_voiceline.get_length() + delay_between_voicelines).timeout
	if (BWTK_Coordinator.is_client or parent_universe.name == "C_Level"): return
	if after_all_voicelines_activatable != null: after_all_voicelines_activatable._on_enter(_body)
